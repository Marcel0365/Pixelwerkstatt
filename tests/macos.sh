#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=build/Pixelwerkstatt.app
plutil -lint "$app/Contents/Info.plist"
codesign --verify --strict --deep "$app"
for language in de en; do
  plutil -lint "$app/Contents/Resources/$language.lproj/Localizable.strings"
done
for asset in pixels.js valley.png evening.png mascot.png AppIcon.icns; do
  test -s "$app/Contents/Resources/$asset"
done
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
bundle="$tmp/Smoke.app/Contents"
mkdir -p "$bundle/MacOS"
cp "$app/Contents/Info.plist" "$bundle/"
cp -R "$app/Contents/Resources" "$bundle/"
xcrun swiftc -swift-version 6 -module-cache-path build/modules -target arm64-apple-macos26.0 \
  Sources/{Design,Renderer,Studio,Photo}.swift tests/Smoke.swift -o "$bundle/MacOS/Pixelwerkstatt"
for language in de en; do
  "$bundle/MacOS/Pixelwerkstatt" -AppleLanguages "($language)" "$language"
done
