# Test case – nhiều Cloud VM (3 VM)

Quy ước: ghi T0 (bắt đầu gây lỗi), T1 (alert Firing, lấy bằng `scripts/measure_detection.py`), T4 (hồi phục).
Giờ ghi theo UTC. Lưu ảnh vào `screenshots/` và log vào `tests/results/`. `<hostname>` là nhãn `hostname` trong `cloud.yml`.
Tiên quyết: 3 VM đã cài Node Exporter, `prometheus/targets/cloud.yml` đã điền, firewall mỗi VM mở cổng 22 và 9100 cho IP laptop.

## Điều kiện tiên quyết
| Mã | Kiểm tra | Cách làm | Kết quả mong đợi |
|---|---|---|---|
| M-00a | 3 VM được nạp | http://localhost:9090/targets | Job `node-exporter` có 3 target cloud + 1 local, đều UP; job `blackbox-tcp` có 3 target UP |
| M-00b | Nhãn đầy đủ | Query `up{job="node-exporter",env="cloud"}` | 3 series, mỗi series có `hostname`, `provider`, `region` |
| M-00c | Rule nạp | http://localhost:9090/rules | Có nhóm `n47_cloud_rules` (4 rule) cùng nhóm `n47_alert_rules` (10 rule) |
| M-00d | Dashboard | Grafana, Fleet Overview | Ô "Tổng số máy" = 4 (1 local + 3 cloud); bảng có 4 dòng, mỗi dòng một máy |

## M-01. Thêm hoặc bớt VM không restart
1. Mở `prometheus/targets/cloud.yml`, thêm một mục VM thứ 4 (hoặc xóa một mục), lưu file.
2. Chờ tối đa 1 phút, không chạy lệnh restart.
3. Kết quả mong đợi: `/targets` và Fleet Overview cập nhật số máy; không có lỗi trong `docker compose logs prometheus`.

## M-02. Chỉ Node Exporter của một VM dừng (VM còn sống)
- Cửa sổ 1: `python scripts\measure_detection.py --alert NodeExporterDown --instance <IP_VM>:9100`
- Trên VM: `sudo systemctl stop node_exporter`
- Mong đợi: `NodeExporterDown` Firing cho `<hostname>`; **không** có `CloudVmUnreachable`; ô "Đang DOWN" = 1; email có tiêu đề kèm `[<hostname>]`.
- Hồi phục: `sudo systemctl start node_exporter`.

## M-03. Cả VM không kết nối được
- Cách gây lỗi, chọn một: (a) dừng VM trên console; hoặc (b) xóa tạm rule firewall cổng 22 **và** 9100 của IP laptop.
- Mong đợi: `CloudVmUnreachable` Firing cho `<hostname>`; `NodeExporterDown` của cùng VM nằm ở trạng thái bị ức chế (xem http://localhost:9093, trạng thái "suppressed"); **chỉ một email** cho VM đó.
- Hồi phục: bật lại VM hoặc thêm lại rule firewall. Nếu VM được bật từ trạng thái dừng, `HostRebooted` (info) xuất hiện.

## M-04. Hai VM mất kết nối cùng lúc
- Thực hiện M-02 trên hai VM khác nhau (dừng Node Exporter cả hai).
- Mong đợi: hai `NodeExporterDown` riêng và `CloudFleetMajorityDown` Firing (sau khoảng 1 phút).

## M-05. Tải CPU lên một VM trong ba
- Cửa sổ 1: `python scripts\measure_detection.py --alert HostHighCpuUsage --instance <IP_VM>:9100`
- Trên VM: `~/cloud_test/cpu_load.sh` (mặc định 900 giây).
- Mong đợi: chỉ VM đó cảnh báo; hai VM còn lại bình thường; trên Fleet Overview đường CPU của đúng `<hostname>` tăng; khi `HostCPUHighCritical` Firing thì `HostHighCpuUsage` bị ức chế (không gửi thêm email warning).

## M-06. Khởi động lại một VM
- Trên VM: `sudo reboot`.
- Mong đợi: `NodeExporterDown` và/hoặc `CloudVmUnreachable` trong lúc VM tắt (nếu quá 1 phút); sau khi VM lên, `HostRebooted` (info) Firing trong khoảng 10 phút, sau đó tự hết.

## M-07. Quan sát CPU steal (không gây lỗi)
- Trên Fleet Overview, xem panel "CPU steal (chỉ máy ảo Cloud)" trong một khoảng tải CPU cao (M-05).
- Ghi lại giá trị steal của từng VM (loại VM burstable có thể có steal đáng kể). Đây là số liệu đặc thù máy ảo, đưa vào phần nghiên cứu.

## M-08. Chọn bộ lọc trên giao diện
- Fleet Overview: chọn **Môi trường** = cloud rồi chọn **Máy** = một `<hostname>`.
- Mong đợi: các ô thống kê và biểu đồ chỉ còn máy được chọn; bảng "Danh sách máy" chỉ còn dòng của máy đó.

## Bảng tổng hợp
| Mã | VM | Alert chính | T0 | T1 | T_detect | T4 | Email | Đạt? |
|---|---|---|---|---|---|---|---|---|
| M-02 | | NodeExporterDown | | | | | | |
| M-03 | | CloudVmUnreachable | | | | | | |
| M-04 | | CloudFleetMajorityDown | | | | | | |
| M-05 | | HostHighCpuUsage | | | | | | |
| M-06 | | HostRebooted | | | | | | |

Không đánh dấu "Đạt" khi chưa có ảnh hoặc log chứng minh.
