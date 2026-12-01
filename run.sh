#!/usr/bin/env bash
# easy-dlp launcher.
#
#   ./run.sh            launch (runs setup first if needed)
#   ./run.sh --setup    set up / repair without launching
#   ./run.sh --update   upgrade packages
#   ./run.sh --reset    delete .venv and rebuild
#   ./run.sh --doctor   print diagnostics
#
# Setup is resumable. Python 3.12 (with tkinter) comes from uv into .tools/;
# falls back to an installed Python 3.10+ with tkinter if uv is unavailable.
# ffmpeg: system ffmpeg if present, else the imageio-ffmpeg binary.

set -euo pipefail

# Finder / .app launches get a tiny PATH; make sure Homebrew is visible.
export PATH="/opt/homebrew/bin:/usr/local/bin:/opt/local/bin:$PATH"

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_ROOT"

VENV_DIR="$PROJECT_ROOT/.venv"
PY_BIN="$VENV_DIR/bin/python"
TOOLS_DIR="$PROJECT_ROOT/.tools"
UV_DIR="$TOOLS_DIR/uv"
UV_BIN="$UV_DIR/uv"
READY_MARKER="$VENV_DIR/.easy-dlp-ready"
PYTHON_VERSION="3.12"

# Keep uv's downloads inside the project so deleting the folder uninstalls it.
export UV_PYTHON_INSTALL_DIR="$TOOLS_DIR/python"
export UV_CACHE_DIR="$TOOLS_DIR/cache"
export UV_NO_MODIFY_PATH=1

TOTAL_STEPS=4
say()  { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }

# Progress line: "[##########..........] 2/4 Python 3.12  12s"
progress_line() {
  local step=$1 label=$2 suffix=${3:-} width=20 filled completed=$1
  # Count the current step as complete only once it is done or cached.
  [[ "$suffix" == done* || "$suffix" == cached ]] || completed=$((step - 1))
  filled=$(( completed * width / TOTAL_STEPS ))
  printf '\r\033[K[%s%s] %d/%d %s %s' \
    "$(printf '%*s' "$filled" '' | tr ' ' '#')" \
    "$(printf '%*s' "$((width - filled))" '' | tr ' ' '.')" \
    "$step" "$TOTAL_STEPS" "$label" "$suffix"
}

# run_step N LABEL CMD...  - run CMD quietly with a spinner; print its log on failure.
run_step() {
  local step=$1 label=$2; shift 2
  local log; log="$(mktemp)"
  local frames='|/-\' i=0 start=$SECONDS
  "$@" >"$log" 2>&1 &
  local pid=$!
  if [[ -t 1 ]]; then
    while kill -0 "$pid" 2>/dev/null; do
      progress_line "$step" "$label" "${frames:$((i++ % 4)):1} $((SECONDS - start))s"
      sleep 0.2
    done
  fi
  if wait "$pid"; then
    progress_line "$step" "$label" "done ($((SECONDS - start))s)"; printf '\n'
    rm -f "$log"
  else
    progress_line "$step" "$label" "FAILED"; printf '\n\n'
    tail -n 25 "$log" >&2
    rm -f "$log"
    return 1
  fi
}

requirements_hash() {
  { cat requirements.txt; echo "python=$PYTHON_VERSION"; } | shasum -a 256 | cut -d' ' -f1
}

# A usable environment: Python 3.10+ that can import tkinter.
venv_has_tk() {
  [[ -x "$PY_BIN" ]] &&
    "$PY_BIN" -c "import sys, tkinter, _tkinter; sys.exit(0 if sys.version_info >= (3,10) else 1)" >/dev/null 2>&1
}

env_ready() {
  venv_has_tk && [[ -f "$READY_MARKER" ]] && [[ "$(cat "$READY_MARKER")" == "$(requirements_hash)" ]]
}

download_uv() {
  mkdir -p "$UV_DIR"
  curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR="$UV_DIR" INSTALLER_NO_MODIFY_PATH=1 sh
  [[ -x "$UV_BIN" ]]
}

ensure_uv() {
  if [[ -x "$UV_BIN" ]]; then
    progress_line 1 "uv" "cached"; printf '\n'
    return 0
  fi
  command -v curl >/dev/null 2>&1 || return 1
  run_step 1 "uv" download_uv
}

# Fallback: an existing Python with tkinter.
pick_system_python() {
  for candidate in python3.12 python3.13 python3.11 python3.10 python3; do
    if command -v "$candidate" >/dev/null 2>&1 &&
       "$candidate" -c "import sys, tkinter, _tkinter; sys.exit(0 if sys.version_info >= (3,10) else 1)" >/dev/null 2>&1; then
      echo "$candidate"
      return 0
    fi
  done
  return 1
}

make_uv_venv() {
  "$UV_BIN" python install --no-bin "$PYTHON_VERSION" &&
    "$UV_BIN" venv --seed --managed-python --python "$PYTHON_VERSION" "$VENV_DIR"
}

create_venv() {
  rm -rf "$VENV_DIR"
  if ensure_uv; then
    run_step 2 "Python $PYTHON_VERSION" make_uv_venv
    return
  fi
  warn "uv download failed; falling back to an installed Python"
  local py
  if ! py="$(pick_system_python)"; then
    printf '%s\n' \
      "error: no Python 3.10+ with tkinter found and Python download failed." \
      "Check the network connection and retry, or install Python manually:" \
      "  macOS:          brew install python@3.12 python-tk@3.12" \
      "  Debian/Ubuntu:  sudo apt install python3 python3-venv python3-tk" >&2
    return 1
  fi
  run_step 2 "Python ($py)" "$py" -m venv "$VENV_DIR"
}

pip_install() {
  if [[ -x "$UV_BIN" ]]; then
    "$UV_BIN" pip install --python "$PY_BIN" "$@" -r requirements.txt
  else
    "$PY_BIN" -m pip install --upgrade pip &&
      "$PY_BIN" -m pip install "$@" -r requirements.txt
  fi
}

verify_imports() {
  "$PY_BIN" -c "import tkinter, customtkinter, yt_dlp, PIL, mutagen, imageio_ffmpeg"
}

ensure_env() {
  env_ready && return 0

  trap 'printf "\nSetup interrupted. Relaunch to resume.\n"; exit 130' INT TERM
  say "easy-dlp setup ($PROJECT_ROOT)"

  if venv_has_tk; then
    if [[ -x "$UV_BIN" ]]; then progress_line 1 "uv" "cached"; printf '\n'; fi
    progress_line 2 "Python" "cached"; printf '\n'
  else
    create_venv
  fi

  rm -f "$READY_MARKER"
  run_step 3 "Packages" pip_install
  run_step 4 "Verify" verify_imports
  requirements_hash > "$READY_MARKER"
  trap - INT TERM
}

reset_env() {
  say "Removing $VENV_DIR"
  rm -rf "$VENV_DIR"
  ensure_env
}

update_deps() {
  ensure_env
  run_step 3 "Upgrade packages" pip_install --upgrade
}

doctor() {
  echo "=== easy-dlp doctor ==="
  echo "Project root: $PROJECT_ROOT"
  echo
  echo "-- environment --"
  if [[ -x "$PY_BIN" ]]; then
    echo "  python:  $("$PY_BIN" --version 2>&1)  ($PY_BIN)"
    if venv_has_tk; then echo "  tkinter: OK"; else echo "  tkinter: MISSING or Python too old (run ./run.sh --reset)"; fi
    if env_ready; then echo "  setup:   complete"; else echo "  setup:   incomplete (run ./run.sh --setup)"; fi
    echo "  yt-dlp:  $("$PY_BIN" -c 'import yt_dlp; print(yt_dlp.version.__version__)' 2>/dev/null || echo 'not installed')"
    echo "  customtkinter: $("$PY_BIN" -c 'import customtkinter; print(customtkinter.__version__)' 2>/dev/null || echo 'not installed')"
    echo "  deno:    $("$PY_BIN" -c 'from deno import find_deno_bin; print(find_deno_bin())' 2>/dev/null || echo 'not installed')"
    echo "  ffmpeg:  $("$PY_BIN" -c 'from ytdlp_app.runtime import find_ffmpeg; print(find_ffmpeg() or "NOT FOUND")' 2>/dev/null || echo 'unknown')"
  else
    echo "  not built yet (run ./run.sh --setup)"
  fi
  echo "  uv:      $([[ -x "$UV_BIN" ]] && "$UV_BIN" --version || echo 'not downloaded')"
}

cmd="${1:-launch}"
case "$cmd" in
  --setup|setup)     ensure_env ;;
  --update|update)   update_deps ;;
  --reset|reset)     reset_env ;;
  --doctor|doctor)   doctor ;;
  --help|-h|help)
    sed -n '2,12p' "$0"
    ;;
  launch|"")
    ensure_env
    exec "$PY_BIN" main.py
    ;;
  *)
    echo "Unknown command: $cmd"
    echo "Try: ./run.sh --help"
    exit 2
    ;;
esac
