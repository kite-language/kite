#!/bin/bash
# Tests the installer: license refusal, questionnaire, non-interactive mode, a working install without clang or KITE_PIECES, the
# integrity check and the uninstall. Run after ./build.sh (needs compiler/target/kitec).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "installer: $1: ok"; }; bad() { echo "installer: $1: FAILED"; fail=1; }
"$ROOT/scripts/make-installer.sh" >"$T/make.log" 2>&1 || { cat "$T/make.log"; echo "installer: build: FAILED"; exit 1; }
NAME="kite-$(cat "$ROOT/dist/installer"/*/VERSION | head -1)-linux-x64"
tar -xzf "$ROOT/dist/installer/$NAME.tar.gz" -C "$T"; I="$T/$NAME"

# 1. the license must be accepted: anything but "yes" installs nothing
printf 'no\n' | "$I/install.sh" --prefix "$T/p1" >"$T/o1" 2>&1; rc=$?
[ $rc -ne 0 ] && [ ! -e "$T/p1" ] && grep -q "not accepted" "$T/o1" && ok "license refused installs nothing" || bad "license refusal"
printf '' | "$I/install.sh" --prefix "$T/p1b" >/dev/null 2>&1; [ ! -e "$T/p1b" ] && ok "end of input installs nothing" || bad "end of input"

# 2. the questionnaire: license, std, community, docs, examples, PATH, confirmation
printf 'yes\ny\nn\nn\ny\nn\ny\n' | HOME="$T/home" "$I/install.sh" --prefix "$T/p2" >"$T/o2" 2>&1; rc=$?
[ $rc -eq 0 ] && [ -x "$T/p2/bin/kite" ] && [ -d "$T/p2/share/kite/pieces/std" ] && [ ! -d "$T/p2/share/kite/pieces/community" ] \
  && [ ! -d "$T/p2/share/doc/kite" ] && [ -d "$T/p2/share/kite/examples" ] && [ -f "$T/p2/share/kite/license-accepted" ] \
  && ok "questionnaire installs exactly the chosen components" || { cat "$T/o2"; bad "questionnaire"; }

# 3. non-interactive
"$I/install.sh" --accept-license --yes --components compiler,std --prefix "$T/p3" >"$T/o3" 2>&1 && [ -x "$T/p3/bin/kite" ] && [ ! -d "$T/p3/share/kite/examples" ] \
  && ok "non-interactive install" || bad "non-interactive"
"$I/install.sh" --yes --prefix "$T/p3x" >/dev/null 2>&1; [ ! -e "$T/p3x" ] && ok "--yes alone does not accept the license" || bad "--yes alone"

# 4. the installed compiler works without clang and without KITE_PIECES
SAFE="$T/bin"; mkdir -p "$SAFE"
for d in /usr/bin /bin; do for f in "$d"/*; do b="$(basename "$f")"; case "$b" in clang*|llc*|llvm*|opt|ld|ld.*|lld*|gcc*|cc|c++|g++|x86_64-linux-gnu-g*|rustc|cargo) ;; *) [ -e "$SAFE/$b" ] || ln -s "$f" "$SAFE/$b" 2>/dev/null ;; esac; done; done
( cd "$T" && rm -rf demo && env -i HOME="$T/home" PATH="$SAFE:$T/p3/bin" bash -c 'kite init demo >/dev/null && cd demo && kite run' ) >"$T/o4" 2>&1
grep -q "Hello, Kite!" "$T/o4" && ok "installed kite builds and runs a program (no clang, no KITE_PIECES)" || { cat "$T/o4"; bad "installed compiler"; }

# 5. integrity: a modified file is refused
cp -r "$I" "$T/bad"; echo "tamper" >> "$T/bad/pieces/REGISTRY"
"$T/bad/install.sh" --accept-license --yes --prefix "$T/p5" >"$T/o5" 2>&1; rc=$?
[ $rc -ne 0 ] && [ ! -e "$T/p5" ] && ok "a modified installer is refused" || bad "integrity check"

# 6. uninstall
"$I/install.sh" --uninstall --yes --prefix "$T/p3" >"$T/o6" 2>&1
[ ! -e "$T/p3/bin/kite" ] && [ ! -e "$T/p3/share/kite/install-manifest.txt" ] && ok "uninstall removes what was installed" || bad "uninstall"
"$I/install.sh" --uninstall --yes --prefix "$T/p3" >/dev/null 2>&1 && bad "second uninstall should fail" || ok "uninstalling twice reports an error"
exit $fail
