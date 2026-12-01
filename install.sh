#!/bin/bash
# easy-dlp one-line installer for macOS (and Linux).
#
#   curl -fsSL https://raw.githubusercontent.com/abl241/easy-dlp/main/install.sh | bash
#
# Downloads easy-dlp to ~/easy-dlp, sets up a private Python + packages +
# ffmpeg inside that folder, and (on macOS) adds easy-dlp to ~/Applications so
# it shows up in Spotlight and Launchpad. Nothing else on the system changes;
# delete ~/easy-dlp and ~/Applications/easy-dlp.app to uninstall.
#
# Re-run the same command at any time to update. Settings are kept.
#
# Files downloaded by curl are not quarantined, so macOS does not show the
# "cannot verify the developer" warning for this install path.

set -euo pipefail

REPO="${EASY_DLP_REPO:-abl241/easy-dlp}"
BRANCH="${EASY_DLP_BRANCH:-main}"
DEST="${EASY_DLP_DIR:-$HOME/easy-dlp}"
APP_DIR="${EASY_DLP_APP_DIR:-$HOME/Applications}"

say() { printf '\n==> %s\n' "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

command -v curl >/dev/null 2>&1 || die "curl is required."
command -v tar  >/dev/null 2>&1 || die "tar is required."

# --- 1. Download the app ----------------------------------------------------- #
if [[ -n "${EASY_DLP_SOURCE:-}" ]]; then
  # Local testing: install from a checkout instead of GitHub.
  SRC="$EASY_DLP_SOURCE"
  TMP=""
else
  say "Downloading easy-dlp..."
  TMP="$(mktemp -d)"
  trap '[[ -n "$TMP" ]] && rm -rf "$TMP"' EXIT
  curl -fsSL "https://codeload.github.com/$REPO/tar.gz/refs/heads/$BRANCH" | tar -xz -C "$TMP"
  SRC="$(find "$TMP" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  [[ -f "$SRC/run.sh" ]] || die "Download looked incomplete. Try again."
fi

mkdir -p "$DEST"
# Copy code over any previous install; keep .venv, .tools and user settings.
(cd "$SRC" && tar --exclude='./.venv' --exclude='./.tools' --exclude='./.git' -cf - .) | (cd "$DEST" && tar -xf -)
chmod +x "$DEST/run.sh" "$DEST/Open easy-dlp.command" "$DEST/Add easy-dlp to Desktop.command" \
  "$DEST/easy-dlp.app/Contents/MacOS/easy-dlp" 2>/dev/null || true
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true
echo "Installed files to $DEST"

# --- 2. Python, packages, ffmpeg -------------------------------------------- #
"$DEST/run.sh" --setup

# --- 3. App icon (macOS) ---------------------------------------------------- #
if [[ "$(uname -s)" == "Darwin" ]]; then
  say "Adding easy-dlp to your Applications folder..."
  mkdir -p "$APP_DIR"
  rm -rf "$APP_DIR/easy-dlp.app"
  cp -R "$DEST/easy-dlp.app" "$APP_DIR/easy-dlp.app"
  # Tell the copied launcher where the project lives.
  printf '%s\n' "$DEST" > "$APP_DIR/easy-dlp.app/Contents/Resources/project_root"
  xattr -dr com.apple.quarantine "$APP_DIR/easy-dlp.app" 2>/dev/null || true
  touch "$APP_DIR/easy-dlp.app"

  say "Done! easy-dlp is installed."
  cat <<EOF

  Open it any time from Spotlight (Cmd-Space, type "easy-dlp"),
  Launchpad, or $APP_DIR.

  To update later, run the same install command again.

Opening easy-dlp now...
EOF
  [[ -n "${EASY_DLP_NO_OPEN:-}" ]] || open "$APP_DIR/easy-dlp.app"
else
  say "Done! easy-dlp is installed."
  echo "  Start it with:  $DEST/run.sh"
fi
