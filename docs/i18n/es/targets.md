# Destinos

```
kite target list                      # destinos conocidos y cuáles están instalados
kite target add x86_64-unknown-none   # instala un destino (comprueba clang y LLD, escribe su script de enlazado)
kite target show x86_64-unknown-none
kite target remove x86_64-unknown-none
kite build --target x86_64-unknown-none [--release]
```
`[build] target = "..."` en `kite.toml` fija un valor por defecto.

**Destinos alojados** (`x86_64-unknown-linux-gnu`, `aarch64-unknown-linux-gnu`, `x86_64-pc-windows-msvc`,
`aarch64-apple-darwin`, `x86_64-apple-darwin`): se pasan tal cual a clang (el enlazado cruzado necesita una cadena de herramientas para
ellos). Cualquier otro triple también se reenvía a clang.

**Destinos bare-metal** (`x86_64-unknown-none`, `aarch64-unknown-none`, `riscv64-unknown-none`) sirven para escribir un
sistema operativo. `kite target add` instala `~/.kite/targets/<nombre>/{target.toml,link.ld}` (`$KITE_HOME` sustituye a
`~/.kite`); necesita un clang con ese backend y `ld.lld`. La compilación es freestanding (sin libc, sin caso especial para `main`),
enlaza con el script del destino (entrada `_start`, dirección base 0x100000 / 0x40080000 / 0x80000000)
y escribe `target/<nombre>/<perfil>/<paquete>.elf`:

```
make _start():
    ...        # el punto de entrada de tu núcleo
```

## Compilaciones freestanding y runtime integrado

`kite build --freestanding` (un archivo objeto) y cada destino bare-metal producen un módulo que declara y define
**solo lo que el programa usa**: sin `argc`/`argv`, sin cadenas de formato, sin declaraciones de libc.

El código generado aún necesita `malloc`, `memcpy`, `strlen`... para listas, cadenas y estructuras. Para código sin ninguna libc,
añade el **runtime core**: `--runtime core` (el valor por defecto de los destinos bare-metal) o `[build] runtime = "core"`:

| función | comportamiento |
|---------|----------------|
| `malloc`, `realloc` | asignador «bump» sobre un heap estático (`--heap-size`, 1 MiB por defecto); devuelve `null` cuando se llena |
| `free` | no hace nada (el heap nunca se reutiliza) |
| `memcpy`, `memmove`, `memset`, `memcmp`, `strlen`, `strcmp` | simples bucles |
| `printf` | no hace nada (un núcleo imprime con su propio código de dispositivo) |
| `exit` | se detiene en un bucle (también donde acaba una comprobación de límites de lista fallida) |

```
// núcleo: sin libc, punto de entrada _start, escribe «kite-boot» en el búfer de texto VGA
make _start():
    vga = int_to_ptr(753664)                 // 0xB8000
    names = ["kite", "os"]
    append(names, "boot")
    msg = names[0] + "-" + names[2]
    i = 0
    while i < len(msg):
        cell = vga + i
        *cell = char_at(msg, i) + 3840
        i.incr()
```

```
kite target add x86_64-unknown-none
kite build --target x86_64-unknown-none      # target/x86_64-unknown-none/debug/<nombre>.elf, sin símbolos sin definir
```

Para aportar tu propio asignador, compila con `--runtime none` y define `malloc`, `free`, ... como funciones C.

## Ejecutables más pequeños
`kite build --storage` (o `[build] storage = true`) elimina toda función que el programa no puede alcanzar desde `main` / `_start`, incluidas las funciones sin usar de las piezas
importadas; luego compila para tamaño y deja que el enlazador quite las secciones y símbolos sin usar. Los objetos freestanding y las bibliotecas sin
punto de entrada se dejan enteros. Ver el [comando kite](/reference/cli/).
