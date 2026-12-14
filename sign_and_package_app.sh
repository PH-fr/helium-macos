#!/bin/bash -eux

_root_dir="$(dirname "$(greadlink -f "$0")")"
_app="out/Default/Helium.app"
_packaging="out/Default/Helium Packaging"
_framework="$_app/Contents/Frameworks/Helium Framework.framework"

plist="$_app/Contents/Info.plist"
if [ "$(/usr/bin/plutil -extract CFBundleIdentifier raw -o - "$plist")" != fr.ph.browser ]; then
  echo "Expected the distribution build (fr.ph.browser) before packaging." >&2
  exit 1
fi
for key in CFBundleDisplayName CFBundleName CrProductDirName; do
  /usr/bin/plutil -replace "$key" -string ph "$plist" ||
    /usr/bin/plutil -insert "$key" -string ph "$plist"
done

if [ -n "${EVS_PASSWD:+set}" ]; then
  python3 -m castlabs_evs.vmp -n sign \
    "$_framework/Helium Framework" \
    "$_framework/Resources/Helium Framework.sig"
fi

if [ -n "${MACOS_CERTIFICATE_NAME:-}" ]; then
  if [ -n "${PROD_MACOS_SPECIAL_ENTITLEMENTS_PROFILE_PATH:-}" ]; then
    # Chromium embeds this profile from its packaging inputs during signing.
    cp "$PROD_MACOS_SPECIAL_ENTITLEMENTS_PROFILE_PATH" "$_packaging/Helium.provisionprofile"
  fi

  CREDENTIAL_ARGS=(store-credentials notarytool-profile)
  NOTARY_ARGS=(--notary-arg=--keychain-profile=notarytool-profile)
  if [ -n "${CI:-}" ]; then
    CREDENTIAL_ARGS+=("--keychain=$HOME/Library/Keychains/build.keychain-db")
    NOTARY_ARGS+=("--notary-arg=--keychain=$HOME/Library/Keychains/build.keychain-db")
  fi

  xcrun notarytool \
    "${CREDENTIAL_ARGS[@]}" \
    --apple-id "$PROD_MACOS_NOTARIZATION_APPLE_ID" \
    --team-id "$PROD_MACOS_NOTARIZATION_TEAM_ID" \
    --password "$PROD_MACOS_NOTARIZATION_PWD"

  python3 "$_packaging/sign_chrome.py" \
    --input out/Default \
    --output out/Default/signed \
    --identity "$MACOS_CERTIFICATE_NAME" \
    --disable-packaging --notarize \
    "${NOTARY_ARGS[@]}"

  _app="out/Default/signed/stable/Helium.app"
else
  echo "warn: MACOS_CERTIFICATE_NAME is missing; skipping notarization" >&2
  codesign --force --deep --sign - "$_app"
fi

if [ -z "${OUT_DMG_PATH:-}" ]; then
  _chromium_version=$(cat "$_root_dir/helium-chromium/chromium_version.txt")
  _helium_revision=$(cat "$_root_dir/helium-chromium/revision.txt")
  _platform_revision=$(cat "$_root_dir/revision.txt")
  OUT_DMG_PATH="$_root_dir/build/ph_${_chromium_version}-${_helium_revision}.${_platform_revision}_macos.dmg"
fi

# Package the app
_stage=$(mktemp -d)
trap 'rm -rf -- "$_stage"' EXIT
/usr/bin/ditto "$_app" "$_stage/ph.app"
chrome/installer/mac/pkg-dmg \
  --sourcefile --source "$_stage/ph.app" \
  --target "$OUT_DMG_PATH" \
  --volname ph --format ULMO \
  --icon "$_app/Contents/Resources/app.icns" \
  --symlink /Applications:/Applications \
  --mkdir .background \
  --copy "$PWD/ph-build.json:/ph-build.json" \
  --copy "$_root_dir/resources/dmg_background.png:/.background/dmg_background.png" \
  --copy "$_root_dir/resources/dmg_dsstore:/.DS_Store" \
  --verbosity 2

if [ -n "${MACOS_CERTIFICATE_NAME:-}" ]; then
  codesign \
    --sign "$MACOS_CERTIFICATE_NAME" \
    --identifier fr.ph.browser --force \
    "$OUT_DMG_PATH"
fi
