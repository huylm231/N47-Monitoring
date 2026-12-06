# TÀI LIỆU HƯỚNG DẪN ĐỌC HIỂU CÁC CHỈ SỐ DASHBOARD GIÁM SÁT (N4.7)

> **Người thực hiện:** Trương Tấn An (TV4 – Dashboard Specialist)  
> **Dự án:** N4.7 – Giám sát hạ tầng máy chủ và container lab bằng Prometheus & Grafana  
> **Mục đích:** Tài liệu kỹ thuật chuẩn hóa ý nghĩa các hệ số đo lường, công thức tính PromQL, đơn vị hiển thị và quy chuẩn dải màu ngưỡng (Thresholds) trên hệ thống Grafana.

---

## 1. Dashboard 1: Docker Container Overview (Giám sát Container)

* **Mục tiêu:** Giám sát tài nguyên phần cứng tiêu thụ ở cấp độ từng Container và phân nhóm cgroup trong môi trường Docker thông qua cAdvisor.
* **Bộ lọc động:** `$container` (hỗ trợ lọc đa nhiệm hoặc xem toàn bộ `All`).

### 1.1. Panel: Container Memory Usage
* **Dạng trực quan hóa:** Bar Gauge (Cột đo dung lượng tức thời).
* **Bản chất hệ số đo:** Đo lượng RAM thực tế đang hoạt động (*Working Set*) mà container đang sử dụng. Chỉ số này loại trừ bộ nhớ đệm (*Cache/Buffer*) mà hệ điều hành có thể thu hồi, giúp phản ánh đúng dung lượng RAM thực sự nếu thiếu hụt sẽ dẫn đến Out-of-Memory (OOM Killed).
* **Công thức PromQL:**
  $$\sum_{\text{id}} \text{container\_memory\_working\_set\_bytes}\{\text{id}=\sim"\$container",\ \text{id}\neq"/"\}$$
* **Đơn vị đo:** Bytes / Mebibytes (MiB) / Gibibytes (GiB) theo chuẩn IEC ($1\text{ GiB} = 1024\text{ MiB} = 1024^3\text{ Bytes}$).
* **Quy chuẩn dải màu (Thresholds):**
  * `Base (Xanh lá)`: $< 500\text{ MiB}$ — Trọng tải bộ nhớ an toàn.
  * `500000000 (Vàng)`: $\ge 500\text{ MiB}$ — Ngưỡng cần theo dõi áp lực bộ nhớ.
  * `800000000 (Đỏ)`: $\ge 800\text{ MiB}$ — Ngưỡng quá tải, cảnh báo nguy cơ cạn kiệt RAM container.

---

### 1.2. Panel: Container CPU Usage
* **Dạng trực quan hóa:** Time Series (Đồ thị đường biến thiên theo thời gian).
* **Bản chất hệ số đo:** Tỷ lệ phần trăm CPU tiêu thụ trung bình theo từng giây của từng container.
  * Nếu máy chủ có 1 vCPU: Mức tối đa tương ứng $100\%$.
  * Nếu máy chủ có nhiều nhân vCPU: Mức sử dụng có thể vượt $100\%$ ($200\%$ tương đương dùng trọn 2 nhân CPU).
* **Công thức PromQL:**
  $$\sum_{\text{id}} \left(\text{rate}\left(\text{container\_cpu\_usage\_seconds\_total}\{\text{id}=\sim"\$container",\ \text{id}\neq"/"\}[1\text{m}]\right)\right) \times 100$$
* **Đơn vị đo:** Phần trăm ($0 - 100\%+$).
* **Cách đọc hiểu:**
  * Đường đồ thị đi ngang ở biên dưới ($0\% - 5\%$): Container ở trạng thái nhàn rỗi (Idle).
  * Đường đồ thị dốc đứng hoặc tăng vọt kéo dài: Có tiến trình bên trong container đang tính toán hoặc bị treo luồng xử lý.

---

### 1.3. Panel: Container Network Traffic (Rx/Tx)
* **Dạng trực quan hóa:** Time Series (Đồ thị đường 2 chiều vào/ra).
* **Bản chất hệ số đo:** Tốc độ truyền nhận dữ liệu mạng trên các giao diện mạng ảo (Interface) của cụm Docker.
  * **Rx (Receive):** Lưu lượng tải dữ liệu vào container (Download).
  * **Tx (Transmit):** Lưu lượng gửi dữ liệu ra ngoài container (Upload).
* **Công thức PromQL:**
  * Rx: $\sum_{\text{interface}} \left(\text{rate}\left(\text{container\_network\_receive\_bytes\_total}\{\text{interface}\neq\sim"\text{lo}\"\}[1\text{m}]\right)\right)$
  * Tx: $\sum_{\text{interface}} \left(\text{rate}\left(\text{container\_network\_transmit\_bytes\_total}\{\text{interface}\neq\sim"\text{lo}\"\}[1\text{m}]\right)\right)$
* **Đơn vị đo:** Bytes trên giây (`bytes/sec`, `KiB/s`, `MiB/s`).
* **Cách đọc hiểu:**
  * Phân biệt rõ lưu lượng gửi và nhận; xác định đột biến lưu lượng (Spike) khi có request lớn, kéo image hoặc trao đổi dữ liệu nội bộ giữa các microservices.

---

## 2. Dashboard 2: System Overview Dashboard (Giám sát Máy chủ Host)

* **Mục tiêu:** Giám sát tổng quan sức khỏe toàn diện của máy chủ Linux/Host thông qua Node Exporter.
* **Bộ lọc động:** `$job`, `$instance`.

### 2.1. Panel: Server Uptime
* **Dạng trực quan hóa:** Stat (Chỉ số tức thời).
* **Bản chất hệ số đo:** Thời gian hoạt động liên tục của máy chủ kể từ lần khởi động gần nhất.
* **Công thức PromQL:**
  $$\text{time}() - \text{node\_boot\_time\_seconds}$$
* **Đơn vị đo:** Thời gian theo định dạng `hh:mm:ss` hoặc `ngày, giờ`.
* **Cách đọc hiểu:** Giám sát tính ổn định của hệ điều hành. Nếu giá trị bị reset về `00:00:00`, chứng tỏ máy chủ vừa bị khởi động lại đột ngột (Kernel Panic, mất điện, hoặc reboot có chủ đích).

---

### 2.2. Panel: CPU Utilization
* **Dạng trực quan hóa:** Gauge (Đồng hồ đo góc phần tư).
* **Bản chất hệ số đo:** Tỷ lệ phần trăm tổng tải CPU của hệ điều hành (không tính thời gian nhàn rỗi `mode="idle"`).
* **Công thức PromQL:**
  $$100 - \left(\text{avg by (instance)} \left(\text{rate}\left(\text{node\_cpu\_seconds\_total}\{\text{mode}="\text{idle}"\}[5\text{m}]\right)\right) \times 100\right)$$
* **Đơn vị đo:** Percent ($0 - 100\%$).
* **Quy chuẩn dải màu (Thresholds):**
  * `Base (Xanh lá)`: $< 70\%$ — Tải hệ điều hành bình thường.
  * `70% (Vàng)`: $70\% - 85\%$ — Cảnh báo mức tải tăng cao.
  * `85% (Đỏ)`: $\ge 85\%$ — Cảnh báo tải nghiêm trọng (High CPU Load), có nguy cơ nghẽn hàng đợi xử lý.

---

### 2.3. Panel: RAM Usage
* **Dạng trực quan hóa:** Gauge (Đồng hồ đo góc phần tư).
* **Bản chất hệ số đo:** Tỷ lệ phần trăm RAM đang bị chiếm dụng thực sự bởi các tiến trình hệ điều hành, tính toán dựa trên lượng RAM khả dụng thực tế (`MemAvailable`) thay vì chỉ tính lượng RAM trống (`MemFree`).
* **Công thức PromQL:**
  $$100 \times \left(1 - \frac{\text{node\_memory\_MemAvailable\_bytes}}{\text{node\_memory\_MemTotal\_bytes}}\right)$$
* **Đơn vị đo:** Percent ($0 - 100\%$).
* **Quy chuẩn dải màu (Thresholds):**
  * `Base (Xanh lá)`: $< 70\%$ — Dung lượng RAM dồi dào.
  * `70% (Vàng)`: $70\% - 85\%$ — Bắt đầu gây áp lực lên bộ nhớ swap.
  * `85% (Đỏ)`: $\ge 85\%$ — Cảnh báo nghiêm trọng, nguy cơ cạn kiệt bộ nhớ hệ thống.

---

### 2.4. Panel: Disk Space Usage
* **Dạng trực quan hóa:** Bar Gauge (Thanh đo nằm ngang).
* **Bản chất hệ số đo:** Tỷ lệ phần trăm dung lượng đã sử dụng của hệ thống tệp tin (Filesystem) gốc, tự động loại trừ các mount point ảo dạng `tmpfs`, `overlay`, `squashfs`.
* **Công thức PromQL:**
  $$100 \times \left(1 - \frac{\text{node\_filesystem\_avail\_bytes}\{\text{fstype}!\sim"\text{tmpfs}|\text{overlay}|\text{squashfs}|\dots"\}}{\text{node\_filesystem\_size\_bytes}\{\text{fstype}!\sim"\text{tmpfs}|\text{overlay}|\text{squashfs}|\dots"\}}\right)$$
* **Đơn vị đo:** Percent ($0 - 100\%$).
* **Quy chuẩn dải màu (Thresholds):**
  * `Base (Xanh lá)`: $< 80\%$ — Dung lượng an toàn.
  * `80% (Vàng)`: $80\% - 90\%$ — Cảnh báo cần dọn dẹp dung lượng.
  * `90% (Đỏ)`: $\ge 90\%$ — Ổ đĩa sắp đầy, nguy cơ mất dữ liệu ghi log/database.

---

### 2.5. Panel: Network Traffic (Rx / Tx)
* **Dạng trực quan hóa:** Time Series.
* **Bản chất hệ số đo:** Băng thông mạng vào/ra trên các card mạng vật lý của máy chủ Host, loại trừ cổng loopback `lo` và card ảo `veth`.
* **Công thức PromQL:**
  * Rx: $\sum \left(\text{rate}\left(\text{node\_network\_receive\_bytes\_total}\{\text{device}!\sim"\text{lo}|\text{docker}.*|\text{veth}.*" \}[5\text{m}]\right)\right)$
  * Tx: $\sum \left(\text{rate}\left(\text{node\_network\_transmit\_bytes\_total}\{\text{device}!\sim"\text{lo}|\text{docker}.*|\text{veth}.*" \}[5\text{m}]\right)\right)$
* **Đơn vị đo:** Bytes trên giây (`Bytes/sec`).

---

## 3. Dashboard 3: Service Health Status (Trạng thái Dịch vụ & Cảnh báo)

* **Mục tiêu:** Cung cấp bảng điều khiển trung tâm giúp người vận hành kiểm tra tình trạng sống còn của các thành phần và số lượng sự cố tức thời.

### 3.1. Panel: Active Alerts (Firing)
* **Dạng trực quan hóa:** Stat (Bộ đếm số nguyên).
* **Bản chất hệ số đo:** Đếm tổng số lượng cảnh báo vi phạm ngưỡng (Alert Rules) đang ở trạng thái kích hoạt (**Firing**) trong Prometheus.
* **Công thức PromQL:**
  $$\text{count}(\text{ALERTS}\{\text{alertstate}="\text{firing}"\})\ \text{or}\ \text{vector}(0)$$
* **Quy chuẩn dải màu (Thresholds):**
  * Giá trị $= 0$ (`Màu Xanh lá`): Không có sự cố nào trong toàn hệ thống.
  * Giá trị $\ge 1$ (`Màu Đỏ rực`): Có ít nhất một chỉ số vi phạm luật cảnh báo cần can thiệp xử lý ngay lập tức.

---

### 3.2. Panel: Service Health Status
* **Dạng trực quan hóa:** Stat đa khối (Multi-stat blocks).
* **Bản chất hệ số đo:** Kiểm tra khả năng kết nối và tính sống còn (Target Availability) của từng dịch vụ thu thập số liệu (`cadvisor`, `node-exporter`, `prometheus`).
* **Công thức PromQL:**
  $$\text{up}$$
* **Quy ước ánh xạ giá trị (Value Mappings):**
  * Giá trị $= 1$: Hiển thị chữ **`ONLINE`** trên nền màu **Xanh lá cây** (Dịch vụ hoạt động tốt, Prometheus cào dữ liệu thành công).
  * Giá trị $= 0$: Hiển thị chữ **`OFFLINE`** trên nền màu **Đỏ** (Dịch vụ ngừng phản hồi, container bị crash hoặc sập kết nối mạng nội bộ).

---

### 3.3. Panel: Firing Alerts Details
* **Dạng trực quan hóa:** Table (Bảng danh sách sự kiện tức thời).
* **Bản chất hệ số đo:** Truy xuất chi tiết các nhãn (Labels) và chú giải (Annotations) của cảnh báo đang bùng phát.
* **Công thức PromQL:**
  $$\text{ALERTS}\{\text{alertstate}="\text{firing}"\}$$
* **Cách đọc hiểu:**
  * Trạng thái bình thường: Hiển thị dòng thông báo *"No active alerts (System healthy)"*.
  * Trạng thái có lỗi: Liệt kê chi tiết tên cảnh báo (`alertname`), mức độ nghiêm trọng (`severity: warning/critical`), thời điểm bắt đầu xảy ra (`startsAt`), và nội dung mô tả nguyên nhân sự cố.