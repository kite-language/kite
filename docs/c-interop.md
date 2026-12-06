# Calling C from Kite, and Kite from C

Kite compiles straight to LLVM IR with a plain C ABI: functions are not name-mangled and every parameter or result that crosses to C is a scalar,
exactly what C functions pass around. Interop needs three pieces: `extern` declarations, `kite build --lib` and `kite build --link`.

## Kite calling C
Declare the C function's signature with `extern`: no body, no `:`.

```
extern make c_double(x: int) -> int

make main():
    print(c_double(21))
```

Tell `kite build` where the implementation lives with `--link` (a `.c` file, a `.o` object or a `.a` library: anything `clang` accepts as a link input; repeat it for several):

```bash
kite build --link helper.c
kite run
```

## C calling Kite
Build your code as a **library** instead of a program:

```bash
kite build --lib
```

This produces two files: `target/<package>.o` (one exported, unmangled symbol per Kite function, skipping `extern` ones) and `target/<package>.h` (a matching C header). No `make main():` is needed.

```c
#include "mathlib.h"

int main(void) {
    printf("%lld\n", (long long)kite_square(6));
    return 0;
}
```

```bash
clang main.c target/mathlib.o -o program
```

## Type mapping

| Kite type | C type | Header include |
|---|---|---|
| `int` | `int64_t` | `<stdint.h>` |
| `float` | `double` | |
| `bool` | `bool` | `<stdbool.h>` |
| `string` | `const char*` | |
| `ptr<T>` | `T*` | |
| `enum` (any) | `int64_t` (the variant's declaration-order tag) | |
| no result | `void` | |

Lists, tuples, dictionaries, records and `num` cannot cross the boundary with C, so they never appear in a generated header or in a valid `extern` declaration: `kite check` / `kite build` reject them with a clear error.

## `--freestanding` or `--lib`?
Both produce a `.o` without `main`. The difference is what the final link may assume:

| | `--lib` | `--freestanding` |
|---|---|---|
| Assumes a hosted libc at final link time | Yes | No |
| `print`, lists, ... | work normally | compile, but you provide `printf`/`malloc`/... at link time, or use `--runtime core` (see [Targets](/reference/targets/)) |
| Generates a C header | Yes | No |
| Meant for | a Kite library called from a normal C/C++ program | Kite code inside an OS, kernel or bare-metal build |

## Other build options
```bash
kite build --static                    # statically linked executable (needs a static libc, glibc libc.a or musl)
kite build -o path/to/output           # exact output path
kite build --out-dir dist              # same name, other directory
kite build --lib -o dist/mathlib.o     # combine with any mode
kite build --storage                   # smallest executable
```
`-o` wins over `--out-dir`. Without either, the output goes to `target/<package>`.
