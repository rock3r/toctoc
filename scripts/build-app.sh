#!/usr/bin/env bash
# Builds build/TocToc.app.
#
# Environment (all optional):
#   VERSION        SemVer to stamp into the app. The default is 0.0.0-dev.
#   UNIVERSAL      Set to 1 to build for Apple silicon and Intel. The default is this Mac only.
#   SIGN_IDENTITY  codesign identity. The default is an ad-hoc signature.
#
# macOS ties the permissions of the app to its signature. With an ad-hoc
# signature you must allow the app again after each changed build.
set -euo pipefail
cd "$(dirname "$0")/.."

version="$(bash .github/scripts/derive-release-version.sh "v${VERSION:-0.0.0-dev}")"
# Apple allows only numbers here, so 1.2.0-rc.1 becomes 1.2.0.
bundle_version="${version%%[-+]*}"
identity="${SIGN_IDENTITY:--}"

flags=(-c release --product TocToc)
if [[ "${UNIVERSAL:-0}" == 1 ]]; then
  flags+=(--arch arm64 --arch x86_64)
fi
swift build "${flags[@]}"
binary="$(swift build "${flags[@]}" --show-bin-path)/TocToc"

app=build/TocToc.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/TocToc"
cp LICENSE "$app/Contents/Resources/LICENSE"
cp Support/Info.plist "$app/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$bundle_version" "$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$bundle_version" "$app/Contents/Info.plist"

sign=(--force --options runtime --sign "$identity")
if [[ "$identity" != "-" ]]; then
  sign+=(--timestamp)
fi
codesign "${sign[@]}" "$app"
codesign --verify --deep --strict "$app"
echo "Built $app $version ($(lipo -archs "$app/Contents/MacOS/TocToc"))"
