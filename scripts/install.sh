#!/usr/bin/env bash
# Builds Wallwake, installs it to /Applications, and launches it.
# On first launch Wallwake adds itself to Login Items, so it starts after every restart.
set -euo pipefail

cd "$(dirname "$0")/.."
DEST="/Applications/Wallwake.app"

echo "==> [1/3] build"
scripts/bundle.sh "$@" | grep -E "Done|archs"

echo "==> [2/3] install to $DEST"
pkill -f "Wallwake.app/Contents/MacOS/Wallwake" 2>/dev/null && sleep 1 || true
rm -rf "$DEST"
cp -R build/Wallwake.app "$DEST"

echo "==> [3/3] launch"
open "$DEST"
sleep 3
"$DEST/Contents/MacOS/Wallwake" --status | sed -n '1,2p;$p'
echo "Installed. Quit any time from the menu bar icon; it reopens at next login."
