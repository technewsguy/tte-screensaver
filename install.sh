#!/bin/bash
# Install the SteamOS tte screensaver into $HOME (survives SteamOS updates).
set -euo pipefail
cd "$(dirname "$0")"
VENV="$HOME/.local/share/steamos-screensaver/venv"
CONF="$HOME/.config/steamos-screensaver"

"$VENV/bin/python" -c "import pyfiglet, terminaltexteffects" 2>/dev/null || { python3 -m venv "$VENV"; "$VENV/bin/pip" install -q terminaltexteffects pyfiglet; }

install -Dm755 steamos-screensaver steamos-screensaver-run -t "$HOME/.local/bin"
install -Dm755 idle-watcher.py "$HOME/.local/bin/steamos-screensaver-idle"
install -Dm644 "SteamOS Screensaver.profile" -t "$HOME/.local/share/konsole"
install -Dm644 Vapor-Black.colorscheme -t "$HOME/.local/share/konsole"
mkdir -p "$CONF"
[ -f "$CONF/config" ] || install -m644 config "$CONF/config"
[ -f "$CONF/screensaver.txt" ] || install -m644 screensaver.txt "$CONF/screensaver.txt"
kpackagetool6 -t Plasma/Applet -u widget >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i widget
install -Dm644 steamos-screensaver-idle.service -t "$HOME/.config/systemd/user"

systemctl --user daemon-reload
systemctl --user enable --now steamos-screensaver-idle.service
systemctl --user restart steamos-screensaver-idle.service
echo "Installed. Test now with: steamos-screensaver"
