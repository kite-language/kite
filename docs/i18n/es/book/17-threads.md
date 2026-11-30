# Hilos y canales

`spawn` ejecuta una función en un **hilo nuevo**; `thread_join` lo espera. Dale a `spawn` un valor de función, normalmente una lambda: puede usar las
variables que la rodean (una copia, tomada cuando arranca el hilo).

```kite
use std.threads

make main():
    counter = atomic_new(0)               // un contador que los hilos pueden compartir sin riesgo
    base = 40
    h1 = spawn(|| atomic_add(counter, base))
    h2 = spawn(|| atomic_add(counter, 2))
    thread_join(h1)
    thread_join(h2)
    print(atomic_get(counter))            // 42
```

`spawn(f)` recibe una función sin parámetros (`fn()`); lo que la lambda calcula se descarta. La forma antigua `spawn(worker, 7)`
(una función con nombre que recibe un `int`) sigue funcionando. La pieza `std.threads` también tiene mutex (`mutex_new`, `mutex_lock`, `mutex_unlock`), atómicos
y `thread_sleep_ms`.

## Canales

Un **canal** lleva valores de un hilo a otro, de modo que los hilos no tengan que compartir variables. `std.channel` es genérico: un canal puede llevar cualquier tipo.

```kite
use std.channel
use std.threads
use std.option

make produce(c: ptr<Chan<int>>, n: int):
    for i = 1 to n + 1:
        channel.send(c, i * 10)
    channel.close(c)                       // no vendrán más valores

make main():
    c = channel.new<int>()                 // el tipo de los valores va entre ángulos
    count = 5
    h = spawn(|| produce(c, count))
    total = 0
    while true:
        r = channel.recv(c)                // espera un valor: un Option<int>
        if not r.has:                      // vacío: el canal está cerrado y vaciado
            break
        total += r.value
    thread_join(h)
    print(total)                           // 150
```

`channel.send` nunca bloquea, `channel.recv` espera (consultando cada milisegundo), `channel.len(c)` dice cuántos valores esperan, y un canal
de cadenas es `channel.new<string>()`. El canal se comparte mediante el puntero `c`: es lo único que captura la lambda.

## Desbordamiento de enteros

En una compilación **debug** (`kite build`, `kite run`), `+ - * / %` sobre `int` comprueban el desbordamiento y se detienen con `panic: integer overflow in `+``
(y `panic: division by zero`); una compilación **release** (`--release`) no comprueba y da la vuelta, que es más rápido. Cuando quieres que dé la vuelta,
como en una función hash, dilo: `wrapping_add(a, b)`, `wrapping_sub(a, b)`, `wrapping_mul(a, b)` dan la vuelta en ambos modos.
