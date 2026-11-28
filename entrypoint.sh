#!/bin/sh
# hello-client is the multi-service E2E workload. It calls the hello-copilot
# backend three ways and logs every result to stdout:
#   1. direct:  Kubernetes Service -> Pod (L3/L4, no mesh)
#   2. mesh:    serviceMesh Route (Gateway API GAMMA, Cilium Envoy L7)
#   3. gateway: namespace Gateway (north-south HTTP entry)
# A tiny httpd exposes /healthz and /last so the platform can probe the client.
set -u

mkdir -p /www/cgi-bin
printf 'ok\n' > /www/healthz
cat > /www/cgi-bin/call <<'CGI'
#!/bin/sh
echo 'Content-Type: text/plain'
echo
wget -q -O - -T 3 http://hello-copilot:8080/healthz || echo upstream-failed
CGI
chmod +x /www/cgi-bin/call

httpd -f -p 8080 -h /www >/tmp/httpd.log 2>&1 &
HTTPD_PID=$!

cleanup() {
  kill "$HTTPD_PID" 2>/dev/null || true
}
trap cleanup INT TERM

INTERVAL="${INTERVAL:-10}"
GATEWAY_HOST="${GATEWAY_HOST:-hello-copilot.127.0.0.1.nip.io}"

echo "hello-client started interval=${INTERVAL}s gateway_host=${GATEWAY_HOST}"

call() {
  label="$1"
  shift
  body=$(wget -q -O - -T 3 "$@" 2>&1)
  rc=$?
  # Collapse whitespace so every call stays a single log line.
  body=$(printf '%s' "$body" | tr '\n\r\t' '   ' | cut -c1-120)
  echo "call ${label} rc=${rc} body=${body}"
}

while true; do
  ts=$(date -u +%Y-%m-%dT%H:%M:%SZ)
  echo "=== ${ts} begin"
  call direct  http://hello-copilot:8080/healthz
  call mesh    --header "Host: hello-copilot-mesh.local" http://hello-copilot-mesh:80/healthz
  call gateway --header "Host: ${GATEWAY_HOST}" http://cilium-gateway-default/healthz
  printf '%s\n' "${ts} direct+mesh+gateway calls done" > /www/last
  sleep "$INTERVAL"
done
