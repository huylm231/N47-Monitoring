#!/usr/bin/env bash
# Chạy TRÊN CLOUD VM (Ubuntu/Debian/Amazon Linux, có systemd).
# Cài Node Exporter dạng dịch vụ systemd, lắng nghe cổng 9100.
# Dùng:  chmod +x install_node_exporter.sh && sudo ./install_node_exporter.sh
set -euo pipefail

VER="${NODE_EXPORTER_VERSION:-1.9.1}"   # trùng phiên bản local (v1.9.1)
case "$(uname -m)" in
  x86_64)  ARCH=amd64 ;;
  aarch64) ARCH=arm64 ;;
  *) echo "Kiến trúc không hỗ trợ: $(uname -m)"; exit 1 ;;
esac

if [ "$(id -u)" -ne 0 ]; then echo "Cần chạy bằng sudo"; exit 1; fi

cd /tmp
FILE="node_exporter-${VER}.linux-${ARCH}.tar.gz"
curl -fsSLO "https://github.com/prometheus/node_exporter/releases/download/v${VER}/${FILE}"
tar xzf "${FILE}"
install -m 0755 "node_exporter-${VER}.linux-${ARCH}/node_exporter" /usr/local/bin/node_exporter

id node_exporter &>/dev/null || useradd --no-create-home --shell /usr/sbin/nologin node_exporter

cat > /etc/systemd/system/node_exporter.service <<'UNIT'
[Unit]
Description=Prometheus Node Exporter
After=network-online.target
Wants=network-online.target

[Service]
User=node_exporter
ExecStart=/usr/local/bin/node_exporter --web.listen-address=:9100
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT

systemctl daemon-reload
systemctl enable --now node_exporter
sleep 2
systemctl --no-pager --lines=3 status node_exporter || true
echo "---- Kiểm tra cục bộ ----"
curl -s localhost:9100/metrics | head -n 3
echo "OK. Nhớ mở cổng 9100/TCP trong firewall CHỈ cho IP của máy chạy Prometheus."
