#!/bin/bash
# Remove the screensaver from $HOME. Your settings in ~/.config/steamos-screensaver are kept
# unless you pass --purge.
set -u
systemctl --user disable --now steamos-screensaver-idle.service 2>/dev/null
rm -f "$HOME/.config/systemd/user/steamos-screensaver-idle.service"
systemctl --user daemon-reload
kpackagetool6 -t Plasma/Applet -r steamos.screensaver.tray 2>/dev/null
rm -f "$HOME/.local/bin/steamos-screensaver" "$HOME/.local/bin/steamos-screensaver-run" \
      "$HOME/.local/bin/steamos-screensaver-idle"
rm -f "$HOME/.local/share/konsole/SteamOS Screensaver.profile" "$HOME/.local/share/konsole/Vapor-Black.colorscheme"
rm -rf "$HOME/.local/share/steamos-screensaver"
if [ "${1:-}" = "--purge" ]; then
  rm -rf "$HOME/.config/steamos-screensaver" "$HOME/.local/state/steamos-screensaver"
fi
echo "Uninstalled. Restart Plasma (or log out and in) to remove the tray icon."
