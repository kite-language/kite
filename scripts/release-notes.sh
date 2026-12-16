#!/bin/bash
# The release notes of a tag: docs/release-notes/<tag>.md
#
#   scripts/release-notes.sh v1.0.0      print the notes (fails when they are missing or malformed)
#   scripts/release-notes.sh --check     check the notes of the version in compiler/kite.toml
#
# The release workflow publishes the output of this script as the text of the GitHub release.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [ "${1:-}" = "--check" ]; then
  V="$(sed -n 's/^version *= *"\(.*\)"/\1/p' "$ROOT/compiler/kite.toml" | head -1)"
  [ -n "$V" ] || { echo "error: no version in compiler/kite.toml" >&2; exit 1; }
  TAG="v$V"; QUIET=1
else
  TAG="${1:?usage: release-notes.sh <tag> | --check}"; QUIET=0
fi
case "$TAG" in v[0-9]*) ;; *) echo "error: '$TAG' is not a release tag (expected v<major>.<minor>.<patch>)" >&2; exit 1 ;; esac
F="$ROOT/docs/release-notes/$TAG.md"
[ -f "$F" ] || { echo "error: no release notes for $TAG: write docs/release-notes/$TAG.md (see docs/release-notes/README.md)" >&2; exit 1; }
[ -s "$F" ] || { echo "error: $F is empty" >&2; exit 1; }
first="$(head -1 "$F")"
[ "$first" = "# Kite ${TAG#v}" ] || { echo "error: the first line of $F must be '# Kite ${TAG#v}' (found: $first)" >&2; exit 1; }
if grep -q 'TODO' "$F"; then echo "error: $F still contains TODO" >&2; exit 1; fi
if [ "$QUIET" = 1 ]; then echo "release notes: $TAG ok"; else cat "$F"; fi
