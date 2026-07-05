#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./founder_demo_common.sh
source "$SCRIPT_DIR/founder_demo_common.sh"

usage() {
  cat <<'EOF'
Usage:
  bash scripts/run-full-pipeline.sh [--host HOST] [--port PORT] [-- python-args...]

Starts the full speech-to-speech realtime CLI from the WSL/Linux-local mirror
created by `bash scripts/bootstrap.sh --mode full-pipeline`.

Examples:
  bash scripts/run-full-pipeline.sh
  bash scripts/run-full-pipeline.sh --port 8885
  bash scripts/run-full-pipeline.sh -- --device cpu --responses_api_warmup false
EOF
}

HOST="127.0.0.1"
PORT="8765"
EXTRA_ARGS=()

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
    --)
      shift
      EXTRA_ARGS=("$@")
      break
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      EXTRA_ARGS+=("$1")
      shift
      ;;
  esac
done

if [[ ! -x "$(full_pipeline_python_bin)" ]]; then
  printf '[run-full-pipeline] missing env: %s\n' "$(full_pipeline_python_bin)" >&2
  printf '[run-full-pipeline] run: bash scripts/bootstrap.sh --mode full-pipeline\n' >&2
  exit 1
fi

if [[ ! -d "$(full_pipeline_repo_copy)/src" ]]; then
  printf '[run-full-pipeline] missing mirror: %s\n' "$(full_pipeline_repo_copy)" >&2
  printf '[run-full-pipeline] run: bash scripts/bootstrap.sh --mode full-pipeline\n' >&2
  exit 1
fi

REPO_ROOT="$(founder_demo_repo_root)"
export TERM="${TERM:-dumb}"
export PYTHONUNBUFFERED=1
export TORCH_HOME="${TORCH_HOME:-$REPO_ROOT/.torch-cache}"

cd "$(full_pipeline_repo_copy)"

exec "$(full_pipeline_python_bin)" -u -m speech_to_speech.s2s_pipeline \
  --mode realtime \
  --ws_host "$HOST" \
  --ws_port "$PORT" \
  --responses_api_warmup false \
  "${EXTRA_ARGS[@]}"
