# Arranque: Kite compilado por Kite

```
stage0  archive/rust-stage0   compilador semilla en Rust (se conserva siempre)
stage1  compiler/             el compilador escrito en Kite, compilado POR stage0
stage2  stage2/               stage1 compilándose a sí mismo
stage3  stage3/               stage2 compilándose a sí mismo: stage1 = stage2 = stage3 (mismo LLVM IR)
```

```
./build.sh          # stage0 → stage1 → stage2 → stage3 (punto fijo)
./build.sh test     # + pruebas diferenciales Kite contra Rust, ejemplos, pruebas de piezas y del lenguaje, comprobaciones de las novedades
./build.sh status   # qué fases están portadas
```

## Estado
Todas las fases están portadas (desde la 0.4.0) y `./build.sh` demuestra el punto fijo: stage1 (kitec compilado por la semilla de Rust) compila `compiler/` a stage2, stage2 lo compila a stage3, y el LLVM
IR de los tres es idéntico (stage1 se compara con sus constantes de cadena ordenadas, porque Rust las emite en el orden de un HashMap). El `kite` que se distribuye es el compilador stage 3; solo necesita libc y clang.

## Cómo se verifica un porte
Cada fase se compara con la de Rust sobre todos los archivos `.ki` del repositorio mediante *volcados canónicos* (`scripts/difftest.sh`):
`kitec tokens|ast|desugar|inject|sema|ir|ll ARCHIVO`. Las funciones que solo tiene el compilador Kite (genéricos, lambdas, `num`, `when`, `?`, ...) se prueban con `stdlib/tests/lang_test`.

## Mantener compatible la semilla
Las fuentes del compilador las compila primero la semilla, así que no deben usar funciones que solo tiene el compilador Kite: nada de genéricos, lambdas, `?`, `when`, `pub`, `num`, ni escapes
`\x`/`\e`/`\r`/`\0` en las cadenas (el lexer de la semilla los lee como simples letras: usa `chr_byte(n)`), y las piezas por defecto que importa el compilador (`sys fs path process term time fmt types toml semver sha256`) deben seguir siendo compatibles con la semilla.

## Trampas encontradas por el camino
- **Reasignación de la arena** mientras se sostiene un puntero dentro de ella: los bucles sobre `ast.nodes[i].kids` necesitan copias locales, y `ast.nodes[i].campo = <expresión que crea nodos>` calcula la dirección del destino *antes*
  de evaluar el lado derecho, así que calcula antes el valor en una variable local (un fallo que solo aparece en el compilador autocompilado).
- En `sema_program`, `ast` es una copia de la cabecera de la arena y queda obsoleta tras cualquier instanciación: lee a través de `s.ast` o refresca `ast.nodes = s.ast.nodes`.
- Construcción cuadrática de cadenas: usa listas + `join`.
