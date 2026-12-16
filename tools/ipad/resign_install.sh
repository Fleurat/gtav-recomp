#!/bin/bash
# Re-sign a built GTAV.ipa for your own iPad and install it over the old one (game data and saves
# are kept). NO_INSTALL=1 stops after signing.
#
# Usage:  IPAD_UDID=<hardware UDID> resign_install.sh <GTAV.ipa> [icon.icns|icon.png]
#
# Needs: Developer Mode on the iPad, the iPad paired with this Mac (cable or the same Wi-Fi), an
# Apple Development certificate, and an unexpired Xcode development profile for the bundle id that
# lists the iPad (new_profile.sh makes one).
set -euo pipefail
[ $# -ge 1 ] || { sed -n '2,9p' "$0"; exit 2; }
IPA=$1
ICON=${2:-}
BUNDLE=${BUNDLE_ID:-org.gtavrecomp.gtav}
UDID=${IPAD_UDID:?set IPAD_UDID to the iPad hardware UDID (Xcode, Window > Devices and Simulators)}
HERE=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# newest unexpired profile for this bundle id that lists the iPad
PROFILE=""
ENDS=""
NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
for p in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles/"*.mobileprovision; do
  security cms -D -i "$p" > "$W/p.plist" 2>/dev/null || continue
  appid=$(plutil -extract Entitlements.application-identifier raw "$W/p.plist" 2>/dev/null) || continue
  [ "${appid#*.}" = "$BUNDLE" ] || continue
  plutil -extract ProvisionedDevices json -o - "$W/p.plist" 2>/dev/null | grep -q "$UDID" || continue
  ends=$(plutil -extract ExpirationDate raw "$W/p.plist" 2>/dev/null) || continue
  [[ "$ends" > "$NOW" ]] || continue
  if [ -z "$PROFILE" ] || [ "$p" -nt "$PROFILE" ]; then PROFILE="$p"; ENDS="$ends"; fi
done
[ -n "$PROFILE" ] || { echo "no unexpired profile for $BUNDLE that includes this iPad: run new_profile.sh"; exit 1; }
echo "signing profile is valid until $ENDS"

unzip -q "$IPA" -d "$W"
APP="$W/Payload/GTAV.app"
# only the released v0.5.0 app needs the patch; an app built from this branch fills the screen itself
python3 -I "$HERE/fill_screen.py" "$APP/gtav" fit43 2>/dev/null || echo "not the released v0.5.0 app: screen patch skipped"
if [ -n "$ICON" ]; then
  "$HERE/make_icon.sh" "$ICON" "$W/icon"
  cp "$W/icon/"*.png "$W/icon/Assets.car" "$APP/"
  /usr/libexec/PlistBuddy -c "Merge $W/icon/partial.plist" "$APP/Info.plist"
fi
plutil -replace CFBundleIdentifier -string "$BUNDLE" "$APP/Info.plist"
cp "$PROFILE" "$APP/embedded.mobileprovision"
security cms -D -i "$PROFILE" > "$W/profile.plist" 2>/dev/null
plutil -extract Entitlements xml1 -o "$W/ent.plist" "$W/profile.plist"
# a free developer account cannot grant these two
for key in increased-memory-limit extended-virtual-addressing; do
  /usr/libexec/PlistBuddy -c "Delete :com.apple.developer.kernel.$key" "$W/ent.plist" 2>/dev/null || true
done
IDENTITY=$(security find-identity -v -p codesigning | awk '/Apple Development/ {print $2; exit}')
[ -n "$IDENTITY" ] || { echo "no Apple Development certificate in the keychain"; exit 1; }
for d in "$APP"/*.dylib; do codesign --force --sign "$IDENTITY" --timestamp=none "$d"; done
codesign --force --sign "$IDENTITY" --entitlements "$W/ent.plist" --timestamp=none --generate-entitlement-der "$APP"
codesign --verify --verbose "$APP"
if [ "${NO_INSTALL:-0}" = 1 ]; then echo "signed and verified, not installed (NO_INSTALL=1)"; exit 0; fi
echo "installing (this closes the game if it is open)"
xcrun devicectl device install app --device "$UDID" "$APP"
