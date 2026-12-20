#!/bin/sh
# S09 – Tạo tải CPU có giới hạn thời gian (chạy TRÊN Cloud VM hoặc trong container).
# Dùng: ./cpu_load.sh [WORKERS] [SECONDS]
# Mặc định: số worker = số core, 900 giây (15 phút, đủ vượt for: 5m của HostCPUHighCritical).
W=${1:-$(nproc)}; D=${2:-900}
echo "T0=$(date -u +%FT%TZ) workers=$W duration=${D}s  (Ctrl+C để dừng sớm)"
pids=""; i=0
while [ "$i" -lt "$W" ]; do
  ( end=$(( $(date +%s) + D )); while [ "$(date +%s)" -lt "$end" ]; do :; done ) &
  pids="$pids $!"; i=$((i+1))
done
trap 'kill $pids 2>/dev/null; echo "Đã dừng"; exit 0' INT TERM
wait
echo "DONE=$(date -u +%FT%TZ)"
