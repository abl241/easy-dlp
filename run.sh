#!/usr/bin/env bash
# One-command launcher for easy-dlp.
#
#   ./run.sh                  - launch the app (sets everything up on first run)
#   ./run.sh --setup          - set up / repair the environment without launching
#   ./run.sh --update         - upgrade dependencies inside the environment
#   ./run.sh --reset          - delete the environment and rebuild from scratch
#   ./run.sh --doctor         - print diagnostics (Python, tkinter, ffmpeg, deps)
#
# Nothing needs to be installed beforehand. Setup is safe to interrupt: the
# next launch notices an unfinished install and picks up where it left off.
#
#   - Python: a private copy of Python 3.12 (with tkinter) is downloaded via
#     uv into .tools/. If that is impossible (offline), an existing
#     Python 3.10+ with tkinter is used instead.
#   - ffmpeg: an existing ffmpeg is used if present; otherwise the bundled
#     binary from the imageio-ffmpeg package is used automatically.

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
export UV_NO_MODIFY_PATH=1

say()  { printf '\n==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }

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

# --- uv (fast installer that can also fetch a known-good Python) ----------- #
ensure_uv() {
  [[ -x "$UV_BIN" ]] && return 0
  command -v curl >/dev/null 2>&1 || return 1
  say "Downloading the uv installer helper (one time)..."
  mkdir -p "$UV_DIR"
  if curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR="$UV_DIR" INSTALLER_NO_MODIFY_PATH=1 sh >/dev/null; then
    [[ -x "$UV_BIN" ]]
  else
    return 1
  fi
}

# --- Fallback: an existing Python with tkinter ---------------------------- #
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

create_venv() {
  rm -rf "$VENV_DIR"
  if ensure_uv; then
    say "Getting Python $PYTHON_VERSION (one time, ~30 MB)..."
    "$UV_BIN" python install --no-bin "$PYTHON_VERSION"
    "$UV_BIN" venv --quiet --seed --managed-python --python "$PYTHON_VERSION" "$VENV_DIR"
    return 0
  fi
  warn "Could not download uv; looking for an installed Python instead."
  local py
  if ! py="$(pick_system_python)"; then
    cat >&2 <<EOF

ERROR: Could not download Python, and no installed Python 3.10+ with tkinter
was found. Check your internet connection and run setup again.

If you prefer to install Python yourself:
  macOS:          brew install python@3.12 python-tk@3.12
  Debian/Ubuntu:  sudo apt install python3 python3-venv python3-tk
EOF
    return 1
  fi
  say "Creating environment with $py..."
  "$py" -m venv "$VENV_DIR"
}

install_requirements() {
  say "Installing easy-dlp's packages (first run takes a minute or two)..."
  if [[ -x "$UV_BIN" ]]; then
    "$UV_BIN" pip install --python "$PY_BIN" "$@" -r requirements.txt
  else
    "$PY_BIN" -m pip install --quiet --upgrade pip
    "$PY_BIN" -m pip install "$@" -r requirements.txt
  fi
}

ensure_env() {
  env_ready && return 0

  trap 'echo; echo "Setup was interrupted. Just open easy-dlp again to finish it."; exit 130' INT TERM

  if ! venv_has_tk; then
    if [[ -d "$VENV_DIR" ]]; then
      say "Rebuilding an incomplete environment..."
    else
      say "First-time setup. This only happens once."
    fi
    create_venv
  else
    say "Finishing setup..."
  fi

  if ! venv_has_tk; then
    echo "ERROR: The Python environment is missing tkinter. Run ./run.sh --reset" >&2
    return 1
  fi

  rm -f "$READY_MARKER"
  install_requirements
  # Verify the important imports before declaring success.
  "$PY_BIN" -c "import customtkinter, yt_dlp, PIL, mutagen" >/dev/null
  requirements_hash > "$READY_MARKER"
  trap - INT TERM
  say "Setup complete."
}

reset_env() {
  say "Removing $VENV_DIR ..."
  rm -rf "$VENV_DIR"
  ensure_env
}

update_deps() {
  ensure_env
  install_requirements --upgrade
  echo "Dependencies updated."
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
    sed -n '2,17p' "$0"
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
