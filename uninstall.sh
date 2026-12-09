#!/bin/bash
# Remove the screensaver from $HOME. Your settings in ~/.config/tte-screensaver are kept
# unless you pass --purge.
set -u
systemctl --user disable --now tte-screensaver-idle.service 2>/dev/null
rm -f "$HOME/.config/systemd/user/tte-screensaver-idle.service"
systemctl --user daemon-reload
kpackagetool6 -t Plasma/Applet -r io.github.technewsguy.tte-screensaver 2>/dev/null
rm -f "$HOME/.local/bin/tte-screensaver" "$HOME/.local/bin/tte-screensaver-run" \
      "$HOME/.local/bin/tte-screensaver-idle"
rm -f "$HOME/.local/share/konsole/TTE Screensaver.profile" "$HOME/.local/share/konsole/TTE-Black.colorscheme"
rm -rf "$HOME/.local/share/tte-screensaver"
if [ "${1:-}" = "--purge" ]; then
  rm -rf "$HOME/.config/tte-screensaver" "$HOME/.local/state/tte-screensaver"
fi
echo "Uninstalled. Restart Plasma (or log out and in) to remove the tray icon."
