#!/bin/bash
# Remove TTE Screensaver. Pass --purge to also delete settings and history.
exec bash "$(dirname "$0")/widget/contents/code/uninstall.sh" "$@"
