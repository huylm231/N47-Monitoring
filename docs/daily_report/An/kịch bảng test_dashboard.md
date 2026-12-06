# KỊCH BẢN KIỂM THỬ VÀ NGHIỆM THU DASHBOARD (N4.7)

> **Người thực hiện:** Trương Tấn An (TV4 – Dashboard Specialist)  
> **Mục tiêu:** Giả lập sự cố và kiểm chứng độ nhạy, tính chính xác của dữ liệu và cơ chế đổi màu cảnh báo trên cả 3 Dashboard Grafana.

---

## Kịch bản 1: Kiểm thử Quá tải Bộ nhớ Container (Container Memory Stress)

* **Dashboard quan sát:** `Docker Container Overview` (`http://localhost:3000`)
* **Panel trọng tâm:** `Container Memory Usage` (Dạng Bar gauge).

### 1. Lệnh thực thi tạo tải
Khởi chạy container nhẹ cài `stress-ng` để ép **1000 MiB (~1 GB) RAM** trong vòng **120 giây**:
```powershell
docker run --rm -d --name ram-stress-test alpine:latest sh -c "apk add --no-cache stress-ng && stress-ng --vm 1 --vm-bytes 1000M --timeout 120s"
```

### 2. Hiện tượng quan sát trên Dashboard
* Sau 10–15 giây, cột dung lượng của container `/docker` (hoặc ID container test) dâng cao vượt mốc $800\text{ MiB}$ lên mức $\sim 1.7\text{ GiB} - 1.8\text{ GiB}$.
* Đỉnh thanh đo **lập tức chuyển sang màu Đỏ rực** (vượt ngưỡng Red Alert $800000000\text{ B}$).

### 3. Lệnh dừng / Phục hồi
* Tiến trình **tự hủy sau 120 giây**. 
* Nếu cần dừng cưỡng bức ngay lập tức để hạ RAM:
  ```powershell
  docker stop ram-stress-test
  ```

---

## Kịch bản 2: Kiểm thử Sự cố Ngừng Dịch vụ (Service Down / Target Failure)

* **Dashboard quan sát:** `Service Health Status` (`http://localhost:3000`)
* **Panel trọng tâm:** `Service Health Status` và `Active Alerts (Firing)`.

### 1. Lệnh ngắt dịch vụ (Tạo sự cố)
Tạm dừng đột ngột container thu thập chỉ số máy chủ `node-exporter`:
```powershell
docker stop n47-monitoring-node-exporter-1
```

### 2. Hiện tượng quan sát trên Dashboard
* Sau chu kỳ scrape (khoảng 15–30 giây), ô `node-exporter` đổi từ nhãn **ONLINE (Xanh lá)** sang **OFFLINE (Màu Đỏ)**.
* Khi đủ điều kiện thời gian của alert rule, ô đếm `Active Alerts (Firing)` nhảy từ **0** lên **1** (báo Đỏ).

### 3. Lệnh phục hồi hệ thống
Khởi động lại container để đưa dịch vụ về bình thường:
```powershell
docker start n47-monitoring-node-exporter-1
```
* **Hiện tượng sau phục hồi:** Ô `node-exporter` tự động chuyển xanh trở lại thành **ONLINE**, hệ thống an toàn.

---

## Kịch bản 3: Kiểm thử Cảnh báo RAM Máy chủ Host (Host RAM High Alert)

* **Dashboard quan sát:** `System Overview Dashboard` (`http://localhost:3000`)
* **Panel trọng tâm:** `RAM Usage` (Đồng hồ Gauge).

### 1. Lệnh thực thi ép tải Host RAM
Chạy 2 luồng ép tổng cộng **$3500\text{ MiB} \times 2 \approx 7\text{ GB}$ RAM** vào môi trường máy ảo host trong vòng **180 giây**:
```powershell
docker run --rm -d --name host-ram-stress-force alpine:latest sh -c "apk add --no-cache stress-ng && stress-ng --vm 2 --vm-bytes 3500M --timeout 180s"
```

### 2. Hiện tượng quan sát trên Dashboard
* Kim đồng hồ của panel **RAM Usage** quay tăng vọt từ mức bình thường ($17\% - 27\%$) lên trên vùng cảnh báo ($> 50\% - 70\%+$).
* Vòng cung đồng hồ chuyển sang **màu Vàng** hoặc **màu Đỏ** tùy theo mức Threshold được cấu hình kiểm thử.
* Đồ thị **Network Traffic** và **CPU Utilization** cũng đồng thời ghi nhận pha tăng tải thực tế.

### 3. Lệnh dừng / Khôi phục
* Container **tự dừng sau 180 giây**.
* Để chủ động ngưng tải ngay lập tức:
  ```powershell
  docker stop host-ram-stress-force
  ```
* **Hiện tượng sau dừng:** Kim đồng hồ RAM Usage tự động hạ về mức bình thường ($< 30\%$) và trở lại màu xanh an toàn.