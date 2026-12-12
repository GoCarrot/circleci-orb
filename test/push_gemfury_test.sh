#!/bin/bash
set -eo pipefail
# Runs src/scripts/push_gemfury.sh against a local HTTP server. Never touches Gemfury.

cd "$(dirname "${BASH_SOURCE[0]}")/.."
script="$PWD/src/scripts/push_gemfury.sh"

root="$(mktemp -d)"
server_pid=""
cleanup() {
  if [ -n "$server_pid" ]; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
  fi
  rm -rf "$root"
}
trap cleanup EXIT

failures=0
assert() {
  local desc="$1" ok="$2"
  if [ "$ok" = "1" ]; then
    echo "PASS: $desc"
  else
    echo "FAIL: $desc"
    failures=$((failures + 1))
  fi
}

# POST /ok -> 200 and the request body saved to upload.bin; /redirect -> 302; any other POST -> 500.
# Every request is appended to requests.log.
cat > "$root/server.py" <<'PY'
import http.server, sys

root = sys.argv[1]

class Handler(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        with open(f"{root}/requests.log", "a") as log:
            log.write(f"POST {self.path}\n")
        if self.path == "/redirect":
            self.send_response(302)
            self.send_header("Location", "/ok")
            self.end_headers()
        elif self.path == "/ok":
            with open(f"{root}/upload.bin", "wb") as out:
                out.write(body)
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"uploaded")
        else:
            self.send_response(500)
            self.end_headers()
            self.wfile.write(b"boom")

    def log_message(self, *args):
        pass

server = http.server.HTTPServer(("127.0.0.1", 0), Handler)
print(server.server_address[1], flush=True)
server.serve_forever()
PY
python3 -I "$root/server.py" "$root" > "$root/port" &
server_pid=$!
for _ in $(seq 50); do [ -s "$root/port" ] && break; sleep 0.1; done
port="$(cat "$root/port")"
touch "$root/requests.log"

printf 'not really a gem' > "$root/release.gem"

# CircleCI runs a step's command as a string, not as a file, so run it that way.
push() {
  PACKAGE="$1" GEMFURY_PUSH_ENDPOINT="$2" bash -eo pipefail -c "$(cat "$script")" 2>&1
}

status=0
push "$root/release.gem" "http://127.0.0.1:$port/fail" > "$root/out" || status=$?
# curl exit 22 is "HTTP error" under --fail-with-body. Require it, and that the server saw the
# POST, so a missing endpoint (curl exit 3) can't pass.
assert "a 500 from the server fails the step with curl's HTTP error (exit 22)" \
  "$([ "$status" -eq 22 ] && grep -q 'POST /fail' "$root/requests.log" && echo 1 || echo 0)"

status=0
push "$root/release.gem" "http://127.0.0.1:$port/redirect" > "$root/out" || status=$?
assert "a 302 fails the step, since nothing was uploaded" \
  "$([ "$status" -ne 0 ] && grep -q 'HTTP 302' "$root/out" && echo 1 || echo 0)"

status=0
push "$root/release.gem" "http://127.0.0.1:$port/ok" > "$root/out" || status=$?
assert "a 200 passes and sends the file as the package field" \
  "$([ "$status" -eq 0 ] && grep -q 'name="package"' "$root/upload.bin" && grep -q 'not really a gem' "$root/upload.bin" && echo 1 || echo 0)"

requests_before="$(wc -l < "$root/requests.log")"
status=0
push "$root/release.gem" "" > "$root/out" || status=$?
assert "an empty endpoint fails and says so" \
  "$([ "$status" -ne 0 ] && grep -q GEMFURY_PUSH_ENDPOINT "$root/out" && echo 1 || echo 0)"

status=0
push "" "http://127.0.0.1:$port/ok" > "$root/out" || status=$?
assert "an empty package fails and says so" \
  "$([ "$status" -ne 0 ] && grep -q PACKAGE "$root/out" && echo 1 || echo 0)"

assert "the failed inputs sent no request" \
  "$([ "$(wc -l < "$root/requests.log")" -eq "$requests_before" ] && echo 1 || echo 0)"

if [ "$failures" -gt 0 ]; then
  echo "$failures failure(s)"
  exit 1
fi

echo "All tests passed"
