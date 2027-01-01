# Memory

**The short version:** in everyday code you do not manage memory. There is no `new`/`delete` and no lifetime to think about:

```
make main():
    name = "Kite"
    greeting = "Hello, " + name + "!"
    print(greeting)
```

Nothing here needs cleanup code, for numbers, strings, lists and records alike. The rest of this page is for those who want to know what happens underneath.

## What "you do not manage it" means today
Kite has **no garbage collector**:

- Numbers, `bool` and records live on the **stack** and disappear when the function returns.
- Strings and lists live on the **heap** (`malloc`) because their size is only known at run time.
- Heap memory of strings and lists is **not freed automatically**: a program leaks the strings and lists it creates for the whole life of the process, except that a list that outgrows its buffer frees the old buffer after copying.
  The blocks that hold the captured values of a closure are not freed either.

For a command-line tool or a script that handles a bounded amount of data and exits, this does not matter: the operating system reclaims everything. A long-running program (a server) that keeps allocating in a loop grows without bound. A garbage collector, or another
reclamation strategy, is future work.

"Allocate, never free" is the simplest strategy that is correct for short programs: it can never crash because of a memory bug (no double free, no use after free), it is just not suitable yet for programs that run forever.

## Values and sharing
- Records (`type`) are **values**: `b = a` copies; passed to a function, the callee gets the original when it only reads and works on a copy as soon as it reassigns the parameter.
- Lists, maps and classes hold their data through a pointer: **assigning a class or a list copies the header, not the data**, so appending through the copy can free the original's buffer. Use `self.items.append(x)` rather than `items = self.items`, and do not keep two names for one class held in a field.
- A `string` field of a freshly created record is a null pointer until you set it: set it before calling `len()` or comparing it.

## Pointers
Memory that you manage yourself (`alloc`, `free`, pointer arithmetic, `ptr_to_int`) is described in the guide chapter [Memory, pointers and threads](/guide/memory/).

## The low-level view
`kite build` writes the generated LLVM IR next to the output (`target/.../<name>.ll`): reading it is the most exact answer to "what does this do in memory".

- A **list** is a header `{ i64 length, i64 capacity, T* data }` plus a separately allocated buffer; its capacity doubles when full. Every index is bounds-checked.
- A **record** is a plain LLVM struct, one field per declared field in order; lists of records and record fields that are lists are stored inline.
- A **string** is an `i8*`, a null-terminated C string (that is why a `string` goes to a C function with no conversion).
- A **function value** points to a block `[code pointer, captured values...]`.
- Heap allocations use plain `malloc`/`free`, declared at the top of every `.ll` file; `--freestanding` builds keep calling them (you provide them, or use `--runtime core`, a bump allocator that never frees).
- Indexing is **0-based** everywhere (`substr(s, start, end)` is half-open).

## Records and lists inside a list

A list stores its elements side by side, which costs nothing extra. One case needs more: a function that receives `a[i]` while it can append to,
insert into or remove from a list of the same kind. The compiler finds these cases when it builds the program, and only for those element types
does each element get a block of its own, so that it never moves. Blocks of removed elements are not freed. A `for` variable is a copy.

A list that never leaves its function (never passed, returned, stored or copied) is freed when it is built again and when the function returns.
Other lists are not freed yet.
