#!/bin/bash
# Bug #2 diagnostic — proves the build/runtime Python version split.
# Runs at app-start time, inside the runtime container.

set +e  # don't bail on first error — we want to see every failure mode

echo "=============================================="
echo "=== BUG-2 DIAGNOSTIC :: STARTED $(date -u) ==="
echo "=============================================="

echo ""
echo "--- [1] embr.yaml requested platformVersion: 3.12 ---"

echo ""
echo "--- [2] /output/ directory listing ---"
ls -la /output/ 2>&1 | head -30

echo ""
echo "--- [3] /output/pythonenv*/ subdirectories ---"
ls -ld /output/pythonenv* 2>&1

echo ""
echo "--- [4] /output/pythonenv3.12/bin/ contents ---"
ls -la /output/pythonenv3.12/bin/ 2>&1 | head -20

echo ""
echo "--- [5] Symlink target of /output/pythonenv3.12/bin/python ---"
ls -la /output/pythonenv3.12/bin/python 2>&1
readlink -f /output/pythonenv3.12/bin/python 2>&1
echo "Does it actually exist?"
test -x /output/pythonenv3.12/bin/python && echo "YES, executable" || echo "NO, broken or missing"

echo ""
echo "--- [6] Try running /output/pythonenv3.12/bin/python --version (what #840 docs say to use) ---"
/output/pythonenv3.12/bin/python --version 2>&1
echo "Exit code from above: $?"

echo ""
echo "--- [7] Runtime python on PATH ---"
which python python3 2>&1
python --version 2>&1
python3 --version 2>&1

echo ""
echo "--- [8] sys.version / sys.executable / sys.prefix (proves what user actually got) ---"
python3 -c "import sys; print('version:', sys.version); print('executable:', sys.executable); print('prefix:', sys.prefix); print('base_prefix:', sys.base_prefix)" 2>&1

echo ""
echo "--- [9] lib/python*/site-packages subtrees under each pythonenv* ---"
find /output -maxdepth 4 -type d -name 'site-packages' 2>&1

echo ""
echo "--- [10] sample C-extension wheel ABI check ---"
echo "If a 3.12-built wheel landed in pythonenv3.12/lib/python3.12/site-packages,"
echo "is it findable from the 3.14 runtime?"
find /output -name '*.cpython-312*.so' 2>&1 | head -5
find /output -name '*.cpython-314*.so' 2>&1 | head -5

echo ""
echo "=============================================="
echo "=== BUG-2 DIAGNOSTIC :: COMPLETE ============="
echo "=============================================="

# Start a minimal healthcheck server so the deploy stays up and we can re-read logs.
# Don't use the venv path on purpose — if [6] above showed it's broken, this is our fallback.
exec python3 -c "
from http.server import HTTPServer, BaseHTTPRequestHandler
class H(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.end_headers(); self.wfile.write(b'ok')
    def log_message(self, *a): pass
print('[diag] healthcheck server listening on :8080', flush=True)
HTTPServer(('0.0.0.0', 8080), H).serve_forever()
"
