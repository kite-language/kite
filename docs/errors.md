# Errors: `raise`, `try`, `except`, `else`, `finally`

```kite
make parse(x: int) -> int:
    if x < 0:
        raise num.Negative("negative input")
    return x * 2

make main():
    try:
        print(parse(-1))
    except num as e:
        print(e.kind + ": " + e.message)    // num.Negative: negative input
    else:
        print("no error")
    finally:
        print("done")
```

## Names

An error has a `kind`, a dotted name, and a `message`, a string. There is nothing to declare: `raise io.NotFound("data.txt")` is enough, and
`raise io.NotFound` works without a message. **A name matches itself and everything under it**: `except io` catches `io`, `io.NotFound` and
`io.Disk.Full`, but not `iox`.

| written | catches |
|---|---|
| `except io.NotFound:` | that name and the names under it |
| `except io, db as e:` | either group, and binds the error to `e` |
| `except as e:` / `except:` | everything; it must come last (E0159) |

Inside `except`, a bare `raise` raises the same error again (outside it: E0158). `raise e` raises a caught error.

## Order of execution

- The blocks are tried from the first to the last. An error nobody names goes to the caller.
- `else` runs when the `try` block ended without an error; its own errors are not caught by these `except` blocks.
- `finally` always runs: normal end, `return`, `break`, `continue`, or an error passing through. A `return`, `break`, `continue` or `raise`
  inside `finally` replaces what was leaving.
- An error that leaves `main` prints `uncaught <kind>: <message>` and ends the program with status 1.

## Cost

A program without `raise` is compiled exactly as before. Otherwise a test follows each call to a function that can raise.

## Limits

- Failures of the language itself (index out of range, out of memory) end the program; they cannot be caught.
- Each thread has its own pending error. A function run with `spawn` must catch its errors (`except:`), or the build fails (E0160).
- An error cannot cross a `.klib` boundary (the build refuses to export such a function). Do not let one leave a function exported to C
  either: the C caller does not see it.
