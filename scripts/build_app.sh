#!/bin/bash
#
# Builds dist/FlagGlass.app, ready to open from Finder or move to /Applications.
#
# Optional environment variables:
#   VERSION            Marketing version          (default: 1.0.0)
#   BUILD_NUMBER       Build number               (default: 1)
#   BUNDLE_ID          Bundle identifier          (default: io.github.kakuhiro.FlagGlass)
#   CODESIGN_IDENTITY  Signing identity           (default: "-", ad-hoc)

set -euo pipefail

VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
BUNDLE_ID="${BUNDLE_ID:-io.github.kakuhiro.FlagGlass}"
CODESIGN_IDENTITY="${CODESIGN_IDENTITY:--}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/dist/FlagGlass.app"
PLIST="$APP/Contents/Info.plist"

echo "==> Building (release)"
swift build --package-path "$ROOT" --configuration release --product FlagGlass
BIN_DIR="$(swift build --package-path "$ROOT" --configuration release --show-bin-path)"

echo "==> Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/FlagGlass" "$APP/Contents/MacOS/FlagGlass"
printf 'APPL????' > "$APP/Contents/PkgInfo"

cp "$ROOT/scripts/Info.plist" "$PLIST"
plutil -replace CFBundleIdentifier -string "$BUNDLE_ID" "$PLIST"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$PLIST"
plutil -replace CFBundleVersion -string "$BUILD_NUMBER" "$PLIST"
plutil -lint -s "$PLIST"

echo "==> Signing (identity: $CODESIGN_IDENTITY)"
SIGN_ARGS=(--force --options runtime --sign "$CODESIGN_IDENTITY")
if [[ "$CODESIGN_IDENTITY" != "-" ]]; then
    SIGN_ARGS+=(--timestamp)
fi
codesign "${SIGN_ARGS[@]}" "$APP"
codesign --verify --strict "$APP"

echo "==> Done: $APP"
