# N4.7 – Hướng dẫn chạy và kiểm thử (Nhóm 17)

Áp dụng cho nhánh `integration/cloud` (commit `bb7c06f`). Sau khi Pull Request được merge thì thay bằng `main`.
Tất cả lệnh chạy bằng **PowerShell tại thư mục gốc dự án**, trừ khi ghi "trên VM".

- **Phần A:** mọi thành viên.
- **Phần B:** chỉ thành viên có Cloud VM.
- **Phần C:** kiểm thử.
- **Phần D:** lỗi thường gặp.

---

# A. Mọi thành viên

## A1. Cần có
Docker Desktop (đang chạy), Git, Python 3, Gmail đã bật xác minh 2 bước.

## A2. Lấy code

Chưa có code:
```powershell
git clone https://github.com/huylm231/N47-Monitoring.git   # tải dự án
cd N47-Monitoring                                          # vào thư mục dự án
git switch integration/cloud                               # chuyển sang nhánh cần chạy
```

Đã có code:
```powershell
git status                        # không được có file đang sửa dở
git fetch origin                  # tải thông tin mới
git switch integration/cloud      # chuyển nhánh
git pull --ff-only                # cập nhật code
```

## A3. Cấu hình riêng (làm một lần)

```powershell
if (!(Test-Path .env)) { Copy-Item .env.example .env }   # tạo .env nếu chưa có
notepad .env                                             # sửa các dòng bên dưới
```
```dotenv
GRAFANA_ADMIN_PASSWORD=<mat_khau_tu_dat>
SMTP_USER=<gmail_cua_ban>@gmail.com
ALERT_EMAIL_TO=
```
`ALERT_EMAIL_TO` để trống là gửi cho chính `SMTP_USER`.

Tạo App Password tại https://myaccount.google.com/apppasswords, rồi:
```powershell
notepad alertmanager\secrets\smtp_password   # dán 16 ký tự, bỏ khoảng trắng, không xuống dòng
(Get-Content alertmanager\secrets\smtp_password -Raw).Length   # phải ra 16
```
**Không commit** `.env`, `smtp_password`, `cloud.yml`, file `.pem`. **Không dùng** `git add .`.

## A4. Chạy

```powershell
docker compose config --quiet     # kiểm tra cấu hình, không in gì là đúng
docker compose up -d              # khởi chạy
docker compose ps                 # phải đủ 6 service
```

| Địa chỉ | Kết quả đúng |
|---|---|
| http://localhost:9090/targets | Các target UP |
| http://localhost:9090/rules | 14 rule |
| http://localhost:3000 | Đăng nhập `admin`, thấy các dashboard |
| http://localhost:9093 | Mở được Alertmanager |

Mật khẩu Grafana chỉ áp dụng ở lần tạo volume đầu tiên. Nếu đã chạy Grafana trước đó thì dùng mật khẩu cũ.

Số liệu "local" là của máy ảo Linux (WSL2) trong Docker Desktop, không phải trực tiếp của Windows.

## A5. Thử email

```powershell
'[{"labels":{"alertname":"TestEmail","severity":"warning"},"annotations":{"summary":"Test","description":"Test email"}}]' | Set-Content -Encoding ascii test_alert.json
curl.exe -X POST -H "Content-Type: application/json" --data "@test_alert.json" http://localhost:9093/api/v2/alerts
Remove-Item test_alert.json
```
Chờ khoảng 1 phút, xem cả mục Spam. Không nhận được thì chạy `docker compose logs --tail=30 alertmanager`.

## A6. Lệnh hằng ngày

```powershell
docker compose up -d                       # bật
docker compose down                        # tắt, giữ dữ liệu
docker compose ps                          # xem trạng thái
docker compose logs --tail=50 prometheus   # xem log
docker compose restart prometheus          # nạp lại cấu hình và rule
```
**Không dùng** `docker compose down -v` vì sẽ xóa dữ liệu.

---

# B. Thành viên có Cloud VM

## B1. Tạo VM
Ubuntu 22.04/24.04, loại nhỏ trong free tier (tự kiểm tra hạn mức). Muốn thử kịch bản RAM nên chọn từ 2 GB. Đặt cảnh báo ngân sách (Budget) ngay từ đầu.

```powershell
(Invoke-RestMethod https://api.ipify.org)   # lấy IP public của laptop (MY_IP)
```
Trong Security Group (AWS) hoặc Firewall (GCP), mở **TCP 22** và **TCP 9100** chỉ cho `MY_IP/32`. Không dùng `0.0.0.0/0`. Đổi mạng thì IP đổi, phải cập nhật lại.

## B2. Cài Node Exporter

```powershell
$KEY = "C:\keys\n47.pem"          # đường dẫn key, để ngoài thư mục dự án
$IP  = "<VM_IP>"                  # IP public của VM
scp -i $KEY cloud/install_node_exporter.sh "ubuntu@${IP}:~/"   # chép script cài
scp -i $KEY -r scripts/cloud_test "ubuntu@${IP}:~/"            # chép script test
ssh -i $KEY "ubuntu@$IP"                                       # vào VM
```
Trên VM:
```bash
sed -i 's/\r$//' ~/install_node_exporter.sh ~/cloud_test/*.sh   # sửa kết thúc dòng kiểu Windows
chmod +x ~/install_node_exporter.sh ~/cloud_test/*.sh           # cấp quyền chạy
sudo ~/install_node_exporter.sh                                 # cài Node Exporter
```
Nhiều VM: có `scripts/cloud/deploy_exporters.ps1` (chưa được thử trên VM thật, nên thử 1 VM trước).

```powershell
curl.exe -m 8 "http://${IP}:9100/metrics" | Select-Object -First 3   # ra số liệu là thông
```

## B3. Khai báo VM với Prometheus

```powershell
Copy-Item prometheus/targets/cloud.yml.example prometheus/targets/cloud.yml   # tạo file riêng
notepad prometheus/targets/cloud.yml                                          # điền VM thật
```
File mẫu có 3 VM giả. **Chỉ giữ VM thật**, ví dụ:
```yaml
- targets: ["<VM_IP>:9100"]
  labels:
    env: cloud
    hostname: vm-cloud-01
    provider: aws
    region: ap-southeast-1
    role: web
```
`hostname` phải khác nhau giữa các VM. Không cần sửa `prometheus.yml`, không cần restart, chờ khoảng 1 phút.

Kiểm tra:
- http://localhost:9090/targets: target cloud UP ở cả `node-exporter` và `blackbox-tcp`.
- Grafana → **Fleet Overview**: chọn Môi trường = `cloud`.

Dashboard "Cloud Monitoring (AWS EC2)" cũ còn lọc `job="aws-cloud"` nên hiện chưa có dữ liệu, hãy dùng Fleet Overview.

## B4. Dọn dẹp
```powershell
Set-Content prometheus/targets/cloud.yml "[]" -Encoding ascii   # bỏ VM khỏi giám sát
```
Sau đó dừng hoặc xóa VM và gỡ IP tĩnh trên console để tránh phát sinh phí.

---

# C. Kiểm thử

## C1. Quy trình cho mọi kịch bản
1. `/alerts`: cảnh báo cần thử đang **Inactive**.
2. Cửa sổ 1: chạy lệnh đo.
3. Cửa sổ 2: gây lỗi ngay sau đó.
4. Chờ Pending → Firing, chụp `/alerts`, dashboard, email.
5. Khôi phục, ghi giờ khôi phục, chụp trạng thái đã hết cảnh báo.

Lệnh đo:
```powershell
python scripts/measure_detection.py --alert <TEN_ALERT> --instance <INSTANCE>
```
Kết quả được ghi thêm vào `tests/results/detection.csv`. T0 là lúc chạy lệnh đo, nên gây lỗi chậm sẽ làm số đo lớn hơn thực tế.

## C2. Trên local (mọi thành viên)

| Mã | `--alert` | `--instance` | Gây lỗi | Khôi phục |
|---|---|---|---|---|
| L-01 CPU | `HostHighCpuUsage` | `node-exporter:9100` | xem lệnh bên dưới | tự dừng hoặc `Ctrl+C` |
| L-02 Exporter | `NodeExporterDown` | `node-exporter:9100` | `docker compose stop node-exporter` | `docker compose start node-exporter` |
| L-03 Endpoint | `EndpointDown` | `http://grafana:3000/api/health` | `docker compose stop grafana` | `docker compose start grafana` |
| L-04 Target | `MonitoringTargetDown` | `cadvisor:8080` | `docker compose stop cadvisor` | `docker compose start cadvisor` |

L-01:
```powershell
docker run --rm alpine nproc        # xem số CPU
docker run --rm -v "${PWD}/scripts/cloud_test:/s:ro" alpine sh /s/cpu_load.sh <SO_CPU> 600   # tạo tải 10 phút
```
CPU được tính trung bình 5 phút nên cảnh báo CPU lên chậm (ước tính 5–6 phút). Các cảnh báo còn lại ước tính 1–2 phút.

**Không** thử làm đầy RAM hoặc đĩa trên laptop.

## C3. Trên Cloud (thành viên có VM)

`<INSTANCE>` là `<VM_IP>:9100`. Chạy lệnh đo trên laptop, gây lỗi trên VM.

| Mã | `--alert` | Gây lỗi (trên VM) | Khôi phục (trên VM) |
|---|---|---|---|
| C-01 Mất exporter | `NodeExporterDown` | `sudo systemctl stop node_exporter` | `sudo systemctl start node_exporter` |
| C-02 CPU | `HostHighCpuUsage` | `~/cloud_test/cpu_load.sh` | tự dừng sau 15 phút |
| C-03 RAM | `HostMemoryHighWarning` | `~/cloud_test/ram_load.sh <MB> 300` | tự dừng sau 5 phút |
| C-04 Đĩa | `HostOutOfDiskSpace` | xem bên dưới | xem bên dưới |

C-03, tính `<MB>` sao cho RAM dùng trên 85%:
```bash
free -m    # MB ≈ total*0.87 - (total - available)
```
Script sẽ từ chối nếu lượng này không an toàn.

C-04 (dùng đĩa ảo 512 MB, không đụng đĩa gốc):
```bash
sudo ~/cloud_test/disk_loop_setup.sh   # tạo đĩa thử
sudo ~/cloud_test/disk_fill.sh 88      # còn trống 12% → warning
sudo ~/cloud_test/disk_fill.sh 95      # còn trống 5% → HostDiskLowCritical
sudo ~/cloud_test/disk_cleanup.sh      # bắt buộc dọn sau khi test
```

Kịch bản nhiều VM: xem `tests/test_cases_multi_vm.md`.

## C4. Ghi kết quả

| Mã | Người chạy | T0 | T1 (Firing) | T_detect | Khôi phục | Có email? | Đạt? | Bằng chứng |
|---|---|---|---|---|---|---|---|---|
| | | | | | | | | |

Ảnh lưu trong `screenshots/`, số liệu trong `tests/results/`. Không ghi "Đạt" khi chưa có bằng chứng.

---

# D. Lỗi thường gặp

| Lỗi | Cách xử lý |
|---|---|
| `failed to connect to the docker API` | Mở Docker Desktop, đợi chạy xong |
| `not a shared or slave mount` | Code cũ: `git pull`; dòng mount phải là `/:/host:ro` |
| Alertmanager log `Thieu SMTP_USER` | Điền `SMTP_USER` trong `.env`, chạy `docker compose up -d` |
| Email báo `535` | App Password sai hoặc không đúng tài khoản |
| Target cloud DOWN | Kiểm tra IP laptop trong firewall, `sudo systemctl status node_exporter` |
| `T_detect` gần 0 | Cảnh báo đã Firing từ trước, chờ hết rồi đo lại |
| Cổng đã bị chiếm | Tắt chương trình đang dùng cổng 3000, 9090, 9093 hoặc 9100 |
