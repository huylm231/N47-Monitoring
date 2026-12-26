# Cloud VM – hướng dẫn dựng và kết nối

Cloud VM chỉ cần **Node Exporter**. Prometheus chạy ở local sẽ chủ động scrape ra VM.

## 1. Lấy IP public của máy chạy Prometheus (laptop)
PowerShell:
```powershell
(Invoke-RestMethod https://api.ipify.org)
```
Ghi lại IP này (gọi là `MY_IP`). IP đổi khi đổi mạng (nhà/trường/4G) thì phải cập nhật lại firewall.

## 2. Tạo VM Linux
Chọn nhà cung cấp nhóm đã đăng ký. Cấu hình nhỏ nhất là đủ:

**AWS EC2**
1. EC2 → Launch instance → Ubuntu Server 22.04/24.04, loại nhỏ nhất thuộc free tier của tài khoản (nhóm tự kiểm tra hạn mức hiện hành).
2. Tạo key pair, tải file `.pem` về máy (không commit).
3. Security group, thêm Inbound rules:
   - SSH, TCP 22, Source = `MY_IP/32`
   - Custom TCP, 9100, Source = `MY_IP/32`  (**không dùng 0.0.0.0/0**)
4. Nếu cần IP không đổi khi stop/start: cấp Elastic IP và gắn vào VM.

**GCP Compute Engine**
1. Compute Engine → Create instance → Ubuntu 22.04/24.04, loại nhỏ nhất thuộc free tier.
2. VPC network → Firewall → Create rule: Ingress, Allow, `tcp:9100`, Source IPv4 ranges = `MY_IP/32`, gắn Target tag (ví dụ `n47-node`), rồi thêm tag này cho VM.
3. Cần IP tĩnh: Reserve static external IP.

## 3. Cài Node Exporter trên VM
```bash
ssh -i <key.pem> ubuntu@<VM_IP>
# chép file cloud/install_node_exporter.sh lên VM (scp hoặc dán nội dung), rồi:
chmod +x install_node_exporter.sh
sudo ./install_node_exporter.sh
```

## 4. Kiểm tra từ laptop
```powershell
curl.exe http://<VM_IP>:9100/metrics | Select-Object -First 5
```
Nếu treo/timeout: kiểm tra Security group/Firewall (đúng `MY_IP`, đúng cổng 9100).

## 5. Khai báo vào Prometheus
Mở `prometheus/prometheus.yml`, bỏ comment khối CLOUD VM, điền `<CLOUD_VM_IP>`, rồi:
```powershell
docker compose restart prometheus
```
Mở http://localhost:9090/targets → hai target `node-exporter` (local + cloud) đều **UP**.

## 6. Dọn dẹp khi xong
- Dừng/xóa VM, gỡ Elastic/Static IP để không phát sinh chi phí.
- Đặt cảnh báo ngân sách (Budget) từ đầu.
