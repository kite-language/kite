# Kite language reference

Kite reads like Python, compiles through LLVM to C-class machine code and keeps a minimum of Rust-style safety (bounds-checked lists,
typed pointers, overflow checks in debug builds). This page lists the whole language; the [guide](/guide/first-project/) teaches it step by step.

## Basics
- Blocks are indented (4 spaces). Comments start with `//`.
- Everything is 0-based: lists, `char_at`, `substr(s, start, end)` (end exclusive), `arg(0)` is the first command-line argument.
- Variables are created by assignment, keep one type and live in the function. `const NAME = expr` makes a read-only constant, at the top level or in a function.
- Loops: `while cond:` / `until cond:` (stops when true) / `for x in xs:` / `for i = a to b:` (end exclusive) / `infinit:`; `break`, `continue`.
- Conditions: `if` / `orif` / `else`. Operators: `+ - * / %`, comparisons (also on strings), `and or not`, bit operators `& | ^ << >> ~` and every compound form (`+= -= *= /= %= &= |= ^= <<= >>=`); `x.incr()` / `x.decr()`.
- Reserved words: `to in int float string bool ptr null` (and the built-in names). `from use type class match case enum thread try except failed finally` are keywords only where their meaning applies and work as ordinary names elsewhere.

## Types
`int` (64 bit) `float` `bool` `string` `num` (an `int` or a `float`) `[T]` (list) `(A, B)` (tuple of scalars) `ptr<T>` `fn(A, B) -> R` (function value), records, classes, enums, and generic records `Box<int>`.

### `num`
`x: num = 3` and `x: num = 2.5` are both valid; an `int` or `float` is converted where a `num` is expected. `+ - * / %`, comparisons and unary `-` accept `num`: int with int gives an int, anything with a float gives a float.
`x.as_int()`, `x.as_float()`, `x.is_float()`; `print`, `str` and f-strings show it.

## Strings
- f-strings: `f"hello {name}, {n + 1} {{literal braces}}"`; escapes `\n \t \r \0 \e \\ \" \x41`.
- `str(x)` converts `int`/`float`/`bool`/`num`; `+` concatenates.
- Prelude helpers (compiled in only when used): `split join find trim starts_with ends_with contains_str replace_all repeat chr to_int is_space is_alpha is_digit is_alnum min max abs`.

## Functions
- Defaults, named arguments, variadics: `make f(a: int, b: int = 2, *rest: int)`, `f(1, b = 5)`. Several results with a tuple: `a, b = pair()`.
- Aggregates are passed by reference (callee mutations are visible), unless the callee reassigns the parameter name (then it works on a copy).
- Uniform call syntax: `value.f(args)` is `f(value, args)` when the value is not a class instance, or has no method `f`; calls can continue on the next line starting with `.name`.
- Piece functions: `piece.function(args)` (the function is named `<piece>_<function>`); `use std.strings.{upper, lower}` or `from std.strings import upper` import names.

### Function values, lambdas, closures
- `f = double` (a function name is a value), `f(21)`, parameters and results of type `fn(int) -> int` (`fn(string)` returns nothing).
- Lambdas `|x, y| x + y`, `|x: float| x / 2.0`, `|| 42`: parameter types come from the expected type or annotations. A lambda captures **a copy** of the variables it uses.
- Function values take and return `int float bool string`, pointers, enums and functions (E0131); lists, records and `num` cannot be captured (E0139).

### Generic functions and records
- `make first<T>(xs: [T]) -> T` : type parameters are inferred (`T`, `[T]`, `ptr<T>`, `fn(T) -> U`, `Box<T>`) or given explicitly: `first<int>(xs)`, `zero<int>()`, `channel.new<int>()`. One specialised copy per combination of types.
- `type Box<T>:` / `type Pair<A, B>:` are generic records: `Box<int>()`, `[Box<int>]`, `Box<Box<int>>`. No generic classes, enums or methods yet.
- Ready-made: `Option<T>` (`std.option`), `Result<T, E>` (`std.result`), `Chan<T>` (`std.channel`).

## Collections
- Lists of scalars, strings, records, lists: `append pop remove(xs, i) insert(xs, i, v) clear len`; nested lists `[[int]]`, struct fields of lists; typed empty list `xs: [Tok] = []`.
- Hash maps `m = StrMap_int()` (`StrMap_string`, `StrMap_float`, `StrMap_bool`, `StrMap_<YourStruct>`): `m.set(k, v)`, `m.get(k)`, `m.has(k)`, `m.remove(k)`, `m.size()`, `m.keys` (insertion order).
- Tuples of scalars `(1, "a")` and dictionary literals `{"k": 1}` with literal keys.

## Records, classes, enums
- `type Point:` fields: a record, copied on assignment. `class Animal:` with `make init(self, ...)` and methods; single inheritance `class Dog(Animal):`, overridden methods dispatch dynamically; classes are passed by reference.
- `enum Color: Red, Green` (integer tags) and data enums `enum Expr: Num(v: int)  Add(l: ptr<Expr>, r: ptr<Expr>)  Nil`, built as `Expr.Num(3)` and taken apart with `match x:` / `case Num(v):` / `else:`.

## Nullable types
`T?` is a value that may be missing: `age: int? = null`, `-> string?`. It is the generic record `Option<T>` (fields `has`, `value`), so everything of `std.option` works on it. `null` is an empty value, a plain value is wrapped where a `T?` is expected,
`x == null` / `x != null` test it, `a ?? b` is `a` unless it is null, and `x.unwrap_or(d)`, `x.unwrap()`, `x.is_some()`, `x.is_none()` are available.

## Errors
Failures: exceptions (`raise`, `try`, `except`), or `Result<T, E>` / `Option<T>` values with `x = f()?`; `x = f()?` returns the failure of `f()` from the current function (E0141 to E0144 for misuse). `panic("message")` stops with `panic at main.ki:12: message` (file and line of the call, exit code 101); `assert(cond, "why")`.
`try: ... except name as e: ... else: ... finally: ...` catches errors raised with `raise name("message")` (see [errors](errors.md)); `finally` runs on every exit.

## Pointers, memory, threads
- `p = alloc(T)`, `alloc_n(T, n)`, `*p = value`, `p[i]`, `p.field` (auto-deref), `&x`, `null` (typed from context), `realloc_n copy_n zero_n ptr_to_int int_to_ptr free`.
- `spawn(f)` runs a function value on a new thread (`spawn(worker, 7)` also works), `thread_join(h)`; see `std.threads` and `std.channel`.

## Integer overflow
Debug builds (`kite build`, `kite run`) check `+ - * / %` on `int` and stop with `panic: integer overflow` / `division by zero`; release builds wrap around. `wrapping_add`, `wrapping_sub`, `wrapping_mul` always wrap.

## Pieces and visibility
- `pub` before `make`, `type`, `class`, `enum` or `const` exports an item. A file that uses `pub` at least once is in explicit mode: its other top-level items are private to the piece (the `src/` tree they live in); files without `pub` keep everything public. Using a private item of another piece is error `E0080`.

## Conditional compilation
`when windows:` ... `else:` keeps the block for that target and removes it for the others (items and statements); conditions: `windows linux macos unix bare x86_64 aarch64 riscv64`, `os == "..."`, `arch == "..."`, with `not and or`.

## Not yet
Generic classes and enums, traits, `async` / `await`, `thread:` blocks, `const` evaluated once, fixed-size arrays, closures over lists and records, map key types other than `string`. See the [roadmap](/project/roadmap/).
