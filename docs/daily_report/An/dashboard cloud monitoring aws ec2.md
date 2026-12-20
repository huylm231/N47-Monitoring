# Tổng quát Dashboard: Cloud Monitoring (AWS EC2)

* **Mã Dashboard:** `DB-04` (Dự án N47-Monitoring)
* **UID:** `cloud-monitoring`
* **File cấu hình:** `grafana/dashboards/cloud-monitoring.json`
* **Nguồn dữ liệu:** Prometheus (`job="aws-cloud"`)
* **Biến lọc:** `$instance` (cho phép chọn một hoặc nhiều máy chủ AWS EC2 cần theo dõi)

---

## Mô tả chức năng từng Panel

| STT | Tên Panel | Loại hiển thị | Chức năng chính |
| :--- | :--- | :--- | :--- |
| **1** | **EC2 Status** | `Stat` | Giám sát trạng thái kết nối và thu thập metrics của máy chủ AWS EC2 (`up`). Hiển thị `ONLINE` (xanh) khi hoạt động bình thường, `OFFLINE` (đỏ) khi mất kết nối và `WAITING EC2` khi chưa có dữ liệu. |
| **2** | **Server Uptime** | `Stat` | Hiển thị tổng thời gian hoạt động liên tục của máy chủ kể từ lần khởi động gần nhất (định dạng `duration (s)`), giúp phát hiện nhanh việc máy chủ bị khởi động lại bất thường. |
| **3** | **CPU Usage** | `Gauge` | Theo dõi tỷ lệ phần trăm (%) sử dụng CPU theo thời gian thực. Có ngưỡng màu cảnh báo: Xanh lá (`< 80%`), Vàng (`80% – 89%`), Đỏ (`≥ 90%`). |
| **4** | **RAM Usage** | `Gauge` | Theo dõi tỷ lệ phần trăm (%) bộ nhớ RAM đang được sử dụng trên tổng dung lượng RAM khả dụng. Có ngưỡng màu cảnh báo: Xanh lá (`< 85%`), Vàng (`85% – 94%`), Đỏ (`≥ 95%`). |
| **5** | **Disk Usage** | `Bar gauge` | Giám sát tỷ lệ phần trăm (%) dung lượng ổ đĩa đã sử dụng theo từng phân vùng (`{{mountpoint}}`), loại trừ các filesystem ảo như `tmpfs`, `overlay`, `squashfs`. Ngưỡng màu: Vàng (`80%`), Đỏ (`90%`). |
| **6** | **Network Receive (Rx)** | `Time series` | Theo dõi tốc độ lưu lượng mạng **nhận vào** (Download) của máy chủ theo thời gian (đơn vị `bytes/sec(SI)`), loại trừ giao diện loopback (`lo`). |
| **7** | **Network Transmit (Tx)** | `Time series` | Theo dõi tốc độ lưu lượng mạng **gửi đi** (Upload) của máy chủ theo thời gian (đơn vị `bytes/sec(SI)`), loại trừ giao diện loopback (`lo`). |

---

## Ghi chú trạng thái
* Hiện tại giao diện khung, biến `$instance` và bộ truy vấn PromQL cho cả 7 panel đã được thiết kế sẵn.
* Khi chưa kết nối máy chủ AWS EC2 và chưa cấu hình job `aws-cloud` trên Prometheus, các panel sẽ hiển thị trạng thái chờ (`WAITING EC2` / `No data / EC2 not connected`) để tránh nhầm lẫn với số `0`.