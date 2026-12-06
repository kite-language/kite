# Llamar a C desde Kite, y a Kite desde C

Kite se compila directamente a LLVM IR con una ABI de C simple: las funciones no se decoran y cada parámetro o resultado que pasa a C es un escalar,
exactamente lo que se intercambian las funciones de C. La interoperabilidad necesita tres piezas: las declaraciones `extern`, `kite build --lib` y `kite build --link`.

## Kite llama a C
Declara la firma de la función de C con `extern`: sin cuerpo, sin `:`.

```
extern make c_double(x: int) -> int

make main():
    print(c_double(21))
```

Indica a `kite build` dónde está la implementación con `--link` (un archivo `.c`, un objeto `.o` o una biblioteca `.a`: cualquier cosa que `clang` acepte como entrada de enlazado; repítelo para varios):

```bash
kite build --link helper.c
kite run
```

## C llama a Kite
Compila tu código como **biblioteca** en lugar de como programa:

```bash
kite build --lib
```

Esto produce dos archivos: `target/<paquete>.o` (un símbolo exportado sin decorar por cada función de Kite, sin contar las `extern`) y `target/<paquete>.h` (una cabecera de C equivalente). No hace falta ningún `make main():`.

```c
#include "mathlib.h"

int main(void) {
    printf("%lld\n", (long long)kite_square(6));
    return 0;
}
```

```bash
clang main.c target/mathlib.o -o program
```

## Correspondencia de tipos

| tipo de Kite | tipo de C | include de la cabecera |
|---|---|---|
| `int` | `int64_t` | `<stdint.h>` |
| `float` | `double` | |
| `bool` | `bool` | `<stdbool.h>` |
| `string` | `const char*` | |
| `ptr<T>` | `T*` | |
| `enum` (cualquiera) | `int64_t` (la etiqueta de la variante, en orden de declaración) | |
| sin resultado | `void` | |

Las listas, tuplas, diccionarios, registros y `num` no pueden cruzar la frontera con C, así que nunca aparecen en una cabecera generada ni en una declaración `extern` válida: `kite check` / `kite build` las rechazan con un error claro.

## ¿`--freestanding` o `--lib`?
Ambas producen un `.o` sin `main`. La diferencia es lo que puede suponer el enlazado final:

| | `--lib` | `--freestanding` |
|---|---|---|
| Supone una libc alojada en el enlazado final | Sí | No |
| `print`, listas, ... | funcionan con normalidad | compilan, pero tú aportas `printf`/`malloc`/... al enlazar, o usas `--runtime core` (ver [Destinos](/reference/targets/)) |
| Genera una cabecera de C | Sí | No |
| Pensado para | una biblioteca Kite llamada desde un programa C/C++ normal | código Kite dentro de un SO, un núcleo o una compilación bare-metal |

## Otras opciones de compilación
```bash
kite build --static                    # ejecutable enlazado estáticamente (necesita una libc estática, glibc libc.a o musl)
kite build -o ruta/de/salida           # ruta de salida exacta
kite build --out-dir dist              # mismo nombre, otro directorio
kite build --lib -o dist/mathlib.o     # se combina con cualquier modo
kite build --storage                   # el ejecutable más pequeño
```
`-o` gana a `--out-dir`. Sin ninguno, la salida va a `target/<paquete>`.
