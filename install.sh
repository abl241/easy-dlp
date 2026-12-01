#!/bin/bash
# easy-dlp installer (macOS, Linux).
#
#   curl -fsSL https://raw.githubusercontent.com/abl241/easy-dlp/main/install.sh | bash
#
# Installs to ~/easy-dlp (Python, packages and ffmpeg live inside it) and, on
# macOS, ~/Applications/easy-dlp.app. Re-run to update; settings are kept.
# curl downloads are not quarantined, so Gatekeeper does not block the app.
#
# Overrides: EASY_DLP_DIR, EASY_DLP_APP_DIR, EASY_DLP_BRANCH, EASY_DLP_REPO,
#            EASY_DLP_SOURCE (install from a local checkout), EASY_DLP_NO_OPEN.

set -euo pipefail

REPO="${EASY_DLP_REPO:-abl241/easy-dlp}"
BRANCH="${EASY_DLP_BRANCH:-main}"
DEST="${EASY_DLP_DIR:-$HOME/easy-dlp}"
APP_DIR="${EASY_DLP_APP_DIR:-$HOME/Applications}"

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

command -v curl >/dev/null 2>&1 || die "curl not found"
command -v tar  >/dev/null 2>&1 || die "tar not found"

# Source
if [[ -n "${EASY_DLP_SOURCE:-}" ]]; then
  SRC="$EASY_DLP_SOURCE"
else
  printf 'Downloading %s@%s\n' "$REPO" "$BRANCH"
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT
  curl -fsSL "https://codeload.github.com/$REPO/tar.gz/refs/heads/$BRANCH" | tar -xz -C "$TMP"
  SRC="$(find "$TMP" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  [[ -f "$SRC/run.sh" ]] || die "incomplete download; retry"
fi

# Copy over any previous install; keep .venv, .tools and user files.
mkdir -p "$DEST"
(cd "$SRC" && tar --exclude='./.venv' --exclude='./.tools' --exclude='./.git' -cf - .) | (cd "$DEST" && tar -xf -)
chmod +x "$DEST/run.sh" "$DEST/Open easy-dlp.command" "$DEST/Add easy-dlp to Desktop.command" \
  "$DEST/easy-dlp.app/Contents/MacOS/easy-dlp" 2>/dev/null || true
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true

# Python, packages, ffmpeg
"$DEST/run.sh" --setup

if [[ "$(uname -s)" != "Darwin" ]]; then
  printf '\nInstalled: %s\nRun: %s/run.sh\n' "$DEST" "$DEST"
  exit 0
fi

# App bundle
mkdir -p "$APP_DIR"
rm -rf "$APP_DIR/easy-dlp.app"
cp -R "$DEST/easy-dlp.app" "$APP_DIR/easy-dlp.app"
printf '%s\n' "$DEST" > "$APP_DIR/easy-dlp.app/Contents/Resources/project_root"
xattr -dr com.apple.quarantine "$APP_DIR/easy-dlp.app" 2>/dev/null || true
touch "$APP_DIR/easy-dlp.app"

printf '\nInstalled: %s\nApp:       %s/easy-dlp.app\nUpdate:    re-run this command\n' "$DEST" "$APP_DIR"
[[ -n "${EASY_DLP_NO_OPEN:-}" ]] || open "$APP_DIR/easy-dlp.app"
