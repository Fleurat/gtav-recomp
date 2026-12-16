#!/bin/bash
# Build an app icon (PNGs, Assets.car, partial.plist) from your own image.
#
# Usage:  make_icon.sh <icon.icns|icon.png> <out-dir>
#
# iPadOS icons cannot be see-through, so the image is drawn on a solid square. ICON_BG="r g b"
# (each 0 to 1) sets its colour; the default is near black.
set -euo pipefail
[ $# -eq 2 ] || { sed -n '2,7p' "$0"; exit 2; }
SRC=$1
mkdir -p "$2"
OUT=$(cd "$2" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
B=$(mktemp -d)
trap 'rm -rf "$B"' EXIT
SET="$B/Assets.xcassets/AppIcon.appiconset"
mkdir -p "$SET"
sips -s format png "$SRC" --out "$B/source.png" >/dev/null
read -r RED GREEN BLUE <<< "${ICON_BG:-0.09 0.09 0.10}"
xcrun swift "$HERE/flatten_icon.swift" "$B/source.png" "$SET/icon1024.png" "$RED" "$GREEN" "$BLUE"
echo '{"images":[{"filename":"icon1024.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}' > "$SET/Contents.json"
echo '{"info":{"author":"xcode","version":1}}' > "$B/Assets.xcassets/Contents.json"
xcrun actool "$B/Assets.xcassets" --compile "$OUT" --platform iphoneos --minimum-deployment-target 16.0 \
  --app-icon AppIcon --target-device ipad --target-device iphone \
  --output-partial-info-plist "$OUT/partial.plist" > "$B/actool.log" 2>&1 || { cat "$B/actool.log"; exit 1; }
