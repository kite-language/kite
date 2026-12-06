# Cómo está construido el compilador

```
fuente (.ki) ─ lexer ─ pasadas de tokens ─ parser ─ cargador ─ desugar (+ preludio) ─ sema ─ shake ─ IR ─ LLVM IR (.ll) ─ clang ─ ejecutable
```

| etapa | qué hace | Kite (`compiler/src/`) |
|---|---|---|
| lexer | tokens, indentación → `Indent`/`Dedent` | `lexer.ki` |
| pasadas de tokens | quita los bloques `when` de otros destinos (`cfgwhen.ki`), palabras usables como nombres (`soften_keywords`), `Box<int>(` fusionado en un solo nombre (`merge_generic_names`) | `cfgwhen.ki`, `parser.ki` |
| parser | arena de AST, f-strings, clases, tipos, lambdas, `?` | `parser.ki` |
| cargador | imports, piezas, comprobaciones `pub`, reescritura de nombres para `use piece.{a, b}` | `resolve.ki`, `pieces.ki`, `project.ki` |
| desugar | valores por defecto, argumentos con nombre, `*args`, desempaquetado, clases → estructuras + funciones, `match`, enums con datos, sintaxis de llamada uniforme, expansión de `?` | `desugar.ki` |
| preludio | añade las funciones del preludio que usa un programa (y `num`, las comprobaciones de desbordamiento) | `prelude.ki`, `prelude_data.ki` |
| sema | tipos, errores, instanciación de genéricos, extracción de lambdas, reescritura de `num` | `sema.ki`, `types.ki` |
| shake | `--storage`: quita las funciones que nadie puede llamar | `shake.ki` |
| IR | bajada a una IR pequeña (agregados por puntero, `sret`, cierres) | `ir.ki`, `irdef.ki` |
| codegen | texto LLVM IR (y el backend x86-64 experimental `native.ki`) | `codegen.ki`, `native.ki` |
| controlador | CLI, proyectos, `clang`, caché, pruebas, formateador | `driver.ki`, `cli.ki`, `devtools.ki` |

El compilador está escrito en Kite y se compila a sí mismo (ver [Bootstrap](/project/bootstrap/)); las fuentes en Rust del primer compilador viven en
`archive/rust-stage0/` (la *semilla*). En el compilador el AST es una **arena** de nodos uniformes `(kind, text, span, kids)` (ver `compiler/src/ast.ki`).

## Reglas de diseño
- Cada etapa solo conoce su entrada y su salida; el controlador es el único lugar que conoce el orden.
- Los errores se recogen (`Diags`) para que una ejecución informe de tantos como sea posible.
- El código generado es LLVM IR sencillo: los agregados se pasan por puntero y se devuelven por un puntero de salida oculto,
  cada `alloca` se sube a la entrada de la función, las listas son `{len, cap, data*}`, un valor de función apunta a un bloque `[puntero de código, valores capturados...]`.
