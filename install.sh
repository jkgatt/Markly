#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="Markly"
BUNDLE_ID="com.topinit.markly"
DEST_DIR="${MARKLY_DEST:-/Applications}"
DEST_APP="$DEST_DIR/$APP_NAME.app"

echo "==> Building release"
"$ROOT/build.sh" release

SRC_APP="$ROOT/$APP_NAME.app"
if [[ ! -d "$SRC_APP" ]]; then
  echo "Built app not found at $SRC_APP" >&2
  exit 1
fi

echo "==> Installing to $DEST_APP"
if [[ -d "$DEST_APP" ]]; then
  # Quit running instance so we can replace it
  osascript -e "tell application \"$APP_NAME\" to quit" 2>/dev/null || true
  sleep 1
  rm -rf "$DEST_APP"
fi

# Use rsync to preserve permissions + extended attributes
mkdir -p "$DEST_DIR"
ditto "$SRC_APP" "$DEST_APP"

# Strip Apple Gatekeeper quarantine flag so it opens without prompt
xattr -dr com.apple.quarantine "$DEST_APP" 2>/dev/null || true

# Ad-hoc re-sign the installed copy (path changed → invalidates seal)
codesign --force --deep --sign - "$DEST_APP" >/dev/null 2>&1 || true

# Re-register with Launch Services. Unregister any stale local builds first.
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister
if [[ -d "$SRC_APP" && "$SRC_APP" != "$DEST_APP" ]]; then
  "$LSREGISTER" -u "$SRC_APP" >/dev/null 2>&1 || true
fi
"$LSREGISTER" -f "$DEST_APP" >/dev/null 2>&1 || true

# Set as default handler for markdown extensions (requires duti)
if command -v duti >/dev/null 2>&1; then
  duti -s "$BUNDLE_ID" net.daringfireball.markdown all 2>/dev/null || true
  for ext in md markdown mdown mkd mkdn; do
    duti -s "$BUNDLE_ID" ".$ext" all 2>/dev/null || true
  done
  echo "    default handler set via duti"
else
  echo "    duti not installed — skipping default-handler step (brew install duti)"
fi

echo "==> Installed: $DEST_APP"
echo
echo "Launch via Spotlight (⌘Space → \"Markly\"), Finder, or:"
echo "    open -a $APP_NAME path/to/file.md"
