# HƯỚNG DẪN CHẠY VÀ KIỂM THỬ – DÀNH CHO THÀNH VIÊN (LOCAL + CLOUD)

Đề tài N4.7 – Nhóm 17 · Cập nhật: 21/12/2026

Đây là file 2 trong bộ hai file. Nguyên lý hoạt động và hướng dẫn sửa code nằm ở `HUONG_DAN_SUA_TOM_TAT_NGUYEN_LY.md`.

**Mục lục**
1. Chuẩn bị
2. Cài đặt và chạy lần đầu (mỗi thành viên làm một lần)
3. Lệnh dùng hằng ngày
4. Cách đọc giao diện
5. Đo baseline trước khi kiểm thử
6. Dựng và nối Cloud VM
7. Kiểm thử trên Local (L-01 đến L-05)
8. Kiểm thử trên Cloud (C-01 đến C-05)
9. Ghi nhận kết quả và tính KPI
10. Hồi phục và dọn dẹp
11. Lỗi thường gặp
12. Quy tắc Git cho thành viên
13. Danh sách bằng chứng cần nộp

Các lệnh trong tài liệu chưa được chạy lại trên máy từng thành viên. Chỗ nào là ước tính, tài liệu ghi rõ "ước tính" và kết quả thật phải được đo và ghi lại.

---

# 1. CHUẨN BỊ

| Cần có | Dùng để | Kiểm tra |
|---|---|---|
| Docker Desktop (bản mới) | Chạy các container | `docker --version`, `docker compose version`, `docker info` |
| Git | Lấy và đẩy code | `git --version` |
| PowerShell hoặc terminal trong VS Code | Chạy lệnh | |
| Gmail có bật xác minh 2 bước | Nhận email cảnh báo (App Password) | https://myaccount.google.com/security |
| Python 3 trên laptop | Chạy `scripts/measure_detection.py` đo thời gian phát hiện | `python --version` |
| Tài khoản AWS hoặc GCP | Tạo Cloud VM (chỉ người phụ trách Cloud) | |
| OpenSSH client (có sẵn trên Windows 10/11) | SSH và `scp` tới VM | `ssh -V` |

Khuyến nghị cho máy laptop khi kiểm thử: tắt chế độ Sleep, cắm sạc, đóng bớt ứng dụng nặng. Hệ thống giám sát chỉ hoạt động khi laptop bật và có mạng.

---

# 2. CÀI ĐẶT VÀ CHẠY LẦN ĐẦU (MỖI THÀNH VIÊN LÀM MỘT LẦN)

Mỗi thành viên chạy **một bản hệ thống giám sát riêng trên laptop của mình**. Không ai phải sửa file cấu hình chung.

## 2.1. Lấy code

```powershell
git clone <URL_REPO> N47-Monitoring
cd N47-Monitoring
git checkout feature/cloud-monitoring
```
Nếu đã có sẵn thư mục dự án: `git pull`.

## 2.2. Tạo file `.env` của riêng mình

```powershell
Copy-Item .env.example .env
notepad .env
```
Sửa các dòng sau:
```dotenv
GRAFANA_ADMIN_PASSWORD=<mật khẩu Grafana tự đặt>
SMTP_USER=<email_gmail_cua_ban>@gmail.com
ALERT_EMAIL_TO=
```
- `SMTP_USER` là Gmail dùng để gửi cảnh báo.
- `ALERT_EMAIL_TO` để trống nghĩa là gửi cho chính `SMTP_USER`. Muốn nhận ở nhiều email thì cách nhau bằng dấu phẩy: `a@gmail.com,b@gmail.com`.
- File `.env` bị `.gitignore`, không được commit.

## 2.3. Tạo file mật khẩu email

Đây là file chứa **App Password** của Gmail ở bước 2.2, nằm riêng khỏi file cấu hình và không lên GitHub.

1. Vào https://myaccount.google.com/apppasswords, đăng nhập đúng Gmail ở `SMTP_USER`, đặt tên (ví dụ `N47`) và tạo. Google hiện chuỗi dạng `abcd efgh ijkl mnop` (chỉ hiện một lần).
2. Tạo file rỗng đúng tên rồi mở:
   ```powershell
   mkdir alertmanager\secrets -Force
   New-Item alertmanager\secrets\smtp_password -ItemType File -Force
   notepad alertmanager\secrets\smtp_password
   ```
3. Trong Notepad: dán mã, **xóa hết khoảng trắng** (còn 16 ký tự liền), **không nhấn Enter**, `Ctrl+S`.
4. Kiểm tra mà không hiện mật khẩu:
   ```powershell
   dir alertmanager\secrets
   (Get-Content alertmanager\secrets\smtp_password -Raw).Length
   ```
   `dir` phải hiện `smtp_password` (không có đuôi `.txt`) và số in ra là `16`.

Không dán App Password vào chat, tài liệu hay commit. Lỡ lộ thì thu hồi tại trang App passwords và tạo mã mới.

## 2.4. Kiểm tra cấu hình và chạy

```powershell
docker compose config --quiet
docker compose up -d
docker compose ps
```
- Lệnh đầu không in gì là cấu hình hợp lệ.
- `docker compose ps` phải có 6 dịch vụ chạy: `prometheus`, `node-exporter`, `cadvisor`, `grafana`, `blackbox-exporter`, `alertmanager`. Grafana có thể mất khoảng 30 đến 60 giây mới sẵn sàng (chờ Prometheus healthy).

Kiểm tra file rule (mong đợi `SUCCESS: 10 rules found`):
```powershell
docker run --rm --entrypoint promtool -v ${PWD}/prometheus:/p:ro prom/prometheus:v3.5.0 check rules /p/rules/alert_rules.yml
```

## 2.5. Kiểm tra các địa chỉ

| Dịch vụ | Địa chỉ | Kết quả đúng |
|---|---|---|
| Prometheus Targets | http://localhost:9090/targets | `node-exporter` UP (nhãn `env="local"`), `cadvisor` UP, `blackbox` UP |
| Prometheus Rules | http://localhost:9090/rules | 10 rule, trạng thái `ok` |
| Prometheus Alerts | http://localhost:9090/alerts | Không có cảnh báo Firing bất thường |
| Grafana | http://localhost:3000 | Đăng nhập `admin` + mật khẩu trong `.env`; thư mục "N4.7 Server Monitoring" có các dashboard |
| Alertmanager | http://localhost:9093 | Giao diện mở được |

Kiểm tra email đã điền đúng trong cấu hình sinh ra:
```powershell
docker exec n47-monitoring-alertmanager-1 grep -n "smtp_from\|to:" /alertmanager/alertmanager.generated.yml
```
(Tên container có thể khác, xem bằng `docker compose ps`.) Hai dòng này phải hiện email của bạn.

## 2.6. Thử gửi email

```powershell
@'
[{"labels":{"alertname":"TestEmail","severity":"warning","job":"test","instance":"manual"},"annotations":{"summary":"Test","description":"Test gui email"}}]
'@ | Set-Content -Encoding ascii test_alert.json
curl.exe -X POST -H "Content-Type: application/json" --data "@test_alert.json" http://localhost:9093/api/v2/alerts
Remove-Item test_alert.json
```
Chờ khoảng 40 giây (Alertmanager chờ 30 giây để gom nhóm) rồi xem hộp thư, kể cả Spam. Nếu không đến, xem log:
```powershell
docker compose logs --tail=30 alertmanager
```
Cách đọc log nằm ở mục 11.

---

# 3. LỆNH DÙNG HẰNG NGÀY

| Việc | Lệnh |
|---|---|
| Bật toàn bộ | `docker compose up -d` |
| Tắt (giữ dữ liệu) | `docker compose down` |
| Xem trạng thái | `docker compose ps` |
| Xem log một dịch vụ | `docker compose logs -f prometheus` |
| Khởi động lại một dịch vụ | `docker compose restart prometheus` |
| Tạo lại container sau khi đổi mount hoặc compose | `docker compose up -d --force-recreate alertmanager` |
| Dừng một dịch vụ (để mô phỏng sự cố) | `docker compose stop node-exporter` |
| Bật lại dịch vụ | `docker compose start node-exporter` |
| Lấy code mới | `git pull` |

**Không dùng `docker compose down -v`**: lệnh này xóa dữ liệu trong volume (lịch sử Prometheus, cấu hình Grafana).

---

# 4. CÁCH ĐỌC GIAO DIỆN

## 4.1. Prometheus (http://localhost:9090)

| Trang | Xem gì |
|---|---|
| `/targets` | Mỗi nguồn số liệu UP hay DOWN, nhãn (`env`, `instance`), lần scrape gần nhất, lỗi nếu có |
| `/rules` | Các rule đã nạp, biểu thức và thời gian đánh giá |
| `/alerts` | Trạng thái từng cảnh báo: **Inactive** (bình thường), **Pending** (điều kiện đúng nhưng chưa đủ thời gian `for`), **Firing** (đã kích hoạt, đã gửi sang Alertmanager) |
| `/graph` | Chạy truy vấn PromQL, ví dụ `up`, `up{env="cloud"}`, `ALERTS{alertstate="firing"}` |

## 4.2. Grafana (http://localhost:3000)

| Dashboard | Dùng để |
|---|---|
| System Overview Dashboard | Uptime, CPU, RAM, Disk, Network. Chọn **Môi trường** (local hoặc cloud) và **Instance** ở phía trên |
| Service Health Status | Trạng thái ONLINE hoặc OFFLINE của từng target và endpoint, bảng cảnh báo đang Firing |
| Docker Container Overview | CPU, RAM, mạng của container (chỉ có ở local) |

Đặt khoảng thời gian xem ở góc trên bên phải (ví dụ "Last 30 minutes") và làm mới tự động khi kiểm thử.

## 4.3. Alertmanager (http://localhost:9093)

Hiện các cảnh báo đã nhận, đang được gom nhóm và trạng thái gửi. Tab "Status" cho biết cấu hình đang chạy.

---

# 5. ĐO BASELINE TRƯỚC KHI KIỂM THỬ

Tài liệu dự án yêu cầu không đặt ngưỡng khi chưa đo baseline. Trước khi chạy kịch bản, để hệ thống ở trạng thái bình thường khoảng 15 phút rồi chạy các truy vấn sau ở `/graph`. Ghi lại kết quả vào bảng baseline.

| Chỉ số | Truy vấn |
|---|---|
| CPU lớn nhất (%) | `max_over_time((100 - avg by (instance)(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)[15m:15s])` |
| CPU trung vị (%) | `quantile_over_time(0.5, (100 - avg by (instance)(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)[15m:15s])` |
| RAM dùng lớn nhất (%) | `max_over_time((100 * (1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes))[15m:15s])` |
| Đĩa còn trống thấp nhất (%) | `min by (instance, device)(node_filesystem_avail_bytes{fstype!~"tmpfs\|overlay\|squashfs\|tracefs\|nsfs"} / node_filesystem_size_bytes{fstype!~"tmpfs\|overlay\|squashfs\|tracefs\|nsfs"} * 100)` |

Mẫu bảng baseline:

| Máy | CPU max | CPU trung vị | RAM max | Đĩa trống thấp nhất | Ghi chú |
|---|---|---|---|---|---|
| local | | | | | |
| cloud | | | | | |

Nếu CPU baseline đã sát ngưỡng 80% thì ngưỡng cảnh báo cần điều chỉnh, nếu không sẽ có cảnh báo giả.

**Kiểm tra đồng hồ trước khi đo thời gian.** Đồng hồ của máy Linux ảo trong Docker Desktop (WSL2) từng bị lệch và gây lỗi trong log Prometheus. So sánh giờ Prometheus với giờ laptop:
```powershell
curl.exe -s "http://localhost:9090/api/v1/query?query=time()"
[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
```
Hai số (giây) chênh nhau quá vài giây thì restart Docker Desktop rồi kiểm tra lại.

---

# 6. DỰNG VÀ NỐI CLOUD VM

Cloud VM **chỉ cài Node Exporter**. Prometheus, Grafana và Alertmanager vẫn chạy trên laptop và chủ động lấy số liệu từ VM (pull). Người phụ trách Cloud (TV2) tạo VM; các thành viên khác chỉ cần IP VM và cho IP laptop của mình vào firewall.

## Bước 1. Lấy IP public của laptop

```powershell
(Invoke-RestMethod https://api.ipify.org)
```
Ghi lại, gọi là `MY_IP`. IP này đổi khi đổi mạng (nhà, trường, hotspot), khi đó phải cập nhật lại firewall. Nếu nhiều thành viên cùng test trên một VM, mỗi người thêm IP laptop của mình vào firewall (mỗi IP một rule `/32`).

## Bước 2. Tạo VM Linux

Chọn Ubuntu 22.04 hoặc 24.04, loại nhỏ nhất thuộc free tier của tài khoản (nhóm tự kiểm tra hạn mức hiện hành). Khuyến nghị **RAM từ 2GB** nếu muốn thử kịch bản RAM ở mức Critical; VM 1GB không đủ chỗ để chiếm tới 85% mà vẫn an toàn.

**AWS EC2**
1. Launch instance, Ubuntu Server 22.04/24.04, tạo key pair (.pem), tải về máy, **không commit**.
2. Security group, thêm inbound rule:
   - SSH, TCP 22, Source = `MY_IP/32`
   - Custom TCP, 9100, Source = `MY_IP/32` (**không dùng `0.0.0.0/0`**)
3. Nên cấp Elastic IP để IP không đổi khi dừng và bật VM.

**GCP Compute Engine**
1. Create instance, Ubuntu 22.04/24.04, loại nhỏ nhất thuộc free tier.
2. VPC network → Firewall → Create rule: Ingress, Allow, `tcp:9100`, Source IPv4 ranges = `MY_IP/32`, gắn Target tag (ví dụ `n47-node`) rồi thêm tag này cho VM.
3. Nên reserve static external IP.

Đặt cảnh báo ngân sách (Budget) ngay từ đầu.

## Bước 3. Kết nối SSH và cài Node Exporter

Tên đăng nhập: `ubuntu` (Ubuntu trên AWS) hoặc `ec2-user` (Amazon Linux). Trên GCP dùng nút SSH của console hoặc `gcloud compute ssh`.

Nếu SSH báo "UNPROTECTED PRIVATE KEY FILE" trên Windows:
```powershell
icacls key.pem /inheritance:r /grant:r "$($env:USERNAME):R"
```
Chép script lên VM (từ thư mục dự án trên laptop):
```powershell
scp -i key.pem cloud\install_node_exporter.sh ubuntu@<VM_IP>:~/
scp -i key.pem -r scripts\cloud_test ubuntu@<VM_IP>:~/
ssh -i key.pem ubuntu@<VM_IP>
```
Trên VM:
```bash
sed -i 's/\r$//' ~/install_node_exporter.sh ~/cloud_test/*.sh   # phòng file bị kết thúc dòng CRLF
chmod +x ~/install_node_exporter.sh ~/cloud_test/*.sh
sudo ~/install_node_exporter.sh
```
Cuối script in 3 dòng đầu của `/metrics`, nghĩa là Node Exporter đã chạy.

## Bước 4. Kiểm tra từ laptop

```powershell
curl.exe http://<VM_IP>:9100/metrics | Select-Object -First 5
```
Ra số liệu là đạt. Treo hoặc timeout nghĩa là firewall sai (sai `MY_IP` hoặc sai cổng). Chưa làm bước 5 khi bước này chưa thông.

## Bước 5. Bật target Cloud trong Prometheus

Mở `prometheus/prometheus.yml`, tìm khối đang là comment trong job `node-exporter`:
```yaml
      # - targets: ["<CLOUD_VM_IP>:9100"]
      #   labels:
      #     env: "cloud"
      #     hostname: "vm-cloud-01"
      #     provider: "aws"            # aws | gcp
      #     region: "ap-southeast-1"   # đổi theo region thực tế
```
Bỏ dấu `# ` ở đầu mỗi dòng và thay bằng thông tin thật. Ví dụ:
```yaml
      - targets: ["203.0.113.10:9100"]
        labels:
          env: "cloud"
          hostname: "vm-cloud-01"
          provider: "aws"
          region: "ap-southeast-1"
```
Giữ đúng thụt lề: `- targets` thụt 6 dấu cách, `labels:` thụt 8 dấu cách. Sau đó:
```powershell
docker compose restart prometheus
```
**Không commit** địa chỉ IP thật của VM nếu repo công khai; chỉ sửa ở máy dùng để test, hoặc giữ ở dạng comment khi commit.

## Bước 6. Kiểm tra toàn luồng

| Kiểm tra | Cách làm | Kết quả đúng |
|---|---|---|
| Target | http://localhost:9090/targets | 2 target `node-exporter` UP, một `env="local"`, một `env="cloud"` |
| Truy vấn | `/graph`, nhập `up{env="cloud"}` | 1 series, giá trị `1` |
| Dashboard | System Overview, **Môi trường** = `cloud` | Đồng hồ CPU, RAM, đĩa, mạng của VM có số liệu |
| Cả hai | **Môi trường** = All | Hiện cả hai máy cạnh nhau |

Chụp ảnh các kết quả này vào `screenshots/prometheus/` và `screenshots/grafana/`.

## Bước 7. Dọn dẹp sau khi test xong

- Dừng hoặc xóa VM, gỡ Elastic hoặc Static IP để không phát sinh chi phí.
- Comment lại khối Cloud trong `prometheus.yml` rồi `docker compose restart prometheus`, nếu không Prometheus sẽ báo `NodeExporterDown` cho một VM không còn tồn tại.

---

# 7. KIỂM THỬ TRÊN LOCAL

## Quy trình chung cho mọi kịch bản

1. **Trước:** `docker compose ps` đều chạy; vào `/alerts` xác nhận cảnh báo cần thử đang **Inactive** (nếu đã Firing từ trước thì chờ hết, nếu không thời gian đo sẽ sai). Chụp baseline.
2. **Mở hai cửa sổ terminal:** một để chạy lệnh đo, một để gây lỗi.
3. **Cửa sổ 1, chạy lệnh đo trước:**
   ```powershell
   python scripts\measure_detection.py --alert <TÊN_ALERT> --instance <INSTANCE>
   ```
   Script lấy giờ chạy làm T0 (UTC) và chờ cảnh báo chuyển Firing (tối đa 30 phút), rồi ghi một dòng vào `tests/results/detection.csv`.
4. **Cửa sổ 2, gây lỗi ngay sau đó.** Ghi lại giờ UTC làm T0 nếu cần:
   ```powershell
   (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
   ```
5. **Quan sát:** `/alerts` chuyển Pending rồi Firing; dashboard thay đổi; email đến. Chụp ảnh từng trạng thái.
6. **Hồi phục** theo từng kịch bản, ghi T4 (lúc số liệu về bình thường), chụp ảnh khi cảnh báo về Resolved.
7. **Ghi vào bảng kết quả** (mục 9).

## Thời gian dự kiến (ước tính)

Số liệu dưới đây là ước tính từ cấu hình hiện tại (scrape 15 giây, đánh giá rule 15 giây, `group_wait` 30 giây). Thời gian thật phải đo và ghi lại.

| Cảnh báo | Cơ chế | Ước tính đến khi Firing | Email đến sau đó |
|---|---|---|---|
| `NodeExporterDown`, `MonitoringTargetDown`, `EndpointDown` | `for: 1m`, phát hiện trong tối đa một chu kỳ scrape | khoảng 1 đến 1,5 phút | thêm khoảng 30 giây |
| `HostMemoryHighWarning` | `for: 2m`, không làm mượt | khoảng 2 đến 2,5 phút | thêm khoảng 30 giây |
| `HostOutOfDiskSpace` / `HostDiskLowCritical` | `for: 1m` / `for: 2m` | khoảng 1 đến 1,5 phút / 2 đến 2,5 phút | thêm khoảng 30 giây |
| `HostHighCpuUsage` | CPU tính trung bình 5 phút (`rate(...[5m])`) nên phản ứng chậm, `for: 1m` | khoảng 5 đến 6 phút | thêm khoảng 30 giây |
| `HostCPUHighCritical` | Trung bình 5 phút vượt 90% rồi `for: 5m` | khoảng 10 đến 11 phút | thêm khoảng 30 giây |

Hệ quả: tải CPU phải duy trì ít nhất khoảng 7 phút để thấy Warning, và khoảng 11 phút trở lên để thấy Critical.

## L-01. CPU local cao

- **Mục tiêu:** `HostHighCpuUsage` (>80%, 1 phút) và `HostCPUHighCritical` (>90%, 5 phút) hoạt động với `env="local"`.
- **Lưu ý:** CPU laptop sẽ ở mức tối đa trong suốt thời gian chạy; không làm việc nặng khác và theo dõi nhiệt độ máy.
- **Chuẩn bị:**
  ```powershell
  docker run --rm alpine nproc
  ```
  Ghi số CPU (ví dụ 12). Script phải dùng số worker này thì mới đẩy được CPU trên 80%.
- **Cửa sổ 1 (đo):**
  ```powershell
  python scripts\measure_detection.py --alert HostHighCpuUsage --instance node-exporter:9100
  ```
- **Cửa sổ 2 (gây lỗi), thay `12` bằng số CPU ở trên, `900` giây (15 phút) đủ cho cả Warning lẫn Critical:**
  ```powershell
  docker run --rm -v "${PWD}/scripts/cloud_test:/s:ro" alpine sh /s/cpu_load.sh 12 900
  ```
  Chỉ muốn thử Warning thì dùng `420` thay `900`.
- **Quan sát:** dashboard System Overview, đồng hồ CPU tăng; `/alerts` thấy `HostHighCpuUsage` Pending rồi Firing; sau đó `HostCPUHighCritical`.
- **Hồi phục:** script tự dừng khi hết giờ, hoặc `Ctrl+C` ở cửa sổ 2. Cảnh báo về Resolved sau khi CPU trung bình 5 phút giảm xuống dưới ngưỡng.
- **Kết quả mong đợi:** có email `FIRING` rồi `RESOLVED` với tên cảnh báo tương ứng; `detection.csv` có một dòng.

## L-02. Node Exporter local ngừng hoạt động

- **Mục tiêu:** `NodeExporterDown` (`up == 0`, 1 phút).
- **Cửa sổ 1:** `python scripts\measure_detection.py --alert NodeExporterDown --instance node-exporter:9100`
- **Cửa sổ 2 (gây lỗi):**
  ```powershell
  docker compose stop node-exporter
  ```
- **Quan sát:** `/targets` thấy `node-exporter` DOWN; query `up{job="node-exporter",env="local"}` ra `0`; Service Health Status hiện OFFLINE; các panel local của System Overview mất dữ liệu (đây là bình thường vì nguồn số liệu đã tắt).
- **Hồi phục:**
  ```powershell
  docker compose start node-exporter
  ```
  T4 là lúc `up{env="local"}` về `1`.
- **Kết quả mong đợi:** email `FIRING` rồi `RESOLVED` cho `NodeExporterDown`.

## L-03. Endpoint HTTP không phản hồi (Blackbox)

- **Mục tiêu:** `EndpointDown` (`probe_success == 0`, 1 phút).
- **Cách tạo:** dừng Grafana, Blackbox sẽ không probe được `http://grafana:3000/api/health`. Trong lúc thử, giao diện Grafana không mở được, theo dõi bằng Prometheus và email.
- **Cửa sổ 1:** `python scripts\measure_detection.py --alert EndpointDown --instance http://grafana:3000/api/health`
- **Cửa sổ 2:**
  ```powershell
  docker compose stop grafana
  ```
- **Quan sát:** `/graph`, query `probe_success` thấy chuỗi `http://grafana:3000/api/health` bằng `0` trong khi `up{job="blackbox"}` vẫn là `1` (Blackbox Exporter vẫn sống, chỉ endpoint đích chết).
- **Hồi phục:**
  ```powershell
  docker compose start grafana
  ```
- **Kết quả mong đợi:** `EndpointDown` Firing rồi Resolved; email tương ứng.

## L-04. Một target giám sát (cAdvisor) ngừng hoạt động

- **Mục tiêu:** rule `MonitoringTargetDown` (ALT-05) bắt được target không phải node-exporter. Chỉ làm được sau khi đã thêm rule này (xem file hướng dẫn sửa, mục 2.5.2).
- **Cửa sổ 1:** `python scripts\measure_detection.py --alert MonitoringTargetDown --instance cadvisor:8080`
- **Cửa sổ 2:**
  ```powershell
  docker compose stop cadvisor
  ```
- **Hồi phục:** `docker compose start cadvisor`
- **Kết quả mong đợi:** `MonitoringTargetDown` Firing rồi Resolved; dashboard Docker Container Overview mất dữ liệu trong lúc dừng.

## L-05. RAM và Disk trên local (không thực hiện trên laptop)

Không làm đầy đĩa hoặc chiếm hết RAM trên laptop. Đĩa của Docker Desktop là một đĩa ảo chứa toàn bộ dữ liệu container, làm đầy có thể hỏng Docker, và tài liệu dự án cấm làm đầy ổ đĩa hệ điều hành hoặc ổ đĩa thật. Hai kịch bản này được thực hiện trên Cloud VM (C-03 và C-04). Trong bảng kết quả, ghi "Không thực hiện trên local, lý do an toàn, đã thực hiện trên Cloud".

---

# 8. KIỂM THỬ TRÊN CLOUD

## Chuẩn bị chung

- Đã hoàn thành mục 6 (VM chạy Node Exporter, `/targets` có target `env="cloud"` UP).
- Giữ **một cửa sổ SSH tới VM** để chạy lệnh gây lỗi, và **một cửa sổ PowerShell trên laptop** để chạy `measure_detection.py`.
- `<VM_IP>` là IP public của VM. Instance của VM trong Prometheus là `<VM_IP>:9100`.
- Script gây lỗi nằm ở `~/cloud_test/` trên VM.
- Làm theo "Quy trình chung" của mục 7 (kiểm tra cảnh báo đang Inactive, chạy lệnh đo trước, gây lỗi sau).
- Cũng cần chạy được `ssh -i key.pem ubuntu@<VM_IP>` từ laptop khi kịch bản yêu cầu dừng hoặc bật dịch vụ từ xa.

## C-01 (S08). VM hoặc Node Exporter mất kết nối

- **Mục tiêu:** `NodeExporterDown` với `env="cloud"`.
- **Cửa sổ 1:** `python scripts\measure_detection.py --alert NodeExporterDown --instance <VM_IP>:9100`
- **Cách gây lỗi, chọn một và ghi rõ vào bảng kết quả:**
  - **Cách A (dừng dịch vụ trên VM):** trên VM, `sudo systemctl stop node_exporter`.
  - **Cách B (đứt đường mạng):** trong Security group hoặc Firewall, xóa tạm rule cổng 9100 của `MY_IP` (VM vẫn chạy, exporter vẫn sống).
- **Quan sát:** `/targets` thấy target Cloud DOWN; `up{env="cloud"}` bằng `0`; Service Health Status hiện OFFLINE cho `<VM_IP>:9100`.
- **Hồi phục:** Cách A: `sudo systemctl start node_exporter`. Cách B: thêm lại rule firewall. T4 là lúc `up{env="cloud"}` bằng `1`.
- **Ghi chú quan trọng:** Cách A và Cách B cho cùng kết quả `up == 0` nên Prometheus **không phân biệt được** "VM hoặc exporter chết" với "đường mạng từ laptop tới VM bị đứt". Nên thử cả hai và ghi nhận vào phần hạn chế của báo cáo.
- **Kết quả mong đợi:** `NodeExporterDown` Firing rồi Resolved; email có thông tin môi trường `cloud`.

## C-02 (S09). CPU Cloud cao

- **Mục tiêu:** `HostHighCpuUsage` (>80%, 1 phút) và `HostCPUHighCritical` (>90%, 5 phút) với `env="cloud"`.
- **Cửa sổ 1:** `python scripts\measure_detection.py --alert HostHighCpuUsage --instance <VM_IP>:9100`
- **Cửa sổ SSH (trên VM):**
  ```bash
  ~/cloud_test/cpu_load.sh
  ```
  Mặc định: số worker bằng số core, chạy 900 giây. Đổi bằng `~/cloud_test/cpu_load.sh <WORKERS> <GIÂY>`.
- **Quan sát:** đồng hồ CPU của VM tăng; `HostHighCpuUsage` Pending rồi Firing, sau đó `HostCPUHighCritical`.
- **Hồi phục:** script tự dừng khi hết giờ, hoặc `Ctrl+C`. T4 là lúc CPU về mức bình thường.
- **Quan sát thêm (cho phần nghiên cứu Cloud):** VM nhỏ kiểu burstable (ví dụ t2/t3 trên AWS, e2-micro trên GCP) có thể bị hypervisor giới hạn CPU. Xem CPU steal ở `/graph`:
  ```
  avg by (instance)(rate(node_cpu_seconds_total{mode="steal",env="cloud"}[5m])) * 100
  ```
  Ghi lại nếu giá trị đáng kể. Đây là chỉ số chỉ có ý nghĩa trên máy ảo, là điểm khác giữa giám sát Cloud và giám sát máy chủ thường.
- **Kết quả mong đợi:** Warning Firing sau khoảng 5 đến 6 phút (ước tính), Critical sau khoảng 10 đến 11 phút; email `FIRING` và `RESOLVED`.

## C-03 (S10). RAM Cloud cao

- **Mục tiêu:** `HostMemoryHighWarning` (>85%, 2 phút); `HostMemoryHighCritical` (>95%, 5 phút) chỉ thử khi an toàn.
- **Tính lượng RAM cần chiếm (trên VM):**
  ```bash
  read T A < <(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print int(t/1024), int(a/1024)}' /proc/meminfo)
  echo "Total=${T}MB Avail=${A}MB  Can chiem toi thieu: $(( T*86/100 - (T-A) ))MB  Toi da an toan: $(( A-150 ))MB"
  ```
  Nếu "tối thiểu" lớn hơn "tối đa an toàn" thì VM quá nhỏ để thử kịch bản này (script sẽ từ chối). Dùng VM RAM lớn hơn hoặc ghi rõ lý do không thực hiện.
- **Cửa sổ 1:** `python scripts\measure_detection.py --alert HostMemoryHighWarning --instance <VM_IP>:9100`
- **Cửa sổ SSH:** (thay `<MB>` bằng giá trị tối thiểu vừa tính, cộng thêm khoảng 50MB để chắc chắn vượt ngưỡng)
  ```bash
  ~/cloud_test/ram_load.sh <MB> 300
  ```
  Script chiếm RAM thật (chạm từng trang bộ nhớ) và giữ trong 300 giây (5 phút).
- **Quan sát:** đồng hồ RAM của VM tăng; `HostMemoryHighWarning` Pending rồi Firing. Trong lúc chạy kiểm tra VM còn phản hồi SSH.
- **Mức Critical (95%):** chỉ thử khi VM từ 2GB trở lên và chấp nhận rủi ro VM treo tạm thời. Với mức này tăng thời gian giữ lên `600` giây vì rule cần 5 phút liên tục.
- **Hồi phục:** script tự giải phóng khi hết giờ. T4 là lúc RAM về mức bình thường.
- **Kết quả mong đợi:** Warning Firing sau khoảng 2 đến 2,5 phút (ước tính); email.

## C-04 (S11). Disk Cloud gần đầy

- **Mục tiêu:** `HostOutOfDiskSpace` (còn trống dưới 15%, 1 phút) và `HostDiskLowCritical` (dưới 10%, 2 phút), trên một **đĩa thử nghiệm riêng**, không đụng đĩa gốc của VM.
- **Chuẩn bị (trên VM):**
  ```bash
  sudo ~/cloud_test/disk_loop_setup.sh
  df -h /mnt/n47lab
  ```
  Tạo một đĩa ảo 512MB định dạng ext4, gắn tại `/mnt/n47lab`. Kiểm tra Prometheus thấy đĩa này ở `/graph`:
  ```
  node_filesystem_avail_bytes{env="cloud",mountpoint="/mnt/n47lab"}
  ```
  Phải ra một chuỗi (thiết bị dạng `/dev/loopN`). Nếu chưa thấy, chờ vài chu kỳ scrape.
- **Cửa sổ 1:** `python scripts\measure_detection.py --alert HostOutOfDiskSpace --instance <VM_IP>:9100`
- **Gây lỗi mức 1 (còn trống 12%, dưới 15%):**
  ```bash
  sudo ~/cloud_test/disk_fill.sh 88
  ```
  Quan sát `HostOutOfDiskSpace` (warning) Firing sau khoảng 1 đến 1,5 phút.
- **Gây lỗi mức 2 (còn trống 5%, dưới 10%):** đổi cửa sổ 1 thành `--alert HostDiskLowCritical` rồi chạy:
  ```bash
  sudo ~/cloud_test/disk_fill.sh 95
  ```
  Quan sát `HostDiskLowCritical` (critical) Firing sau khoảng 2 đến 2,5 phút.
- **Hồi phục (bắt buộc):**
  ```bash
  sudo ~/cloud_test/disk_cleanup.sh
  ```
  Script xóa file thử, gỡ mount và xóa ảnh đĩa. Kiểm tra `df -h` không còn `/mnt/n47lab`. T4 là lúc cảnh báo về Resolved.
- **Quan trọng:** tuyệt đối không dùng tên đĩa gốc của VM làm thư mục ghi dữ liệu thử. Chỉ ghi vào `/mnt/n47lab`.
- **Kết quả mong đợi:** cả hai cảnh báo Firing với `device` dạng `/dev/loopN`; email `FIRING` và `RESOLVED`.

## C-05 (S12, tùy chọn). Dịch vụ trên Cloud không phản hồi nhưng VM vẫn sống

- **Mục tiêu:** phân biệt "dịch vụ chết" với "VM hoặc đường mạng chết" (khác C-01).
- **Chuẩn bị:**
  1. Trong firewall của VM, thêm rule cho TCP **8080** từ `MY_IP/32`.
  2. Trên VM, chạy một dịch vụ HTTP nhỏ:
     ```bash
     cd /tmp && python3 -m http.server 8080
     ```
     (để cửa sổ SSH này mở)
  3. Trên laptop, thêm một dòng vào danh sách `targets` của job `blackbox` trong `prometheus/prometheus.yml` (thụt 10 dấu cách):
     ```yaml
               - http://<VM_IP>:8080/
     ```
     rồi `docker compose restart prometheus`. Kiểm tra `probe_success{instance="http://<VM_IP>:8080/"}` ra `1`.
- **Cửa sổ 1:** `python scripts\measure_detection.py --alert EndpointDown --instance http://<VM_IP>:8080/`
- **Gây lỗi:** ở cửa sổ SSH đang chạy dịch vụ, nhấn `Ctrl+C`.
- **Quan sát:** `EndpointDown` Firing cho `http://<VM_IP>:8080/`, **trong khi** `up{env="cloud"}` vẫn bằng `1` (VM và Node Exporter vẫn sống). Đó là điểm khác biệt so với C-01.
- **Hồi phục:** chạy lại `python3 -m http.server 8080`. Khi xong, xóa dòng target vừa thêm và rule firewall 8080.

---

# 9. LỖI THƯỜNG GẶP

| Hiện tượng | Nguyên nhân thường gặp | Cách xử lý |
|---|---|---|
| `docker compose up` báo `refers to undefined volume alertmanager_data` | Thiếu khai báo volume cuối `docker-compose.yml` | Thêm `alertmanager_data:` vào mục `volumes:` ngoài cùng |
| Docker tạo thư mục rỗng tên `alertmanager.yml` | Compose còn mount tên cũ sau khi đổi file thành `.tmpl` | Xóa thư mục đó, sửa mount thành `.tmpl`, `docker compose up -d --force-recreate alertmanager` |
| Grafana không mở được, `ERR_EMPTY_RESPONSE` | Lỗi cú pháp provisioning (ví dụ `datasource.yml` khai báo `uid` hai lần) | `docker compose logs --tail=100 grafana`, sửa lỗi YAML, `docker compose restart grafana` |
| Alertmanager dừng ngay, log `Thieu SMTP_USER` | Chưa đặt `SMTP_USER` trong `.env` | Đặt `SMTP_USER`, `docker compose up -d alertmanager` |
| Email không đến, log có `x509: certificate signed by unknown authority` | Phần mềm diệt virus hoặc mạng trường chen vào kết nối TLS tới `smtp.gmail.com` | Đổi mạng (hotspot) hoặc tắt quét kết nối mã hóa của diệt virus. Không tắt kiểm tra chứng chỉ lâu dài vì bên chen vào có thể đọc được App Password |
| Email không đến, log có `535` hoặc `Username and Password not accepted` | App Password sai hoặc không phải của đúng tài khoản `SMTP_USER` | Kiểm tra file `smtp_password` dài đúng 16 ký tự, không xuống dòng; tạo lại App Password |
| Email không đến, log có `i/o timeout` | Mạng chặn cổng 587 | Đổi mạng (hotspot) |
| Email không đến nhưng log không lỗi | Vào mục Spam; hoặc cảnh báo chưa qua `group_wait` (30 giây) | Chờ thêm; kiểm tra `ALERT_EMAIL_TO` |
| Prometheus log `Error sending alerts ... connection refused` | Địa chỉ Alertmanager sai hoặc Alertmanager chưa chạy | Dòng `alerting` trong `prometheus.yml` phải là `alertmanager:9093`; `docker compose ps` |
| `curl` tới `<VM_IP>:9100` treo hoặc timeout | Firewall chưa mở đúng IP, hoặc IP laptop đã đổi | Lấy lại `MY_IP` (mục 6, bước 1) và cập nhật rule |
| Target Cloud `DOWN` | Sai IP, Node Exporter chưa chạy, firewall | `sudo systemctl status node_exporter` trên VM; `curl.exe` từ laptop |
| Script trên VM báo `$'\r': command not found` hoặc `bad interpreter` | File `.sh` bị kết thúc dòng CRLF khi checkout trên Windows | `sed -i 's/\r$//' ~/cloud_test/*.sh` trên VM; xem `.gitattributes` trong file hướng dẫn sửa, mục 2.9 |
| Script CPU local báo lỗi khi chạy qua `docker run` | Cùng nguyên nhân CRLF khi mount file vào container | Sửa kết thúc dòng bằng `.gitattributes` rồi checkout lại, hoặc chạy trực tiếp trên VM |
| SSH báo `UNPROTECTED PRIVATE KEY FILE` | Quyền file `.pem` quá rộng trên Windows | `icacls key.pem /inheritance:r /grant:r "$($env:USERNAME):R"` |
| Cảnh báo không lên Pending khi gây lỗi | Chưa nạp rule, tải chưa đủ ngưỡng, hoặc CPU đo trung bình 5 phút nên chậm | `/rules` có rule `ok`; chạy truy vấn của rule ở `/graph` để xem giá trị hiện tại; chờ đủ thời gian ước tính |
| `measure_detection.py` ghi T_detect gần 0 | Cảnh báo đã Firing từ trước khi chạy script | Chờ cảnh báo về Inactive rồi chạy lại |
| `NodeExporterDown` bật liên tục dù chưa có VM | Khối Cloud trong `prometheus.yml` đang bật với IP giả | Comment lại khối Cloud, `docker compose restart prometheus` |
| Dashboard "No data" | Biến chưa chọn, hoặc chưa restart sau khi sửa | Chọn All ở các ô lọc; `docker compose restart prometheus` hoặc `grafana` |
| Log Prometheus có `out of sequence m-mapped chunk` | Đồng hồ máy ảo WSL2 lệch (thường sau khi máy ngủ) | Prometheus tự khắc phục, chỉ mất vài phút dữ liệu; restart Docker Desktop và kiểm tra đồng hồ (mục 5) trước khi đo |

---