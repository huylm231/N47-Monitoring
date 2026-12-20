# Test case – Cloud (bổ sung cho Test Plan)

Quy ước: ghi T0 (bắt đầu gây lỗi), T1 (alert FIRING, lấy bằng `scripts/measure_detection.py`),
T4 (hồi phục). T_detect = T1 − T0. Lưu ảnh vào `screenshots/` và log vào `tests/results/`.
`<VM_IP>` là public IP Cloud VM. `<instance>` = `<VM_IP>:9100`.

## Điều kiện tiên quyết (kiểm tra trước mỗi kịch bản)
| Mã | Kiểm tra | Cách làm | Kết quả mong đợi |
|---|---|---|---|
| C-00a | Target Cloud UP | http://localhost:9090/targets | `node-exporter` có 2 target UP |
| C-00b | Có nhãn env | Query `up{env="cloud"}` | Ra 1 series, giá trị 1 |
| C-00c | Dashboard thấy Cloud | Grafana → System Overview → chọn Instance = VM | CPU/RAM/Disk/Network/Uptime có dữ liệu |
| C-00d | Rule đã nạp | http://localhost:9090/rules | 	Đủ 10 rule, không lỗi |

## S08 – Cloud VM / Node Exporter mất kết nối
| Mục | Nội dung |
|---|---|
| Tạo lỗi | Trên VM: `sudo systemctl stop node_exporter` |
| Alert mong đợi | `NodeExporterDown` (for: 1m) |
| Đo | `python scripts/measure_detection.py --alert NodeExporterDown --instance <instance>` |
| Hồi phục | `sudo systemctl start node_exporter`, T4 = lúc `up{env="cloud"}` = 1 |
| Ghi chú | Có thể thay bằng chặn firewall để mô phỏng đứt đường mạng. Ghi rõ cách gây lỗi, vì `up == 0` không phân biệt VM chết với mạng đứt |
| Kết quả | [ ] Đạt  [ ] Không đạt   T0=…  T1=…  T4=… |

## S09 – CPU Cloud cao
| Mục | Nội dung |
|---|---|
| Tạo lỗi | Trên VM: `./scripts/cloud_test/cpu_load.sh` (mặc định 900 giây) |
| Alert mong đợi | `HostHighCpuUsage` (>80%, 1m); `HostCPUHighCritical` (>90%, 5m) |
| Đo | `python scripts/measure_detection.py --alert HostHighCpuUsage --instance <instance>` |
| Hồi phục | Script tự dừng, hoặc Ctrl+C; T4 = lúc CPU về bình thường |
| Kết quả | [ ] Đạt  [ ] Không đạt   T0=…  T1=…  T4=… |

## S10 – RAM Cloud cao
| Mục | Nội dung |
|---|---|
| Tạo lỗi | Xem RAM VM: `free -m`. Chạy `./scripts/cloud_test/ram_load.sh <MB> 300` với MB sao cho RAM dùng > 85% (mức Critical 95% sát nguy cơ OOM, chỉ thử khi VM đủ RAM) (script từ chối nếu quá nguy hiểm) |
| Alert mong đợi | `HostMemoryHighWarning` (>85%, 2m); `HostMemoryHighCritical` (>95%, 5m) |
| Hồi phục | Script tự dừng sau số giây đã đặt |
| Kết quả | [ ] Đạt  [ ] Không đạt   T0=…  T1=…  T4=… |

## S11 – Disk Cloud gần đầy
| Mục | Nội dung |
|---|---|
| Chuẩn bị | `sudo ./scripts/cloud_test/disk_loop_setup.sh` (tạo đĩa loop 512MB riêng, KHÔNG đụng đĩa gốc) |
| Tạo lỗi | `sudo ./scripts/cloud_test/disk_fill.sh 88` (còn trống 12% → rule <15%); sau đó `sudo ./scripts/cloud_test/disk_fill.sh 95` (còn trống 5% → rule <10%) |
| Alert mong đợi | `HostOutOfDiskSpace` (<15%, 1m); `HostDiskLowCritical` (<10%, 2m), device là `/dev/loopN` |
| Hồi phục | `sudo ./scripts/cloud_test/disk_cleanup.sh` |
| Kết quả | [ ] Đạt  [ ] Không đạt   T0=…  T1=…  T4=… |

## Bảng tổng hợp
| Mã | Môi trường | Alert | T0 | T1 | T_detect | T4 | Đạt? |
|---|---|---|---|---|---|---|---|
| S08 | cloud | NodeExporterDown | | | | | |
| S09 | cloud | HostHighCpuUsage | | | | | |
| S10 | cloud | HostMemoryHighWarning | | | | | |
| S11 | cloud | HostOutOfDiskSpace | | | | | |

Không đánh dấu "Đạt" khi chưa có ảnh/log chứng minh.
