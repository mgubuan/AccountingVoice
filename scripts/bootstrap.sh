#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./founder_demo_common.sh
source "$SCRIPT_DIR/founder_demo_common.sh"

usage() {
  cat <<'EOF'
Usage:
  bash scripts/bootstrap.sh [--mode founder-demo|full-pipeline] [--python /path/to/python]

Modes:
  founder-demo   Default. Creates or reuses the lightweight founder-demo env.
  full-pipeline  Creates or reuses a heavier full-pipeline env and installs the package from a WSL/Linux-local mirror.
EOF
}

MODE="founder-demo"
PYTHON_BIN="${PYTHON_BIN:-python3}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)
      MODE="$2"
      shift 2
      ;;
    --python)
      PYTHON_BIN="$2"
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

case "$MODE" in
  founder-demo)
    printf '[bootstrap] mode=founder-demo\n'
    printf '[bootstrap] repo=%s\n' "$(founder_demo_repo_root)"
    printf '[bootstrap] python=%s (%s)\n' "$PYTHON_BIN" "$(repo_python_version "$PYTHON_BIN")"
    bash "$SCRIPT_DIR/setup-founder-demo.sh"
    ;;
  full-pipeline)
    printf '[bootstrap] mode=full-pipeline\n'
    printf '[bootstrap] repo=%s\n' "$(founder_demo_repo_root)"
    printf '[bootstrap] python=%s (%s)\n' "$PYTHON_BIN" "$(repo_python_version "$PYTHON_BIN")"
    require_python_312_plus "$PYTHON_BIN" >/dev/null
    create_full_pipeline_venv "$PYTHON_BIN"
    sync_full_repo_copy
    mkdir -p "$(full_pipeline_state_dir)"
    install_log="$(full_pipeline_state_dir)/bootstrap-install.log"
    printf '[bootstrap] full-pipeline-home=%s\n' "$(full_pipeline_home)"
    printf '[bootstrap] full-pipeline-python=%s\n' "$(full_pipeline_python_bin)"
    printf '[bootstrap] installing editable package from %s\n' "$(full_pipeline_repo_copy)"
    if ! "$(full_pipeline_pip_bin)" install -e "$(full_pipeline_repo_copy)" >"$install_log" 2>&1; then
      printf '[bootstrap] FAIL: full-pipeline install failed.\n' >&2
      printf '[bootstrap] Log: %s\n' "$install_log" >&2
      sed -n '1,200p' "$install_log" >&2
      exit 1
    fi
    cat <<EOF
[bootstrap] Full pipeline environment ready.
[bootstrap] Mirror: $(full_pipeline_repo_copy)
[bootstrap] Python: $(full_pipeline_python_bin)
[bootstrap] Install log: $install_log

[bootstrap] Next:
  bash scripts/doctor.sh --mode full-pipeline

[bootstrap] This confirms installation. Runtime readiness still depends on system audio, auth, and first-run model downloads.
EOF
    ;;
  *)
    printf 'Unsupported mode: %s\n' "$MODE" >&2
    usage >&2
    exit 1
    ;;
esac
