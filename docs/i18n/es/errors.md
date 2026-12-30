# Excepciones: `raise`, `try`, `except`, `else`, `finally`

```kite
make parse(x: int) -> int:
    if x < 0:
        raise num.Negative("negative input")
    return x * 2

make main():
    try:
        print(parse(-1))
    except num as e:
        print(e.kind + ": " + e.message)    // num.Negative: negative input
    else:
        print("no error")
    finally:
        print("done")
```

## Los nombres

Un error tiene un `kind` (un nombre con puntos) y un `message` (una cadena). No hay nada que declarar: `raise io.NotFound("data.txt")` basta, y
`raise io.NotFound` funciona sin mensaje. **Un nombre captura a sí mismo y todo lo que está debajo**: `except io` captura `io`, `io.NotFound` e
`io.Disk.Full`, pero no `iox`.

| escritura | captura |
|---|---|
| `except io.NotFound:` | ese nombre y los de debajo |
| `except io, db as e:` | cualquiera de los dos grupos, con el error en `e` |
| `except as e:` / `except:` | todo; debe ir al final (E0159) |

Dentro de un `except`, un `raise` solo relanza el mismo error (fuera: E0158). `raise e` relanza un error capturado.

## El orden de ejecución

- Los bloques se prueban del primero al último. Un error que nadie nombra sube al que llamó.
- `else` se ejecuta cuando el `try` terminó sin error; sus propios errores no los capturan estos `except`.
- `finally` siempre se ejecuta. Un `return`, `break`, `continue` o `raise` dentro de `finally` sustituye lo que estaba en curso.
- Un error que sale de `main` imprime `uncaught <kind>: <message>` y el programa termina con el código 1.

## Coste

Un programa sin `raise` se compila como antes. Si no, una comprobación sigue a cada llamada a una función que puede lanzar un error.

## Límites

- Los errores del propio lenguaje (índice fuera de rango, memoria agotada) detienen el programa y no se capturan.
- Cada hilo tiene su propio error pendiente. Una función lanzada con `spawn` debe capturar sus errores (`except:`); si no, la compilación falla (E0160).
- Un error no cruza una biblioteca `.klib` ni una función exportada a C.
