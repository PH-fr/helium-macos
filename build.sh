#!/usr/bin/env bash

set -euo pipefail

_root_dir="$(dirname "$(greadlink -f "$0")")"
_download=true
while getopts 'cd' option; do
  case "$option" in
    c) _download=false ;;
    d) _download=true ;;
    *) echo "Usage: $0 [-c|-d] [arm64|x86_64]" >&2; exit 2 ;;
  esac
done
shift "$((OPTIND - 1))"

_target_arch="${1:-arm64}"
case "$_target_arch" in
  arm64|x86_64) ;;
  *) echo "Usage: $0 [-c|-d] [arm64|x86_64]" >&2; exit 2 ;;
esac

_release_dir="$_root_dir/build/release-$_target_arch"
_src_dir="$_release_dir/src"
source "$_root_dir/devutils/shared.sh"

xcrun metal --version >/dev/null

mkdir -p "$_release_dir"
exec 9>"$_root_dir/build/.release.lock"
if ! /usr/bin/lockf -s -t 0 9; then
  echo 'Could not acquire the release build lock.' >&2
  exit 1
fi

_prepared="$_src_dir/.ph-release-prepared"
_platform_revision=$(git -C "$_root_dir" rev-parse HEAD)
_chromium_revision=$(git -C "$_main_repo" rev-parse HEAD)
_source_version="$_platform_revision $_chromium_revision $_download"
if [ -f "$_prepared" ] && [ "$(cat "$_prepared")" = "$_source_version" ]; then
  echo "Resuming release build in $_src_dir"
elif [ -e "$_src_dir" ] || [ -L "$_src_dir" ]; then
  echo "Move $_src_dir aside before preparing a fresh release build." >&2
  exit 1
else
  if ! python3 -c 'from PIL import Image'; then
    echo 'Install Pillow in the Python environment used by the build.' >&2
    exit 1
  fi
  prepare_sources "$_download"
  printf '%s\n' "$_source_version" > "$_prepared"
fi
configure_build "$_target_arch" release

helium_build chrome/installer/mac
"$_root_dir/sign_and_package_app.sh"
