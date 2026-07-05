#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./founder_demo_common.sh
source "$SCRIPT_DIR/founder_demo_common.sh"

HOST="127.0.0.1"
PORT=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --host)
      HOST="$2"
      shift 2
      ;;
    --port)
      PORT="$2"
      shift 2
      ;;
    *)
      printf 'Unknown argument: %s\n' "$1" >&2
      exit 1
      ;;
  esac
done

PYTHON_BIN="$(founder_demo_python_bin)"
if [[ ! -x "$PYTHON_BIN" ]]; then
  printf 'Founder demo env missing. Run: bash scripts/setup-founder-demo.sh\n' >&2
  exit 1
fi

PID_FILE="$(founder_demo_state_dir)/demo.pid"
PORT_FILE="$(founder_demo_state_dir)/demo.port"

if [[ -z "$PORT" ]]; then
  if [[ -f "$PORT_FILE" ]]; then
    PORT="$(cat "$PORT_FILE")"
  else
    PORT="8765"
  fi
fi

if [[ -f "$PID_FILE" ]]; then
  pid="$(cat "$PID_FILE")"
  if kill -0 "$pid" 2>/dev/null; then
    printf 'process: alive (pid=%s)\n' "$pid"
  else
    printf 'process: dead (pid=%s)\n' "$pid" >&2
    exit 1
  fi
else
  printf 'process: pid file missing\n' >&2
  exit 1
fi

"$PYTHON_BIN" - "$HOST" "$PORT" <<'PY'
import importlib.util
import socket
import sys
from urllib.request import urlopen

host = sys.argv[1]
port = int(sys.argv[2])

print(f"python: {sys.version.split()[0]}")
required = [
    "fastapi",
    "httpx",
    "numpy",
    "openai",
    "pydantic",
    "scipy",
    "uvicorn",
    "websockets",
]
optional = [
    "sounddevice",
    "torch",
    "torchaudio",
    "faster_whisper",
    "nano_parakeet",
    "modelscope",
    "mlx",
]
for name in required:
    if importlib.util.find_spec(name) is None:
        raise SystemExit(f"required-import-missing: {name}")
    print(f"required-import: {name}=ok")
for name in optional:
    print(f"optional-import: {name}={'ok' if importlib.util.find_spec(name) else 'missing'}")

sock = socket.socket()
sock.settimeout(1.0)
sock.connect((host, port))
sock.close()
print(f"port: open ({host}:{port})")

for path in ("/v1/pool", "/v1/usage"):
    with urlopen(f"http://{host}:{port}{path}") as response:
        body = response.read().decode("utf-8")
        print(f"{path}: {response.status}")
        print(body)
PY
