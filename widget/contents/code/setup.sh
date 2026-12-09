#!/bin/bash
# Install or update the screensaver's background parts from this widget package into $HOME.
# The widget runs this every time it loads; it does nothing if this version is already set up.
#   setup.sh          install if missing or out of date
#   setup.sh --force  reinstall everything
# Prints one status line on success; on failure, the reason goes to stderr.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
SHARE="$HOME/.local/share/tte-screensaver"
VENV="$SHARE/venv"
CONF="$HOME/.config/tte-screensaver"
STATE="$HOME/.local/state/tte-screensaver"
BIN="$HOME/.local/bin"
UNITS="$HOME/.config/systemd/user"
SERVICE="tte-screensaver-idle.service"
STAMP="$SHARE/installed-version"

fail() { echo "$*" >&2; exit 1; }

command -v python3 >/dev/null || fail "Python 3 is required."
command -v konsole >/dev/null || fail "Konsole is required. Install it from Discover or your package manager."
VERSION="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Version"])' \
  "$SRC/../../metadata.json")"

venv_ok() { "$VENV/bin/python" -c "import pyfiglet, terminaltexteffects" 2>/dev/null; }

mkdir -p "$SHARE"
# Two copies of the widget (say, tray and panel) may start at once: let one do the work.
exec 9>"$SHARE/.setup.lock"
flock 9

if [ "${1:-}" != "--force" ] && [ "$(cat "$STAMP" 2>/dev/null)" = "$VERSION" ] && venv_ok; then
  echo "ready"
  exit 0
fi
first_install=true
[ -f "$STAMP" ] && first_install=false

# Move an install from before the rename (steamos-screensaver) over to the new names.
if [ -e "$BIN/steamos-screensaver" ] || [ -d "$HOME/.config/steamos-screensaver" ]; then
  systemctl --user disable --now steamos-screensaver-idle.service 2>/dev/null || true
  rm -f "$UNITS/steamos-screensaver-idle.service"
  kpackagetool6 -t Plasma/Applet -r steamos.screensaver.tray >/dev/null 2>&1 || true
  rm -f "$BIN/steamos-screensaver" "$BIN/steamos-screensaver-run" "$BIN/steamos-screensaver-idle" \
        "$HOME/.local/share/konsole/SteamOS Screensaver.profile" \
        "$HOME/.local/share/konsole/Vapor-Black.colorscheme"
  rm -rf "$HOME/.local/share/steamos-screensaver"
  if [ ! -d "$CONF" ] && [ -d "$HOME/.config/steamos-screensaver" ]; then
    mv "$HOME/.config/steamos-screensaver" "$CONF"
  fi
  if [ ! -d "$STATE" ] && [ -d "$HOME/.local/state/steamos-screensaver" ]; then
    mv "$HOME/.local/state/steamos-screensaver" "$STATE"
  fi
  first_install=true
fi

# tte and pyfiglet get their own Python environment (needs internet the first time).
if ! venv_ok; then
  rm -rf "$VENV"
  python3 -m venv "$VENV" 2>/dev/null \
    || fail "Couldn't create a Python environment. On Debian/Ubuntu, install python3-venv."
  "$VENV/bin/pip" install -q --disable-pip-version-check terminaltexteffects pyfiglet >/dev/null 2>&1 \
    || { rm -rf "$VENV"; fail "Couldn't download terminaltexteffects. Check your internet connection and retry."; }
fi

# File modes aren't kept by every installer, so set them here.
install -Dm755 "$SRC/tte-screensaver" "$SRC/tte-screensaver-run" -t "$BIN"
install -Dm755 "$SRC/idle-watcher.py" "$BIN/tte-screensaver-idle"
install -Dm755 "$SRC/uninstall.sh" "$SHARE/uninstall.sh"
install -Dm644 "$SRC/TTE Screensaver.profile" "$SRC/TTE-Black.colorscheme" -t "$HOME/.local/share/konsole"
mkdir -p "$CONF"
[ -f "$CONF/config" ] || install -m644 "$SRC/config" "$CONF/config"
[ -f "$CONF/screensaver.txt" ] || install -m644 "$SRC/screensaver.txt" "$CONF/screensaver.txt"
install -Dm644 "$SRC/$SERVICE" -t "$UNITS"

systemctl --user daemon-reload
if $first_install; then
  systemctl --user enable --now "$SERVICE"
elif systemctl --user is-enabled -q "$SERVICE"; then
  systemctl --user restart "$SERVICE"   # pick up the new version; stays off if the user turned it off
fi

echo "$VERSION" > "$STAMP"
echo "installed $VERSION"
