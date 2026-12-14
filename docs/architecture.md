# How the compiler is built

```
source (.ki) ─ lexer ─ token passes ─ parser ─ loader ─ desugar (+ prelude) ─ sema ─ shake ─ IR ─ LLVM IR (.ll) ─ clang ─ executable
```

| stage | does | Kite (`compiler/src/`) |
|---|---|---|
| lexer | tokens, indentation → `Indent`/`Dedent` | `lexer.ki` |
| token passes | `when` blocks of other targets removed (`cfgwhen.ki`), words usable as names (`soften_keywords`), `Box<int>(` fused into one name (`merge_generic_names`) | `cfgwhen.ki`, `parser.ki` |
| parser | AST arena, f-strings, classes, types, lambdas, `?` | `parser.ki` |
| loader | imports, pieces, `pub` checks, name rewriting for `use piece.{a, b}` | `resolve.ki`, `pieces.ki`, `project.ki` |
| desugar | defaults, named args, `*args`, unpacking, classes → structs + functions, `match`, data enums, uniform call syntax, `?` expansion | `desugar.ki` |
| prelude | adds the prelude functions a program uses (and `num`, overflow checks) | `prelude.ki`, `prelude_data.ki` |
| sema | types, errors, generic instantiation, lambda lifting, `num` rewriting | `sema.ki`, `types.ki` |
| shake | `--storage`: drops the functions nobody can call | `shake.ki` |
| IR | lowering to a small IR (aggregates by pointer, `sret`, closures) | `ir.ki`, `irdef.ki` |
| codegen | LLVM IR text (and the experimental x86-64 back end `native.ki`) | `codegen.ki`, `native.ki` |
| driver | CLI, projects, `clang`, cache, tests, formatter | `driver.ki`, `cli.ki`, `devtools.ki` |

The compiler is written in Kite and compiles itself (see [Bootstrap](/project/bootstrap/)); the Rust sources of the first compiler live in
`archive/rust-stage0/` (the *seed*). In the compiler the AST is an **arena** of uniform nodes `(kind, text, span, kids)` (see `compiler/src/ast.ki`).

## Design rules
- Each stage only knows its input and output; the driver is the only place that knows the order.
- Errors are collected (`Diags`) so one run reports as many as possible.
- Generated code is plain LLVM IR: aggregates are passed by pointer and returned through a hidden out-pointer,
  every `alloca` is hoisted to the function entry, lists are `{len, cap, data*}`, a function value points to a block `[code pointer, captured values...]`.
