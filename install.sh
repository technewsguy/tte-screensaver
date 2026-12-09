#!/bin/bash
# Install TTE Screensaver into $HOME (nothing outside $HOME is touched, so it survives SteamOS updates).
set -euo pipefail
cd "$(dirname "$0")"
VENV="$HOME/.local/share/tte-screensaver/venv"
CONF="$HOME/.config/tte-screensaver"
STATE="$HOME/.local/state/tte-screensaver"

# Move an install from before the rename (steamos-screensaver) over to the new names.
if [ -e "$HOME/.local/bin/steamos-screensaver" ] || [ -d "$HOME/.config/steamos-screensaver" ]; then
  echo "Migrating the old steamos-screensaver install"
  systemctl --user disable --now steamos-screensaver-idle.service 2>/dev/null || true
  rm -f "$HOME/.config/systemd/user/steamos-screensaver-idle.service"
  kpackagetool6 -t Plasma/Applet -r steamos.screensaver.tray >/dev/null 2>&1 || true
  rm -f "$HOME/.local/bin/steamos-screensaver" "$HOME/.local/bin/steamos-screensaver-run" \
        "$HOME/.local/bin/steamos-screensaver-idle" \
        "$HOME/.local/share/konsole/SteamOS Screensaver.profile" \
        "$HOME/.local/share/konsole/Vapor-Black.colorscheme"
  rm -rf "$HOME/.local/share/steamos-screensaver"   # old venv; rebuilt below
  [ -d "$CONF" ] || { [ -d "$HOME/.config/steamos-screensaver" ] && mv "$HOME/.config/steamos-screensaver" "$CONF"; } || true
  [ -d "$STATE" ] || { [ -d "$HOME/.local/state/steamos-screensaver" ] && mv "$HOME/.local/state/steamos-screensaver" "$STATE"; } || true
fi

"$VENV/bin/python" -c "import pyfiglet, terminaltexteffects" 2>/dev/null \
  || { python3 -m venv "$VENV"; "$VENV/bin/pip" install -q terminaltexteffects pyfiglet; }

install -Dm755 tte-screensaver tte-screensaver-run -t "$HOME/.local/bin"
install -Dm755 idle-watcher.py "$HOME/.local/bin/tte-screensaver-idle"
install -Dm644 "TTE Screensaver.profile" TTE-Black.colorscheme -t "$HOME/.local/share/konsole"
mkdir -p "$CONF"
[ -f "$CONF/config" ] || install -m644 config "$CONF/config"
[ -f "$CONF/screensaver.txt" ] || install -m644 screensaver.txt "$CONF/screensaver.txt"
kpackagetool6 -t Plasma/Applet -u widget >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i widget
install -Dm644 tte-screensaver-idle.service -t "$HOME/.config/systemd/user"

systemctl --user daemon-reload
systemctl --user enable --now tte-screensaver-idle.service
systemctl --user restart tte-screensaver-idle.service
echo "Installed. Restart Plasma to show the tray icon: systemctl --user restart plasma-plasmashell.service"
echo "Test now with: tte-screensaver"
