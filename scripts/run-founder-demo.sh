#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./founder_demo_common.sh
source "$SCRIPT_DIR/founder_demo_common.sh"

HOST="127.0.0.1"
PORT="8765"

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

sync_demo_source_copy
mkdir -p "$(founder_demo_state_dir)"
PID_FILE="$(founder_demo_state_dir)/demo.pid"
LOG_FILE="$(founder_demo_state_dir)/demo.log"
PORT_FILE="$(founder_demo_state_dir)/demo.port"

if [[ -f "$PID_FILE" ]]; then
  existing_pid="$(cat "$PID_FILE")"
  if [[ -n "$existing_pid" ]] && kill -0 "$existing_pid" 2>/dev/null; then
    printf 'Founder demo already running.\n'
    printf 'PID: %s\n' "$existing_pid"
    printf 'Port: %s\n' "$PORT"
    printf 'Log: %s\n' "$LOG_FILE"
    exit 0
  fi
fi

PYTHONPATH="$(founder_demo_repo_copy)/src" \
nohup "$PYTHON_BIN" -m speech_to_speech.api.openai_realtime.manual_demo_server \
  --host "$HOST" \
  --port "$PORT" \
  >"$LOG_FILE" 2>&1 &

pid=$!
printf '%s\n' "$pid" >"$PID_FILE"
printf '%s\n' "$PORT" >"$PORT_FILE"

for _ in $(seq 1 40); do
  if ! kill -0 "$pid" 2>/dev/null; then
    printf 'Founder demo process exited early. Log:\n' >&2
    sed -n '1,160p' "$LOG_FILE" >&2
    exit 1
  fi

  if "$PYTHON_BIN" - "$HOST" "$PORT" <<'PY' >/dev/null 2>&1
import socket
import sys

host = sys.argv[1]
port = int(sys.argv[2])
sock = socket.socket()
sock.settimeout(0.2)
try:
    sock.connect((host, port))
except OSError:
    raise SystemExit(1)
finally:
    sock.close()
PY
  then
    printf 'Founder demo running.\n'
    printf 'PID: %s\n' "$pid"
    printf 'Port: %s\n' "$PORT"
    printf 'Log: %s\n' "$LOG_FILE"
    exit 0
  fi
  sleep 0.5
done

printf 'Founder demo did not open port %s in time. Log:\n' "$PORT" >&2
sed -n '1,160p' "$LOG_FILE" >&2
exit 1
