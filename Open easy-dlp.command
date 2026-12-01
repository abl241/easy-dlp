#!/bin/bash
# Finder launcher: keep setup/errors visible; close only this terminal on success.
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:/opt/local/bin:$PATH"
chmod +x run.sh "Open easy-dlp.command" "Add easy-dlp to Desktop.command" \
  easy-dlp.app/Contents/MacOS/easy-dlp 2>/dev/null || true
xattr -dr com.apple.quarantine . 2>/dev/null || true
launch_tty="$(tty 2>/dev/null || true)"
status=0
./run.sh || status=$?
if [[ $status -eq 0 ]]; then
  # (.venv may be gone if the app was just uninstalled.)
  if [[ "${TERM_PROGRAM:-}" == Apple_Terminal && "$launch_tty" == /dev/ttys* && -x .venv/bin/python ]]; then
    # Detach from this terminal's process group so the closer does not count
    # itself as a busy terminal job. Keep all three streams off the tty.
    .venv/bin/python - "$PWD/scripts/close-launch-terminal.applescript" "$launch_tty" <<'PYTHON'
import subprocess, sys
subprocess.Popen(['osascript', sys.argv[1], sys.argv[2]], start_new_session=True,
                 stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
PYTHON
  fi
  exit 0
else
  echo
  echo "easy-dlp exited with status $status."
  echo "Retry: relaunch the app. Rebuild: \"$PWD/run.sh\" --reset"
  read -r -p "Press Enter to close." _ || true
  exit "$status"
fi
