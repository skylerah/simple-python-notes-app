#!/bin/bash
set +e
TAG="${EMBR_DEPLOYMENT_ID:-unknown}"
echo "[flaky-startup ${TAG}] starting at $(date -u)"
echo "[flaky-startup ${TAG}] PID=$$, PPID=$PPID"
echo "[flaky-startup ${TAG}] ports in use BEFORE bind:"
ss -ltnp 2>&1 | grep -E ':8080|LISTEN' | head -10

python -c "
import socket, sys, time, os
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
try:
    s.bind(('0.0.0.0', 8080))
    s.listen(8)
    print(f'[flaky-startup {os.environ.get(\"EMBR_DEPLOYMENT_ID\",\"?\")}] BOUND :8080 successfully', flush=True)
except OSError as e:
    print(f'[flaky-startup {os.environ.get(\"EMBR_DEPLOYMENT_ID\",\"?\")}] BIND FAILED: {e}', flush=True)
    sys.exit(98)
time.sleep(12)
print(f'[flaky-startup {os.environ.get(\"EMBR_DEPLOYMENT_ID\",\"?\")}] exiting non-zero now', flush=True)
sys.exit(1)
"
EXITCODE=$?
echo "[flaky-startup ${TAG}] python exited ${EXITCODE} at $(date -u); supervisor will restart"
sleep 1
exit $EXITCODE
