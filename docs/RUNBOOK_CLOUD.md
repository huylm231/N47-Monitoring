# Runbook bổ sung: cảnh báo Cloud và giám sát nhiều VM

## CloudVmUnreachable (critical)
Blackbox không kết nối được cổng SSH của VM.
1. Xem `hostname` và `instance` trong email. Kiểm tra VM trên console AWS/GCP: đang chạy hay đã dừng?
2. VM đang chạy: kiểm tra Security group hoặc Firewall còn cho IP laptop vào cổng 22 không (IP laptop có thể đã đổi: `(Invoke-RestMethod https://api.ipify.org)`).
3. VM đã dừng: bật lại; khi lên, `HostRebooted` (info) sẽ báo.
4. Cảnh báo `NodeExporterDown` của cùng VM không được gửi trong lúc này (đã bị ức chế). Khi VM trở lại mà vẫn có `NodeExporterDown`, chuyển sang mục đó.

## NodeExporterDown (critical), khi không có CloudVmUnreachable
VM còn sống nhưng Prometheus không lấy được số liệu.
1. SSH vào VM: `sudo systemctl status node_exporter`.
2. Đang dừng: `sudo systemctl start node_exporter`. Xem log: `sudo journalctl -u node_exporter -n 50`.
3. Đang chạy: kiểm tra firewall cổng 9100 cho IP laptop; từ laptop `curl.exe http://<IP>:9100/metrics`.

## CloudFleetMajorityDown (critical)
Từ 2 Cloud VM trở lên mất kết nối cùng lúc: nghi đường mạng từ laptop (đổi mạng, mất Internet) hơn là lỗi từng VM.
1. Kiểm tra laptop còn Internet, IP public có đổi không.
2. Cập nhật lại rule firewall nếu IP đổi. Khi kết nối trở lại cảnh báo tự giải quyết.

## CloudCpuStealHigh (warning)
CPU bị hypervisor lấy. VM loại burstable (ví dụ t2/t3 trên AWS, e2-micro trên GCP) hết credit CPU sẽ bị giới hạn.
1. So sánh với CPU trong dashboard Fleet Overview; ghi lại thời điểm.
2. Giảm tải hoặc đổi sang loại VM lớn hơn.

## HostRebooted (info)
VM vừa khởi động lại. Xác nhận đó là hành động có chủ đích (cập nhật, dừng rồi bật); nếu không, kiểm tra `last reboot` và log hệ thống trên VM.

## MonitoringTargetDown (critical)
Một target không phải Node Exporter (cAdvisor, Blackbox, Prometheus) không scrape được.
1. Xem `job` và `instance` trong email.
2. `docker compose ps` và `docker compose logs --tail=50 <dịch vụ>`.
3. `docker compose start <dịch vụ>` nếu đang dừng.
