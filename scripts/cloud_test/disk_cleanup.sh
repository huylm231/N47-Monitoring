#!/bin/sh
# S11 – Dọn dẹp: xóa file thử nghiệm, tháo mount, xóa image. Chạy bằng sudo.
MNT=/mnt/n47lab; IMG=/opt/n47lab.img
rm -f "$MNT"/n47_fill_*.bin 2>/dev/null
umount "$MNT" 2>/dev/null && echo "umount ok"
rm -f "$IMG" && rmdir "$MNT" 2>/dev/null
echo "Đã dọn dẹp. T4=$(date -u +%FT%TZ)"
