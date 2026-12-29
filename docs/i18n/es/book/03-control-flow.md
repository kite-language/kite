# Control de flujo

```kite
if score >= 90:
    print("A")
orif score >= 80:          // `orif` es «si no, si»
    print("B")
else:
    print("C")
```

```kite
while i < 10:
    i.incr()

until done:                // repite hasta que la condición sea verdadera
    step()

for i = 0 to 5:            // 0, 1, 2, 3, 4  (el final se excluye)
    print(i)

for item in items:         // cada elemento de una lista
    print(item)

infinit:                   // bucle infinito, se sale con `break`
    if finished():
        break
```

`break` sale del bucle más cercano, `continue` salta a su siguiente vuelta. Las variables de bucle pertenecen a la función.

## try / except / finally

```kite
make load(path: string) -> string:
    text = ""
    try:
        text = read_file(path)
        return text
    finally:
        print("done reading")        // se ejecuta antes de que el `return` salga del bloque
```

`finally` siempre se ejecuta, incluso antes de un `return`, `break` o `continue` que abandone el bloque. Un error se lanza con
`raise io.NotFound("data.txt")` y se captura con `except io as e:`: ver [excepciones](/reference/exceptions/).

## Detener el programa

`exit(code)` termina el proceso; `panic("mensaje")` imprime `panic at main.ki:12: mensaje` (el archivo y la línea de la llamada) y sale con el código 101;
`assert(condition, "por qué")` hace panic cuando la condición es falsa.
