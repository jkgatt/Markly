#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

APP_NAME="Markly"
CONFIG="${1:-release}"
BUILD_DIR="$ROOT/.build"
APP_BUNDLE="$ROOT/$APP_NAME.app"

echo "==> Building Swift package ($CONFIG)"
swift build -c "$CONFIG"

BIN_PATH="$(swift build -c "$CONFIG" --show-bin-path)"
BIN="$BIN_PATH/$APP_NAME"

if [[ ! -f "$BIN" ]]; then
  echo "Build artifact not found at $BIN" >&2
  exit 1
fi

echo "==> Assembling $APP_NAME.app"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BIN" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$ROOT/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

if [[ -f "$ROOT/Assets/Markly.icns" ]]; then
  cp "$ROOT/Assets/Markly.icns" "$APP_BUNDLE/Contents/Resources/Markly.icns"
elif [[ -f "$ROOT/Assets/icon-1024.png" && -d "$ROOT/Assets/Markly.iconset" ]]; then
  iconutil -c icns "$ROOT/Assets/Markly.iconset" -o "$APP_BUNDLE/Contents/Resources/Markly.icns"
fi

# SwiftPM emits resource bundle alongside binary.
RES_BUNDLE_DIR=""
for cand in "$BIN_PATH/${APP_NAME}_${APP_NAME}.bundle" "$BIN_PATH/${APP_NAME}.bundle"; do
  if [[ -d "$cand" ]]; then RES_BUNDLE_DIR="$cand"; break; fi
done

if [[ -n "$RES_BUNDLE_DIR" ]]; then
  cp -R "$RES_BUNDLE_DIR" "$APP_BUNDLE/Contents/Resources/"
  echo "    bundled: $(basename "$RES_BUNDLE_DIR")"
else
  # Fallback: copy raw resources
  cp -R "$ROOT/Sources/Markly/Resources" "$APP_BUNDLE/Contents/Resources/"
fi

# Ad-hoc sign so launch services accepts the bundle locally.
codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null 2>&1 || true

# Refresh Launch Services so file association registers.
/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister \
  -f "$APP_BUNDLE" >/dev/null 2>&1 || true

echo "==> Built: $APP_BUNDLE"
echo "Run:    open \"$APP_BUNDLE\""
echo "Or:     open -a \"$APP_BUNDLE\" path/to/file.md"
