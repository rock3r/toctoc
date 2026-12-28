#!/usr/bin/env bash
# Prints the section of CHANGELOG.md for a version. It fails when there is none.
#
# Usage: release-notes.sh <version> [changelog]
#
# A pre-release such as 0.2.0-rc.1 uses the section of 0.2.0 when it has no section of its own.
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "usage: $0 <version> [changelog]" >&2
  exit 64
fi

version="$1"
changelog="${2:-$(dirname "$0")/../CHANGELOG.md}"

section() {
  # $(...) also removes the empty lines at the end. sed removes those at the start.
  awk -v title="## $1" '/^## / { found = ($0 == title); next } found' "$changelog" | sed '/./,$!d'
}

notes="$(section "$version")"
if [[ -z "$notes" ]]; then
  notes="$(section "${version%%[-+]*}")"
fi
if [[ -z "$notes" ]]; then
  echo "CHANGELOG.md has no text for $version. Add a \"## ${version%%[-+]*}\" section." >&2
  exit 1
fi
printf '%s\n' "$notes"
