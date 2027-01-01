#!/bin/bash
# Kite build + bootstrap.
#
#   ./build.sh            build everything that can be built (see stages below)
#   ./build.sh test       same, then run the differential tests (Kite vs Rust)
#   ./build.sh status     show which compiler phases are ported to Kite
#   ./build.sh clean      remove build outputs (see also ./clean.sh)
#   ./build.sh --fresh    also rebuild the Rust seed from scratch (default: only kitec and the stage dirs are rebuilt)
#
# Stages
#   stage0  the Rust compiler (archive/rust-stage0)          built with cargo + clang
#   stage1  kitec, the compiler written in Kite (compiler/)   compiled by stage0
#   stage2  kitec compiled by stage1 itself                   (needs the full port)
#   stage2 must produce the same LLVM IR as stage1; when it does, compiler/BOOTSTRAPPED
#   is written and kitec can replace the Rust compiler.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
. "$ROOT/scripts/konfig.sh"
MAXNATIVE="$(konfig_get "$ROOT/konfig.toml" tests native_binary_max_bytes 65536)"
STAGE0_DIR="$ROOT/archive/rust-stage0"
STAGE0_TARGET="$STAGE0_DIR/target"   # always ours, whatever CARGO_TARGET_DIR says
STAGE0="${KITE_STAGE0:-$STAGE0_TARGET/release/kite}"
KITEC="$ROOT/compiler/target/kitec"

# On Windows the executables carry an .exe suffix: pick whichever exists.
exe() { if [ -f "$1.exe" ]; then echo "$1.exe"; else echo "$1"; fi; }

bold() { printf '\033[1m%s\033[0m\n' "$*"; }
# A failed check is printed where it happens and fails `./build.sh test` at the end (Linux x86-64; elsewhere it is only shown).
FAILS="$(mktemp)"
fail() { echo "$1"; echo "$1" >> "$FAILS"; }

FRESH=0
if [ "${1:-}" = "--fresh" ]; then FRESH=1; shift; fi

case "${1:-build}" in
  clean)  exec "$ROOT/clean.sh" ;;
  status)
    [ -x "$KITEC" ] || { echo "kitec not built yet: run ./build.sh"; exit 1; }
    bold "phases ported to Kite:"; "$KITEC" --capabilities | sed 's/^/  - /'
    [ -f "$ROOT/compiler/BOOTSTRAPPED" ] && echo "bootstrap: COMPLETE" || echo "bootstrap: in progress"
    exit 0 ;;
esac

# The Rust crate keeps its own frozen copy of the prelude (it must be self-contained for
# `cross`/Docker builds); warn when it drifts from the canonical stdlib/prelude.
for f in core.ki map.tpl; do
  cmp -s "$ROOT/stdlib/prelude/$f" "$STAGE0_DIR/src/prelude/$f" || \
    echo "warning: stdlib/prelude/$f differs from archive/rust-stage0/src/prelude/$f (stage0 uses its own copy)" >&2
done

# Never trust old outputs: stage1/2/3 and their build caches (target/, .fingerprint) are always rebuilt.
rm -rf "$ROOT/compiler/target" "$ROOT/stage2" "$ROOT/stage3" "$ROOT/compiler/BOOTSTRAPPED"
if [ "$FRESH" = 1 ]; then rm -rf "$STAGE0_TARGET"; fi

bold "==> stage0: Rust compiler"
# (always run cargo: it is incremental, and a stale seed or example binary would make the Kite-vs-Rust comparisons lie)
if [ -z "${KITE_STAGE0:-}" ]; then
  (cd "$STAGE0_DIR" && CARGO_TARGET_DIR="$STAGE0_TARGET" cargo build -q --release --bins --examples 2>&1 | grep -v "^warning\|^ *|\|^ *-->\|^ *=\|^$\|^[0-9 ]*|" || true)
fi
STAGE0="$(exe "$STAGE0")"
[ -e "$STAGE0" ] || { echo "error: stage0 binary not found at $STAGE0" >&2; exit 1; }

# kitec embeds the prelude (compiler/src/prelude_data.ki is generated from stdlib/prelude/)
"$ROOT/scripts/gen-prelude.sh" >/dev/null

# kitec also embeds konfig.toml (compiler/src/konfig_data.ki is generated from compiler/konfig.toml); when an assembler is there, the
# machine code in konfig.toml must still be what compiler/runtime/ assembles to
command -v python3 >/dev/null || { echo "error: python3 is needed to generate compiler/src/konfig_data.ki" >&2; exit 1; }
python3 "$ROOT/scripts/gen-konfig.py"
if command -v as >/dev/null 2>&1 && command -v objcopy >/dev/null 2>&1; then
  python3 "$ROOT/scripts/gen-konfig.py" --check || { echo "error: konfig.toml is out of date: run scripts/gen-konfig.py --assemble" >&2; exit 1; }
fi

bold "==> stage1: kitec (Kite) compiled by stage0"
(cd "$ROOT/compiler" && "$STAGE0" build --release)
KITEC="$(exe "$ROOT/compiler/target/kitec")"

PORTED="$("$KITEC" --capabilities | tr '\n' ' ')"
echo "    ported phases: $PORTED"
if echo "$PORTED" | grep -qw build; then
  bold "==> stage2: kitec compiled by kitec (stage1)"
  for n in stage2 stage3; do rm -rf "$ROOT/$n" && mkdir -p "$ROOT/$n" && cp -r "$ROOT/compiler/." "$ROOT/$n/" && rm -rf "$ROOT/$n/target"; done
  (cd "$ROOT/stage2" && "$KITEC" build --release --backend llvm)
  bold "==> stage3: kitec compiled by stage2 (fixed point)"
  (cd "$ROOT/stage3" && "$(exe "$ROOT/stage2/target/release/kitec")" build --release --backend llvm)
  # Rust emits string constants in HashMap order: compare stage1 with the constants sorted.
  n1=$(python3 "$ROOT/scripts/llnorm.py" < "$ROOT/compiler/target/kitec.ll" | python3 -c 'import sys,hashlib;print(hashlib.md5(sys.stdin.buffer.read()).hexdigest())')
  n2=$(python3 "$ROOT/scripts/llnorm.py" < "$ROOT/stage2/target/release/kitec.ll" | python3 -c 'import sys,hashlib;print(hashlib.md5(sys.stdin.buffer.read()).hexdigest())')
  if [ "$n1" = "$n2" ] && cmp -s "$ROOT/stage2/target/release/kitec.ll" "$ROOT/stage3/target/release/kitec.ll"; then
    echo "    stage1 = stage2 = stage3 (identical LLVM IR): bootstrap complete; shipping stage3"
    date -u +%FT%TZ > "$ROOT/compiler/BOOTSTRAPPED"
    mkdir -p "$ROOT/compiler/target" && S3="$(exe "$ROOT/stage3/target/release/kitec")"; case "$S3" in *.exe) cp "$S3" "$ROOT/compiler/target/kite.exe" ;; *) cp "$S3" "$ROOT/compiler/target/kite" ;; esac
    echo "    self-hosted compiler (stage3): compiler/target/kite (does not need Rust or cargo)"
  else
    echo "error: stage2/stage3 differ from stage1" >&2; exit 1
  fi
else
  bold "==> stage2: skipped (the port of the remaining phases is in progress; ./build.sh status)"
fi

if [ "${1:-}" = "test" ]; then
  bold "==> differential tests (Kite vs Rust)"
  cd "$ROOT"
  # Lexing and parsing are compared on every source, the compiler's own included. The later phases are compared on
  # programs written in the language the Rust seed knows: the compiler's sources use features that only the Kite
  # compiler has (`piece.function()`, uniform call syntax, f-strings of pieces), which the seed resolves differently.
  FILES=$(ls examples/*.ki examples/*/*.ki stdlib/prelude/core.ki compiler/src/*.ki)
  PROGRAMS=$(ls examples/*.ki examples/*/*.ki stdlib/prelude/core.ki)
  export KITE_STAGE0_TARGET="$STAGE0_TARGET"
  scripts/difftest.sh tokens $FILES
  scripts/difftest.sh ast $FILES
  # `desugar` is not compared: Kite's uniform-call rewrite runs before class information is complete, so it turns
  # `m.set(..)` into `Call set` where the seed keeps `MethodCall` in the non-injected dump; `inject` agrees.
  scripts/difftest.sh inject $PROGRAMS
  scripts/difftest.sh sema $PROGRAMS
  scripts/llcmp.sh $PROGRAMS
  bold "==> examples with recorded output, built by the self-hosted compiler"
  [ -e "$(exe "$ROOT/stage2/target/release/kitec")" ] && scripts/runexamples.sh "$(exe "$ROOT/stage2/target/release/kitec")"
  bold "==> default pieces tests"
  (cd "$ROOT/stdlib/tests/std_test" && KITE_PIECES="$ROOT/pieces" "$(exe "$ROOT/stage2/target/release/kitec")" run -q)
  bold "==> new default and community pieces"
  (cd "$ROOT/stdlib/tests/pieces2_test" && KITE_PIECES="$ROOT/pieces" "$(exe "$ROOT/stage2/target/release/kitec")" run -q)
  bold "==> language feature tests (kite test)"
  (cd "$ROOT/stdlib/tests/lang_test" && KITE_PIECES="$ROOT/pieces" "$(exe "$ROOT/stage2/target/release/kitec")" test)
  bold "==> dead-code removal (--storage): the same tests with unused functions dropped"
  (cd "$ROOT/stdlib/tests/lang_test" && KITE_STORAGE=1 KITE_PIECES="$ROOT/pieces" "$(exe "$ROOT/stage2/target/release/kitec")" test)
  (cd "$ROOT/stdlib/tests/std_test" && KITE_STORAGE=1 KITE_PIECES="$ROOT/pieces" "$(exe "$ROOT/stage2/target/release/kitec")" run -q)
  (cd "$ROOT/stdlib/tests/pieces2_test" && KITE_STORAGE=1 KITE_PIECES="$ROOT/pieces" "$(exe "$ROOT/stage2/target/release/kitec")" run -q)
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"; export KITE_PIECES="$ROOT/pieces"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT; cd "$W"; "$KC" init shr >/dev/null; cd shr
    printf 'use std.strings\nuse std.json\nmake unused(n: int) -> int:\n    return n * 2\n\nmake main():\n    print(strings.upper("kite"))\n' > src/main.ki
    "$KC" build --release --backend llvm -q >/dev/null; A=$(wc -c < target/release/shr)
    "$KC" build --release --storage --backend llvm -q >/dev/null; B=$(wc -c < target/release/shr)
    [ "$(./target/release/shr)" = "KITE" ] && [ "$B" -lt "$A" ] && echo "--storage: output unchanged, binary $A -> $B bytes: ok"
  )
  bold "==> signature, native back end, freestanding runtime"
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"; export KITE_PIECES="$ROOT/pieces"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT; cd "$W"
    "$KC" init sig >/dev/null && cd sig
    printf 'make fib(n: int) -> int:\n    if n < 2:\n        return n\n    return fib(n - 1) + fib(n - 2)\n\nmake main():\n    print(fib(20))\n' > src/main.ki
    "$KC" build -q >/dev/null; "$KC" inspect target/debug/sig | grep -q "language=Kite" && echo "inspect: ok"
    [ "$(./target/debug/sig)" = "6765" ] && echo "llvm back end: ok"
    "$KC" build --release --backend native -q >/dev/null; [ "$(./target/release/sig)" = "6765" ] && echo "native back end: ok"
    printf 'make count_a(s: string) -> int:\n    n = 0\n    i = 0\n    while i < len(s):\n        if char_at(s, i) == 97:\n            n = n + 1\n        i = i + 1\n    return n\n\nmake main():\n    print(len("hello"))\n    print(count_a("banana bandana"))\n' > src/main.ki
    rm -rf target; "$KC" build --release --backend native -q >/dev/null
    [ "$(./target/release/sig | tr '\n' ' ')" = "5 6 " ] && [ "$(wc -c < target/release/sig)" -lt 4096 ] && echo "native back end (len, char_at): ok"
    # native back end: lists, bounds errors, constants folded into list operations (same output as the LLVM back end)
    for t in "$ROOT"/stdlib/tests/native/*.ki; do
      n=$(basename "$t" .ki); rm -rf target; cp "$t" src/main.ki
      "$KC" build --release --backend native -q >/dev/null 2>&1 || { fail "native $n: FAILED to build"; continue; }
      code=0; ./target/release/sig > out.txt 2>&1 || code=$?
      if cmp -s out.txt "${t%.ki}.out" && [ "$code" = "$(cat "${t%.ki}.exit")" ] && [ "$(wc -c < target/release/sig)" -lt "$MAXNATIVE" ]; then echo "native $n: ok"; else fail "native $n: MISMATCH"; fi
    done
    # programs that once crashed the compiler (all of them are valid)
    for t in "$ROOT"/stdlib/tests/fuzz_regressions/*.ki; do
      n=$(basename "$t" .ki); cp "$t" src/main.ki
      if "$KC" check >/dev/null 2>&1; then echo "regression $n: ok"; else fail "regression $n: FAILED"; fi
    done
    # programs that must be refused, with the expected code
    for t in "$ROOT"/stdlib/tests/must_fail/*.ki; do
      n=$(basename "$t" .ki); cp "$t" src/main.ki; code=${n%%_*}
      out=$("$KC" check 2>&1 || true)   # check exits 1 here, which pipefail would report
      if grep -q "error\\[$code\\]" <<<"$out"; then echo "refused $n: ok"; else fail "refused $n: FAILED"; fi
    done
    # a Kite library: built, then loaded at another address and called (stdlib/tests/klib/check.py)
    if [ "$(uname -s)-$(uname -m)" = Linux-x86_64 ]; then
      kt=$(mktemp -d); cp -r "$ROOT"/stdlib/tests/klib/kite.toml "$ROOT"/stdlib/tests/klib/src "$kt"/
      if (cd "$kt" && "$KC" build --lib-kite -q) && python3 "$ROOT"/stdlib/tests/klib/check.py "$kt"/target/debug/mathlib.klib; then
        echo "klib library: ok"; else fail "klib library: FAILED"; fi
      # the same library loaded by a Kite program (`extern klib`), then refused once its declared type is wrong
      if (cd "$kt" && "$KC" build --lib-kite -q) && cp -r "$ROOT"/stdlib/tests/klib/app "$kt"/app \
          && (cd "$kt"/app && "$KC" build -q) && cp "$kt"/target/debug/mathlib.klib "$kt"/app/target/debug/ \
          && diff <("$kt"/app/target/debug/app) "$ROOT"/stdlib/tests/klib/app/expected.txt; then
        echo "klib loading: ok"; else fail "klib loading: FAILED"; fi
      if (cd "$kt"/app && sed -i 's/b: int) -> int/b: int) -> float/' src/main.ki && "$KC" build -q) \
          && ! "$kt"/app/target/debug/app >/dev/null 2>&1; then
        echo "klib signature mismatch refused: ok"; else fail "klib signature mismatch refused: FAILED"; fi
      rm -rf "$kt"
    fi
    # exceptions (docs/errors.md): the same output from both back ends, each program in a project of its own
    for t in "$ROOT"/stdlib/tests/errors/*.ki; do
      n=$(basename "$t" .ki); et=$(mktemp -d); mkdir "$et"/src; cp "$t" "$et"/src/main.ki
      printf '[package]\nname = "e"\nversion = "0.1.0"\n' > "$et"/kite.toml
      for b in llvm native; do
        [ "$b" = native ] && [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ] && continue
        out=$(cd "$et" && rm -rf target && "$KC" build --backend "$b" -q >/dev/null 2>&1 && { ./target/debug/e 2>&1 || true; })
        if [ "$out" = "$(cat "${t%.ki}.out")" ]; then echo "errors $n ($b): ok"; else fail "errors $n ($b): FAILED"; printf '%s\n' "$out" | head -5; fi
      done
      rm -rf "$et"
    done
    # an error inside an f-string is reported on its line, once
    printf 'make main():\n    x = 1\n    print(f"a {missing}")\n' > src/main.ki
    out=$("$KC" check 2>&1 || true)
    if [ "$(grep -c '^error\[' <<<"$out")" = 1 ] && grep -q 'main.ki:3:' <<<"$out"; then echo "f-string position: ok"; else fail "f-string position: FAILED"; fi
    # 2 000 000 append/pop of a record: memory must not grow (no element gets a block of its own here)
    if [ "$(uname -s)-$(uname -m)" = Linux-x86_64 ]; then
      mt=$(mktemp -d); mkdir "$mt"/src; cp "$ROOT"/stdlib/tests/memory/churn.ki "$mt"/src/main.ki
      printf '[package]\nname = "m"\nversion = "0.1.0"\n' > "$mt"/kite.toml
      if (cd "$mt" && "$KC" build --release -q) && python3 "$ROOT"/stdlib/tests/memory/check.py "$mt"/target/release/m 40; then
        echo "list memory: ok"; else fail "list memory: FAILED"; fi
      # lists that stay inside their function are freed (155 MB before 1.7.0)
      cp "$ROOT"/benchmarks/programs/records.ki "$mt"/src/main.ki
      if (cd "$mt" && "$KC" build --release -q) && python3 "$ROOT"/stdlib/tests/memory/check.py "$mt"/target/release/m 30; then
        echo "freed lists: ok"; else fail "freed lists: FAILED"; fi
      # a list of 20 000 000 numbers fits in the native heap
      cp "$ROOT"/benchmarks/programs/sieve.ki "$mt"/src/main.ki
      if (cd "$mt" && "$KC" build --release -q) && python3 "$ROOT"/stdlib/tests/memory/check.py "$mt"/target/release/m 450; then
        echo "large list: ok"; else fail "large list: FAILED"; fi
      rm -rf "$mt"
    fi
    # Windows IR regression (timespec_get declared and defined twice): the IR must at least compile to an object
    cd .. && "$KC" init win >/dev/null && cd win
    printf 'use std.time\nmake main():\n    print(time.now_ms())\n' > src/main.ki
    "$KC" build -q --target x86_64-pc-windows-msvc >/dev/null 2>&1 || true
    clang -c --target=x86_64-pc-windows-msvc -x ir target/x86_64-pc-windows-msvc/debug/win.ll -o win.obj 2>/dev/null && echo "windows IR: ok"
    cd .. && "$KC" init os >/dev/null && cd os
    printf 'make _start():\n    names = ["kite", "os"]\n    append(names, "boot")\n    i = 0\n    i.incr()\n' > src/main.ki
    if command -v ld.lld >/dev/null 2>&1; then
      "$KC" target add x86_64-unknown-none >/dev/null 2>&1
      "$KC" build --target x86_64-unknown-none -q >/dev/null
      [ "$(nm -u target/x86_64-unknown-none/debug/os.elf | wc -l)" = "0" ] && echo "freestanding core runtime: ok"
    else echo "freestanding core runtime: skipped (no ld.lld)"; fi
  )
  bold "==> visibility (pub / private)"
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
    cp -r "$ROOT/pieces" "$W/reg"; mkdir -p "$W/reg/community"; cp -r "$ROOT/stdlib/tests/visibility/vis" "$W/reg/community/vis"
    export KITE_PIECES="$W/reg"; cd "$W"; "$KC" init app >/dev/null; cd app; "$KC" add vis >/dev/null
    cp "$ROOT/stdlib/tests/visibility/ok.ki" src/main.ki
    [ "$("$KC" run -q 2>/dev/null)" = "18" ] && echo "pub items usable from another piece: ok"
    cp "$ROOT/stdlib/tests/visibility/private.ki" src/main.ki
    N=$("$KC" check 2>&1 | grep -c "E0080" || true); [ "$N" = "3" ] && echo "private items rejected (function, type, const): ok"
  )
  bold "==> constants cannot be assigned"
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"; export KITE_PIECES="$ROOT/pieces"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT; cd "$W"; "$KC" init cst >/dev/null; cd cst
    printf 'const LIMIT = 3\n\nmake main():\n    const LOCAL = 4\n    LOCAL = 5\n    LOCAL += 1\n    LIMIT = 9\n    ok = 1\n    ok = 2\n' > src/main.ki
    N=$("$KC" check 2>&1 | grep -c "E0124" || true); [ "$N" = "3" ] && echo "assignments to constants rejected (E0124): ok"
  )
  bold "==> conditional compilation (when)"
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"; export KITE_PIECES="$ROOT/pieces"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT; cd "$W"; "$KC" init cfg >/dev/null; cd cfg
    printf 'when windows:\n    make who() -> string:\n        return "win-only-text"\nelse:\n    make who() -> string:\n        return "other-only-text"\n\nmake main():\n    print(who())\n' > src/main.ki
    "$KC" build -q --target x86_64-pc-windows-msvc >/dev/null 2>&1 || true
    L=target/x86_64-pc-windows-msvc/debug/cfg.ll
    [ "$(grep -c win-only-text $L)" -ge 1 ] && [ "$(grep -c other-only-text $L)" = "0" ] && echo "when: windows target keeps only the windows code: ok"
    "$KC" build -q --backend llvm >/dev/null 2>&1; [ "$(grep -c other-only-text target/debug/cfg.ll)" -ge 1 ] && [ "$(grep -c win-only-text target/debug/cfg.ll)" = "0" ] && echo "when: host build drops the windows code: ok"
  )
  bold "==> integer overflow (debug panics, release wraps)"
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"; export KITE_PIECES="$ROOT/pieces"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT; cd "$W"; "$KC" init ovf >/dev/null; cd ovf
    printf 'make main():\n    big = 9223372036854775807\n    print(wrapping_add(big, 1))\n    print(big + 1)\n' > src/main.ki
    OUT="$("$KC" run -q 2>&1 || true)"; case "$OUT" in *"integer overflow"*) echo "debug build panics on overflow: ok";; esac
    OUT="$("$KC" run -q --release 2>&1 || true)"; case "$OUT" in *"-9223372036854775808"*"-9223372036854775808"*) echo "release build wraps around: ok";; esac
  )
  bold "==> the ? operator"
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"; export KITE_PIECES="$ROOT/pieces"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT; cd "$W"; "$KC" init qq >/dev/null; cd qq
    printf 'use std.result\nmake f() -> Result<int, string>:\n    r = Result<int, string>()\n    return result.ok(r, 1)\n\nmake g() -> int:\n    x = f()?\n    return x\n\nmake main():\n    print(g())\n' > src/main.ki
    OUT="$("$KC" check 2>&1 || true)"; case "$OUT" in *E0144*) echo "? outside a Result/Option function rejected (E0144): ok";; esac
  )
  bold "==> coloured diagnostics"
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"; export KITE_PIECES="$ROOT/pieces"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT; cd "$W"; "$KC" init col >/dev/null; cd col
    printf 'make main():\n    x = 1 + "a"\n' > src/main.ki
    ESC="$(printf '\033')"
    OUT="$(KITE_COLOR=always "$KC" check 2>&1 || true)"; case "$OUT" in *"$ESC[1;31m"*) echo "colour on request: ok";; esac
    OUT="$("$KC" check 2>&1 || true)"; case "$OUT" in *"$ESC"*) ;; *) echo "no colour when piped: ok";; esac
    OUT="$(NO_COLOR=1 KITE_COLOR=always "$KC" check 2>&1 || true)"; case "$OUT" in *"$ESC"*) ;; *) echo "NO_COLOR respected: ok";; esac
  )
  bold "==> konfig.toml of a project (its values are part of the program, in both back ends)"
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"; export KITE_PIECES="$ROOT/pieces"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT; cp -r "$ROOT/stdlib/tests/konfig_project" "$W/p"; cd "$W/p"
    for be in native llvm; do
      rm -rf target; "$KC" build --release --backend $be -q >/dev/null 2>&1 && ./target/release/konfig_project > out.txt 2>&1
      cmp -s out.txt expected.txt && echo "konfig project ($be): ok" || fail "konfig project ($be): MISMATCH"
    done
    # a change of konfig.toml rebuilds the program
    sed -i 's/port = 8080/port = 9090/' konfig.toml; "$KC" build --release -q >/dev/null 2>&1
    [ "$(./target/release/konfig_project | sed -n 3p)" = "9090" ] && echo "konfig project: a change rebuilds: ok" || fail "konfig project: a change rebuilds: MISMATCH"
  )
  bold "==> native self-hosting (the compiler built without LLVM recompiles itself)"
  (
    KC="$(exe "$ROOT/stage2/target/release/kitec")"; export KITE_PIECES="$ROOT/pieces"
    W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
    # 1. the shipped compiler builds itself with the native back end (no LLVM, no libc) -> kitec-n1
    cp -r "$ROOT/compiler" "$W/n1"; (cd "$W/n1" && rm -rf target && "$KC" build --release --backend native -q >/dev/null 2>&1)
    # 2. kitec-n1 builds the compiler again, natively -> kitec-n2; the two native binaries must be identical
    cp -r "$ROOT/compiler" "$W/n2"; (cd "$W/n2" && rm -rf target && "$W/n1/target/release/kitec" build --release --backend native -q >/dev/null 2>&1)
    if cmp -s "$W/n1/target/release/kitec" "$W/n2/target/release/kitec"; then
      echo "native self-hosting: ok ($(wc -c < "$W/n1/target/release/kitec") bytes, identical)"
    else
      fail "native self-hosting: MISMATCH"
    fi
  )
  bold "==> installer (license, questionnaire, integrity, uninstall; the installed compiler runs without clang)"
  scripts/test-installer.sh || fail "installer: FAILED"
  if python3 -c 'import markdown' 2>/dev/null; then
    bold "==> website matches the documentation"
    before=$(cd "$ROOT/website" && find . -type f -exec sha256sum {} + | sort -k2)
    PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/scripts/build-site.py" >/dev/null
    if [ "$before" = "$(cd "$ROOT/website" && find . -type f -exec sha256sum {} + | sort -k2)" ]; then echo "website: up to date"
    else fail "website: FAILED (it was out of date and has just been rebuilt: commit website/)"; exit 1; fi
  fi
  bold "==> piece registry verification"
  KITE="$(exe "$ROOT/stage2/target/release/kitec")" scripts/verify-pieces.sh
  if [ -s "$FAILS" ] && [ "$(uname -s)-$(uname -m)" = Linux-x86_64 ]; then
    bold "==> failed checks"; cat "$FAILS"; exit 1
  fi
fi
