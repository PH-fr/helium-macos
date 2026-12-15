#!/bin/bash
# Compile ph Dev's native macOS icon and its legacy fallback with Xcode 26+
# and ImageMagick 7. Both compiled resources are checked into the shared core.
set -euo pipefail

cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
assets="../helium-chromium/ph/custom/assets"
icon="$work/AppIcon.icon"
mkdir -p "$icon/Assets" "$work/out"
cp "$assets/development/icon.json" "$icon/"
iconutil -c iconset "$assets/production/app.icns" -o "$work/ph.iconset"

# Use the red channel to separate both inks from the green brand background.
# Keep only the wordmark in the foreground. macOS masks the solid background
# itself, avoiding the inset square it adds around a flat, opaque bitmap.
magick -size 1024x1024 xc:black \
    \( "$work/ph.iconset/icon_512x512@2x.png" -alpha off -channel R -separate +channel \
       -level 2%,79% -shave 80x80 -bordercolor black -border 80x80 -alpha off \) \
    -compose CopyOpacity -composite -depth 8 "PNG32:$icon/Assets/ph.png"

xcrun actool --platform macosx --target-device mac --minimum-deployment-target 13.0 \
    --app-icon AppIcon --output-partial-info-plist "$work/icons.plist" \
    --compile "$work/out" "$icon"
test -s "$work/out/AppIcon.icns"
test -s "$work/out/Assets.car"
cp "$work/out/AppIcon.icns" "$assets/development/app.icns"
cp "$work/out/Assets.car" "$assets/development/"
