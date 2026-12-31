# N47-Monitoring

**Hệ thống giám sát hạ tầng tập trung: Server, Docker Container, Endpoint và Cloud VM**

Đồ án N4.7 – Học kỳ doanh nghiệp UTH – VNPT NET – Nhóm 17

---

## 1. Giới thiệu dự án

**N47-Monitoring** là hệ thống giám sát hạ tầng CNTT tập trung, thuộc đề tài **N4.7 – Xây dựng hệ thống giám sát máy chủ, Cloud và trung tâm dữ liệu**.

Dự án được triển khai dưới dạng **Prototype / Proof of Concept (PoC)** trong môi trường thử nghiệm có kiểm soát. Hệ thống thu thập số liệu tài nguyên, theo dõi trạng thái dịch vụ, hiển thị bằng Dashboard và gửi cảnh báo qua email khi phát hiện bất thường.

### Mục tiêu

- Giám sát tài nguyên máy chủ: CPU, RAM, Disk, Network và Uptime.
- Theo dõi mức sử dụng tài nguyên của Docker Container.
- Kiểm tra trạng thái Endpoint HTTP và khả năng kết nối TCP của Cloud VM.
- Giám sát một hoặc nhiều Cloud VM (AWS EC2, GCP Compute Engine) bằng Node Exporter.
- Xây dựng Dashboard giám sát tập trung.
- Thiết lập Alert Rules, gửi cảnh báo qua email và đánh giá khả năng phát hiện sự cố.
- Đo hiệu quả hệ thống bằng các chỉ số KPI.

## 2. Tổng quan hệ thống

| Thành phần | Chức năng | Công nghệ |
|---|---|---|
| Server Monitoring | Giám sát tài nguyên máy chủ | Node Exporter |
| Container Monitoring | Giám sát Docker Container | cAdvisor |
| Endpoint Monitoring | Kiểm tra HTTP và kết nối TCP | Blackbox Exporter |
| Metrics Collection | Thu thập và lưu trữ dữ liệu | Prometheus |
| Visualization | Dashboard và biểu đồ | Grafana |
| Alerting | Đánh giá rule, gom nhóm và gửi email | Prometheus Rules, Alertmanager (Gmail SMTP) |
| Cloud Monitoring | Giám sát Cloud VM, khai báo qua file | Node Exporter, `file_sd` |

## 3. Kiến trúc hệ thống

### 3.1. Kiến trúc tổng thể

```mermaid
flowchart TB
    subgraph TARGET["MONITORING TARGETS"]
        HOST["Local Server<br/>(Linux VM của Docker Desktop)"]
        DOCKER["Docker Containers"]
        ENDPOINT["HTTP Endpoints<br/>(Prometheus, Grafana)"]
        CLOUD["Cloud VMs<br/>(AWS EC2, GCP)"]

        NODE["Node Exporter"]
        CAD["cAdvisor"]
        BLACKBOX["Blackbox Exporter<br/>(http_2xx<br/>tcp_connect)"]
        CLOUDNODE["Node Exporter<br/>(cổng 9100)"]

        HOST --> NODE
        DOCKER --> CAD
        ENDPOINT --> BLACKBOX
        CLOUD --> CLOUDNODE
        CLOUD -. "TCP 22" .-> BLACKBOX
    end

    subgraph CORE["MONITORING CORE"]
        PROM["Prometheus"]
        TSDB[("Metrics Storage")]
        RULES["Alert Rules<br/>(14 rule)"]

        PROM --> TSDB
        PROM --> RULES
    end

    subgraph OUTPUT["VISUALIZATION AND ALERTING"]
        GRAFANA["Grafana<br/>(5 Dashboard)"]
        AM["Alertmanager"]
        MAIL["Email (Gmail SMTP)"]
        AM --> MAIL
    end

    NODE --> PROM
    CAD --> PROM
    BLACKBOX --> PROM
    CLOUDNODE --> PROM

    TSDB --> GRAFANA
    RULES --> AM

    style TARGET fill:#EAF2FF,stroke:#2563EB,color:#1E3A8A
    style CORE fill:#FFF7ED,stroke:#EA580C,color:#9A3412
    style OUTPUT fill:#ECFDF5,stroke:#059669,color:#065F46
    style PROM fill:#FDE68A,stroke:#D97706,color:#78350F
    style GRAFANA fill:#FFEDD5,stroke:#EA580C,color:#9A3412
```

### 3.2. Luồng dữ liệu

```mermaid
flowchart LR
    A["Monitoring Targets"] --> B["Exporters"]
    B --> C["Prometheus"]
    C --> D[("Time Series Database")]
    D --> E["Grafana"]
    C --> F["Alert Rules"]
    F --> G["Alertmanager"]
    G --> H["Email"]

    style A fill:#DBEAFE,stroke:#2563EB,color:#1E40AF
    style B fill:#E0F2FE,stroke:#0284C7,color:#075985
    style C fill:#FEE2E2,stroke:#DC2626,color:#991B1B
    style D fill:#FEF3C7,stroke:#D97706,color:#92400E
    style E fill:#FFEDD5,stroke:#EA580C,color:#9A3412
    style F fill:#F3E8FF,stroke:#9333EA,color:#6B21A8
    style G fill:#DCFCE7,stroke:#16A34A,color:#166534
    style H fill:#DCFCE7,stroke:#16A34A,color:#166534
```

### 3.3. Nguyên lý hoạt động

1. Exporter thu thập dữ liệu từ các đối tượng cần giám sát.
2. Prometheus chủ động scrape Metrics từ các Exporter mỗi 15 giây.
3. Metrics được lưu dưới dạng Time Series (giữ 7 ngày theo mặc định).
4. Grafana truy vấn Prometheus bằng PromQL để hiển thị Dashboard.
5. Prometheus đánh giá các Alert Rules theo chu kỳ 15 giây.
6. Khi rule thỏa điều kiện, Prometheus chuyển cảnh báo đến Alertmanager. Alertmanager gom nhóm, ức chế cảnh báo trùng và gửi email.

## 4. Công nghệ sử dụng

| Công nghệ | Phiên bản | Vai trò |
|---|---|---|
| Docker Desktop, Docker Compose | Theo môi trường | Container Runtime và triển khai |
| Prometheus | v3.5.0 | Thu thập, lưu trữ Metrics, đánh giá rule |
| Node Exporter | v1.9.1 | Metrics máy chủ Linux (local và Cloud VM) |
| cAdvisor | v0.49.1 | Metrics Docker Container |
| Blackbox Exporter | v0.27.0 | Probe HTTP và TCP |
| Grafana | v12.1.0 | Dashboard |
| Alertmanager | v0.28.1 | Gom nhóm, ức chế và gửi cảnh báo qua email |
| AWS EC2, GCP Compute Engine | - | Cloud VM cần giám sát |
| Git / GitHub | - | Quản lý mã nguồn |

## 5. Các chức năng chính

### 5.1. Server Monitoring

Node Exporter cung cấp CPU, RAM, Disk, Network, Uptime và trạng thái Target cho Prometheus. Node Exporter của máy local chạy trong Docker Desktop nên số liệu "local" là của máy ảo Linux (WSL2), không phải trực tiếp của Windows.

### 5.2. Docker Container Monitoring

cAdvisor cung cấp CPU, Memory (kể cả Memory Working Set), Network và Disk I/O của từng Container.

### 5.3. Endpoint Monitoring

Blackbox Exporter có hai module:

| Module | Đối tượng | Mục đích |
|---|---|---|
| `http_2xx` | `prometheus:9090/-/healthy`, `grafana:3000/api/health` | Kiểm tra dịch vụ HTTP phản hồi |
| `tcp_connect` | Cổng 22 của từng Cloud VM | Phân biệt "VM hoặc mạng chết" với "chỉ Node Exporter chết" |

| Metric | Ý nghĩa |
|---|---|
| `probe_success` | 1 là thành công, 0 là thất bại |
| `probe_duration_seconds` | Thời gian thực hiện Probe |
| `probe_http_status_code` | HTTP Status Code nhận được |

### 5.4. Cloud Monitoring

Cloud VM chỉ cần cài Node Exporter, Prometheus chạy ở local sẽ chủ động scrape ra VM. Danh sách VM được khai báo trong `prometheus/targets/cloud.yml` (sao chép từ `cloud.yml.example`). Prometheus tự nạp lại sau tối đa 1 phút, **không cần restart**.

Mỗi VM mang các nhãn `env`, `hostname`, `provider`, `region`, `role`. Các nhãn này xuất hiện trên Dashboard, cảnh báo và email. Nhãn `hostname` phải **duy nhất** cho mỗi VM.

Hướng dẫn dựng VM, cài Node Exporter và mở firewall: xem [`cloud/README.md`](cloud/README.md).

Cloud Monitoring chỉ được xác nhận hoạt động khi Prometheus thu thập được Metrics thực tế (Target ở trạng thái UP).

### 5.5. Alerting

Có 14 rule, chia thành hai file: `prometheus/rules/alert_rules.yml` (10 rule) và `prometheus/rules/cloud.rules.yml` (4 rule).

| Rule | Điều kiện | Giữ trong | Mức độ |
|---|---|---|---|
| `HostHighCpuUsage` | CPU lớn hơn 80% | 1 phút | warning |
| `HostCPUHighCritical` | CPU lớn hơn 90% | 5 phút | critical |
| `HostMemoryHighWarning` | RAM lớn hơn 85% | 2 phút | warning |
| `HostMemoryHighCritical` | RAM lớn hơn 95% | 5 phút | critical |
| `HostOutOfDiskSpace` | Dung lượng trống dưới 15% | 1 phút | warning |
| `HostDiskLowCritical` | Dung lượng trống dưới 10% | 2 phút | critical |
| `NodeExporterDown` | Không scrape được Node Exporter | 1 phút | critical |
| `MonitoringTargetDown` | Không scrape được thành phần giám sát khác | 1 phút | critical |
| `EndpointDown` | `probe_success = 0` (HTTP) | 1 phút | critical |
| `ContainerMemoryHigh` | Working set lớn hơn 90% giới hạn bộ nhớ | 2 phút | warning |
| `CloudVmUnreachable` | Không kết nối được TCP 22 của VM | 1 phút | critical |
| `CloudFleetMajorityDown` | Từ 2 VM Cloud trở lên mất Node Exporter | 1 phút | critical |
| `CloudCpuStealHigh` | CPU steal lớn hơn 10% | 10 phút | warning |
| `HostRebooted` | Máy khởi động lại trong 10 phút gần nhất | ngay | info |

Quy tắc đo Disk: loại các filesystem ảo (`tmpfs`, `overlay`, `9p`...) và các điểm gắn của hệ thống (`/boot`, `/run`, `/sys`...), lấy phân vùng có dung lượng trống thấp nhất trên mỗi máy.

**Alertmanager:**

- Gom nhóm theo `alertname`, `job`, `instance`. Chờ 30 giây trước lần gửi đầu, 5 phút giữa các lần cập nhật nhóm, nhắc lại sau 4 giờ.
- Gửi cả thông báo đã khắc phục (`send_resolved`).
- Ức chế cảnh báo trùng: `CloudVmUnreachable` ức chế `NodeExporterDown` của cùng VM. Mức critical ức chế mức warning tương ứng của CPU, RAM và Disk trên cùng máy.
- Cấu hình sinh từ `alertmanager/alertmanager.yml.tmpl` khi container khởi động. Mật khẩu SMTP đọc từ file `alertmanager/secrets/smtp_password`, không nằm trong mã nguồn.

## 6. Dashboard và trực quan hóa

Grafana nạp Dashboard tự động từ thư mục `grafana/dashboards/` (provisioning).

| Dashboard | Nội dung |
|---|---|
| System Overview | Uptime, CPU, RAM, Disk, Network của máy được chọn |
| Docker Container Overview | CPU, RAM và Network của Container |
| Service Health Status | Trạng thái Endpoint, Target và cảnh báo |
| Cloud Monitoring (AWS EC2) | Tài nguyên của Cloud VM |
| Fleet Overview | Tổng quan nhiều máy (Local và Cloud VM), danh sách máy, cảnh báo đang kích hoạt |

## 7. Thành viên thực hiện

**Nhóm 17 – HKDN UTH – VNPT NET**

| STT | Thành viên | Vai trò | Phụ trách |
|---|---|---|---|
| 01 | Lê Minh Huy | Project Leader | Quản lý dự án, tích hợp hệ thống, tài liệu |
| 02 | Trần Phước Lộc | Infrastructure | Docker, hạ tầng và Cloud |
| 03 | Nguyễn Thị Anh Thư | Metrics | Prometheus và thu thập Metrics |
| 04 | Trương Tấn An | Dashboard | Grafana và trực quan hóa |
| 05 | Nguyễn Hoàng Tuấn | Alerting | Alert Rules và mô phỏng sự cố |
| 06 | Dương Bích Tuyền | Testing | Test Plan và đánh giá KPI |

## 8. Kế hoạch 18 tuần

| Giai đoạn | Tuần | Nội dung chính |
|---|:---:|---|
| Khởi động | 1–2 | Tìm hiểu đề tài, xác định mục tiêu, phạm vi và phân công nhiệm vụ |
| Phân tích và thiết kế | 3–4 | Khảo sát công nghệ, xây dựng kiến trúc, sơ đồ luồng dữ liệu và tài liệu yêu cầu |
| Xây dựng môi trường | 5–6 | Cài đặt Docker, Docker Compose và triển khai các dịch vụ cơ bản |
| Thu thập dữ liệu | 7–8 | Cấu hình Prometheus, Node Exporter và cAdvisor |
| Trực quan hóa | 9–10 | Kết nối Grafana, xây dựng Dashboard máy chủ và Container |
| Cảnh báo | 11–12 | Xây dựng Alert Rules, cấu hình Alertmanager |
| Tích hợp Cloud | 13–14 | Triển khai Cloud VM, cài Exporter và tích hợp Prometheus |
| Kiểm thử | 15–16 | Mô phỏng sự cố, kiểm tra cảnh báo, đánh giá KPI và hiệu chỉnh hệ thống |
| Hoàn thiện | 17 | Hoàn thiện tài liệu, README, hướng dẫn triển khai và tổng hợp kết quả |
| Báo cáo | 18 | Kiểm tra tổng thể, chuẩn bị minh chứng, trình bày và nghiệm thu |

Đây là kế hoạch tổng thể. Tiến độ thực tế được cập nhật trong báo cáo tuần và báo cáo tổng hợp.

## 9. Kiểm thử và đánh giá

Tài liệu kiểm thử:

| Tài liệu | Nội dung |
|---|---|
| `docs/TEST PLAN.docx` | Kế hoạch kiểm thử chung |
| `tests/test_cases_cloud.md` | Test case cho một Cloud VM |
| `tests/test_cases_multi_vm.md` | Test case cho nhiều Cloud VM |
| `HUONG_DAN_THANH_VIEN.md` (phần C) | Quy trình chạy từng kịch bản |

Nhóm kịch bản chính:

| Nhóm | Kịch bản | Kết quả mong đợi |
|---|---|---|
| CPU, RAM, Disk | Tạo tải CPU, tăng RAM, làm đầy Disk | Dashboard thay đổi, rule chuyển Pending rồi Firing |
| Node Exporter | Dừng và khởi động lại | Target chuyển DOWN rồi khôi phục UP |
| Container | Tạo tải, dừng Container | Metrics Container thay đổi |
| Endpoint | Ngắt và phục hồi dịch vụ | `probe_success`: 1 sang 0 rồi về 1 |
| Cloud | Dừng Node Exporter hoặc chặn kết nối tới VM | `NodeExporterDown` hoặc `CloudVmUnreachable` kích hoạt |
| Alertmanager | Kiểm tra gửi email | Email Firing và Resolved được gửi đi |

**KPI đánh giá:**

- **Detection Time:** Thời gian từ lúc gây lỗi đến lúc cảnh báo chuyển Firing (đo bằng `scripts/measure_detection.py`).
- **Detection Rate:** Tỷ lệ sự cố được phát hiện.
- **False Positive Rate:** Tỷ lệ cảnh báo sai.
- **Alert Delivery Time:** Thời gian từ lúc Firing đến lúc nhận email.
- **Recovery Time:** Thời gian khôi phục sau sự cố.
- **Scrape Success Rate:** Tỷ lệ thu thập Metrics thành công.

Kết quả KPI được tổng hợp từ dữ liệu kiểm thử thực tế. Ảnh minh chứng nằm trong `screenshots/`, log đo nằm trong `tests/results/`.

## 10. Cài đặt và chạy hệ thống

### Yêu cầu

- Windows 10/11 với Docker Desktop (WSL2) đang chạy.
- Git.
- Python 3 (chỉ cần khi chạy `scripts/measure_detection.py`).
- Tài khoản Gmail đã bật xác minh 2 bước (chỉ cần khi muốn nhận email cảnh báo).

### Các bước

**1. Lấy mã nguồn**

```powershell
git clone https://github.com/huylm231/N47-Monitoring.git
cd N47-Monitoring
```

**2. Tạo cấu hình riêng** (các file này nằm trong `.gitignore`, không commit)

```powershell
Copy-Item .env.example .env
notepad .env
```

Sửa các dòng sau trong `.env`:

```dotenv
GRAFANA_ADMIN_PASSWORD=<mat_khau_tu_dat>
SMTP_USER=<gmail_cua_ban>@gmail.com
ALERT_EMAIL_TO=
```

`ALERT_EMAIL_TO` để trống là gửi cho chính `SMTP_USER`. Nhiều người nhận thì cách nhau bằng dấu phẩy.

Tạo App Password Gmail tại https://myaccount.google.com/apppasswords, rồi dán 16 ký tự (không khoảng trắng, không xuống dòng) vào file:

```powershell
notepad alertmanager\secrets\smtp_password
```

Có thể bắt đầu từ file mẫu `alertmanager/secrets/smtp_password.example`.

**3. Khai báo Cloud VM** (bỏ qua nếu chưa có VM)

```powershell
Copy-Item prometheus\targets\cloud.yml.example prometheus\targets\cloud.yml
notepad prometheus\targets\cloud.yml
```

**4. Kiểm tra cấu hình và khởi chạy**

```powershell
docker compose config --quiet
docker compose up -d
docker compose ps
```

`docker compose ps` phải hiện đủ 6 service: `prometheus`, `node-exporter`, `cadvisor`, `grafana`, `blackbox-exporter`, `alertmanager`.

Xem log khi có lỗi:

```powershell
docker compose logs --tail=30 <ten-service>
```

### Các giao diện

Tất cả cổng chỉ mở trên `127.0.0.1` của máy chạy.

| Dịch vụ | URL | Ghi chú |
|---|---|---|
| Grafana | http://localhost:3000 | Tài khoản `admin`, mật khẩu trong `.env` |
| Prometheus | http://localhost:9090 | Xem `/targets` và `/rules` |
| Alertmanager | http://localhost:9093 | Xem cảnh báo đang gửi |
| cAdvisor | http://localhost:8080 | Metrics Container |
| Node Exporter | http://localhost:9100/metrics | Metrics máy local |
| Blackbox Exporter | http://localhost:9115 | Kết quả Probe |

Lưu ý:

- Mật khẩu Grafana chỉ có tác dụng ở lần tạo volume đầu tiên. Nếu đã chạy Grafana trước đó thì dùng mật khẩu cũ.
- Thiếu `SMTP_USER` thì Alertmanager không khởi động. Thiếu `smtp_password` thì Alertmanager lỗi khi nạp cấu hình. Prometheus và Grafana vẫn chạy bình thường.
- Dừng hệ thống bằng `docker compose down`. **Không thêm `-v`** nếu muốn giữ dữ liệu Prometheus và Grafana.

Hướng dẫn chi tiết cho thành viên (gửi thử email, lệnh hằng ngày, kiểm thử, lỗi thường gặp): xem [`HUONG_DAN_THANH_VIEN.md`](HUONG_DAN_THANH_VIEN.md).

## 11. Cấu trúc Repository

```text
N47-Monitoring/
├── docker-compose.yml
├── .env.example
├── README.md
├── HUONG_DAN_THANH_VIEN.md
├── HUONG_DAN_SUA_TOM_TAT_NGUYEN_LY.md
│
├── prometheus/
│   ├── prometheus.yml
│   ├── rules/
│   │   ├── alert_rules.yml
│   │   └── cloud.rules.yml
│   └── targets/
│       └── cloud.yml.example
│
├── blackbox/
│   └── blackbox.yml
│
├── alertmanager/
│   ├── alertmanager.yml.tmpl
│   └── secrets/
│       └── smtp_password.example
│
├── grafana/
│   ├── provisioning/
│   │   ├── dashboards/
│   │   └── datasources/
│   └── dashboards/            (5 file JSON)
│
├── cloud/
│   ├── README.md
│   └── install_node_exporter.sh
│
├── scripts/
│   ├── measure_detection.py
│   ├── cloud/deploy_exporters.ps1
│   └── cloud_test/            (kịch bản gây tải CPU, RAM, Disk)
│
├── tests/
│   ├── test_cases_cloud.md
│   ├── test_cases_multi_vm.md
│   └── results/
│
├── docs/                      (tài liệu thiết kế, runbook, báo cáo)
└── screenshots/               (ảnh minh chứng kiểm thử)
```

## 12. Tài liệu

| Tài liệu | Nội dung |
|---|---|
| `docs/RUNBOOK.md` | Vận hành và xử lý sự cố |
| `docs/RUNBOOK_CLOUD.md` | Cảnh báo Cloud và giám sát nhiều VM |
| `docs/cloud_monitoring.md` | Giám sát Local và Cloud |
| `docs/multi_vm_design.md` | Thiết kế giám sát nhiều Cloud VM |
| `docs/metrics_catalogue.md` | Danh mục Metrics và PromQL chuẩn hóa |
| `docs/huong dan chay_grafana_dashboards.md` | Mở và vận hành Grafana Dashboard |
| `HUONG_DAN_SUA_TOM_TAT_NGUYEN_LY.md` | Tóm tắt và nguyên lý chạy Local và Cloud |

## 13. Bảo mật và giới hạn

### Bảo mật

- Các cổng dịch vụ chỉ mở trên `127.0.0.1`, không mở ra mạng LAN.
- Không commit `.env`, `alertmanager/secrets/smtp_password`, `prometheus/targets/cloud.yml` và file `.pem`. Các file này đã nằm trong `.gitignore`. Không dùng `git add .`.
- Không lưu mật khẩu hoặc khóa thật trong repository.
- Firewall của Cloud VM chỉ cho phép cổng 22 và 9100 từ IP của máy chạy Prometheus (`<IP>/32`), **không dùng `0.0.0.0/0`**. IP thay đổi khi đổi mạng thì phải cập nhật lại.
- Đổi mật khẩu Grafana mặc định trong `.env`.
- cAdvisor chạy với quyền `privileged` để đọc thông tin Container. Chỉ dùng trong môi trường thử nghiệm.
- Kiểm soát tài nguyên Cloud để tránh phát sinh chi phí ngoài dự kiến.

### Phạm vi PoC

- Không thay thế hệ thống NOC/DCIM chính thức.
- Không giám sát toàn bộ hạ tầng sản xuất của VNPT NET.
- Chưa giám sát thiết bị vật lý Data Center như UPS, HVAC, nhiệt độ và độ ẩm khi chưa có nguồn dữ liệu.
- Không cung cấp dịch vụ giám sát 24/7.
- Không tự động khắc phục sự cố trên hệ thống sản xuất.

## 14. Hướng phát triển

- Mở rộng thêm máy chủ Linux và Windows.
- Bổ sung kênh thông báo khác ngoài email.
- Mở rộng Endpoint Monitoring.
- Chuẩn hóa Runbook xử lý sự cố.
- Tăng cường bảo mật: HTTPS, phân quyền Grafana và giám sát chính hệ thống monitoring.
- Nghiên cứu tích hợp dữ liệu thiết bị Data Center.
- Nghiên cứu Kubernetes Monitoring.

---

**N47-Monitoring | Nhóm 17**
HKDN UTH – VNPT NET