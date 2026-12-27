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

# The app finds Sparkle in Contents/Frameworks.
flags=(-c release --product TocToc -Xlinker -rpath -Xlinker @executable_path/../Frameworks)
if [[ "${UNIVERSAL:-0}" == 1 ]]; then
  flags+=(--arch arm64 --arch x86_64)
fi
swift build "${flags[@]}"
binary="$(swift build "${flags[@]}" --show-bin-path)/TocToc"

app=build/TocToc.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks"
cp "$binary" "$app/Contents/MacOS/TocToc"
cp LICENSE "$app/Contents/Resources/LICENSE"
sparkle=.build/artifacts/sparkle/Sparkle
cp "$sparkle/LICENSE" "$app/Contents/Resources/Sparkle-LICENSE"
framework="$app/Contents/Frameworks/Sparkle.framework"
ditto "$sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework" "$framework"
# Only an app with a sandbox needs these.
rm -rf "$framework/XPCServices" "$framework/Versions/B/XPCServices"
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

sign=(--force --sign "$identity")
# With an ad-hoc signature, the hardened runtime does not let the app load Sparkle.
if [[ "$identity" != "-" ]]; then
  sign+=(--options runtime --timestamp)
fi
# From the inside out. Sparkle's documentation says not to use --deep.
codesign "${sign[@]}" "$framework/Versions/B/Autoupdate"
codesign "${sign[@]}" "$framework/Versions/B/Updater.app"
codesign "${sign[@]}" "$framework"
codesign "${sign[@]}" "$app"
codesign --verify --deep --strict "$app"
# An app that cannot load Sparkle stops here, and not on the Mac of a user.
[[ "$("$app/Contents/MacOS/TocToc" --version)" == "$version" ]]
echo "Built $app $version ($(lipo -archs "$app/Contents/MacOS/TocToc"))"
