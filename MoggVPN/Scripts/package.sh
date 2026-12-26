#!/bin/bash
set -euo pipefail
app=Payload/MoggVPN.app
ext="$app/PlugIns/Tunnel.appex"
plist="$app/Info.plist"
# Keep the in-process overlay alive while the game is in the foreground.
if ! /usr/libexec/PlistBuddy -c "Print :UIBackgroundModes" "$plist" >/dev/null 2>&1; then
  /usr/libexec/PlistBuddy -c "Add :UIBackgroundModes array" "$plist"
fi
if ! /usr/libexec/PlistBuddy -c "Print :UIBackgroundModes:0" "$plist" >/dev/null 2>&1; then
  /usr/libexec/PlistBuddy -c "Add :UIBackgroundModes:0 string audio" "$plist"
fi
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
