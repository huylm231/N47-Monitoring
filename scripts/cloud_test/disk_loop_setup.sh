#!/bin/sh
# S11 – Tạo FILESYSTEM RIÊNG (loop 512MB) để mô phỏng đĩa gần đầy. Không đụng tới đĩa gốc.
# Chạy bằng sudo trên Cloud VM. Dùng: sudo ./disk_loop_setup.sh
set -e
IMG=/opt/n47lab.img; MNT=/mnt/n47lab; SIZE_MB=512
[ "$(id -u)" -eq 0 ] || { echo "Cần sudo"; exit 1; }
FREE=$(df -Pm /opt | awk 'NR==2{print $4}')
[ "$FREE" -gt $((SIZE_MB*2)) ] || { echo "Không đủ chỗ trống ($FREE MB)"; exit 1; }
dd if=/dev/zero of="$IMG" bs=1M count="$SIZE_MB" status=none
mkfs.ext4 -q -m 0 "$IMG"          # -m 0: không dành reserved blocks, để avail% chính xác
mkdir -p "$MNT"
mount -o loop "$IMG" "$MNT"
df -h "$MNT"
echo "OK. Đĩa thử nghiệm: $MNT (ext4, loop). Prometheus sẽ thấy với fstype=ext4."
