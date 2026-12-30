# Exceptions : `raise`, `try`, `except`, `else`, `finally`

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

## Les noms

Une erreur a un `kind` (un nom à points) et un `message` (une chaîne). Il n'y a rien à déclarer : `raise io.NotFound("data.txt")` suffit, et
`raise io.NotFound` marche sans message. **Un nom attrape lui-même et tout ce qui est dessous** : `except io` attrape `io`, `io.NotFound` et
`io.Disk.Full`, mais pas `iox`.

| écriture | attrape |
|---|---|
| `except io.NotFound:` | ce nom et ceux en dessous |
| `except io, db as e:` | l'un des deux groupes, l'erreur est dans `e` |
| `except as e:` / `except:` | tout ; doit venir en dernier (E0159) |

Dans un `except`, un `raise` seul relance la même erreur (ailleurs : E0158). `raise e` relance une erreur attrapée.

## L'ordre d'exécution

- Les blocs sont essayés du premier au dernier. Une erreur que personne ne nomme remonte à l'appelant.
- `else` s'exécute quand le `try` s'est terminé sans erreur ; ses propres erreurs ne sont pas attrapées par ces `except`.
- `finally` s'exécute toujours. Un `return`, `break`, `continue` ou `raise` dans `finally` remplace ce qui était en cours.
- Une erreur qui sort de `main` affiche `uncaught <kind>: <message>` et le programme finit avec le code 1.

## Coût

Un programme sans `raise` est compilé comme avant. Sinon un test suit chaque appel à une fonction qui peut lever une erreur.

## Limites

- Les erreurs du langage (index hors limites, mémoire épuisée) arrêtent le programme et ne s'attrapent pas.
- Chaque thread a sa propre erreur en cours. Une fonction lancée avec `spawn` doit attraper ses erreurs (`except:`), sinon la construction échoue (E0160).
- Une erreur ne traverse pas une bibliothèque `.klib`, ni une fonction exportée vers du C.
