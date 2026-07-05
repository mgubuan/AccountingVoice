#!/usr/bin/env bash
set -euo pipefail

founder_demo_repo_root() {
  cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd
}

founder_demo_home() {
  if [[ -n "${S2S_DEMO_HOME:-}" ]]; then
    printf '%s\n' "$S2S_DEMO_HOME"
  else
    printf '%s\n' "${XDG_CACHE_HOME:-$HOME/.cache}/accounting-voice-fork-founder-demo"
  fi
}

founder_demo_repo_copy() {
  printf '%s\n' "$(founder_demo_home)/repo"
}

founder_demo_state_dir() {
  printf '%s\n' "$(founder_demo_home)/state"
}

founder_demo_venv() {
  printf '%s\n' "$(founder_demo_home)/venv"
}

founder_demo_python_bin() {
  printf '%s\n' "$(founder_demo_venv)/bin/python"
}

founder_demo_pip_bin() {
  printf '%s\n' "$(founder_demo_venv)/bin/pip"
}

founder_demo_default_host() {
  printf '%s\n' "127.0.0.1"
}

founder_demo_default_port() {
  printf '%s\n' "8765"
}

full_pipeline_home() {
  if [[ -n "${S2S_FULL_HOME:-}" ]]; then
    printf '%s\n' "$S2S_FULL_HOME"
  else
    printf '%s\n' "${XDG_CACHE_HOME:-$HOME/.cache}/accounting-voice-fork-full-pipeline"
  fi
}

full_pipeline_repo_copy() {
  printf '%s\n' "$(full_pipeline_home)/repo"
}

full_pipeline_state_dir() {
  printf '%s\n' "$(full_pipeline_home)/state"
}

full_pipeline_venv() {
  printf '%s\n' "$(full_pipeline_home)/venv"
}

full_pipeline_python_bin() {
  printf '%s\n' "$(full_pipeline_venv)/bin/python"
}

full_pipeline_pip_bin() {
  printf '%s\n' "$(full_pipeline_venv)/bin/pip"
}

require_python_312_plus() {
  local python_bin="${1:-python3}"
  "$python_bin" - <<'PY'
import sys
major, minor = sys.version_info[:2]
if major != 3 or minor < 12:
    raise SystemExit(f"Founder demo requires Python 3.12+; found {sys.version.split()[0]}")
print(sys.executable)
PY
}

ensure_user_pip() {
  local python_bin="$1"
  if "$python_bin" -m pip --version >/dev/null 2>&1; then
    return
  fi

  local tmp
  tmp="$(mktemp)"
  curl -fsSL https://bootstrap.pypa.io/get-pip.py -o "$tmp"
  "$python_bin" "$tmp" --user --break-system-packages
  rm -f "$tmp"
}

user_base_bin() {
  local python_bin="$1"
  "$python_bin" - <<'PY'
import site
print(site.USER_BASE + "/bin")
PY
}

ensure_virtualenv() {
  local python_bin="$1"
  local user_bin
  user_bin="$(user_base_bin "$python_bin")"
  if [[ -x "$user_bin/virtualenv" ]]; then
    return
  fi

  ensure_user_pip "$python_bin"
  "$user_bin/pip" install --user --break-system-packages virtualenv
}

create_demo_venv() {
  local python_bin="$1"
  local venv_dir
  venv_dir="$(founder_demo_venv)"

  if [[ -x "$venv_dir/bin/python" ]]; then
    return
  fi

  mkdir -p "$(founder_demo_home)"
  if "$python_bin" -m venv "$venv_dir" >/dev/null 2>&1; then
    return
  fi

  ensure_virtualenv "$python_bin"
  local user_bin
  user_bin="$(user_base_bin "$python_bin")"
  "$user_bin/virtualenv" -p "$python_bin" "$venv_dir"
}

create_full_pipeline_venv() {
  local python_bin="$1"
  local venv_dir
  venv_dir="$(full_pipeline_venv)"

  if [[ -x "$venv_dir/bin/python" ]]; then
    return
  fi

  mkdir -p "$(full_pipeline_home)"
  if "$python_bin" -m venv "$venv_dir" >/dev/null 2>&1; then
    return
  fi

  ensure_virtualenv "$python_bin"
  local user_bin
  user_bin="$(user_base_bin "$python_bin")"
  "$user_bin/virtualenv" -p "$python_bin" "$venv_dir"
}

sync_demo_source_copy() {
  local repo_root copy_root
  repo_root="$(founder_demo_repo_root)"
  copy_root="$(founder_demo_repo_copy)"

  if [[ -f "$(founder_demo_state_dir)/demo.pid" ]]; then
    local running_pid
    running_pid="$(cat "$(founder_demo_state_dir)/demo.pid")"
    if [[ -n "$running_pid" ]] && kill -0 "$running_pid" 2>/dev/null && [[ -d "$copy_root/src" ]]; then
      return
    fi
  fi

  mkdir -p "$copy_root"
  rm -rf "$copy_root/src"

  if [[ -n "${WSL_DISTRO_NAME:-}" ]] && command -v powershell.exe >/dev/null 2>&1; then
    local win_repo_root win_copy_root
    win_repo_root="$(wslpath -w "$repo_root/src")"
    win_copy_root="\\\\wsl.localhost\\${WSL_DISTRO_NAME}$(printf '%s' "$copy_root" | sed 's#/#\\#g')"
    powershell.exe -NoProfile -Command \
      "New-Item -ItemType Directory -Force -Path '$win_copy_root' | Out-Null; Copy-Item -Recurse -Force '$win_repo_root' '$win_copy_root'"
    return
  fi

  (
    cd "$repo_root"
    tar -cf - src
  ) | (
    cd "$copy_root"
    tar -xf -
  )
}

repo_python_version() {
  local python_bin="${1:-python3}"
  "$python_bin" - <<'PY'
import sys
print(sys.version.split()[0])
PY
}

full_pipeline_python_ok() {
  local python_bin="${1:-python3}"
  "$python_bin" - <<'PY'
import sys
major, minor = sys.version_info[:2]
raise SystemExit(0 if (major == 3 and minor >= 13) else 1)
PY
}

port_listening() {
  local host="$1"
  local port="$2"
  local python_bin="${3:-python3}"
  "$python_bin" - "$host" "$port" <<'PY' >/dev/null 2>&1
import socket
import sys

host = sys.argv[1]
port = int(sys.argv[2])
sock = socket.socket()
sock.settimeout(0.3)
try:
    sock.connect((host, port))
except OSError:
    raise SystemExit(1)
finally:
    sock.close()
PY
}

sync_full_repo_copy() {
  local repo_root copy_root
  repo_root="$(founder_demo_repo_root)"
  copy_root="$(full_pipeline_repo_copy)"

  mkdir -p "$copy_root"
  rm -rf "$copy_root/src" "$copy_root/scripts" "$copy_root/docs" "$copy_root/archive"

  if [[ -n "${WSL_DISTRO_NAME:-}" ]] && command -v powershell.exe >/dev/null 2>&1; then
    local win_repo_root win_copy_root
    win_repo_root="$(wslpath -w "$repo_root")"
    win_copy_root="\\\\wsl.localhost\\${WSL_DISTRO_NAME}$(printf '%s' "$copy_root" | sed 's#/#\\#g')"
    powershell.exe -NoProfile -Command \
      "\$src = '$win_repo_root'; \$dst = '$win_copy_root';"\
      "New-Item -ItemType Directory -Force -Path \$dst | Out-Null;"\
      "Copy-Item -Recurse -Force (Join-Path \$src 'src') \$dst;"\
      "Copy-Item -Recurse -Force (Join-Path \$src 'scripts') \$dst;"\
      "Copy-Item -Recurse -Force (Join-Path \$src 'docs') \$dst;"\
      "if (Test-Path (Join-Path \$src 'archive')) { Copy-Item -Recurse -Force (Join-Path \$src 'archive') \$dst; }"\
      "Copy-Item -Force (Join-Path \$src 'pyproject.toml'), (Join-Path \$src 'README.md'), (Join-Path \$src 'MANIFEST.in'), (Join-Path \$src 'LICENSE') \$dst"
    return
  fi

  (
    cd "$repo_root"
    tar -cf - src scripts docs archive pyproject.toml README.md MANIFEST.in LICENSE
  ) | (
    cd "$copy_root"
    tar -xf -
  )
}
