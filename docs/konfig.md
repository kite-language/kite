# konfig.toml

`konfig.toml` is the official Kite configuration file. It sits **next to `kite.toml`**, in a project, in a piece, in the compiler and at the
root of the Kite distribution. It is TOML (tables, `key = value`, comments with `#`): integers, floats, booleans, strings and arrays of
one of these.

`kite.toml` says what a package *is* (name, version, dependencies). `konfig.toml` holds the *values* a package works with, so that they
are not written in the code.

## In a project: values that become part of the program

Every value of a project's `konfig.toml` is added to the program at compile time as a function, so the optimiser sees a constant:

```toml
# konfig.toml
title = "demo"

[server]
port = 8080
ports = [80, 443]

[limits.cpu]
max = 1_000
```

```kite
make main():
    print(konfig_title())            // demo
    print(konfig_server_port() + 1)  // 8081
    print(len(konfig_server_ports()))
    print(konfig_limits_cpu_max())   // 1000
```

A key `k` outside any table is `konfig_k()`; a key `k` of the table `[a.b]` is `konfig_a_b_k()`. Characters that cannot be in an
identifier become `_`. A piece's `konfig.toml` works the same way with the piece name in front: `konfig_<piece>_<table>_<key>()`.
Changing a `konfig.toml` rebuilds the program. A value that is not an integer, a float, a boolean, a string or an array of one of these
is an error that names the key.

## At run time: `std.konfig`

For files that are only known when the program runs (the user's settings, a file named on the command line) use the default piece
`std.konfig`:

```kite
use std.konfig

k = konfig_load("settings.toml")                  // a missing file is an empty konfig
port = konfig_get_int(k, "server.port", 8080)     // "table.key"; a key outside any table is just "key"
host = konfig_get_str(k, "server.host", "localhost")
debug = konfig_get_bool(k, "debug", false)
ports = konfig_get_ints(k, "server.ports")
all = konfig_merge(defaults, k)                   // the entries of `k` win over those of `defaults`
```

## In the compiler: no values written by hand

`compiler/konfig.toml` holds what the native back end used to carry in its code: the size of the memory arena (`arena_mib`), the slice of
each thread, the ELF layout, and **the machine code of the native runtime and of every `extern` function of the standard library**
(the `if name == "system": return [bytes]` tables are gone). The machine code is generated from the assembly files of
`compiler/runtime/`, with the numbers of `[native]` passed to the assembler as symbols:

```sh
scripts/gen-konfig.py --assemble   # compiler/runtime/**/*.s -> the generated part of compiler/konfig.toml (needs `as`)
scripts/gen-konfig.py              # compiler/konfig.toml -> compiler/src/konfig_data.ki, built into the compiler by build.sh
scripts/gen-konfig.py --check      # fails when konfig.toml and compiler/runtime/ disagree (build.sh runs it)
```

To change the arena size: edit `arena_mib`, run `--assemble`, rebuild. To change how `sqrt` is implemented: edit
`compiler/runtime/extern/sqrt.s`, run `--assemble`, rebuild.

## In the scripts

`install.sh`, `scripts/make-installer.sh` and `build.sh` read the `konfig.toml` at the root of the distribution: the installer's
components, labels and defaults, and the size limit of native test programs. Shell scripts read it with `scripts/konfig.sh`:

```sh
. scripts/konfig.sh
konfig_get konfig.toml tests native_binary_max_bytes 65536
konfig_list konfig.toml installer components
```
