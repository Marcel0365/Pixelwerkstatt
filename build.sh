#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="build/Pixelwerkstatt.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp Sources/pixels.js Sources/*.png "$app/Contents/Resources/"
cp -R Sources/*.lproj "$app/Contents/Resources/"
cp AppIcon.icns "$app/Contents/Resources/"
xcrun swiftc -swift-version 6 -module-cache-path build/modules -O -target arm64-apple-macos26.0 Sources/*.swift -o "$app/Contents/MacOS/Pixelwerkstatt"
codesign --force --sign - "$app"
echo "Fertig: $app"
