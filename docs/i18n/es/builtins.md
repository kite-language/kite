# Funciones integradas

Siempre disponibles, sin importar nada. Los índices empiezan en **0**.

| función | qué hace |
|---|---|
| `print(x)` | imprime un valor y un salto de línea (`int`, `float`, `bool`, `string`, `num`) |
| `str(x)` | `int`/`float`/`bool`/`num` → `string` (las f-strings lo usan: `f"n={n}"`) |
| `len(x)` | longitud de una `string` o de una lista |
| `append(xs, v)` | añade `v` al final de la lista `xs` |
| `pop(xs)` | quita y devuelve el último elemento |
| `remove(xs, i)` | quita y devuelve el elemento `i` |
| `insert(xs, i, v)` | inserta `v` en el índice `i` |
| `clear(xs)` | vacía la lista |
| `char_at(s, i)` | valor del byte del carácter en `i` |
| `substr(s, inicio, fin)` | caracteres `inicio` … `fin-1` |
| `read_file(ruta)` / `write_file(ruta, texto)` | E/S de archivo completo |
| `arg(i)` / `arg_count()` | argumentos de la línea de comandos (`arg(0)` es el primero tras el programa) |
| `alloc(T)` / `alloc_n(T, n)` / `realloc_n` / `free(p)` | memoria del heap, ver [Memoria](/reference/memory/) |
| `float_of(n)` / `int_of(x)` | `int` → `float`, `float` → `int` (trunca) |
| `spawn(f)` / `thread_join(h)` | ejecuta un valor de función en un hilo nuevo, lo espera |
| `panic(msg)` / `assert(cond, msg)` | se detiene con un mensaje (código de salida 101) |
| `wrapping_add(a, b)` / `wrapping_sub` / `wrapping_mul` | aritmética entera que da la vuelta, también en debug |
| `exit(code)` | termina el programa |

Un índice fuera de rango detiene el programa con un mensaje (sin comportamiento indefinido).

## Preludio (escrito en Kite, se compila solo si se usa)
`split`, `join`, `find`, `trim`, `starts_with`, `ends_with`, `contains_str`, `replace_all`, `repeat`, `chr`,
`to_int`, `is_space`, `is_alpha`, `is_digit`, `is_alnum`, `min`, `max`, `abs` y las tablas hash
`StrMap_int`, `StrMap_string`, `StrMap_float`, `StrMap_bool`, `StrMap_<TuEstructura>`
(`m.set(k, v)`, `m.get(k)`, `m.has(k)`, `m.remove(k)`, `m.size()`, `m.keys`). Fuentes: `stdlib/prelude/`.
