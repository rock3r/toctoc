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
# The menu shows this one, so that a pre-release is not mistaken for the release.
plutil -replace TocTocVersion -string "$version" "$app/Contents/Info.plist"

# The icon needs actool from Xcode 26 or later. It writes Assets.car and AppIcon.icns.
icon_info="$(mktemp)"
trap 'rm -f "$icon_info"' EXIT
xcrun actool Support/AppIcon.icon \
  --compile "$app/Contents/Resources" \
  --app-icon AppIcon \
  --platform macosx \
  --target-device mac \
  --minimum-deployment-target 26.0 \
  --output-partial-info-plist "$icon_info" \
  --output-format human-readable-text \
  --warnings --errors
# actool can succeed and write no icon, so check the result.
if [[ ! -s "$app/Contents/Resources/Assets.car" ]] ||
  [[ "$(plutil -extract CFBundleIconName raw "$icon_info")" != AppIcon ]]; then
  echo "actool did not compile Support/AppIcon.icon" >&2
  exit 1
fi

sign=(--force --options runtime --sign "$identity")
if [[ "$identity" != "-" ]]; then
  sign+=(--timestamp)
fi
codesign "${sign[@]}" "$app"
codesign --verify --deep --strict "$app"
echo "Built $app $version ($(lipo -archs "$app/Contents/MacOS/TocToc"))"
