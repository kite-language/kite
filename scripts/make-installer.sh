#!/bin/bash
# Builds the Linux x86-64 installer: dist/installer/kite-<ver>-linux-x64.tar.gz
#
# The tarball is self-contained: install.sh (license + questionnaire), the native compiler (a static executable built by Kite's own
# code generator: no LLVM, no clang, no libc), the pieces registry, the docs, the examples, LICENSE, VERSION and SHA256SUMS.
#
#   scripts/make-installer.sh [--compiler PATH]      PATH = a kitec to build the shipped compiler with (default: compiler/target/kitec)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KC="$ROOT/compiler/target/kitec"
while [ $# -gt 0 ]; do case "$1" in --compiler) KC="$2"; shift 2 ;; *) echo "unknown option: $1" >&2; exit 2 ;; esac; done
[ -x "$KC" ] || { echo "error: $KC not found: run ./build.sh first" >&2; exit 1; }
VERSION="$(sed -n 's/^version *= *"\(.*\)"/\1/p' "$ROOT/compiler/kite.toml" | head -1)"; VERSION="${VERSION:-1.3.0}"
NAME="kite-$VERSION-linux-x64"; OUT="$ROOT/dist/installer"; STAGE="$OUT/$NAME"
rm -rf "$STAGE"; mkdir -p "$STAGE/bin"
# the shipped compiler is built natively, twice, and the two binaries must be identical (the native self-hosting fixed point)
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
export KITE_PIECES="$ROOT/pieces"
cp -r "$ROOT/compiler" "$W/c1"; (cd "$W/c1" && rm -rf target && "$KC" build --release --backend native -q >/dev/null)
cp -r "$ROOT/compiler" "$W/c2"; (cd "$W/c2" && rm -rf target && "$W/c1/target/release/kitec" build --release --backend native -q >/dev/null)
cmp -s "$W/c1/target/release/kitec" "$W/c2/target/release/kitec" || { echo "error: the native compiler does not reproduce itself" >&2; exit 1; }
cp "$W/c2/target/release/kitec" "$STAGE/bin/kite"; cp "$W/c2/target/release/kitec" "$STAGE/bin/kitec"; chmod 755 "$STAGE/bin/"*
cp -r "$ROOT/pieces" "$STAGE/pieces"; cp -r "$ROOT/docs" "$STAGE/docs"; cp -r "$ROOT/examples" "$STAGE/examples"
cp "$ROOT/LICENSE" "$STAGE/LICENSE"; cp "$ROOT/install.sh" "$STAGE/install.sh"; chmod 755 "$STAGE/install.sh"
cp "$ROOT/konfig.toml" "$STAGE/konfig.toml"; cp "$ROOT/scripts/konfig.sh" "$STAGE/konfig.sh"
find "$STAGE" -name target -type d -prune -exec rm -rf {} + 2>/dev/null || true
echo "$VERSION" > "$STAGE/VERSION"
(cd "$STAGE" && find . -type f ! -name SHA256SUMS | sort | sed 's|^\./||' | xargs sha256sum > SHA256SUMS)
(cd "$OUT" && tar -czf "$NAME.tar.gz" "$NAME")
echo "built $OUT/$NAME.tar.gz ($(du -h "$OUT/$NAME.tar.gz" | cut -f1))"
