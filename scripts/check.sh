#!/usr/bin/env bash
# Runs the checks that a pull request must pass.
set -euo pipefail
cd "$(dirname "$0")/.."

swift format lint --strict --recursive Package.swift Sources Tests
bash .github/scripts/test-derive-release-version.sh
bash .github/scripts/test-release-notes.sh
swift test
