# Thiết kế giám sát nhiều Cloud VM (3 VM)

## 1. Kiến trúc

```
LAPTOP (Docker Desktop)                                   CLOUD
┌──────────────────────────────────────┐   pull :9100    ┌── vm-cloud-01 (aws, web) ──┐
│ PROMETHEUS ── job node-exporter ─────┼───────────────►│ node_exporter               │
│   (nguồn: static local + targets/    │                 └─────────────────────────────┘
│    cloud.yml, nạp lại tự động)       │   pull :9100    ┌── vm-cloud-02 (aws, app) ──┐
│                                      ├───────────────►│ node_exporter               │
│ BLACKBOX ── job blackbox-tcp ────────┤                 └─────────────────────────────┘
│   (cùng file cloud.yml, cổng 22)     │   pull :9100    ┌── vm-cloud-03 (gcp, db) ───┐
│                                      ├───────────────►│ node_exporter               │
│ RULES ► ALERTMANAGER ► email         │  TCP :22        └─────────────────────────────┘
│ GRAFANA (Fleet Overview + chi tiết)  │  (kiểm tra VM còn sống)
└──────────────────────────────────────┘
```

## 2. Một nguồn duy nhất cho danh sách VM

`prometheus/targets/cloud.yml` (sao chép từ `cloud.yml.example`, bị `.gitignore`) là nơi duy nhất khai báo VM.
Cả job `node-exporter` (đo tài nguyên) và job `blackbox-tcp` (kiểm tra VM sống) đọc file này.
Thêm hoặc bớt VM chỉ cần sửa file, Prometheus nạp lại sau tối đa 1 phút, không restart.

| Nhãn | Bắt buộc | Ý nghĩa |
|---|---|---|
| `env` | Có (`cloud`) | Phân biệt với `local` |
| `hostname` | **Có, duy nhất cho mỗi VM** | Tên hiển thị trên dashboard, email; cũng là khóa ức chế cảnh báo |
| `provider` | Nên có | `aws` hoặc `gcp` |
| `region` | Nên có | Vùng của VM |
| `role` | Tùy chọn | Vai trò (ví dụ web, app, db) |

## 3. Cảnh báo cho biết điều gì

| Tình huống | Cảnh báo kích hoạt | Ý nghĩa |
|---|---|---|
| Node Exporter dừng, VM còn sống | `NodeExporterDown` | Lỗi chỉ ở exporter (dịch vụ hoặc tiến trình) |
| VM tắt, mất mạng hoặc firewall chặn | `CloudVmUnreachable` (và `NodeExporterDown` bị ức chế) | Không kết nối được tới VM nói chung |
| Từ 2 Cloud VM trở lên mất exporter cùng lúc | `CloudFleetMajorityDown` | Nên nghi sự cố đường mạng từ máy giám sát |
| VM khởi động lại | `HostRebooted` (info) | Thời điểm boot đổi |
| CPU bị hypervisor lấy trên 10% kéo dài | `CloudCpuStealHigh` | VM bị giới hạn CPU (chỉ có ở máy ảo) |

Hạn chế: cả hai kiểm tra đều đi từ laptop, nên "VM chết" và "đường mạng laptop tới VM đứt" cho cùng kết quả. Muốn
phân biệt hoàn toàn cần thêm nguồn từ nhà cung cấp Cloud (ví dụ trạng thái instance qua CloudWatch hoặc Cloud Monitoring).

## 4. Vì sao dùng file thay vì tự động phát hiện theo Cloud

Cloud service discovery (`ec2_sd_configs`, `gce_sd_configs`) tự thêm VM mới nhưng cần khóa truy cập (IAM) cho Prometheus.
Với 3 VM và môi trường lab, khai báo bằng file không cần cấp quyền và dễ kiểm soát. Service discovery là hướng nâng cấp
(cần quyền chỉ đọc, không lưu khóa trong Git).

## 5. Firewall mỗi VM

Cho IP public của laptop vào hai cổng, mỗi cổng một rule `/32`:
- TCP **9100** (Node Exporter)
- TCP **22** (SSH, cũng được Blackbox dùng để kiểm tra VM còn sống; chỉ mở kết nối, không đăng nhập)

Không mở cho `0.0.0.0/0`.
