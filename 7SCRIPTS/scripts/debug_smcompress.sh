#!/bin/bash
# Wrap smcompress.sh to add debugging

export PS4='+ ${BASH_SOURCE}:${LINENO}: ${FUNCNAME[0]:+${FUNCNAME[0]}(): }'

# Run with tracing, capture to file, show last 100 lines when killed
exec 3>&1
bash -x /var/www/3src/src/vendor/4liod/smcompress.sh "$@" 2>&1 | tee /tmp/smcompress_debug.log 1>&3 &
PID=$!

echo "Tracing PID: $PID (log: /tmp/smcompress_debug.log)"
echo "Press Ctrl+C when loop starts..."

trap 'kill $PID 2>/dev/null; echo ""; echo "=== Last 100 lines before loop ==="; tail -100 /tmp/smcompress_debug.log | grep -B50 "parent=CONTEXT_VALIDATION" | tail -60; exit' INT

wait $PID
