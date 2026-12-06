# Piezas (paquetes)

Una **pieza** es una biblioteca de Kite: un proyecto con `src/lib.ki` y un `kite.toml`. Las piezas son los crates de Kite:
el propio lenguaje está «hecho de piezas»: las piezas por defecto (`std.*`) viven en el mismo registro que las de todos.

## El registro
El registro es el directorio `pieces/` del repositorio de Kite, en dos niveles claramente separados:

- `pieces/std/<nombre>/<versión>/`: las **piezas por defecto**, mantenidas con el lenguaje. No necesitan declaración:
  `use std.<nombre>`. Se instalan con el compilador.
- `pieces/community/<nombre>/<versión>/`: las **piezas de terceros**, añadidas por pull request. Se declaran en
  `[dependencies]` y se importan por su nombre. Una pieza comunitaria no puede tomar el nombre de una pieza por defecto.

Las versiones **comunitarias** publicadas son **inmutables**. Las piezas por defecto se versionan con el lenguaje (cada versión
reemplaza el directorio de la anterior: `pieces/std/<nombre>/0.9.0/`), así que quedan exentas de la comprobación de inmutabilidad.
kite lo encuentra mediante `$KITE_PIECES`, una carpeta `pieces/` (con un archivo `REGISTRY`)
por encima del proyecto, `~/.kite/pieces` o `/usr/share/kite/pieces` (instalado con el `.deb`/`.rpm`/archivo).

## Usar piezas
```
kite search json          # busca en nombres, descripciones, palabras clave
kite info semver          # metadatos y versiones
kite add sha256           # escribe `sha256 = "0.9.0"` en [dependencies] y actualiza kite.lock
kite add semver@^0.4      # un requisito: "1.2" / "^1.2" / "~1.2.3" / ">=1.0" / "=1.2.3" / "*"
kite tree                 # árbol de dependencias (las dependencias transitivas se detectan y resuelven)
kite update               # vuelve a resolver y reescribe kite.lock
kite remove sha256
```
`kite.toml` también acepta piezas locales: `mylib = { path = "../mylib" }` (no publicables).
`kite.lock` registra el nombre, la versión, el origen y una suma de verificación sha256 de cada pieza del registro; una discrepancia con la
copia del registro detiene la compilación.

En el código: `use sha256` (una dependencia comunitaria declarada), `use mylib.sub` (un módulo de una pieza, `src/sub.ki`),
y `use std.fs` para las **piezas por defecto** (el equivalente de `std::` en Rust). El `src/<nombre>.ki` de un proyecto
gana a una pieza con el mismo nombre. `kite add fs` responde que `fs` es una pieza por defecto.

**Llamadas calificadas**: llama a la función de una pieza como `piece.function(...)`: `fs.read(path)`, `sha256.hex(text)`,
`types.clamp(v, 0, 10)`. Significa la función llamada `<pieza>_<función>` (la convención de nombres de las piezas:
`fs_read`), o si no una función llamada `<función>` definida por esa pieza. Los nombres con prefijo siguen funcionando. El nombre
solo es una pieza dentro de las funciones que no lo usan como variable (una local llamada `fs` oculta la pieza), y
solo en los archivos que importan la pieza; una función desconocida es un error que lista los nombres que buscó.
Las funciones siguen compartiendo un único espacio de nombres global por debajo, así que nombra las funciones de tu pieza `<pieza>_<función>`.

## Piezas por defecto (`std.*`)
| pieza | qué ofrece |
|-------|------------|
| `sys` | enganches de libc (`system`, `access`, `isatty`, `getpid`), `sys_sh`, `sys_capture`, `sys_quote` |
| `types` | `types_min max abs clamp sign gcd pow`, `types_is_int`, `types_parse_int/bool`, ayudas de mayúsculas |
| `error` | `Error` (código, mensaje, cadena de contexto), `error_wrap`, `error_describe`, `ResultInt/Str/Bool` |
| `channel` | canales genéricos entre hilos: `new<T>`, `send`, `recv`, `close`, `len` |
| `iter` | `map`, `filter`, `reduce`, `each`, `any`, `all`, `count`, `range` sobre listas con valores de función |
| `option`, `result` | registros genéricos `Option<T>` y `Result<T, E>` con `some`, `unwrap`, `unwrap_or`, `ok`, `err` |
| `mem` | `mem_new get set grow copy zero fill equal free`, `IntVec` ampliable (`intvec_*`) |
| `threads` | mutex (`mutex_*`), enteros atómicos (`atomic_*`), `thread_sleep_ms`; los hilos en sí son las funciones integradas `spawn`/`thread_join` |
| `time` | `time_now_ns/ms/secs`, `time_sleep_ms`, `time_format`, `time_elapsed_ms` |
| `fs`, `path`, `process`, `term`, `args`, `fmt` | archivos, rutas, programas/entorno, colores, análisis de la línea de comandos, formato |
| `toml`, `json`, `semver`, `sha256`, `git`, `test` | TOML plano, lector JSON, versiones, hash, envoltorio de git, aserciones |
| `math`, `stats` | funciones libm y conversiones; media / mediana / varianza / desviación típica |
| `random`, `uuid` | generador xorshift64 (rangos, barajados, cadenas); UUID versión 4 |
| `strings`, `utf8`, `glob`, `csv`, `url` | ayudas de texto (líneas, ajuste, conteo, mayúsculas, truncado); puntos de código UTF-8; coincidencia `*`/`?`; líneas CSV; partes de URL y codificación porcentual |
| `collections`, `bits` | pilas, colas, conjuntos, ordenación y ayudas de listas para enteros y cadenas; trucos de bits |
| `hex`, `base64`, `crc32` | códecs de cadenas de bytes y la suma de verificación CRC-32 |
| `datetime`, `log`, `io`, `http` | aritmética de calendario UTC y marcas de tiempo ISO; líneas de registro con niveles; entrada estándar; HTTP mediante `curl` |

Piezas comunitarias incluidas en el repositorio (decláralas en `[dependencies]`): `table` (tablas de texto alineadas),
`ini` (lector INI), `progress` (barras de progreso), `diff` (diferencia de líneas).

## Importar nombres y visibilidad
`use std.strings.{upper, lower}` (o `from std.strings import upper, lower`) permite escribir `upper(...)` en lugar de `strings.upper(...)` en ese archivo. Una pieza puede marcar lo que
exporta con `pub` (`pub make`, `pub type`, `pub const`, ...): en un archivo que usa `pub`, los demás elementos son privados de la pieza (error `E0080` desde fuera). `piece.string(...)`, `glob.match(...)`, `job.thread` son válidos: después de un `.` se acepta cualquier palabra.

## Memoria e hilos en las piezas
Memoria: `alloc(T)`, `alloc_n(T, n)`, `free(p)` (existentes) más `realloc_n(p, n)`, `copy_n(dst, src, n)`,
`zero_n(p, n)`, `ptr_to_int(p)`, `int_to_ptr(n)` (un `ptr<int>`); aritmética de punteros `p + i`, `*p`.
Hilos: `h = spawn(worker, arg)` ejecuta `make worker(arg: int)` (no devuelve nada o un `int`) en un hilo nuevo
(pthreads) y `thread_join(h)` lo espera. Comparte datos pasando `ptr_to_int(bloque)` y reconstruyéndolo con
`int_to_ptr`; protégelos con la pieza `threads`.

## Metadatos del paquete en el código
La sección `[package]` de `kite.toml` acepta `description`, `authors`, `license`, `repository`, `homepage`, `readme`,
`keywords`. Están disponibles para los programas: `pkg_name()`, `pkg_version()`, `pkg_edition()`, `pkg_description()`,
`pkg_authors()`, `pkg_license()`, `pkg_repository()`, `pkg_homepage()`, `pkg_keywords()` (se compilan solo si se usan).

## Escribir y publicar una pieza
Escribe las funciones de la pieza como `<pieza>_<función>` (comparten un único espacio de nombres global); las funciones y registros genéricos también funcionan en las piezas (`std.option`, `std.result`, `std.channel`, `std.iter` son código genérico).
```
kite init --lib my-piece   # src/lib.ki, kite.toml con metadatos (autores desde la config de git)
kite verify                # las mismas comprobaciones que la CI del registro
export KITE_PIECES=~/src/kite/pieces      # tu clon del repositorio de Kite
kite publish               # valida, compila, copia en pieces/community/my-piece/<versión>/ e imprime los comandos
```
`kite publish` nunca ejecuta git ni toca GitHub: imprime `git checkout -b`, `git add`, `git commit`,
`git push` y `gh pr create` para que los ejecutes tú. El pull request lo comprueba `.github/workflows/pieces.yml`
(`scripts/verify-pieces.sh`): metadatos completos (`description`, `license`, `authors`, nombre y semver válidos),
los nombres de directorio coinciden con `kite.toml` (`pieces/<nivel>/<nombre>/<versión>`), la pieza compila con sus dependencias, y ninguna versión existente ha cambiado.
Una pieza publicada solo puede depender de piezas del registro (sin dependencias `path`).

## Salida de la compilación (como cargo)
`target/debug/<nombre>` o `target/release/<nombre>` (`--release` = optimizado, `-O3`), con el LLVM IR al lado y
una huella (versión del compilador, opciones, cada archivo fuente del paquete y de sus piezas). Cuando nada ha cambiado,
kite muestra `Fresh` y se salta la compilación. `--target <t>` compila en `target/<t>/<perfil>/`.

## El compilador usa él mismo las piezas por defecto
`compiler/src/` importa `std.sys`, `std.fs`, `std.path`, `std.process`, `std.term`, `std.time`, `std.fmt`, `std.types`, `std.toml`, `std.semver` y `std.sha256` en lugar de mantener copias privadas
(lo que queda en `sysx.ki` es la salida de estado al estilo cargo). Para que sea posible, la semilla de Rust resuelve también `use std.<pieza>` y las llamadas `piece.function()` (`KITE_PIECES`, o la
carpeta `pieces/` más cercana con un archivo `REGISTRY` por encima de `src/`). Las piezas que importa el compilador no deben usar funciones que la semilla no tiene (genéricos, lambdas, `pub`, `num`, el escape de cadena `\x1b`, ...):
`term` construye ESC con `chr_byte(27)`.
