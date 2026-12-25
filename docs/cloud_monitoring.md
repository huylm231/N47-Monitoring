# Giám sát Local + Cloud (bổ sung)

## Mô hình
- Một Prometheus (chạy local) scrape cả hai môi trường theo cơ chế pull.
- Job `node-exporter` dùng chung. Phân biệt bằng nhãn: `env` (local | cloud), `provider`, `region`.
- Rule CPU/RAM/Disk/NodeExporterDown áp dụng cho cả hai nhờ không gắn cứng thiết bị hay IP.
- Dashboard dùng biến `Instance` để chọn từng máy; truy vấn gộp theo `instance`.

## Khác biệt ngữ nghĩa số liệu (cần ghi trong báo cáo)
| Chỉ số | Local (Docker Desktop) | Cloud VM |
|---|---|---|
| Đối tượng đo | VM Linux WSL2 trong Docker Desktop, góc nhìn container | Chính Cloud VM |
| Disk | `/dev/sdd` hiện qua 3 mountpoint bind-mount (3 series trùng) | Đĩa gốc VM + các phân vùng khác (vd. /boot/efi) |
| Network | Chỉ `eth0` của container | NIC thật của VM |
| Uptime | Thời gian chạy VM WSL2 | Thời gian chạy VM Cloud |

## Hạn chế cần biết
- `up == 0` không phân biệt "VM/exporter chết" với "đường mạng từ Prometheus tới VM bị đứt".
- Rule Disk xét mọi filesystem không bị lọc (kể cả phân vùng nhỏ như /boot/efi). Nếu xuất hiện cảnh báo
  từ phân vùng không cần theo dõi, thêm bộ lọc `mountpoint` vào rule.
- Public IP của VM và IP nguồn của Prometheus có thể đổi; khi đổi phải cập nhật `prometheus.yml` và firewall.

## Thêm máy mới
1. Cài Node Exporter (`cloud/install_node_exporter.sh`), mở cổng 9100 cho IP của Prometheus.
2. Thêm một mục `targets` vào job `node-exporter` trong `prometheus/prometheus.yml` kèm nhãn `env`.
3. `docker compose restart prometheus`, kiểm tra `/targets`.
