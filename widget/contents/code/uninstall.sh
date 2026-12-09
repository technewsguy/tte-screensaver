#!/bin/bash
# Remove TTE Screensaver from $HOME. Settings and history in ~/.config/tte-screensaver and
# ~/.local/state/tte-screensaver are kept unless you pass --purge.
# The idle watcher also runs this by itself when the widget has been uninstalled.
set -u
systemctl --user disable --now tte-screensaver-idle.service 2>/dev/null
rm -f "$HOME/.config/systemd/user/tte-screensaver-idle.service"
systemctl --user daemon-reload
kpackagetool6 -t Plasma/Applet -r io.github.technewsguy.tte-screensaver >/dev/null 2>&1
rm -f "$HOME/.local/bin/tte-screensaver" "$HOME/.local/bin/tte-screensaver-run" \
      "$HOME/.local/bin/tte-screensaver-idle"
rm -f "$HOME/.local/share/konsole/TTE Screensaver.profile" "$HOME/.local/share/konsole/TTE-Black.colorscheme"
rm -rf "$HOME/.local/share/tte-screensaver"
if [ "${1:-}" = "--purge" ]; then
  rm -rf "$HOME/.config/tte-screensaver" "$HOME/.local/state/tte-screensaver"
fi
echo "Uninstalled. Restart Plasma (or log out and back in) to remove the tray icon."
