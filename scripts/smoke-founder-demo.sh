#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

printf '[smoke] bootstrapping founder-demo env\n'
bash "$SCRIPT_DIR/bootstrap.sh" --mode founder-demo

printf '\n[smoke] launching founder-demo service\n'
bash "$SCRIPT_DIR/run-founder-demo.sh"

printf '\n[smoke] verifying founder-demo service\n'
bash "$SCRIPT_DIR/check-founder-demo.sh"

printf '\n[smoke] SUCCESS founder-demo is live and serving /v1/pool and /v1/usage\n'
