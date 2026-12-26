#!/bin/sh
# S11 – Ghi dữ liệu vào đĩa thử nghiệm /mnt/n47lab cho tới khi ĐÃ DÙNG >= PERCENT %.
# Dùng: sudo ./disk_fill.sh <PERCENT>   (ví dụ 88 -> còn trống 12% -> kích hoạt rule < 15%)
#       sudo ./disk_fill.sh 95          (còn trống 5% -> kích hoạt rule < 10%)
set -e
MNT=/mnt/n47lab; PCT=${1:?Cần PERCENT (1-98)}
[ "$PCT" -le 98 ] || { echo "Giới hạn 98%"; exit 1; }
mountpoint -q "$MNT" || { echo "$MNT chưa mount. Chạy disk_loop_setup.sh trước."; exit 1; }
TOTAL=$(df -Pk "$MNT" | awk 'NR==2{print $2}')
USED=$(df -Pk "$MNT" | awk 'NR==2{print $3}')
NEED=$(( TOTAL * PCT / 100 - USED ))
[ "$NEED" -gt 0 ] || { echo "Đã đạt >= $PCT%"; exit 0; }
echo "T0=$(date -u +%FT%TZ) ghi thêm ${NEED}KB vào $MNT"
fallocate -l "${NEED}K" "$MNT/n47_fill_$(date +%s).bin"
df -h "$MNT"
