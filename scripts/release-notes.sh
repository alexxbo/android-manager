#!/bin/zsh
# Prints the CHANGELOG.md section of a version ($1, e.g. 1.0.0-alpha.1). Falls back to Unreleased when the
# section is missing, so a tag pushed before the changelog is renamed still gets notes.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${1:?usage: release-notes.sh <version>}"
section() {
  awk -v h="## [$1]" 'index($0, h) == 1 { on = 1; next } /^## \[/ { on = 0 } on' CHANGELOG.md
}
notes="$(section "$VERSION")"
[[ -n "${notes//[[:space:]]/}" ]] || notes="$(section Unreleased)"
[[ -n "${notes//[[:space:]]/}" ]] || { echo "No changelog entry for $VERSION or Unreleased" >&2; exit 1; }
print -r -- "$notes"
