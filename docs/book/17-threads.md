# Threads and channels

`spawn` runs a function on a **new thread**; `thread_join` waits for it. Give `spawn` a function value, usually a lambda: it can use the
variables around it (a copy of them, taken when the thread starts).

```kite
use std.threads

make main():
    counter = atomic_new(0)               // a counter that threads can share safely
    base = 40
    h1 = spawn(|| atomic_add(counter, base))
    h2 = spawn(|| atomic_add(counter, 2))
    thread_join(h1)
    thread_join(h2)
    print(atomic_get(counter))            // 42
```

`spawn(f)` takes a function with no parameters (`fn()`); what the lambda evaluates to is dropped. The older form `spawn(worker, 7)`
(a named function that takes one `int`) still works. The piece `std.threads` also has mutexes (`mutex_new`, `mutex_lock`, `mutex_unlock`), atomics
and `thread_sleep_ms`.

## Channels

A **channel** carries values from one thread to another, so threads do not have to share variables. `std.channel` is generic: a channel can carry any type.

```kite
use std.channel
use std.threads
use std.option

make produce(c: ptr<Chan<int>>, n: int):
    for i = 1 to n + 1:
        channel.send(c, i * 10)
    channel.close(c)                       // no more values will come

make main():
    c = channel.new<int>()                 // the type of the values goes in angle brackets
    count = 5
    h = spawn(|| produce(c, count))
    total = 0
    while true:
        r = channel.recv(c)                // waits for a value: an Option<int>
        if not r.has:                      // empty: the channel is closed and drained
            break
        total += r.value
    thread_join(h)
    print(total)                           // 150
```

`channel.send` never blocks, `channel.recv` waits (polling every millisecond), `channel.len(c)` tells how many values are waiting, and a channel
of strings is `channel.new<string>()`. The channel is shared through the pointer `c`: it is the one thing the lambda captures.

## Integer overflow

In a **debug** build (`kite build`, `kite run`) `+ - * / %` on `int` check for overflow and stop with `panic: integer overflow in `+``
(and `panic: division by zero`); a **release** build (`--release`) does not check and wraps around, which is faster. When wrapping is what you
want, as in a hash function, say so: `wrapping_add(a, b)`, `wrapping_sub(a, b)`, `wrapping_mul(a, b)` wrap in both modes.
