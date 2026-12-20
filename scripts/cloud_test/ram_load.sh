#!/bin/sh
# S10 – Chiếm RAM có giới hạn (cần python3 trên VM).
# Dùng: ./ram_load.sh <MB> [SECONDS=300]
# An toàn: từ chối nếu MB > MemAvailable - 150MB (tránh OOM làm treo VM).
MB=${1:?Cần số MB}; D=${2:-300}
AVAIL=$(awk '/MemAvailable/ {print int($2/1024)}' /proc/meminfo)
MAX=$(( AVAIL - ${RESERVE:-150} ))
if [ "$MB" -gt "$MAX" ]; then echo "Từ chối: $MB MB > $MAX MB (MemAvailable=$AVAIL MB)"; exit 1; fi
echo "T0=$(date -u +%FT%TZ) allocate=${MB}MB duration=${D}s (MemAvailable trước: ${AVAIL}MB)"
python3 - "$MB" "$D" <<'PY'
import sys, time
mb, d = int(sys.argv[1]), int(sys.argv[2])
buf = bytearray(mb * 1024 * 1024)
for i in range(0, len(buf), 4096): buf[i] = 1   # chạm từng page để chiếm RAM thật
time.sleep(d)
PY
echo "DONE=$(date -u +%FT%TZ)"
