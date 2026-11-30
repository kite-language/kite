# Threads et canaux

`spawn` exécute une fonction sur un **nouveau thread** ; `thread_join` l'attend. Donnez à `spawn` une valeur de fonction, en général une lambda : elle peut utiliser les
variables qui l'entourent (une copie, prise au démarrage du thread).

```kite
use std.threads

make main():
    counter = atomic_new(0)               // un compteur que les threads peuvent partager sans risque
    base = 40
    h1 = spawn(|| atomic_add(counter, base))
    h2 = spawn(|| atomic_add(counter, 2))
    thread_join(h1)
    thread_join(h2)
    print(atomic_get(counter))            // 42
```

`spawn(f)` prend une fonction sans paramètre (`fn()`) ; ce que la lambda calcule est ignoré. L'ancienne forme `spawn(worker, 7)`
(une fonction nommée qui prend un `int`) fonctionne toujours. La pièce `std.threads` a aussi des mutex (`mutex_new`, `mutex_lock`, `mutex_unlock`), des atomiques
et `thread_sleep_ms`.

## Canaux

Un **canal** transporte des valeurs d'un thread à un autre, pour que les threads n'aient pas à partager des variables. `std.channel` est générique : un canal peut transporter n'importe quel type.

```kite
use std.channel
use std.threads
use std.option

make produce(c: ptr<Chan<int>>, n: int):
    for i = 1 to n + 1:
        channel.send(c, i * 10)
    channel.close(c)                       // plus aucune valeur ne viendra

make main():
    c = channel.new<int>()                 // le type des valeurs se met entre chevrons
    count = 5
    h = spawn(|| produce(c, count))
    total = 0
    while true:
        r = channel.recv(c)                // attend une valeur : un Option<int>
        if not r.has:                      // vide : le canal est fermé et vidé
            break
        total += r.value
    thread_join(h)
    print(total)                           // 150
```

`channel.send` ne bloque jamais, `channel.recv` attend (en interrogeant toutes les millisecondes), `channel.len(c)` dit combien de valeurs attendent, et un canal
de chaînes est `channel.new<string>()`. Le canal est partagé par le pointeur `c` : c'est la seule chose que la lambda capture.

## Débordement d'entiers

Dans un build **debug** (`kite build`, `kite run`), `+ - * / %` sur des `int` vérifient le débordement et s'arrêtent avec `panic: integer overflow in `+``
(et `panic: division by zero`) ; un build **release** (`--release`) ne vérifie pas et boucle sur lui-même, ce qui est plus rapide. Quand le bouclage est voulu,
comme dans une fonction de hachage, dites-le : `wrapping_add(a, b)`, `wrapping_sub(a, b)`, `wrapping_mul(a, b)` bouclent dans les deux modes.
