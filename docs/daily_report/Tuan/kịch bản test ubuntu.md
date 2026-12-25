# KỊCH BẢN KIỂM THỬ VÀ NGHIỆM THU ALERTING PIPELINE (N4.7) — LINUX UBUNTU (RAM 4GB)

> **Môi trường kiểm thử:** Linux Ubuntu (`4 GB RAM / ~4096 MB`, `2 CPU cores`), stack `N47-Monitoring` (Prometheus, `n47-alertmanager` cổng `9093`, Grafana, Node Exporter có mount host rootfs, cAdvisor).  
> **Mục tiêu:** Thực thi kịch bản kiểm thử trực tiếp trên máy Linux Ubuntu để xác minh đủ 9 alert rules (đã qua `promtool check rules` & `amtool check-config`), chuyển trạng thái `pending` $\rightarrow$ `firing` $\rightarrow$ `resolved` trên Prometheus (`http://localhost:9090/alerts`), kiểm tra `inhibit_rules` (`critical` ức chế `warning`) và nhận cảnh báo trên Alertmanager (`http://localhost:9093`).

---

## Bảng tổng hợp các kịch bản & Công thức nhanh

| # | Tên Rule | Nhóm | Lệnh kích hoạt nhanh | Lệnh phục hồi / Dọn dẹp |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `HostHighCpuUsage`<br>`HostCPUHighCritical` | CPU | `stress-ng --cpu "$(nproc)" --cpu-load 100 --timeout 120s --metrics-brief` | Chờ hết `120s` hoặc `pkill -f stress-ng` |
| 2 | `HostMemoryHighWarning` | RAM (80%) | `stress-ng --vm 2 --vm-bytes <PER_WORKER_MB>M --vm-keep --timeout 120s --metrics-brief` | Chờ hết `120s` hoặc `pkill -f stress-ng` |
| 3 | `HostMemoryHighCritical` | RAM (85%) | `stress-ng --vm 2 --vm-bytes <PER_WORKER_MB>M --vm-keep --timeout 120s --metrics-brief` | Chờ hết `120s` hoặc `pkill -f stress-ng` |
| 4 | `ContainerMemoryHigh` | RAM Container | `docker run --rm --name test-mem-high --memory 128m --memory-swap 128m alpine sh -c "dd if=/dev/zero bs=1M count=100 2>/dev/null \| sleep 90"` | Tự hủy sau `90s` hoặc `docker rm -f test-mem-high` |
| 5 | `HostOutOfDiskSpace`<br>`HostDiskLowCritical` | Disk (`/dev/sda3`) | `fallocate -l <SIZE>G /tmp/test_disk_fill.img` | `rm -f /tmp/test_disk_fill.img` |
| 6 | `NodeExporterDown`<br>`EndpointDown` | Target / Service | `docker stop <node_exporter_container>` | `docker start <node_exporter_container>` |

---

## Kịch bản 1: Kiểm thử Tải CPU Máy chủ Host (`HostHighCpuUsage`, `HostCPUHighCritical`)

- **Hệ thống quan sát:** Prometheus Alerts (`http://localhost:9090/alerts`), Alertmanager (`http://localhost:9093`), Grafana.
- **Mục tiêu:** Kiểm chứng rule cảnh báo CPU khi ép tải tối đa trên các nhân CPU của máy Ubuntu và xác nhận `HostCPUHighCritical` ức chế `HostHighCpuUsage` cùng ngữ cảnh.

### 1. Lệnh thực thi tạo tải
Chạy `stress-ng` ép 100% tải trên toàn bộ nhân CPU trong **120 giây**:
```bash
stress-ng --cpu "$(nproc)" --cpu-load 100 --timeout 120s --metrics-brief
```

### 2. Hiện tượng quan sát trên hệ thống
- Tải CPU trên Ubuntu và biểu đồ Grafana tăng sát mức tối đa trong suốt thời gian chạy.
- Sau khi qua thời gian `for:` của rule, `HostHighCpuUsage` (và `HostCPUHighCritical` nếu vượt ngưỡng critical) chuyển từ `pending` sang `firing` trên Prometheus và xuất hiện trên Alertmanager.

### 3. Lệnh dừng / Phục hồi
- Tiến trình **tự dừng sau 120 giây**.
- Nếu cần dừng ngay lập tức:
  ```bash
  pkill -f stress-ng
  ```
- **Hiện tượng sau phục hồi:** CPU giảm về mức thường, alert chuyển sang trạng thái resolved.

---

## Kịch bản 2: Kiểm thử Cảnh báo RAM Host Mức 80% (`HostMemoryHighWarning`)

- **Hệ thống quan sát:** Prometheus Alerts (`http://localhost:9090/alerts`), Alertmanager (`http://localhost:9093`), Grafana.
- **Mục tiêu:** Kiểm chứng rule `HostMemoryHighWarning` (ngưỡng **80%** của ~4096 MB $\approx$ 3277 MB) trên máy Ubuntu 4GB RAM.

### 1. Lệnh thực thi ép tải Host RAM (mốc 80%)
Kiểm tra RAM hiện tại rồi chạy `stress-ng --vm` giữ bộ nhớ liên tục trong **120 giây** (tính `<PER_WORKER_MB>` theo công thức ở Phụ lục, chừa đệm tránh OOM):
```bash
free -m
stress-ng --vm 2 --vm-bytes <PER_WORKER_MB>M --vm-keep --timeout 120s --metrics-brief
```

### 2. Hiện tượng quan sát trên hệ thống
- Mức sử dụng RAM của máy Ubuntu chạm/vượt ngưỡng **80%** (đối chiếu thêm worker/panel Grafana; lần test gần nhất ghi nhận đỉnh `74.0%`).
- `HostMemoryHighWarning` chuyển từ `pending` sang `firing` trên Prometheus và được chuyển sang Alertmanager.

### 3. Lệnh dừng / Phục hồi
- Tiến trình **tự dừng sau 120 giây**.
- Nếu cần dừng ngay lập tức:
  ```bash
  pkill -f stress-ng
  ```
- **Hiện tượng sau dừng:** Bộ nhớ được giải phóng, tỷ lệ RAM hạ dưới ngưỡng và alert chuyển sang trạng thái resolved.

---

## Kịch bản 3: Kiểm thử Cảnh báo RAM Host Mức 85% (`HostMemoryHighCritical`)

- **Hệ thống quan sát:** Prometheus Alerts (`http://localhost:9090/alerts`), Alertmanager (`http://localhost:9093`), Grafana.
- **Mục tiêu:** Kiểm chứng rule `HostMemoryHighCritical` (ngưỡng **85%** của ~4096 MB $\approx$ 3482 MB) và cơ chế ức chế `HostMemoryHighWarning` trên máy Ubuntu 4GB RAM.

### 1. Lệnh thực thi ép tải Host RAM (mốc 85%)
Tăng lượng RAM cấp phát cho 2 worker để đẩy tổng RAM dùng vượt **85%** trong **120 giây** (giữ nhỏ hơn phần `available` thực tế để tránh OOM Killer):
```bash
free -m
stress-ng --vm 2 --vm-bytes "$(( $(awk '/MemTotal:/{print $2}' /proc/meminfo) * 99 / 100 / 2 / 1024 ))M" --vm-keep --timeout 150s --metrics-brief
```

### 2. Hiện tượng quan sát trên hệ thống
- Tỷ lệ RAM của máy Ubuntu vượt ngưỡng **85%**.
- `HostMemoryHighCritical` chuyển sang `pending` rồi `firing` trên Prometheus, ức chế `HostMemoryHighWarning` và xuất hiện trên Alertmanager.

### 3. Lệnh dừng / Phục hồi
- Tiến trình **tự dừng sau 150 giây**.
- Nếu cần dừng ngay lập tức:
  ```bash
  pkill -f stress-ng
  ```
- **Hiện tượng sau dừng:** RAM hạ về mức an toàn, alert chuyển sang trạng thái resolved.

---

## Kịch bản 4: Kiểm thử Quá tải Bộ nhớ Container (`ContainerMemoryHigh`)

- **Hệ thống quan sát:** Prometheus Alerts (`http://localhost:9090/alerts`), Alertmanager (`http://localhost:9093`), cAdvisor / Grafana.
- **Mục tiêu:** Kiểm chứng rule `ContainerMemoryHigh` khi một container sử dụng bộ nhớ cao.

### 1. Lệnh thực thi tạo tải
Khởi chạy container tạm có giới hạn RAM nhỏ và giữ bộ nhớ bên trong:
```bash
docker run --rm --name test-mem-high --memory 128m --memory-swap 128m alpine sh -c "dd if=/dev/zero bs=1M count=100 2>/dev/null | sleep 90"
```

### 2. Hiện tượng quan sát trên hệ thống
- cAdvisor ghi nhận mức dùng RAM của `test-mem-high` tăng sát giới hạn cấp phát.
- Sau khi vượt ngưỡng và đủ thời gian `for:`, `ContainerMemoryHigh` chuyển sang `firing` trên Prometheus và Alertmanager.

### 3. Lệnh dừng / Phục hồi
- Container **tự xóa sau 90 giây** (`--rm`).
- Nếu cần dừng ngay lập tức:
  ```bash
  docker rm -f test-mem-high
  ```
- **Hiện tượng sau dừng:** Container dừng hẳn, alert chuyển sang trạng thái resolved.

---

## Kịch bản 5: Kiểm thử Sự cố Thiếu Dung lượng Đĩa (`HostOutOfDiskSpace`, `HostDiskLowCritical`)

- **Hệ thống quan sát:** Prometheus Alerts (`http://localhost:9090/alerts`), Alertmanager (`http://localhost:9093`), Grafana.
- **Mục tiêu:** Kiểm chứng các rule cảnh báo dung lượng ổ đĩa sau khi chuyển sang lọc `device="/dev/sda3"` (kèm mount host rootfs) và đối chiếu `severity` (`warning` vs `critical`).

### 1. Lệnh thực thi tạo tải đĩa
Kiểm tra dung lượng trống trước rồi cấp file tạm trong `/tmp` (chọn `<SIZE>` phù hợp dung lượng trống của `/dev/sda3`, không làm đầy 100% đĩa):
```bash
df -hT /dev/sda3
fallocate -l <SIZE>G /tmp/test_disk_fill.img
```

### 2. Hiện tượng quan sát trên hệ thống
- Dung lượng trống trên `/dev/sda3` giảm mạnh theo ghi nhận của Node Exporter / Grafana.
- `HostOutOfDiskSpace` (và `HostDiskLowCritical` nếu đạt ngưỡng critical) chuyển sang `pending` rồi `firing` trên Prometheus và Alertmanager.

### 3. Lệnh dừng / Phục hồi
Xóa file tạm để trả lại dung lượng cho máy Ubuntu:
```bash
rm -f /tmp/test_disk_fill.img
df -hT /dev/sda3
```
- **Hiện tượng sau phục hồi:** Dung lượng trống trở lại bình thường, các alert đĩa chuyển sang trạng thái resolved.

---

## Kịch bản 6: Kiểm thử Ngừng Exporter, Endpoint & Alertmanager (`NodeExporterDown`, `EndpointDown`)

- **Hệ thống quan sát:** Prometheus Targets (`http://localhost:9090/targets`), Prometheus Alerts (`http://localhost:9090/alerts`), Alertmanager (`http://localhost:9093`).
- **Mục tiêu:** Kiểm chứng khả năng phát hiện mất target/dịch vụ giám sát của `NodeExporterDown` và `EndpointDown`, đồng thời xác nhận `n47-alertmanager` hoạt động ổn định.

### 1. Lệnh ngắt dịch vụ (Tạo sự cố)
Kiểm tra tên container đang chạy và tạm dừng `node-exporter` (hoặc container/endpoint đang được `EndpointDown` giám sát):
```bash
docker ps --format "table {{.Names}}\t{{.Status}}"
docker stop <node_exporter_container>
```

### 2. Hiện tượng quan sát trên hệ thống
- Trên Prometheus Targets, target tương ứng chuyển từ `UP` sang `DOWN` sau chu kỳ scrape.
- Sau thời gian `for:`, `NodeExporterDown` (và `EndpointDown` nếu endpoint tương ứng bị ngắt) chuyển sang `firing` trên Prometheus và xuất hiện trên Alertmanager.

### 3. Lệnh phục hồi hệ thống
Khởi động lại container để đưa hệ thống về trạng thái bình thường:
```bash
docker start <node_exporter_container>
docker start n47-alertmanager
```
- **Hiện tượng sau phục hồi:** Target chuyển lại `UP`, Alertmanager phản hồi ở `:9093`, các alert chuyển sang trạng thái resolved.

---

## Phụ lục: Lệnh theo dõi nhanh & Công thức tính

### 1. Theo dõi trạng thái tất cả alerts theo thời gian thực
```bash
watch -n 3 "curl -s http://localhost:9090/api/v1/alerts | grep -E '\"alertname\"|\"state\"'; echo '---'; curl -s http://localhost:9093/api/v2/alerts | grep -E '\"alertname\"|\"state\"'"
```

### 2. Công thức tính RAM cần cấp cho mốc ngưỡng `T%` (VM 4096 MB / 2 worker)
- **Mức RAM mục tiêu (MB):** $\text{Target\_MB} = \text{Total\_MB} \times \frac{T}{100}$
- **Lượng RAM cần cấp thêm (MB):** $\text{Need\_MB} = \max(0, \text{Target\_MB} - \text{Used\_MB} - 256)$
- **RAM mỗi worker (`--vm 2`):** $\text{Per\_Worker\_MB} = \lfloor \frac{\text{Need\_MB}}{2} \rfloor$
