#!/bin/bash
# Install TTE Screensaver from this repo: the widget, then the background parts it carries.
# (Installing the widget from the KDE Store does the same: the widget runs setup.sh when it loads.)
set -euo pipefail
cd "$(dirname "$0")"
kpackagetool6 -t Plasma/Applet -u widget >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i widget
bash widget/contents/code/setup.sh --force
echo "Restart Plasma to show the tray icon: systemctl --user restart plasma-plasmashell.service"
echo "Test now with: tte-screensaver"
