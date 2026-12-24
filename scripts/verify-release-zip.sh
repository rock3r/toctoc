#!/usr/bin/env bash
# Checks the exact app that a user gets from the release zip. It changes nothing in the app.
#
# Usage: verify-release-zip.sh <TocToc.zip>
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <TocToc.zip>" >&2
  exit 64
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/toctoc-verify.XXXXXX")"
trap 'rm -rf "$work"' EXIT
ditto -x -k "$1" "$work"
app="$work/TocToc.app"

test -x "$app/Contents/MacOS/TocToc"
codesign --verify --deep --strict --verbose=2 "$app"
xcrun stapler validate "$app"
spctl --assess --type execute --verbose=4 "$app"
