#!/usr/bin/env python3
"""Đo T_detect: từ T0 (lúc bắt đầu gây lỗi) đến T1 (alert chuyển FIRING). Chỉ dùng thư viện chuẩn.

Dùng (chạy trên máy có Prometheus ở localhost:9090):
  python scripts/measure_detection.py --alert HostHighCpuUsage
  python scripts/measure_detection.py --alert NodeExporterDown --t0 2026-11-20T10:00:00Z
Kết quả ghi thêm vào tests/results/detection.csv (alert, t0, t1, t_detect_seconds).
Chạy script NGAY KHI bắt đầu gây lỗi để T0 chính xác (hoặc truyền --t0).
"""
import argparse, csv, json, os, time, urllib.parse, urllib.request
from datetime import datetime, timezone

ap = argparse.ArgumentParser()
ap.add_argument("--alert", required=True, help="alertname, ví dụ HostHighCpuUsage")
ap.add_argument("--instance", default="", help="lọc theo instance, ví dụ 203.0.113.10:9100")
ap.add_argument("--t0", help="ISO UTC; mặc định = thời điểm chạy script")
ap.add_argument("--url", default="http://localhost:9090")
ap.add_argument("--timeout", type=int, default=1800, help="giây chờ tối đa")
a = ap.parse_args()

now = lambda: datetime.now(timezone.utc)
t0 = datetime.fromisoformat(a.t0.replace("Z", "+00:00")) if a.t0 else now()
sel = 'ALERTS{alertname="%s",alertstate="firing"' % a.alert
if a.instance:
    sel += ',instance="%s"' % a.instance
sel += "}"
q = a.url + "/api/v1/query?" + urllib.parse.urlencode({"query": sel})

print(f"T0 = {t0.isoformat()}  | chờ alert {a.alert} chuyển FIRING (tối đa {a.timeout}s)...")
end = time.time() + a.timeout
while time.time() < end:
    r = json.load(urllib.request.urlopen(q, timeout=10))
    if r["data"]["result"]:
        t1 = now(); d = (t1 - t0).total_seconds()
        print(f"FIRING lúc {t1.isoformat()}  -> T_detect = {d:.0f} giây")
        os.makedirs("tests/results", exist_ok=True)
        with open("tests/results/detection.csv", "a", newline="", encoding="utf-8") as f:
            csv.writer(f).writerow([a.alert, a.instance, t0.isoformat(), t1.isoformat(), f"{d:.0f}"])
        break
    time.sleep(5)
else:
    print("Hết thời gian chờ: alert không chuyển FIRING (ghi nhận là không phát hiện).")
