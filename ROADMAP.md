# Kite roadmap

1.0.0 is released: the 0.x line is finished (see the table). Later changes are 1.x releases. The compiler is written in Kite and compiles itself since 0.4.0.
"Planned" means decided but not started; dates are deliberately left open.

## Done
| version | what |
|---------|------|
| 0.4.0 | self-hosted compiler (stage1 = stage2 = stage3), `std.*` libraries |
| 0.4.1 | pieces (packages) with a `std/` and a `community/` registry, `piece.function()` calls, threads (`spawn`), memory builtins, `kite.toml` metadata (`pkg_*()`), cargo-like `target/`, `kite target` for bare-metal OS builds, `kite test` / `fmt` / `doc`, `const`, `bool == bool`, `p[i]` on pointers, `float_of` / `int_of` + `std.math`, string escapes, `panic` / `assert` |
| 0.4.2 | the compiler's own source uses the default pieces instead of private copies; the Rust seed resolves `use std.<piece>`; default pieces are versioned with the language |
| 0.4.3 | the compiler calls pieces as `piece.function()` itself; 17 new default pieces (`random strings collections bits stats hex base64 crc32 url csv datetime log io glob http uuid utf8`) and 4 community pieces (`table ini progress diff`); reserved words allowed as member names (`random.string`, `glob.match`); portable low-level layer (no shell for environment, cwd, mkdir, clock, file tests; Windows-aware quoting); `build.sh` always rebuilds from clean caches; CI repaired (rustfmt, clippy, Windows link, macOS on the current runner) |
| 0.4.4 | `.incr()`/`.decr()`, multi-line method chains, uniform call syntax, keyword member names, string escapes; freestanding `--runtime core` (libc-free); binary signature and `kite inspect`; experimental native x86-64 back end (`--backend native`, integer subset); Windows link and portability fixes; the guide and the new site |
| 0.5.0 | `pub` / private items for pieces; generic functions, generic records and explicit type arguments (`first<int>(x)`), `std.option` / `std.result`; `num` (int or float); nested collections; local read-only `const`; reserved words usable as names; conditional compilation (`when windows:`); `--storage` (dead-code removal across pieces, size-optimised link); imports by name (`use piece.{a, b}`); `StrMap.remove`; coloured diagnostics; site in English, French and Spanish; Windows and macOS (Apple silicon and x86-64) CI fixes |
| 0.6.0 | function values and lambdas (`fn(int) -> int`, `|x| x + 1`), `std.iter` (`map`, `filter`, `reduce`, ...); everything from the 0.5.x interim builds is folded in |
| 0.7.0 | closures that capture variables (`base = 1000; add = |x: int| x + base`); the `?` operator on `Result` and `Option` (`x = digit(a)?`) with a new guide chapter on errors |
| 0.8.0 | `spawn` with closures, `std.channel` (generic channels between threads); integer overflow checks in debug builds (`panic: integer overflow`, `wrapping_add/sub/mul`); explicit type arguments on piece calls (`channel.new<int>()`) |
| 0.9.0 | the whole documentation site in English, French and Spanish (language, built-ins, pieces, targets, C interop, memory, architecture, bootstrap, editors all rewritten and translated); `panic` / `assert` report the source location; condition variables (`cond_*`) and a blocking `channel.recv` |
| 1.0.0 | nullable types (`int?`, `null`, `a ?? b`, `x == null`) on top of `Option<T>`; the 0.x line is declared finished at this feature set, the remaining items are listed under "Not in 1.0.0" |

## Road to 1.0.0
Each stage is ordered by how much it unlocks; version numbers are indicative. **1.0.0 is declared when every
box up to 0.12.0 is ticked, the whole test suite passes on Linux, macOS (Apple silicon) and Windows from the stage-3
compiler, and the syntax and the default pieces' API are frozen.**

### 1.0.0 -- released (see the table above)
1.0.0 ships everything listed in the table above. It was declared on the author's decision to stop at this feature set; the items below are **not implemented yet** and are the plan for the 1.x line
(they are additions: they do not change the syntax and behaviour of 1.0.0 programs). Nothing in the code base is frozen by tests beyond what `./build.sh test` covers.

### Not in 1.0.0 -- planned for 1.x
**The rest of the language**
- [ ] Function values and closures over lists, records and `num`; closure blocks freed automatically
- [ ] **Real namespaces**: functions of a piece live in `piece::function`, no global prefixes (`use piece.{a, b}` already works; to do: per-piece mangling of private items)
- [ ] **Generics** everywhere: `Map<K, V>` as library code (replaces the internal `StrMap_<T>` template), generic classes and enums
- [ ] `const` for any expression, evaluated once; compile-time constants in types (`[int; 8]`)
- [ ] `thread:` blocks, thread pools, thread-safe collections as pieces; `async` / `await` on top of the thread pool
- [ ] **Traits / interfaces** for shared behaviour without inheritance, operator overloading; optional chaining on nullable values
- [ ] `panic` backtrace; bounds-check elimination in release; `try` / `failed` that actually runs `failed`

**Systems and portability**
- [ ] `unsafe` blocks, `volatile`, packed structs, `@section` / `@no_mangle` attributes, inline assembly
- [ ] A libc-free `core` piece (own allocator, string and list runtime) so kernels need no C
- [ ] Debug information (lines and variables visible in gdb / lldb)
- [ ] A shell-free runtime on every OS (the remaining shell uses in `std.fs`, `std.process`, `std.git` replaced by system calls)
- [ ] First-class Windows and macOS: all releases built and tested from the stage-3 compiler (the Windows/macOS fixes of 0.5.2 are only confirmed by the CI)

**Ecosystem and tooling**
- [ ] Language server (diagnostics, go to definition, completion), AST-based `kite fmt`, `kite doc` as HTML, `kite bench` with comparison
- [ ] Remote registry mirror, signed pieces, `kite audit`, reproducible builds
- [ ] More pieces: `regex`, `json` with a value tree, `net` (sockets), `crypto` (hashes, HMAC, AES), `compress`, `sqlite`, `tui`
- [ ] The language book and the migration guide; editions and `kite migrate`; a conformance test-suite

### Small finishing touches before 1.0.0 (1.0 polish)
- [x] `print(float)` and `str(float)` now agree (both `%g`)
- [x] String `+` is O(n): `std.strings` now has a string builder (`sb_new`, `sb_add`, `sb_str`, `sb_len`)
- [x] `StrMap` has no `remove` (done: `m.remove(key)`)
- [x] `read_file` returns "" on error: new piece `std.fsx` has `fs_read_checked(path) -> Result<string, string>`
- [ ] `try` / `failed` blocks are parsed but `failed` never runs
- [ ] Variables are function-scoped and keep one type; empty list literals need a type
- [ ] Diagnostics are plain text: add colour and underlined spans (colour done: `NO_COLOR`, `KITE_COLOR`; multi-line spans still to do)
- [ ] `kite fmt` only fixes whitespace; `kite doc` is markdown only; `kite bench` uses integer microseconds

## Not scheduled (no date, no stage)
- [ ] **Remove LLVM IR for a custom optimisation and compilation multi arch like rust**: replace the LLVM IR text
  back end with Kite's own mid-level IR, its own optimisation passes and its own code generators for several
  architectures (x86-64, AArch64, RISC-V, ...), so a Kite toolchain needs neither clang nor LLVM to produce a binary.
  **Status (1.0.0)**: `kite build --backend native` is Kite's own x86-64 Linux code generator and ELF writer: no LLVM, no clang,
  no linker, no libc. It compiles the whole language: integers, booleans, strings, floats (SSE2, `%g` formatting written in Kite),
  lists, records and classes (nested, in lists, returned by functions), closures and function values, threads (`clone` + `futex`),
  `std.mem` pointers with a real `free`, files, command-line arguments, and the libc / libm / pthread functions the standard library
  declares (written in assembly over Linux system calls, SSE and x87). **The compiler builds itself natively**: the native `kitec`
  produces byte-for-byte the same LLVM IR as the LLVM-built one and recompiles itself into an identical binary; every program of
  `stdlib/tests/native/` gives the same output as with LLVM (`./build.sh test`).
  Still on LLVM: the other targets (Windows, macOS, AArch64, RISC-V, WebAssembly), optimised code (the native code is a plain
  stack machine without register allocation or passes) and the default back end.
  **Size options (`--storage`)**: since that back end owns the whole compilation, it gets the size options a general-purpose toolchain cannot offer.
  Done for the current path (any back end): `kite build --storage` removes every function the program cannot reach, also inside the
  pieces it uses (`compiler/src/shake.ki`), compiles with `-Os`, one section per function and datum, linker garbage collection and stripped symbols.
  Planned for the native back end: no libc at all (own start-up code, `print` and number formatting written for the program's exact use),
  merging of identical functions, string and constant deduplication and tail merging, shortest instruction encodings and short jumps,
  inlining only where it shrinks, removal of unused struct fields and enum variants, `--storage=max` with a compressed self-extracting layout.
