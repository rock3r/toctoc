#!/usr/bin/env bash
# Writes the signed appcast.xml for a release. Installed copies of TocToc read it to find updates.
# The text about the version comes from CHANGELOG.md.
#
# Usage: make-appcast.sh <TocToc-version.zip> <version> <appcast.xml>
#
# Environment:
#   UPDATE_PRIVATE_KEY  private half of SUPublicEDKey in Support/Info.plist (required)
#   DOWNLOAD_URL        folder that will hold the zip. The default is the GitHub release.
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "usage: $0 <TocToc-version.zip> <version> <appcast.xml>" >&2
  exit 64
fi

zip="$1"
version="$2"
output="$3"
: "${UPDATE_PRIVATE_KEY:?}"
release="https://github.com/rock3r/toctoc/releases"
tool="$(dirname "$0")/../.build/artifacts/sparkle/Sparkle/bin/generate_appcast"

work="$(mktemp -d "${TMPDIR:-/tmp}/toctoc-appcast.XXXXXX")"
trap 'rm -rf "$work"' EXIT
name="$(basename "$zip")"
cp "$zip" "$work/$name"
# Sparkle shows this text in its window. A person can skip versions, so it links to the others.
{
  "$(dirname "$0")/release-notes.sh" "$version"
  printf '\n[See all versions](%s)\n' "$release"
} > "$work/${name%.zip}.md"

# The tool reads the key from its input, so the key is not in the list of processes.
printf '%s' "$UPDATE_PRIVATE_KEY" | "$tool" \
  --ed-key-file - \
  --embed-release-notes \
  --download-url-prefix "${DOWNLOAD_URL:-$release/download/v$version}/" \
  --link "$release" \
  -o "$work/appcast.xml" "$work"

# The tool can succeed with a warning when the two halves of the key do not match.
if ! grep -q 'sparkle:edSignature=' "$work/appcast.xml"; then
  echo "The update is not signed. Is UPDATE_PRIVATE_KEY the other half of SUPublicEDKey?" >&2
  exit 1
fi
mkdir -p "$(dirname "$output")"
cp "$work/appcast.xml" "$output"
echo "Wrote $output"
