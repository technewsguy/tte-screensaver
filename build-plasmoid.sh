#!/bin/bash
# Build dist/tte-screensaver-<version>.plasmoid for uploading to the KDE Store.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="$(python3 -c 'import json; print(json.load(open("widget/metadata.json"))["KPlugin"]["Version"])')"
OUT="dist/tte-screensaver-$VERSION.plasmoid"
mkdir -p dist
rm -f "$OUT"
(cd widget && zip -qr -X "../$OUT" . -x '*/__pycache__/*' '*.pyc')
echo "$OUT"
