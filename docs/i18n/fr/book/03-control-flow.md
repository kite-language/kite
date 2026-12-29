# Structures de contrôle

```kite
if score >= 90:
    print("A")
orif score >= 80:          // `orif` signifie « sinon si »
    print("B")
else:
    print("C")
```

```kite
while i < 10:
    i.incr()

until done:                // boucle jusqu'à ce que la condition soit vraie
    step()

for i = 0 to 5:            // 0, 1, 2, 3, 4  (la fin est exclue)
    print(i)

for item in items:         // chaque élément d'une liste
    print(item)

infinit:                   // boucle sans fin, on en sort avec `break`
    if finished():
        break
```

`break` quitte la boucle la plus proche, `continue` passe au tour suivant. Les variables de boucle appartiennent à la fonction.

## try / except / finally

```kite
make load(path: string) -> string:
    text = ""
    try:
        text = read_file(path)
        return text
    finally:
        print("done reading")        // s'exécute avant que le `return` ne quitte le bloc
```

`finally` s'exécute toujours, y compris avant un `return`, un `break` ou un `continue` qui quitte le bloc. On lève une erreur avec
`raise io.NotFound("data.txt")` et on l'attrape avec `except io as e:` : voir les [exceptions](/reference/exceptions/).

## Arrêter le programme

`exit(code)` termine le processus ; `panic("message")` affiche `panic at main.ki:12: message` (le fichier et la ligne de l'appel) et sort avec le code 101 ;
`assert(condition, "pourquoi")` déclenche un panic quand la condition est fausse.
