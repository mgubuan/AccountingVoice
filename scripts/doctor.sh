#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./founder_demo_common.sh
source "$SCRIPT_DIR/founder_demo_common.sh"

usage() {
  cat <<'EOF'
Usage:
  bash scripts/doctor.sh [--mode founder-demo|full-pipeline|all]

Modes:
  founder-demo   Check the lightweight founder-demo tier.
  full-pipeline  Check whether the heavier full pipeline looks runnable.
  all            Report both. Default.
EOF
}

MODE="all"
HOST="$(founder_demo_default_host)"
PORT="$(founder_demo_default_port)"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)
      MODE="$2"
      shift 2
      ;;
    --host)
      HOST="$2"
      shift 2
      ;;
    --port)
      PORT="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

status=0
repo_root="$(founder_demo_repo_root)"

printf 'repo: %s\n' "$repo_root"
printf 'platform: %s\n' "$(uname -s)"
printf 'wsl: %s\n' "${WSL_DISTRO_NAME:-no}"
printf 'python3: %s\n' "$(repo_python_version python3 2>/dev/null || printf 'unavailable')"
printf 'founder-demo-home: %s\n' "$(founder_demo_home)"

run_founder_demo_checks() {
  local founder_status=0
  printf '\n[founder-demo]\n'
  if [[ -f "$repo_root/scripts/setup-founder-demo.sh" && -f "$repo_root/scripts/run-founder-demo.sh" && -f "$repo_root/scripts/check-founder-demo.sh" ]]; then
    printf 'scripts: ok\n'
  else
    printf 'scripts: missing required founder-demo scripts\n'
    founder_status=1
  fi

  if require_python_312_plus python3 >/dev/null 2>&1; then
    printf 'python-support: ok (requires 3.12+)\n'
  else
    printf 'python-support: fail (requires 3.12+)\n'
    founder_status=1
  fi

  if [[ -x "$(founder_demo_python_bin)" ]]; then
    printf 'env: present (%s)\n' "$(founder_demo_python_bin)"
    if "$(founder_demo_python_bin)" - <<'PY' >/dev/null 2>&1
import importlib.util
mods = ["fastapi", "httpx", "numpy", "openai", "pydantic", "scipy", "uvicorn", "websockets"]
missing = [m for m in mods if importlib.util.find_spec(m) is None]
raise SystemExit(1 if missing else 0)
PY
    then
      printf 'imports: ok\n'
    else
      printf 'imports: fail\n'
      founder_status=1
    fi
  else
    printf 'env: missing (run bash scripts/bootstrap.sh --mode founder-demo)\n'
    founder_status=1
  fi

  if [[ -f "$(founder_demo_state_dir)/demo.pid" ]]; then
    pid="$(cat "$(founder_demo_state_dir)/demo.pid")"
    if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
      printf 'process: alive (pid=%s)\n' "$pid"
    else
      printf 'process: not running\n'
    fi
  else
    printf 'process: not running\n'
  fi

  if [[ -x "$(founder_demo_python_bin)" ]] && port_listening "$HOST" "$PORT" "$(founder_demo_python_bin)"; then
    printf 'port: in use/listening (%s:%s)\n' "$HOST" "$PORT"
  else
    printf 'port: not listening (%s:%s)\n' "$HOST" "$PORT"
  fi

  if [[ $founder_status -eq 0 ]]; then
    printf 'summary: PASS founder-demo\n'
  else
    printf 'summary: FAIL founder-demo\n'
  fi
  return $founder_status
}

run_full_pipeline_checks() {
  local full_status=0
  printf '\n[full-pipeline]\n'
  if require_python_312_plus python3 >/dev/null 2>&1; then
    printf 'python-support: ok for install (%s)\n' "$(repo_python_version python3 2>/dev/null || printf 'unavailable')"
  else
    printf 'python-support: fail (requires 3.12+ to install)\n'
    full_status=1
  fi

  if full_pipeline_python_ok python3; then
    printf 'python-runtime-tier: strong (3.13+)\n'
  else
    printf 'python-runtime-tier: warn (3.13+ still recommended for the heaviest runtime path)\n'
  fi

  if [[ -x "$(full_pipeline_python_bin)" ]]; then
    printf 'env: present (%s)\n' "$(full_pipeline_python_bin)"
    if "$(full_pipeline_python_bin)" - <<'PY' >/dev/null 2>&1
import importlib.util
mods = ["nltk", "torch", "torchaudio", "transformers", "openai", "nano_parakeet"]
missing = [m for m in mods if importlib.util.find_spec(m) is None]
raise SystemExit(1 if missing else 0)
PY
    then
      printf 'package-imports: ok\n'
    else
      printf 'package-imports: fail\n'
      full_status=1
    fi
  else
    printf 'env: missing (run bash scripts/bootstrap.sh --mode full-pipeline)\n'
    full_status=1
  fi

  if [[ -x "$(full_pipeline_python_bin)" ]]; then
    if (
      cd "$(full_pipeline_repo_copy)" &&
      timeout 240 "$(full_pipeline_python_bin)" -m speech_to_speech.s2s_pipeline --help >/dev/null 2>&1
    ); then
      printf 'cli-help: ok\n'
    else
      printf 'cli-help: fail\n'
      full_status=1
    fi
  fi

  if [[ -x "$(full_pipeline_python_bin)" ]]; then
    if "$(full_pipeline_python_bin)" - <<'PY' >/dev/null 2>&1
import sounddevice as sd
sd.query_devices()
PY
    then
      printf 'portaudio-runtime: ok\n'
    else
      printf 'portaudio-runtime: fail (PortAudio missing or unusable)\n'
      full_status=1
    fi
  fi

  if [[ -n "${OPENAI_API_KEY:-}" ]]; then
    printf 'openai-api-key: present\n'
  else
    printf 'openai-api-key: missing (needed for default hosted LLM path)\n'
  fi

  printf 'model-downloads: warn (first full launch still downloads STT/TTS assets unless already cached)\n'

  if [[ $full_status -eq 0 ]]; then
    printf 'summary: PASS full-pipeline\n'
  else
    printf 'summary: WARN full-pipeline\n'
  fi
  return $full_status
}

case "$MODE" in
  founder-demo)
    run_founder_demo_checks || status=1
    ;;
  full-pipeline)
    run_full_pipeline_checks || status=1
    ;;
  all)
    run_founder_demo_checks || status=1
    run_full_pipeline_checks || status=1
    ;;
  *)
    printf 'Unsupported mode: %s\n' "$MODE" >&2
    usage >&2
    exit 1
    ;;
esac

exit $status
