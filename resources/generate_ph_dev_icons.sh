#!/bin/bash
# Compile the development AppIcon catalog from the ph brand template.
# Requires ImageMagick 7 and Xcode. The two outputs are checked in like the
# distribution assets, so incremental builds do not need to run actool.
set -euo pipefail

cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
assets="../helium-chromium/ph/custom/assets"
catalog="$work/Assets.xcassets"
icons="$catalog/AppIcon.appiconset"
mkdir -p "$icons" "$work/out"
cp assets/Assets.xcassets/Contents.json "$catalog/"
iconutil -c iconset "$assets/production/app.icns" -o "$work/ph.iconset"

# The red channel separates the green ground from both cream and lime ink.
# Map both inks to white and keep the antialiased edge at every scale.
magick "$work/ph.iconset/icon_512x512@2x.png" -alpha off -channel R -separate +channel \
    -level 2%,79% -shave 80x80 -bordercolor black -border 80x80 -depth 8 "$work/template.png"
{
    printf '{"images":['
    separator=''
    for size in 16 32 128 256 512; do
        for scale in 1 2; do
            name="ph_${size}_${scale}.png"
            magick "$work/template.png" -resize "$((size * scale))x$((size * scale))" "PNG24:$icons/$name"
            fallback="icon_${size}x${size}"
            if [ "$scale" = 2 ]; then fallback+="@2x"; fi
            cp "$icons/$name" "$work/ph.iconset/$fallback.png"
            printf '%s{"idiom":"mac","size":"%sx%s","scale":"%sx","filename":"%s"}' \
                "$separator" "$size" "$size" "$scale" "$name"
            separator=,
        done
    done
    printf '],"info":{"version":1,"author":"xcode"}}\n'
} > "$icons/Contents.json"

xcrun actool --platform macosx --target-device mac --minimum-deployment-target 13.0 \
    --app-icon AppIcon --output-partial-info-plist "$work/icons.plist" \
    --compile "$work/out" "$catalog"
mkdir -p "$assets/development"
# actool embeds the larger representations only in Assets.car on recent Xcode.
iconutil -c icns "$work/ph.iconset" -o "$work/app.icns"
cp "$work/app.icns" "$work/out/Assets.car" "$assets/development/"
