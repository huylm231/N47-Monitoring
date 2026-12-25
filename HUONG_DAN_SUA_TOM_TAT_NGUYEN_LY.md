# TÓM TẮT VÀ NGUYÊN LÝ – N4.7 CHẠY LOCAL + CLOUD

Đề tài N4.7 – Nhóm 17 · Cập nhật: 21/12/2026

Đây là file 1 trong bộ hai file:
- **File này:** tóm tắt, hướng dẫn sửa từng file (chỗ cần tìm, chỗ cần thay), nguyên lý hoạt động, giao diện, hạn chế.
- **`HUONG_DAN_CHAY_VA_KIEM_THU.md`:** hướng dẫn chạy cho từng thành viên, nối Cloud VM, các lệnh và cách kiểm thử từng trường hợp.

---

# PHẦN 1. TÓM TẮT

## 1.1. Mục tiêu

Hệ thống giám sát hiện chạy trên máy local (Docker Desktop). Giảng viên và mentor yêu cầu bổ sung Cloud. Mục tiêu của đợt này là **sửa ít nhất có thể** để cùng một hệ thống giám sát được đồng thời:
- máy local (Docker Desktop trên laptop), và
- một Cloud VM Linux (AWS hoặc GCP).

## 1.2. Hướng giải quyết

- Giữ nguyên bộ công cụ: Prometheus, Node Exporter, cAdvisor, Blackbox Exporter, Grafana, Alertmanager.
- **Cloud VM chỉ cài Node Exporter.** Prometheus, Grafana và Alertmanager vẫn chạy ở laptop và chủ động lấy số liệu từ Cloud VM.
- Phân biệt hai môi trường bằng nhãn `env` (`local` hoặc `cloud`). Cả hai dùng chung job `node-exporter`, nên các rule và dashboard hiện có tự áp dụng cho Cloud.
- `docker-compose.yml` chỉ cần thêm một số chỉnh sửa nhỏ, không đổi kiến trúc.


# PHẦN 2. NGUYÊN LÝ HOẠT ĐỘNG

## 2.1. Kiến trúc

```
MÁY BẠN (laptop, Docker Desktop)                          CLOUD VM (AWS/GCP)
┌──────────────────────────────────────┐                  ┌──────────────────┐
│ node-exporter ──┐   (mạng Docker)    │                  │ node_exporter    │
│ cadvisor ───────┤                    │                  │ :9100            │
│ blackbox ───────┤                    │   Internet       │ (chỉ đo chính VM)│
│                 ▼                    │  (Prometheus     └────────▲─────────┘
│            PROMETHEUS ───────────────┼──  chủ động  ────────────┘
│   - lưu số liệu (TSDB, 7 ngày)       │     gọi tới VM:9100
│   - mỗi 15 giây đánh giá rule        │
│        │              │              │
│        ▼              ▼              │
│     GRAFANA       ALERTMANAGER ──► email
│  (vẽ biểu đồ)     (gom nhóm, gửi)    │
└──────────────────────────────────────┘
```

## 2.2. Vai trò từng thành phần

| Thành phần | Vai trò |
|---|---|
| Node Exporter | Đọc thông số hệ điều hành Linux (CPU, RAM, đĩa, mạng, uptime) và phơi ở `/metrics` |
| cAdvisor | Đo tài nguyên từng container Docker (chỉ có ở local) |
| Blackbox Exporter | Kiểm tra endpoint HTTP có phản hồi không (`probe_success` bằng 1 hoặc 0) |
| Prometheus | Thu thập số liệu, lưu theo thời gian, trả lời truy vấn PromQL, đánh giá rule cảnh báo |
| Grafana | Truy vấn Prometheus và hiển thị dashboard |
| Alertmanager | Nhận cảnh báo từ Prometheus, gom nhóm, giảm trùng lặp, gửi email |
| Docker Compose | Khởi chạy toàn bộ các dịch vụ trên máy local, quản lý mạng và volume |

## 2.3. Luồng dữ liệu

1. **Phơi số liệu:** các exporter chỉ phơi số liệu ở địa chỉ `/metrics`. Chúng không tự gửi đi đâu.
2. **Thu thập (pull):** cứ 15 giây Prometheus chủ động gọi từng exporter. Mỗi nguồn gắn nhãn `job`, `instance`, `env` để phân biệt.
3. **Lưu trữ:** số liệu lưu trong cơ sở dữ liệu chuỗi thời gian của Prometheus, trên Docker volume (giữ nguyên khi restart container, mặc định lưu 7 ngày).
4. **Hiển thị:** Grafana hỏi Prometheus bằng PromQL rồi vẽ biểu đồ.
5. **Phát hiện:** mỗi 15 giây Prometheus kiểm tra các rule. Điều kiện đúng thì cảnh báo ở **Pending**; đúng liên tục đủ thời gian `for` thì sang **Firing** và bị gửi sang Alertmanager.
6. **Thông báo:** Alertmanager chờ `group_wait` 30 giây để gom các cảnh báo cùng nhóm, rồi gửi email. Cảnh báo vẫn Firing sẽ gửi lại sau `repeat_interval` 4 giờ; khi hết sẽ gửi thư "đã khôi phục".

## 2.4. Vì sao Cloud nối được dù laptop nằm sau NAT

Prometheus **gọi ra** Cloud VM (pull), không phải Cloud gửi về. Kết nối đi từ laptop ra Internet nên vượt NAT bình thường. Điều kiện duy nhất là firewall của VM cho phép **IP public của laptop** vào cổng 9100.

Hệ quả:
- Laptop tắt hoặc mất mạng thì **không có ai giám sát**, kể cả Cloud VM vẫn đang chạy.
- IP public của laptop đổi (đổi mạng) thì Prometheus mất kết nối tới VM cho tới khi cập nhật firewall.
- Public IP của VM đổi khi dừng và bật lại nếu không dùng IP tĩnh.

## 2.5. Phân biệt hai môi trường bằng nhãn

| Nhãn | Local | Cloud |
|---|---|---|
| `env` | `local` | `cloud` |
| `instance` | `node-exporter:9100` | `<IP_VM>:9100` |
| `provider` | `docker-desktop` | `aws` hoặc `gcp` |

Cả hai nhóm cùng thuộc job `node-exporter`, nên mọi rule và truy vấn đã viết theo job này tự áp dụng cho cả hai. Rule giữ lại nhãn `env` (và `instance`, `device`) để email và dashboard cho biết cảnh báo đến từ máy nào.

## 2.6. Cách các rule cảnh báo hoạt động

| Rule | Điều kiện | Thời gian giữ | Mức |
|---|---|---|---|
| `HostHighCpuUsage` | CPU > 80% | 1 phút | warning |
| `HostCPUHighCritical` | CPU > 90% | 5 phút | critical |
| `HostMemoryHighWarning` | RAM dùng > 85% | 2 phút | warning |
| `HostMemoryHighCritical` | RAM dùng > 95% | 5 phút | critical |
| `HostOutOfDiskSpace` | Đĩa còn trống < 15% | 1 phút | warning |
| `HostDiskLowCritical` | Đĩa còn trống < 10% | 2 phút | critical |
| `NodeExporterDown` | `up{job="node-exporter"} == 0` | 1 phút | critical |
| `MonitoringTargetDown` (thêm mới) | `up == 0` cho các job còn lại | 1 phút | critical |
| `EndpointDown` | `probe_success == 0` | 1 phút | critical |
| `ContainerMemoryHigh` | Working set > 90% memory limit | 2 phút | warning |

Các ngưỡng và thời gian giữ là giá trị khởi điểm. Nhóm cần đo baseline và thống nhất với giảng viên, mentor trước khi nghiệm thu. `up == 0` không phân biệt được "VM hoặc exporter chết" với "đường mạng từ laptop tới VM bị đứt", nên khi làm S08 phải ghi rõ cách gây lỗi.

## 2.7. Cơ chế email theo từng thành viên

Alertmanager không tự đọc biến môi trường trong file cấu hình. Vì vậy dự án dùng bản mẫu:

```
alertmanager.yml.tmpl  +  .env  →  alertmanager.generated.yml  →  Alertmanager chạy
 (file chung, trong Git)  (riêng từng người)   (sinh trong container)
```

- File mẫu giống nhau cho cả nhóm, nên không ai phải sửa file chung.
- Email gửi/nhận (`SMTP_USER`, `ALERT_EMAIL_TO`) đặt trong `.env` riêng từng người. `ALERT_EMAIL_TO` nhận nhiều địa chỉ cách nhau bằng dấu phẩy.
- Mật khẩu để trong file `alertmanager/secrets/smtp_password` và được đọc bằng `smtp_auth_password_file`, vì `docker compose config` và `docker inspect` sẽ in biến môi trường ra màn hình.

---

---

# PHẦN 3. GIAO DIỆN KHI CHẠY HAI MÔI TRƯỜNG

Sau khi làm xong mục 2.6, dashboard **System Overview** có ba ô chọn: **Môi trường**, **Job**, **Instance**.

| Panel | Chọn "All" (cả hai) | Chọn một máy |
|---|---|---|
| Server Uptime | 2 ô, mỗi ô một máy | 1 ô |
| CPU Utilization (đồng hồ) | 2 đồng hồ | 1 đồng hồ |
| RAM Usage (đồng hồ) | 2 đồng hồ | 1 đồng hồ |
| Disk Space Usage (thanh) | Các thanh theo máy và thiết bị đĩa của cả hai | Chỉ đĩa của máy đó |
| Network Rx/Tx (đường) | Mỗi máy một đường, chú thích `<instance> Download/Upload` | Đường của máy đó |

- Dashboard **Service Health Status:** ô `node-exporter - node-exporter:9100` và `node-exporter - <IP_VM>:9100` hiện ONLINE hoặc OFFLINE, kèm bảng cảnh báo đang Firing (có nhãn `env`, `instance`).
- Dashboard **Docker Container Overview:** chỉ có container của local, vì Cloud VM chưa cài cAdvisor.
- Email cảnh báo hiển thị mức độ, môi trường, máy chủ, thời gian bắt đầu (GMT+7), mô tả và link xem trên Prometheus.

---

