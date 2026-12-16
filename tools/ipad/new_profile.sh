#!/bin/bash
# Have Xcode make a new development profile for the game's bundle id (free accounts: 7 days).
#
# Usage:  TEAM_ID=<team> IPAD_UDID=<hardware UDID> new_profile.sh
#
# Needs Xcode signed in to your Apple ID, and xcodegen. This script is a cleaned-up copy of the
# steps that were run by hand; it has not been run in this exact form.
set -euo pipefail
export TEAM_ID=${TEAM_ID:?set TEAM_ID to your Apple developer team ID}
export BUNDLE_ID=${BUNDLE_ID:-org.gtavrecomp.gtav}
UDID=${IPAD_UDID:?set IPAD_UDID to the iPad hardware UDID (Xcode, Window > Devices and Simulators)}
HERE=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cp "$HERE/profile_app/project.yml" "$HERE/profile_app/main.m" "$W/"
cd "$W"
xcodegen generate -q
# -scheme with the iPad as destination is what registers it; a -target build does not
xcodebuild -project GtavProfile.xcodeproj -scheme GtavProfile -destination "id=$UDID" \
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration -derivedDataPath "$W/dd" -quiet build
echo "profile created: now run resign_install.sh"
