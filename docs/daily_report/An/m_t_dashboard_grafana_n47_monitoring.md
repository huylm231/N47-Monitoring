# Tài liệu Mô tả Hệ thống Dashboard Grafana – N47-Monitoring

- **Dự án:** N4.7 – Xây dựng hệ thống giám sát máy chủ, Cloud và trung tâm dữ liệu
- **Nhóm:** Nhóm 17 – Thành viên phụ trách: TV4 (Trương Tấn An)
- **Nguồn dữ liệu:** Prometheus (`uid: prometheus`, `http://prometheus:9090`)
- **Thư mục lưu trữ JSON:** `grafana/dashboards/`
- **Cấu hình chung:**
  - Khung thời gian mặc định: `Last 5 minutes` (`now-5m` → `now`)
  - Tự động làm mới: `Refresh: 10s`
  - Tiêu đề gốc của cả 4 dashboard được giữ nguyên tiếng Anh; tên panel, nhãn biến lọc, legend và trạng thái hiển thị được Việt hoá trực quan, dễ đọc.

---

## 1. System Overview Dashboard (`system-overview.json`)

**Mục đích:** Giám sát tổng quan tài nguyên máy chủ (host) theo thời gian thực qua **Node Exporter**.

### Biến lọc (Variables)
| Biến | Nhãn hiển thị | Vai trò |
| :--- | :--- | :--- |
| `$env` | **Môi trường** | Lọc theo môi trường (`local`, `cloud`, ...) |
| `$job` | **Nhóm (Job)** | Lọc theo job scrape của Prometheus |
| `$instance` | **Máy chủ (Instance)** | Lọc theo địa chỉ máy chủ cụ thể |

### Danh sách Panel
| Tên Panel | Loại hiển thị | Mô tả & Tối ưu hiển thị | Ngưỡng màu / Đơn vị |
| :--- | :--- | :--- | :--- |
| **Thời gian hoạt động (Uptime)** | Stat | Hiển thị thời gian máy chủ đã hoạt động liên tục (dạng `hh:mm:ss`). | Thời gian (`Duration`) |
| **Mức sử dụng CPU (%)** | Gauge | Phần trăm CPU đang sử dụng trung bình trong cửa sổ 5 phút. | `%` — Vàng: `80%`, Đỏ: `90%` |
| **Mức sử dụng RAM (%)** | Gauge | Phần trăm bộ nhớ RAM đã dùng (`1 - MemAvailable / MemTotal`). | `%` — Vàng: `85%`, Đỏ: `95%` |
| **Dung lượng ổ đĩa đã dùng (%)** | Bar gauge (ngang) | Hiển thị tỷ lệ đầy của từng phân vùng/ổ đĩa (`{{mountpoint}}` / `{{device}}`). Đã lọc bỏ các dòng không có dữ liệu (`rawBridge`). | `%` — Xanh / Vàng / Đỏ |
| **Lưu lượng mạng (Nhận / Gửi)** | Time series | Biểu đồ đường mượt (`fillOpacity: 15`) kèm bảng chú thích **Last / Max**. Đổi chú thích sang `Nhận (Rx)` và `Gửi (Tx)`. | `Bps` (`B/s`, `kB/s`) |

---

## 2. Docker Container Overview (`docker-container-overview.json`)

**Mục đích:** Giám sát tài nguyên của các container/cgroup Docker thông qua **cAdvisor**.

### Biến lọc (Variables)
| Biến | Nhãn hiển thị | Vai trò |
| :--- | :--- | :--- |
| `$container` | **Container** | Lọc theo nhóm container (`All`, `/docker`, `/non-systemd`, `/restricted`, ...) |

### Danh sách Panel
| Tên Panel | Loại hiển thị | Mô tả & Tối ưu hiển thị | Ngưỡng màu / Đơn vị |
| :--- | :--- | :--- | :--- |
| **Mức sử dụng RAM theo Container** | Bar gauge | Dung lượng bộ nhớ đang dùng của từng cgroup/container. Đã thêm điều kiện `> 0` để ẩn các cột `0 B` (`/docker/buildx`, `/kubepods`, `/podruntime`, `/procd-paus...`), chỉ hiển thị các nhóm đang dùng thực tế. | `MiB` / `B` |
| **Mức sử dụng CPU theo Container (%)** | Time series | Phần trăm CPU tiêu thụ theo thời gian; đường biểu đồ mượt (`lineInterpolation: "smooth"`), nền mờ (`fillOpacity: 15`). | `%` |
| **Lưu lượng mạng Container (Nhận / Gửi)** | Time series | Lưu lượng mạng vào/ra của interface container (`eth0`, `services1`, ...), chú thích `(Nhận)` / `(Gửi)` kèm bảng **Last / Max**. | `B/s` / `KiB/s` |

> **Lưu ý vận hành:** Trên môi trường Docker Desktop / WSL2, cAdvisor gom lưu lượng mạng chung về nhóm gốc `id="/"`. Khi chọn lọc riêng `/docker` ở biến **Container**, panel *Lưu lượng mạng Container* sẽ báo `No data` — cần chọn **`All`** để xem đầy đủ cả 3 biểu đồ.

---

## 3. Service Health Status (`service-health-status.json`)

**Mục đích:** Theo dõi trạng thái hoạt động (UP/DOWN) của các endpoint, target nội bộ và tổng hợp các cảnh báo đang kích hoạt từ Prometheus.

### Bố cục 3 hàng cân đối
* **Hàng 1:** Chia không gian cho **Trạng thái Endpoint** (bên trái) và **Số cảnh báo đang kích hoạt** (bên phải, thu gọn).
* **Hàng 2:** **Trạng thái Target** chiếm toàn bộ chiều rộng (`w = 24`) để 5 ô target hiển thị rộng rãi, rõ tên dịch vụ.
* **Hàng 3:** Bảng **Chi tiết cảnh báo (Chờ & Kích hoạt)** chiếm toàn bộ chiều rộng (`w = 24`).

### Danh sách Panel
| Tên Panel | Loại hiển thị | Mô tả & Tối ưu hiển thị | Mapping / Màu sắc |
| :--- | :--- | :--- | :--- |
| **Trạng thái Endpoint** | Stat | Kiểm tra HTTP endpoint qua Blackbox Exporter (`http://grafana:3000/api/health`, `http://prometheus:9090/-/healthy`). Đã tắt sparkline cho gọn. | `1` → `HOẠT ĐỘNG` (Xanh lá)<br>`0` → `NGỪNG` (Đỏ) |
| **Số cảnh báo đang kích hoạt** | Stat | Tổng số cảnh báo ở trạng thái `FIRING`. | `0` → Xanh lá<br>`≥ 1` → Đỏ |
| **Trạng thái Target** | Stat | Trạng thái scrape của 5 target nội bộ (`cadvisor`, `node-exporter`, `blackbox`, `prometheus`). | `1` → `TRỰC TUYẾN` (Xanh lá)<br>`0` → `MẤT KẾT NỐI` (Đỏ) |
| **Chi tiết cảnh báo (Chờ & Kích hoạt)** | Table | Hiển thị các cột tiếng Việt: *Thời gian*, *Tên cảnh báo*, *Trạng thái*, *Thiết bị*, *Môi trường*, *Tên máy*, *Địa chỉ (Instance)*, *Mức độ*. Ẩn các cột thừa (`__name__`, `Value`). | Badge màu:<br>• `FIRING`: Đỏ / `PENDING`: Vàng<br>• `critical`: Đỏ / `warning`: Vàng / `info`: Xanh dương |

---

## 4. Cloud Monitoring (AWS EC2) (`cloud-monitoring.json`)

**Mục đích:** Dashboard dành riêng cho máy chủ Cloud (AWS EC2), được thiết kế sẵn theo chuẩn *Dashboard as Code* với bộ lọc job linh hoạt `job=~"aws-cloud|cloud-vm"` để tự động nhận dữ liệu ngay khi kết nối thành công.

### Biến lọc (Variables)
| Biến | Nhãn hiển thị | Truy vấn |
| :--- | :--- | :--- |
| `$instance` | **Máy chủ (Instance)** | `label_values(up{job=~"aws-cloud\|cloud-vm"}, instance)` |

### Danh sách 7 Panel & Truy vấn PromQL chuẩn
| Tên Panel | Loại hiển thị | Truy vấn PromQL | Đơn vị / Ngưỡng màu / No value |
| :--- | :--- | :--- | :--- |
| **Trạng thái EC2** | Stat | `up{job=~"aws-cloud\|cloud-vm", instance=~"$instance"}` | `1` → `TRỰC TUYẾN` (Xanh), `0` → `MẤT KẾT NỐI` (Đỏ)<br>No value: `ĐANG CHỜ EC2` |
| **Thời gian hoạt động (Uptime)** | Stat | `time() - node_boot_time_seconds{job=~"aws-cloud\|cloud-vm", instance=~"$instance"}` | `Duration (s)`<br>No value: `Chưa có dữ liệu / Chưa kết nối EC2` |
| **Mức sử dụng CPU (%)** | Gauge | `100 * (1 - avg by (instance) (rate(node_cpu_seconds_total{job=~"aws-cloud\|cloud-vm", instance=~"$instance", mode="idle"}[5m])))` | `Percent (0-100)` — Vàng: `80`, Đỏ: `90` |
| **Mức sử dụng RAM (%)** | Gauge | `100 * (1 - (node_memory_MemAvailable_bytes{job=~"aws-cloud\|cloud-vm", instance=~"$instance"} / node_memory_MemTotal_bytes{job=~"aws-cloud\|cloud-vm", instance=~"$instance"}))` | `Percent (0-100)` — Vàng: `85`, Đỏ: `95` |
| **Dung lượng ổ đĩa đã dùng (%)** | Bar gauge (ngang) | `100 * (1 - (node_filesystem_avail_bytes{job=~"aws-cloud\|cloud-vm", instance=~"$instance", fstype!~"tmpfs\|overlay\|squashfs\|tracefs\|nsfs"} / node_filesystem_size_bytes{job=~"aws-cloud\|cloud-vm", instance=~"$instance", fstype!~"tmpfs\|overlay\|squashfs\|tracefs\|nsfs"}))` | `Percent (0-100)` — Vàng: `80`, Đỏ: `85`<br>Legend: `{{mountpoint}}` |
| **Lưu lượng mạng gửi (Tx)** | Time series | `sum by (instance) (rate(node_network_transmit_bytes_total{job=~"aws-cloud\|cloud-vm", instance=~"$instance", device!="lo"}[5m]))` | `Bytes/sec (SI)` — Bảng `Last / Max` |
| **Lưu lượng mạng nhận (Rx)** | Time series | `sum by (instance) (rate(node_network_receive_bytes_total{job=~"aws-cloud\|cloud-vm", instance=~"$instance", device!="lo"}[5m]))` | `Bytes/sec (SI)` — Bảng `Last / Max` |

---

## 5. Hướng dẫn nạp lại & kiểm tra nhanh

1. **Khởi động lại Grafana để nạp thay đổi JSON:**
   ```powershell
   docker compose restart grafana
   ```
2. **Tải lại cứng trình duyệt:** Truy cập `http://localhost:3000/dashboards` và nhấn `Ctrl + Shift + R`.
3. **Kiểm tra trước khi commit Git:** Đảm bảo cả 4 file JSON đều có `"id": null`, dùng đúng `uid: prometheus`, và **không** commit file `.env` lên repository.