#!/usr/bin/env bash
# Checks which tags derive-release-version.sh accepts.
set -euo pipefail
script="$(dirname "$0")/derive-release-version.sh"

for tag in v0.1.0 v1.2.3-rc.1 v10.0.0; do
  [[ "$(bash "$script" "$tag")" == "${tag#v}" ]] || { echo "$tag should be accepted" >&2; exit 1; }
done
for tag in 0.1.0 v1 v1.2 v01.2.3 v1.2.3- "v1.2.3 " "v1.2.3;ls" ""; do
  if bash "$script" "$tag" >/dev/null 2>&1; then
    echo "'$tag' should be refused" >&2
    exit 1
  fi
done
echo "Release versions: OK"
