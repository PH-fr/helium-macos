#!/bin/bash
# Verify the actual signed development bundle, including incremental builds.
set -euo pipefail

cd "$(dirname "$0")/.."
app="build/src/out/Default/ph Dev.app"
resources="$app/Contents/Resources"
framework="$app/Contents/Frameworks/Helium Framework.framework"
id=fr.ph.browser.dev

expect() {
    local actual
    actual=$(plutil -extract "$2" raw -o - "$1")
    if [[ "$actual" != "$3" ]]; then
        echo "$1: $2 is $actual, expected $3" >&2
        exit 1
    fi
}

codesign --verify --deep --strict "$app"
codesign -dv "$app" 2>&1 | grep -Fx "Identifier=$id"
expect "$app/Contents/Info.plist" CFBundleIdentifier "$id"
for key in CFBundleName CFBundleDisplayName CrProductDirName; do
    expect "$app/Contents/Info.plist" "$key" "ph Dev"
done
expect "$framework/Resources/Info.plist" CFBundleIdentifier "$id.framework"
for helper in "$framework"/Helpers/*.app; do
    identifier=$(plutil -extract CFBundleIdentifier raw -o - "$helper/Contents/Info.plist")
    case "$identifier" in
        "$id.helper"|"$id.helper."*|"$id.framework.AlertNotificationService") ;;
        *) echo "Unexpected helper: $identifier" >&2; exit 1 ;;
    esac
done
[[ -d "$resources/$id.manifest" && ! -e "$resources/fr.ph.browser.manifest" ]]
[[ -s "$resources/ph-ghostery.version" && -s "$resources/ph-ghostery.crx" ]]
[[ ! -e "$app/Contents/Frameworks/Sparkle.framework" ]]
assets="helium-chromium/ph/custom/assets"
# A flat bitmap catalog gets an extra inset frame in the macOS 26 Dock.
expect "$app/Contents/Info.plist" CFBundleIconName AppIcon
assetutil --info "$resources/Assets.car" | grep -E '"AssetType"[[:space:]]*:[[:space:]]*"IconImageStack"' >/dev/null
for asset in app.icns Assets.car; do
    test -s "$assets/production/$asset"
    cmp "$assets/development/$asset" "$resources/$asset"
    if cmp -s "$assets/production/$asset" "$resources/$asset"; then
        echo "Distribution asset in ph Dev: $asset" >&2
        exit 1
    fi
done
echo "ph Dev: signature, identity, helpers, profile and assets verified."
