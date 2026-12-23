#!/usr/bin/env bash
# Exports the Web build and serves it on the LAN for a phone test, over https.
#
# Usage: tools/serve_phone.sh [port]   (default port 8000)
#
# Godot's Web audio needs a "secure context" (https or localhost): over plain http
# the browser has no audio worklet and the engine's audio start-up fails. So this
# serves https with a self-signed certificate made for this computer's LAN address
# (kept in build/cert, not in the repo). The phone's browser warns once about the
# certificate: choose "Advanced" / "Proceed" ("Details" / "Visit this website").
# The build itself is unpatched, the same as the GitHub Pages build.
#
# Environment:
#   GODOT     Godot binary to use (default: godot)

set -euo pipefail

cd "$(dirname "$0")/.." || exit 2

GODOT="${GODOT:-godot}"
PORT="${1:-8000}"
HTML=build/web/index.html
CERT_DIR=build/cert

rm -rf build/web
mkdir -p build/web
[[ -f build/.gdignore ]] || : >build/.gdignore
"$GODOT" --headless --path . --export-release "Web" "$HTML"

# The address the computer uses toward the network (a UDP "connect" sends nothing).
LAN_IP="$(python3 -c 'import socket
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
try:
    s.connect(("192.168.255.255", 1))
    print(s.getsockname()[0])
except OSError:
    pass' || true)"
if [[ -z "$LAN_IP" ]]; then
	LAN_IP="$( (hostname -I 2>/dev/null || true) | awk '{print $1}')"
fi

# One certificate per address: a new one when the computer's address changed.
mkdir -p "$CERT_DIR"
if [[ "$(cat "$CERT_DIR/address" 2>/dev/null || true)" != "$LAN_IP" || ! -f "$CERT_DIR/cert.pem" ]]; then
	openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
		-keyout "$CERT_DIR/key.pem" -out "$CERT_DIR/cert.pem" \
		-subj "/CN=Pickel-Plopp phone test" \
		-addext "subjectAltName=IP:${LAN_IP:-127.0.0.1},IP:127.0.0.1,DNS:localhost" 2>/dev/null
	echo "$LAN_IP" >"$CERT_DIR/address"
fi

echo
echo "On the phone (same Wi-Fi): https://${LAN_IP:-<IP of this computer>}:$PORT"
echo "The browser warns about the certificate once: Advanced -> Proceed."
echo "Stop with Ctrl+C."
exec python3 - "$PORT" "$CERT_DIR" <<'PY'
import functools
import http.server
import ssl
import sys

port, cert_dir = int(sys.argv[1]), sys.argv[2]
handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory="build/web")
server = http.server.ThreadingHTTPServer(("0.0.0.0", port), handler)
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(f"{cert_dir}/cert.pem", f"{cert_dir}/key.pem")
server.socket = context.wrap_socket(server.socket, server_side=True)
try:
    server.serve_forever()
except KeyboardInterrupt:
    pass
PY
