#!/bin/bash
set -euo pipefail
app=Payload/MoggVPN.app
ext="$app/PlugIns/Tunnel.appex"
plist="$app/Info.plist"
# The overlay is a separate plugin process; no background-audio keepalive is used.
/usr/libexec/PlistBuddy -c "Delete :UIBackgroundModes" "$plist" >/dev/null 2>&1 || true
plutil -lint "$plist"
for bundle in "$ext" "$app"; do
  echo "Signing $bundle"
  ents=VPN.entitlements
  if [ "$bundle" = "$app" ]; then ents=App.entitlements; fi
  codesign --force --sign - --timestamp=none --entitlements "$ents" "$bundle"
  codesign --verify --verbose=2 "$bundle"
  plist="$RUNNER_TEMP/$(basename "$bundle").plist"
  codesign --display --entitlements - --xml "$bundle" > "$plist"
  plutil -lint "$plist"
done
