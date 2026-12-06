# Bootstrapping: Kite compiled by Kite

```
stage0  archive/rust-stage0   Rust seed compiler (kept forever)
stage1  compiler/             the compiler written in Kite, built BY stage0
stage2  stage2/               stage1 compiling itself
stage3  stage3/               stage2 compiling itself: stage1 = stage2 = stage3 (same LLVM IR)
```

```
./build.sh          # stage0 → stage1 → stage2 → stage3 (fixed point)
./build.sh test     # + differential tests Kite vs Rust, examples, piece and language tests, checks of the new features
./build.sh status   # which phases are ported
```

## Status
Every phase is ported (since 0.4.0) and `./build.sh` proves the fixed point: stage1 (kitec built by the Rust seed) compiles `compiler/` into stage2, stage2 compiles it into stage3, and the LLVM
IR of the three is identical (stage1 is compared with its string constants sorted, since Rust emits them in HashMap order). The shipped `kite` is the stage-3 compiler; it only needs libc and clang.

## How a port is verified
Each phase is compared with the Rust one on all `.ki` files of the repository through *canonical dumps* (`scripts/difftest.sh`):
`kitec tokens|ast|desugar|inject|sema|ir|ll FILE`. Features that only the Kite compiler has (generics, lambdas, `num`, `when`, `?`, ...) are tested by `stdlib/tests/lang_test` instead.

## Keeping the seed compatible
The compiler's sources are compiled by the seed first, so they must not use features only the Kite compiler has: no generics, lambdas, `?`, `when`, `pub`, `num`, no `\x`/`\e`/`\r`/`\0` string escapes
(the seed's lexer reads them as plain letters: use `chr_byte(n)`), and the default pieces the compiler imports (`sys fs path process term time fmt types toml semver sha256`) must stay seed-compatible too.

## Pitfalls found on the way
- **Arena reallocation** while a pointer into it is held: loops over `ast.nodes[i].kids` need local copies, and `ast.nodes[i].field = <expression that creates nodes>` addresses the target *before*
  evaluating the right side, so compute the value into a local first (a crash that only shows in the self-compiled compiler).
- In `sema_program`, `ast` is a copy of the arena header and is stale after any instantiation: read through `s.ast` or refresh `ast.nodes = s.ast.nodes`.
- Quadratic string building: use lists + `join`.
