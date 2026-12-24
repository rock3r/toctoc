#!/usr/bin/env bash
# Notarizes and staples a Developer ID signed app, then writes the release zip.
#
# Usage: notarize-app.sh <TocToc.app> <output.zip>
#
# Environment (all required):
#   APPLE_NOTARY_API_KEY_PATH  path to the App Store Connect API key (.p8)
#   APPLE_NOTARY_API_KEY_ID    API key ID
#   APPLE_NOTARY_API_ISSUER    API issuer ID
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "usage: $0 <TocToc.app> <output.zip>" >&2
  exit 64
fi

app="$1"
output="$2"
: "${APPLE_NOTARY_API_KEY_PATH:?}" "${APPLE_NOTARY_API_KEY_ID:?}" "${APPLE_NOTARY_API_ISSUER:?}"
notary=(--key "$APPLE_NOTARY_API_KEY_PATH" --key-id "$APPLE_NOTARY_API_KEY_ID" --issuer "$APPLE_NOTARY_API_ISSUER")

codesign --verify --deep --strict --verbose=2 "$app"

work="$(mktemp -d "${TMPDIR:-/tmp}/toctoc-notarize.XXXXXX")"
trap 'rm -rf "$work"' EXIT
ditto -c -k --sequesterRsrc --keepParent "$app" "$work/TocToc.zip"

# Keep going after an error here, so that the reason is printed below.
result="$(xcrun notarytool submit "$work/TocToc.zip" "${notary[@]}" --timeout 30m --wait 2>&1)" || true
printf '%s\n' "$result"
if ! grep -q 'status: Accepted' <<<"$result"; then
  submission_id="$(awk '/^[[:space:]]*id:/ { print $2; exit }' <<<"$result")"
  if [[ -n "$submission_id" ]]; then
    echo "Apple notarization log for $submission_id:"
    xcrun notarytool log "$submission_id" "${notary[@]}" || true
  fi
  exit 1
fi

xcrun stapler staple "$app"
mkdir -p "$(dirname "$output")"
rm -f "$output"
ditto -c -k --sequesterRsrc --keepParent "$app" "$output"
"$(dirname "$0")/verify-release-zip.sh" "$output"
echo "Notarized $output"
