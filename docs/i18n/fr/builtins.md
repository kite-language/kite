# Fonctions intégrées

Toujours disponibles, sans import. Les indices commencent à **0**.

| fonction | rôle |
|---|---|
| `print(x)` | affiche une valeur et un retour à la ligne (`int`, `float`, `bool`, `string`, `num`) |
| `str(x)` | `int`/`float`/`bool`/`num` → `string` (les f-strings l'utilisent : `f"n={n}"`) |
| `len(x)` | longueur d'une `string` ou d'une liste |
| `append(xs, v)` | ajoute `v` à la fin de la liste `xs` |
| `pop(xs)` | retire et retourne le dernier élément |
| `remove(xs, i)` | retire et retourne l'élément `i` |
| `insert(xs, i, v)` | insère `v` à l'indice `i` |
| `clear(xs)` | vide la liste |
| `char_at(s, i)` | valeur de l'octet du caractère en `i` |
| `substr(s, début, fin)` | caractères `début` … `fin-1` |
| `read_file(chemin)` / `write_file(chemin, texte)` | E/S de fichier entier |
| `arg(i)` / `arg_count()` | arguments de la ligne de commande (`arg(0)` est le premier après le programme) |
| `alloc(T)` / `alloc_n(T, n)` / `realloc_n` / `free(p)` | mémoire du tas, voir [Mémoire](/reference/memory/) |
| `float_of(n)` / `int_of(x)` | `int` → `float`, `float` → `int` (tronque) |
| `spawn(f)` / `thread_join(h)` | exécute une valeur de fonction sur un nouveau thread, l'attend |
| `panic(msg)` / `assert(cond, msg)` | s'arrête avec un message (code de sortie 101) |
| `wrapping_add(a, b)` / `wrapping_sub` / `wrapping_mul` | arithmétique entière qui boucle sur elle-même, aussi en debug |
| `exit(code)` | termine le programme |

Un indice hors limites arrête le programme avec un message (pas de comportement indéfini).

## Prélude (écrit en Kite, compilé seulement si utilisé)
`split`, `join`, `find`, `trim`, `starts_with`, `ends_with`, `contains_str`, `replace_all`, `repeat`, `chr`,
`to_int`, `is_space`, `is_alpha`, `is_digit`, `is_alnum`, `min`, `max`, `abs` et les tables de hachage
`StrMap_int`, `StrMap_string`, `StrMap_float`, `StrMap_bool`, `StrMap_<VotreStruct>`
(`m.set(k, v)`, `m.get(k)`, `m.has(k)`, `m.remove(k)`, `m.size()`, `m.keys`). Sources : `stdlib/prelude/`.
