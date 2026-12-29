# Referencia del lenguaje Kite

Kite se lee como Python, se compila con LLVM a código máquina de clase C y mantiene un mínimo de seguridad al estilo Rust (listas con comprobación de límites,
punteros tipados, comprobaciones de desbordamiento en modo debug). Esta página lista todo el lenguaje; la [guía](/guide/first-project/) lo enseña paso a paso.

## Básico
- Los bloques se indentan (4 espacios). Los comentarios empiezan con `//`.
- Todo empieza en 0: listas, `char_at`, `substr(s, inicio, fin)` (fin excluido), `arg(0)` es el primer argumento de la línea de comandos.
- Las variables se crean al asignarlas, conservan un solo tipo y viven en la función. `const NOMBRE = expr` crea una constante de solo lectura, en el nivel superior o en una función.
- Bucles: `while cond:` / `until cond:` (se detiene cuando es verdadero) / `for x in xs:` / `for i = a to b:` (fin excluido) / `infinit:`; `break`, `continue`.
- Condiciones: `if` / `orif` / `else`. Operadores: `+ - * / %`, comparaciones (también en cadenas), `and or not`, operadores de bits `& | ^ << >> ~` y todas las formas compuestas (`+= -= *= /= %= &= |= ^= <<= >>=`); `x.incr()` / `x.decr()`.
- Palabras reservadas: `to in int float string bool ptr null` (y los nombres integrados). `from use type class match case enum thread try except failed finally` solo son palabras clave donde se aplica su significado y sirven como nombres normales en otros sitios.

## Tipos
`int` (64 bits) `float` `bool` `string` `num` (un `int` o un `float`) `[T]` (lista) `(A, B)` (tupla de escalares) `ptr<T>` `fn(A, B) -> R` (valor de función), registros, clases, enums, y registros genéricos `Box<int>`.

### `num`
`x: num = 3` y `x: num = 2.5` son válidos; un `int` o un `float` se convierte donde se espera un `num`. `+ - * / %`, las comparaciones y el `-` unario aceptan `num`: int con int da un int, todo lo que lleva un float da un float.
`x.as_int()`, `x.as_float()`, `x.is_float()`; `print`, `str` y las f-strings lo muestran.

## Cadenas
- f-strings: `f"hello {name}, {n + 1} {{llaves literales}}"`; escapes `\n \t \r \0 \e \\ \" \x41`.
- `str(x)` convierte `int`/`float`/`bool`/`num`; `+` concatena.
- Ayudas del preludio (se compilan solo si se usan): `split join find trim starts_with ends_with contains_str replace_all repeat chr to_int is_space is_alpha is_digit is_alnum min max abs`.

## Funciones
- Valores por defecto, argumentos con nombre, variádicas: `make f(a: int, b: int = 2, *rest: int)`, `f(1, b = 5)`. Varios resultados con una tupla: `a, b = pair()`.
- Los agregados se pasan por referencia (los cambios de la función llamada son visibles), salvo que la función reasigne el nombre del parámetro (entonces trabaja con una copia).
- Sintaxis de llamada uniforme: `valor.f(args)` es `f(valor, args)` cuando el valor no es una instancia de clase, o no tiene método `f`; las llamadas pueden continuar en la línea siguiente empezando con `.nombre`.
- Funciones de piezas: `piece.function(args)` (la función se llama `<pieza>_<función>`); `use std.strings.{upper, lower}` o `from std.strings import upper` importan nombres.

### Valores de función, lambdas, cierres
- `f = double` (un nombre de función es un valor), `f(21)`, parámetros y resultados de tipo `fn(int) -> int` (`fn(string)` no devuelve nada).
- Lambdas `|x, y| x + y`, `|x: float| x / 2.0`, `|| 42`: los tipos de los parámetros vienen del tipo esperado o de las anotaciones. Una lambda captura **una copia** de las variables que usa.
- Los valores de función reciben y devuelven `int float bool string`, punteros, enums y funciones (E0131); las listas, registros y `num` no se pueden capturar (E0139).

### Funciones y registros genéricos
- `make first<T>(xs: [T]) -> T`: los parámetros de tipo se infieren (`T`, `[T]`, `ptr<T>`, `fn(T) -> U`, `Box<T>`) o se dan explícitamente: `first<int>(xs)`, `zero<int>()`, `channel.new<int>()`. Una copia especializada por combinación de tipos.
- `type Box<T>:` / `type Pair<A, B>:` son registros genéricos: `Box<int>()`, `[Box<int>]`, `Box<Box<int>>`. Todavía no hay clases, enums ni métodos genéricos.
- Ya hechos: `Option<T>` (`std.option`), `Result<T, E>` (`std.result`), `Chan<T>` (`std.channel`).

## Colecciones
- Listas de escalares, cadenas, registros, listas: `append pop remove(xs, i) insert(xs, i, v) clear len`; listas anidadas `[[int]]`, campos de estructura que son listas; lista vacía tipada `xs: [Tok] = []`.
- Tablas hash `m = StrMap_int()` (`StrMap_string`, `StrMap_float`, `StrMap_bool`, `StrMap_<TuEstructura>`): `m.set(k, v)`, `m.get(k)`, `m.has(k)`, `m.remove(k)`, `m.size()`, `m.keys` (orden de inserción).
- Tuplas de escalares `(1, "a")` y literales de diccionario `{"k": 1}` con claves literales.

## Registros, clases, enums
- `type Point:` de campos: un registro, se copia al asignarlo. `class Animal:` con `make init(self, ...)` y métodos; herencia simple `class Dog(Animal):`, los métodos sobrescritos se despachan dinámicamente; las clases se pasan por referencia.
- `enum Color: Red, Green` (etiquetas enteras) y enums con datos `enum Expr: Num(v: int)  Add(l: ptr<Expr>, r: ptr<Expr>)  Nil`, construidos con `Expr.Num(3)` y descompuestos con `match x:` / `case Num(v):` / `else:`.

## Tipos nulables
`T?` es un valor que puede faltar: `age: int? = null`, `-> string?`. Es el registro genérico `Option<T>` (campos `has`, `value`), así que todo `std.option` funciona con él. `null` es un valor vacío, un valor simple se envuelve donde se espera un `T?`,
`x == null` / `x != null` lo comprueban, `a ?? b` es `a` salvo que sea nulo, y están disponibles `x.unwrap_or(d)`, `x.unwrap()`, `x.is_some()`, `x.is_none()`.

## Errores
Fallos: excepciones (`raise`, `try`, `except`), o valores `Result<T, E>` / `Option<T>` con `x = f()?`; `x = f()?` devuelve el fallo de `f()` desde la función actual (E0141 a E0144 si se usa mal). `panic("mensaje")` se detiene con `panic at main.ki:12: mensaje` (archivo y línea de la llamada, código de salida 101); `assert(cond, "por qué")`.
`try: ... except nombre as e: ... else: ... finally: ...` captura los errores lanzados con `raise nombre("mensaje")` (ver [excepciones](/reference/exceptions/)); `finally` se ejecuta en cada salida.

## Punteros, memoria, hilos
- `p = alloc(T)`, `alloc_n(T, n)`, `*p = valor`, `p[i]`, `p.campo` (desreferencia automática), `&x`, `null` (tipado por el contexto), `realloc_n copy_n zero_n ptr_to_int int_to_ptr free`.
- `spawn(f)` ejecuta un valor de función en un hilo nuevo (`spawn(worker, 7)` también funciona), `thread_join(h)`; ver `std.threads` y `std.channel`.

## Desbordamiento de enteros
Las compilaciones debug (`kite build`, `kite run`) comprueban `+ - * / %` sobre `int` y se detienen con `panic: integer overflow` / `division by zero`; las compilaciones release dan la vuelta. `wrapping_add`, `wrapping_sub`, `wrapping_mul` siempre dan la vuelta.

## Piezas y visibilidad
- `pub` delante de `make`, `type`, `class`, `enum` o `const` exporta un elemento. Un archivo que usa `pub` al menos una vez está en modo explícito: sus demás elementos de nivel superior son privados de la pieza (el árbol `src/` donde viven); los archivos sin `pub` mantienen todo público. Usar un elemento privado de otra pieza es el error `E0080`.

## Compilación condicional
`when windows:` ... `else:` conserva el bloque para ese destino y lo elimina para los demás (elementos e instrucciones); condiciones: `windows linux macos unix bare x86_64 aarch64 riscv64`, `os == "..."`, `arch == "..."`, con `not and or`.

## Todavía no
Clases y enums genéricos, traits, `async` / `await`, bloques `thread:`, `const` evaluado una sola vez, arrays de tamaño fijo, cierres sobre listas y registros, claves de tabla que no sean `string`. Ver la [hoja de ruta](/project/roadmap/).
