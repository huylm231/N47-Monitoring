# 🚀 N47-Monitoring

### Infrastructure Monitoring & Observability Platform

<p align="center">
  <strong>ĐỒ ÁN N4.7 – HKDN UTH – VNPT NET</strong><br>
  <strong>GROUP 17</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Project-N47--Monitoring-2563EB?style=for-the-badge" alt="Project N47-Monitoring">
  <img src="https://img.shields.io/badge/Category-Infrastructure-0891B2?style=for-the-badge" alt="Infrastructure">
  <img src="https://img.shields.io/badge/Platform-Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white" alt="Docker">
  <img src="https://img.shields.io/badge/Monitoring-Prometheus-E6522C?style=for-the-badge&logo=prometheus&logoColor=white" alt="Prometheus">
  <img src="https://img.shields.io/badge/Visualization-Grafana-F46800?style=for-the-badge&logo=grafana&logoColor=white" alt="Grafana">
</p>

<p align="center">
  <strong>Giám sát tập trung Server · Docker Container · Endpoint · Cloud</strong>
</p>

---

## 📌 1. Giới thiệu dự án

**N47-Monitoring** là dự án xây dựng hệ thống giám sát hạ tầng CNTT tập trung, thuộc đề tài:

**N4.7 – Xây dựng hệ thống giám sát máy chủ, Cloud và trung tâm dữ liệu.**

Dự án được triển khai dưới dạng **Prototype / Proof of Concept (PoC)** trong môi trường thử nghiệm có kiểm soát.

Hệ thống hướng đến việc thu thập dữ liệu tài nguyên, theo dõi trạng thái dịch vụ, trực quan hóa thông tin và phát hiện sự cố thông qua hệ thống cảnh báo.

### 🎯 Mục tiêu

- Giám sát tài nguyên máy chủ: CPU, RAM, Disk, Network và Uptime.
- Theo dõi mức sử dụng tài nguyên Docker Container.
- Kiểm tra trạng thái hoạt động của Endpoint HTTP/HTTPS.
- Tích hợp giám sát máy chủ Cloud thông qua AWS EC2.
- Xây dựng Dashboard giám sát tập trung.
- Thiết lập Alert Rules và đánh giá khả năng phát hiện sự cố.
- Đo lường hiệu quả hệ thống thông qua các chỉ số KPI.

## 🧩 2. Tổng quan hệ thống

| Thành phần | Chức năng | Công nghệ |
|---|---|---|
| Server Monitoring | Giám sát tài nguyên máy chủ | Node Exporter |
| Container Monitoring | Giám sát Docker Container | cAdvisor |
| Endpoint Monitoring | Kiểm tra HTTP/HTTPS | Blackbox Exporter |
| Metrics Collection | Thu thập và lưu trữ dữ liệu | Prometheus |
| Visualization | Dashboard và biểu đồ | Grafana |
| Alerting | Phát hiện và định tuyến cảnh báo | Prometheus Rules, Alertmanager |
| Cloud Monitoring | Giám sát Cloud VM | AWS EC2, Node Exporter |

## 🏗️ 3. Kiến trúc hệ thống

### 3.1. Overall Architecture

```mermaid
flowchart TB
    subgraph TARGET["MONITORING TARGETS"]
        HOST["Local Server"]
        DOCKER["Docker Containers"]
        ENDPOINT["HTTP / HTTPS Endpoints"]
        CLOUD["AWS EC2 - Linux VM"]

        NODE["Node Exporter"]
        CAD["cAdvisor"]
        BLACKBOX["Blackbox Exporter"]
        CLOUDNODE["Node Exporter"]

        HOST --> NODE
        DOCKER --> CAD
        ENDPOINT --> BLACKBOX
        CLOUD --> CLOUDNODE
    end

    subgraph CORE["MONITORING CORE"]
        PROM["Prometheus"]
        TSDB[("Metrics Storage")]
        RULES["Alert Rules"]

        PROM --> TSDB
        PROM --> RULES
    end

    subgraph OUTPUT["VISUALIZATION AND ALERTING"]
        GRAFANA["Grafana Dashboard"]
        AM["Alertmanager"]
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

### 3.2. Data Flow

```mermaid
flowchart LR
    A["Monitoring Targets"] --> B["Exporters"]
    B --> C["Prometheus"]
    C --> D[("Time Series Database")]
    D --> E["Grafana"]
    C --> F["Alert Rules"]
    F --> G["Alertmanager"]

    style A fill:#DBEAFE,stroke:#2563EB,color:#1E40AF
    style B fill:#E0F2FE,stroke:#0284C7,color:#075985
    style C fill:#FEE2E2,stroke:#DC2626,color:#991B1B
    style D fill:#FEF3C7,stroke:#D97706,color:#92400E
    style E fill:#FFEDD5,stroke:#EA580C,color:#9A3412
    style F fill:#F3E8FF,stroke:#9333EA,color:#6B21A8
    style G fill:#DCFCE7,stroke:#16A34A,color:#166534
```

### 3.3. Nguyên lý hoạt động

1. Exporter thu thập dữ liệu từ các đối tượng cần giám sát.
2. Prometheus định kỳ Scrape Metrics từ các Exporter.
3. Metrics được lưu trữ dưới dạng Time Series.
4. Grafana truy vấn Prometheus để hiển thị Dashboard.
5. Prometheus đánh giá các điều kiện cảnh báo.
6. Alertmanager tiếp nhận và định tuyến cảnh báo khi được cấu hình tích hợp.

## 🛠️ 4. Công nghệ sử dụng

<p align="center">
  <img src="https://skillicons.dev/icons?i=docker,prometheus,grafana,aws,git,github,linux" alt="Technology stack">
</p>

| Công nghệ | Phiên bản / Thành phần | Vai trò |
|---|---|---|
| Docker Desktop | Theo môi trường | Container Runtime |
| Docker Compose | Compose Plugin | Triển khai hệ thống |
| Prometheus | v3.5.0 | Metrics Collection |
| Node Exporter | v1.9.1 | Server Monitoring |
| cAdvisor | v0.49.1 | Container Monitoring |
| Grafana | v12.1.0 | Visualization |
| Blackbox Exporter | Theo cấu hình Image | Endpoint Monitoring |
| Alertmanager | Theo cấu hình triển khai | Alert Management |
| AWS EC2 | Đang triển khai tích hợp | Cloud Infrastructure |
| Git / GitHub | - | Version Control |

## 📊 5. Các chức năng chính

### 5.1. Server Monitoring

Sử dụng Node Exporter để thu thập thông tin tài nguyên máy chủ:

- CPU Usage và CPU Load.
- Memory Usage và Memory Available.
- Disk Usage và Disk Available.
- Network Receive / Transmit.
- System Uptime.
- Target Availability.

### 5.2. Docker Container Monitoring

Sử dụng cAdvisor để thu thập dữ liệu tài nguyên Docker Container:

- Container CPU Usage.
- Container Memory Usage.
- Container Memory Working Set.
- Container Network.
- Container Availability.

### 5.3. Endpoint Monitoring

Sử dụng Blackbox Exporter để kiểm tra khả năng phản hồi của các Endpoint HTTP/HTTPS.

| Metric | Ý nghĩa |
|---|---|
| `probe_success` | Trạng thái kiểm tra Endpoint: 1 thành công, 0 thất bại |
| `probe_duration_seconds` | Thời gian thực hiện Probe |
| `probe_http_status_code` | HTTP Status Code nhận được |

### 5.4. Cloud Monitoring

AWS EC2 đang được triển khai tích hợp với hệ thống Monitoring.

Các mục tiêu:

- Giám sát Cloud Linux VM.
- Thu thập CPU, RAM, Disk và Network.
- Kết nối Node Exporter với Prometheus.
- Hiển thị dữ liệu Cloud trên Grafana.
- Phát hiện Cloud Target mất kết nối.

Cloud Monitoring chỉ được xác nhận hoàn thành sau khi EC2 kết nối thành công và Prometheus thu thập được Metrics thực tế.

### 5.5. Alerting

Các nhóm cảnh báo được xây dựng hoặc đang hoàn thiện:

- CPU vượt ngưỡng.
- Disk khả dụng thấp.
- Node Exporter mất kết nối.
- Endpoint không phản hồi.
- Cloud Target mất kết nối.
- Tài nguyên Cloud vượt ngưỡng.


## 📈 6. Dashboard & Visualization

Hệ thống sử dụng Grafana để hiển thị dữ liệu giám sát theo từng nhóm.

| Dashboard | Nội dung |
|---|---|
| System Overview | Tổng quan trạng thái hệ thống |
| Docker Container Overview | CPU, RAM và Network Container |
| Service Health Status | Trạng thái Endpoint và dịch vụ |
| Cloud Monitoring | Tài nguyên AWS EC2 sau khi tích hợp |
| Fleet Overview | Tổng quan nhiều máy (Local + Cloud VM)|

## 👥 7. Thành viên thực hiện

**Nhóm 17 – HKDN UTH – VNPT NET**

| STT | Thành viên | Vai trò | Phụ trách |
|---|---|---|---|
| 01 | Lê Minh Huy | Project Leader | Quản lý dự án, tích hợp hệ thống, tài liệu |
| 02 | Trần Phước Lộc | Infrastructure | Docker, hạ tầng và AWS Cloud |
| 03 | Nguyễn Thị Anh Thư | Metrics | Prometheus và thu thập Metrics |
| 04 | Trương Tấn An | Dashboard | Grafana và trực quan hóa |
| 05 | Nguyễn Hoàng Tuấn | Alerting | Alert Rules và mô phỏng sự cố |
| 06 | Dương Bích Tuyền | Testing | Test Plan và đánh giá KPI |

## 🚧 8. Tiến độ dự án – Roadmap 18 tuần

Dự án **N47-Monitoring** được triển khai trong 18 tuần, từ giai đoạn khởi động, phân tích yêu cầu, thiết kế kiến trúc đến xây dựng hệ thống, tích hợp Cloud, kiểm thử và hoàn thiện báo cáo.

### 8.1. Kế hoạch triển khai

| Giai đoạn | Tuần | Nội dung chính | Sản phẩm bàn giao |
|---|:---:|---|---|
| **1. Khởi động dự án** | 1–2 | Xác định đề tài, mục tiêu, phạm vi, phân công thành viên và thống nhất định hướng với giảng viên/mentor. | Project Scope, danh sách thành viên, kế hoạch dự án |
| **2. Phân tích và thiết kế** | 3–4 | Khảo sát yêu cầu, xác định Metrics, thiết kế kiến trúc, Data Flow và mô hình giám sát. | SRS, Architecture Diagram, Technical Design |
| **3. Xây dựng môi trường** | 5–6 | Cài đặt Docker Desktop, Docker Compose, tạo cấu trúc Repository và triển khai các dịch vụ nền tảng. | Docker Compose Environment, GitHub Repository |
| **4. Triển khai Monitoring Core** | 7–8 | Cấu hình Prometheus, Node Exporter, Scrape Targets và kiểm tra dữ liệu Metrics. | Prometheus Configuration, Server Metrics |
| **5. Container Monitoring** | 9–10 | Tích hợp cAdvisor, thu thập CPU, RAM, Network và kiểm tra dữ liệu Container. | Container Metrics, kết quả kiểm thử |
| **6. Dashboard & Visualization** | 11–12 | Cấu hình Grafana, kết nối Prometheus, xây dựng Dashboard tổng quan và Dashboard Container. | System Overview, Docker Container Overview |
| **7. Endpoint Monitoring & Alerting** | 13–14 | Tích hợp Blackbox Exporter, xây dựng Alert Rules, mô phỏng sự cố và kiểm tra Alertmanager. | Endpoint Monitoring, Alert Rules, kết quả mô phỏng |
| **8. Cloud Integration** | 15–16 | Triển khai AWS EC2, cài đặt Node Exporter trên Cloud VM, kết nối Prometheus và xây dựng Cloud Dashboard. | AWS EC2 Integration, Cloud Metrics, Cloud Dashboard |
| **9. Testing & KPI** | 17 | Kiểm thử tổng thể, đánh giá Detection Latency, Scrape Success Rate và các KPI đã thống nhất. | Test Plan, Test Results, KPI Evaluation |
| **10. Hoàn thiện dự án** | 18 | Rà soát hệ thống, sửa lỗi, hoàn thiện tài liệu, README, báo cáo và chuẩn bị trình bày. | Final Report, README, Demo và tài liệu bàn giao |

### 8.2. Timeline tổng quan

```mermaid
flowchart TB
    A["Tuần 1–2<br/>Khởi động dự án"] --> B["Tuần 3–4<br/>Phân tích và thiết kế"]
    B --> C["Tuần 5–6<br/>Xây dựng môi trường"]
    C --> D["Tuần 7–8<br/>Monitoring Core"]
    D --> E["Tuần 9–10<br/>Container Monitoring"]
    E --> F["Tuần 11–12<br/>Dashboard & Visualization"]
    F --> G["Tuần 13–14<br/>Endpoint Monitoring & Alerting"]
    G --> H["Tuần 15–16<br/>Cloud Integration"]
    H --> I["Tuần 17<br/>Testing & KPI"]
    I --> J["Tuần 18<br/>Hoàn thiện dự án"]

    style A fill:#DBEAFE,stroke:#2563EB,color:#1E3A8A
    style B fill:#DBEAFE,stroke:#2563EB,color:#1E3A8A
    style C fill:#E0F2FE,stroke:#0284C7,color:#075985
    style D fill:#DCFCE7,stroke:#16A34A,color:#166534
    style E fill:#DCFCE7,stroke:#16A34A,color:#166534
    style F fill:#FEF3C7,stroke:#D97706,color:#92400E
    style G fill:#FEF3C7,stroke:#D97706,color:#92400E
    style H fill:#F3E8FF,stroke:#9333EA,color:#6B21A8
    style I fill:#FFEDD5,stroke:#EA580C,color:#9A3412
    style J fill:#E2E8F0,stroke:#64748B,color:#334155
```

> **Lưu ý:** Đây là kế hoạch triển khai dự kiến trong 18 tuần. Tiến độ thực tế của từng hạng mục sẽ được cập nhật riêng trong báo cáo tuần và các tài liệu quản lý dự án.

## 🧪 9. Kiểm thử & đánh giá

Các kịch bản kiểm thử chính:

| STT | Kịch bản | Kết quả mong đợi |
|---|---|---|
| 01 | CPU sử dụng cao | Dashboard phản ánh CPU tăng |
| 02 | RAM sử dụng tăng | Metrics RAM thay đổi |
| 03 | Disk gần đầy | Disk Usage tăng |
| 04 | Dừng Node Exporter | Target chuyển DOWN |
| 05 | Dừng Container | Trạng thái Container thay đổi |
| 06 | Tạo tải Container | Metrics Container tăng |
| 07 | Endpoint không phản hồi | `probe_success = 0` |
| 08 | Khôi phục Endpoint | `probe_success = 1` |
| 09 | Cloud mất kết nối | Cloud Target chuyển DOWN |
| 10 | Kích hoạt Alert Rule | Alert chuyển trạng thái |

### KPI đánh giá

- **Scrape Success Rate:** Tỷ lệ thu thập Metrics thành công.
- **Detection Latency:** Thời gian phát hiện sự cố.
- **Detection Rate:** Tỷ lệ sự cố được phát hiện.
- **False Positive Rate:** Tỷ lệ cảnh báo sai.
- **Alert Delivery Time:** Thời gian nhận thông báo.
- **Recovery Verification:** Khả năng xác nhận hệ thống khôi phục.

Kết quả KPI được cập nhật dựa trên dữ liệu kiểm thử thực tế.

## ⚙️ 10. Cài đặt & chạy hệ thống

### Yêu cầu

- Windows 10/11.
- Docker Desktop.
- Docker Compose Plugin.
- Git.
- Trình duyệt web.

### Clone Repository

```bash
git clone https://github.com/huylm231/N47-Monitoring.git
cd N47-Monitoring
```

### Kiểm tra cấu hình

```bash
docker compose config
```

### Khởi chạy

```bash
docker compose up -d
```

### Kiểm tra Container

```bash
docker compose ps
```

### Xem Logs

```bash
docker compose logs -f
```

### Các giao diện

| Dịch vụ | URL |
|---|---|
| Grafana | [http://localhost:3000](http://localhost:3000) |
| Prometheus | [http://localhost:9090](http://localhost:9090) |
| cAdvisor | [http://localhost:8080](http://localhost:8080) |
| Node Exporter | [http://localhost:9100/metrics](http://localhost:9100/metrics) |
| Blackbox Exporter | [http://localhost:9115](http://localhost:9115) |

Thông tin đăng nhập Grafana phụ thuộc vào cấu hình thực tế trong Docker Compose hoặc biến môi trường.

## 📁 11. Cấu trúc Repository

```text
N47-Monitoring/
│
├── docker-compose.yml
├── README.md
│
├── prometheus/
│   ├── prometheus.yml
│   └── rules/
│
├── blackbox/
│   └── blackbox.yml
│
├── grafana/
│   ├── provisioning/
│   └── dashboards/
│
├── alertmanager/
│   ├──alertmanager.yml.tmpl
│   └── secrets/
│
├── docs/
│   ├── architecture/
│   ├── cloud/
│   ├── dashboard/
│   ├── runbook/
│   └── reports/
│
├── tests/
│   ├── test_plan.md
│   ├── test_cases.md
│   └── results/
│
└── screenshots/
    ├── grafana/
    ├── prometheus/
    └── alerts/
```

*Cấu trúc minh họa. Tên file và thư mục cần được đối chiếu với repository thực tế.*

## 🔐 12. Bảo mật & giới hạn

### Bảo mật

- Không commit AWS Access Key, Secret Key hoặc Private Key.
- Không lưu mật khẩu thật trong repository.
- Không mở cổng Node Exporter `9100` cho toàn bộ Internet.
- Kiểm soát Security Group và quyền truy cập AWS.
- Kiểm soát tài nguyên Cloud để tránh phát sinh chi phí ngoài dự kiến.

### Phạm vi PoC

- Không thay thế hệ thống NOC/DCIM chính thức.
- Không giám sát toàn bộ hạ tầng sản xuất VNPT NET.
- Chưa giám sát thiết bị vật lý Data Center như UPS, HVAC, nhiệt độ và độ ẩm khi chưa có nguồn dữ liệu.
- Không cung cấp dịch vụ giám sát 24/7.
- Không tự động khắc phục sự cố trên hệ thống sản xuất.

## 🔭 13. Hướng phát triển

- Hoàn thiện AWS EC2 Integration.
- Hoàn thiện Dashboard Cloud.
- Kiểm thử Alertmanager và cơ chế gửi thông báo.
- Mở rộng Endpoint Monitoring.
- Chuẩn hóa Runbook xử lý sự cố.
- Hoàn thiện Test Plan và KPI.
- Nghiên cứu tích hợp dữ liệu thiết bị Data Center.
- Nghiên cứu Kubernetes Monitoring.

---

<p align="center">
  <strong>N47-Monitoring | Group 17</strong><br>
  HKDN UTH – VNPT NET<br>
  <em>Infrastructure Monitoring & Observability</em>
</p>
