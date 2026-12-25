#!/bin/sh
# S11 – Dọn dẹp: xóa file thử nghiệm, tháo mount, xóa image. Chạy bằng sudo.
MNT=/mnt/n47lab; IMG=/opt/n47lab.img
rm -f "$MNT"/n47_fill_*.bin 2>/dev/null
if mountpoint -q "$MNT"; then
  umount "$MNT" && echo "umount ok" || { echo "umount lỗi (thiết bị bận?), dừng"; exit 1; }
fi
rm -f "$IMG" && rmdir "$MNT" 2>/dev/null
echo "Đã dọn dẹp. T4=$(date -u +%FT%TZ)"
