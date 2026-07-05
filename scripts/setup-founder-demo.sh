#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./founder_demo_common.sh
source "$SCRIPT_DIR/founder_demo_common.sh"

PYTHON_BIN="${PYTHON_BIN:-python3}"
require_python_312_plus "$PYTHON_BIN" >/dev/null
create_demo_venv "$PYTHON_BIN"
sync_demo_source_copy

PIP_BIN="$(founder_demo_pip_bin)"
"$PIP_BIN" install \
  "fastapi>=0.115.0" \
  "httpx>=0.28.0" \
  "numpy>=1.26.0" \
  "openai==2.28.0" \
  "pydantic>=2.0" \
  "scipy>=1.10.0" \
  "uvicorn>=0.30.0" \
  "websockets>=12.0"

cat <<EOF
Founder demo environment ready.
Repo root: $(founder_demo_repo_root)
Demo home: $(founder_demo_home)
Python: $(founder_demo_python_bin)

Next:
  bash scripts/run-founder-demo.sh
  bash scripts/check-founder-demo.sh
EOF
