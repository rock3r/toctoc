#!/usr/bin/env bash
# Checks which text release-notes.sh takes from a changelog.
set -euo pipefail
script="$(dirname "$0")/../../scripts/release-notes.sh"
changelog="$(mktemp "${TMPDIR:-/tmp}/toctoc-changelog.XXXXXX")"
trap 'rm -f "$changelog"' EXIT
printf '%s\n' '# Changelog' '' '## 1.10.0' '' 'Ten.' '' '- One' '' '## 1.1.0-rc.2' '' 'Second try.' '' \
  '## 1.1.0' '' 'One.' '' '## 1.0.0' '' > "$changelog"

expect() {
  local actual
  actual="$(bash "$script" "$1" "$changelog")"
  [[ "$actual" == "$2" ]] || { echo "$1 gave: $actual" >&2; exit 1; }
}
expect 1.10.0 $'Ten.\n\n- One'
expect 1.1.0 'One.'
expect 1.1.0-rc.1 'One.'
expect 1.1.0-rc.2 'Second try.'
# An empty section, a missing one, and a dot that must not match any character.
for version in 1.0.0 2.0.0 1.1 1x1.0; do
  if bash "$script" "$version" "$changelog" >/dev/null 2>&1; then
    echo "$version should be refused" >&2
    exit 1
  fi
done
echo "Release notes: OK"
