#!/usr/bin/env bash
# Builds Wallwake with SwiftPM and wraps it in a signed (ad-hoc) .app bundle.
# Usage: scripts/bundle.sh [--universal]
set -euo pipefail

cd "$(dirname "$0")/.."

VERSION="$(sed -n 's/.*version = "\(.*\)".*/\1/p' Sources/WallwakeCore/WallwakeInfo.swift)"
BUILD="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
ARCH_ARGS=(--arch arm64)
[[ "${1:-}" == "--universal" ]] && ARCH_ARGS=(--arch arm64 --arch x86_64)

echo "==> [1/4] swift build -c release ${ARCH_ARGS[*]} (v$VERSION, build $BUILD)"
swift build -c release "${ARCH_ARGS[@]}"
BIN_DIR="$(swift build -c release "${ARCH_ARGS[@]}" --show-bin-path)"

APP="build/Wallwake.app"
echo "==> [2/4] assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Wallwake" "$APP/Contents/MacOS/Wallwake"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" Resources/Info.plist > "$APP/Contents/Info.plist"
[[ -f Resources/AppIcon.icns ]] && cp Resources/AppIcon.icns "$APP/Contents/Resources/"

# A real signing identity keeps macOS permissions (Accessibility) across rebuilds;
# ad-hoc signatures change every build. Override with WALLWAKE_SIGN_IDENTITY.
IDENTITY="${WALLWAKE_SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development|Developer ID Application/ {print $2; exit}')}"
if [[ -n "$IDENTITY" ]]; then
    echo "==> [3/4] codesign (developer identity)"
    codesign --force --sign "$IDENTITY" --timestamp=none "$APP"
else
    echo "==> [3/4] codesign (ad-hoc; permissions may need re-granting after rebuilds)"
    codesign --force --sign - --timestamp=none "$APP"
fi

echo "==> [4/4] verify"
codesign --verify --strict "$APP"
plutil -lint "$APP/Contents/Info.plist" >/dev/null
echo "    archs: $(lipo -archs "$APP/Contents/MacOS/Wallwake")"
echo "    size:  $(du -sh "$APP" | cut -f1)"
echo "Done: $APP"
