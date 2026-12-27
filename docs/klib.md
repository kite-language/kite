# Kite libraries (`.klib`)

A `.klib` is compiled Kite code that a program loads when it starts. Linux x86-64 only: the file holds the code of Kite's native back end.

## Build a library

```bash
kite build --lib-kite          # target/debug/<package>.klib (add --release for target/release/)
```

## Use it

Declare the functions, then call them through the name of the file:

```kite
extern klib "mathlib.klib":
    make add(a: int, b: int) -> int

make main():
    print(mathlib.add(1, 2))
```

- Types are checked twice: the calls against the declarations when the program is built, the declarations against the library when it starts.
- A relative path is taken from the directory **of the program**, not the current one. The build does not copy the library: put it there yourself.
- The library is mapped before `main`. A missing or incompatible file, or a missing signature, ends the program with a message.
- A library can be replaced by a newer one without rebuilding, as long as it keeps the declared signatures.
- Only `int`, `float`, `bool` and `string` cross the boundary. The declaring file is the only one that can use the `name.function` form.
- The program must be built by the native back end. A library cannot use another library yet.

## What is exported

Every function written in the project's entry file (`src/lib.ki` or `src/main.ki`), except `main` and names starting with `_`. Parameters and results
may be `int`, `float`, `bool` or `string`; a function may also return nothing. Any other exported type stops the build with an error.

## File layout

A text header, one `key value` per line, then the line `end`, then the raw image.

```text
KLIB 1
abi 1
arch x86_64-linux
name mathlib
version 0.1.0
compiler 1.3.0
sha256 <hash of the image, 64 hex digits>
image <length of the image in bytes>
export <offset in the image> add(int,int)->int
end
<image>
```

A loader must refuse an unknown format number, `abi` or `arch` and a wrong length. `abi` changes whenever the calling convention or the
memory layout of values changes; reference counting, when it arrives, will change it.

The hash lets a tool detect a damaged file; **programs do not check it at start-up yet**. It is not a signature: a library is native code with all the rights of the program that loads it, so only load
libraries you trust.

## Calling convention (ABI 1)

- The image is position independent: map it readable and executable anywhere, then call `image + offset`.
- Arguments are on the stack, 8 bytes each, the first one on top; the caller removes them. The result is in `rax` (a `float` as its bits, a `bool`
  as 0 or 1, a `string` as the address of zero-terminated bytes).
- `r15` is the next free byte of the heap and `r14` its end, where the free-list table starts (zeroed, `table_bytes` in `compiler/konfig.toml`).
  Keep `r15` after a call. A function may change every other register except `rsp` and `rbp`.
- A string returned by the library lives in that heap.
- A failure inside the library (index out of range, heap exhausted) ends the process.

`stdlib/tests/klib/check.py` is a complete loader following these rules.
