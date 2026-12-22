#!/usr/bin/env bash
# Exports the Web build and serves it on the LAN for a phone test over plain http.
#
# Usage: tools/serve_phone.sh [port]   (default port 8000)
#
# Plain http is no "secure context", so the browser refuses Godot's audio
# worklet and Godot's page reports "Secure Context" as a missing feature. For the
# phone test only, build/web/index.html is patched: that entry is dropped from the
# missing-features list and the engine starts with "--audio-driver Dummy" (no
# sound). Only build/web is touched, never the export preset; the GitHub Pages
# build exports on its own and stays unpatched.
#
# Environment:
#   GODOT     Godot binary to use (default: godot)

set -euo pipefail

cd "$(dirname "$0")/.." || exit 2

GODOT="${GODOT:-godot}"
PORT="${1:-8000}"
HTML=build/web/index.html

rm -rf build/web
mkdir -p build/web
[[ -f build/.gdignore ]] || : >build/.gdignore
"$GODOT" --headless --path . --export-release "Web" "$HTML"

python3 - "$HTML" <<'PY'
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
patches = [
    (
        "\tconst missing = Engine.getMissingFeatures({\n"
        "\t\tthreads: GODOT_THREADS_ENABLED,\n"
        "\t});\n",
        "\tconst missing = Engine.getMissingFeatures({\n"
        "\t\tthreads: GODOT_THREADS_ENABLED,\n"
        '\t}).filter((m) => !m.startsWith("Secure Context"));\n',
    ),
    ('"args":[]', '"args":["--audio-driver","Dummy"]'),
]
for old, new in patches:
    count = text.count(old)
    if count != 1:
        sys.exit(f"serve_phone.sh: patch target found {count} times (expected 1): {old}")
    text = text.replace(old, new)
open(path, "w", encoding="utf-8").write(text)
print(f"patched {path} for plain http (no Secure Context check, audio driver Dummy)")
PY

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
echo
echo "On the phone (same Wi-Fi): http://${LAN_IP:-<IP of this computer>}:$PORT"
echo "Stop with Ctrl+C."
exec python3 -m http.server "$PORT" --bind 0.0.0.0 --directory build/web
