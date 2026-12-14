# Appeler du C depuis Kite, et Kite depuis du C

Kite se compile directement en LLVM IR avec une ABI C simple : les fonctions ne sont pas décorées et chaque paramètre ou résultat qui passe vers C est un scalaire,
exactement ce que s'échangent les fonctions C. L'interopérabilité demande trois éléments : les déclarations `extern`, `kite build --lib` et `kite build --link`.

## Kite appelle du C
Déclarez la signature de la fonction C avec `extern` : pas de corps, pas de `:`.

```
extern make c_double(x: int) -> int

make main():
    print(c_double(21))
```

Dites à `kite build` où se trouve l'implémentation avec `--link` (un fichier `.c`, un objet `.o` ou une bibliothèque `.a` : tout ce que `clang` accepte comme entrée d'édition de liens ; répétez-le pour plusieurs) :

```bash
kite build --link helper.c
kite run
```

## C appelle Kite
Compilez votre code comme une **bibliothèque** plutôt qu'un programme :

```bash
kite build --lib
```

Cela produit deux fichiers : `target/<paquet>.o` (un symbole exporté non décoré par fonction Kite, sans les `extern`) et `target/<paquet>.h` (un en-tête C correspondant). Aucun `make main():` n'est nécessaire.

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

## Correspondance des types

| type Kite | type C | include de l'en-tête |
|---|---|---|
| `int` | `int64_t` | `<stdint.h>` |
| `float` | `double` | |
| `bool` | `bool` | `<stdbool.h>` |
| `string` | `const char*` | |
| `ptr<T>` | `T*` | |
| `enum` (tout) | `int64_t` (l'étiquette de la variante, dans l'ordre de déclaration) | |
| pas de résultat | `void` | |

Les listes, tuples, dictionnaires, records et `num` ne peuvent pas traverser la frontière avec C : ils n'apparaissent donc jamais dans un en-tête généré ni dans une déclaration `extern` valide : `kite check` / `kite build` les refusent avec une erreur claire.

## `--freestanding` ou `--lib` ?
Les deux produisent un `.o` sans `main`. La différence est ce que l'édition de liens finale peut supposer :

| | `--lib` | `--freestanding` |
|---|---|---|
| Suppose une libc hébergée à l'édition de liens finale | Oui | Non |
| `print`, listes, ... | fonctionnent normalement | compilent, mais vous fournissez `printf`/`malloc`/... à l'édition de liens, ou utilisez `--runtime core` (voir [Cibles](/reference/targets/)) |
| Génère un en-tête C | Oui | Non |
| Destiné à | une bibliothèque Kite appelée depuis un programme C/C++ ordinaire | du code Kite dans un OS, un noyau ou un build bare-metal |

## Autres options de compilation
```bash
kite build --static                    # exécutable lié statiquement (demande une libc statique, glibc libc.a ou musl)
kite build -o chemin/vers/sortie       # chemin de sortie exact
kite build --out-dir dist              # même nom, autre dossier
kite build --lib -o dist/mathlib.o     # se combine avec tous les modes
kite build --storage                   # l'exécutable le plus petit
```
`-o` l'emporte sur `--out-dir`. Sans l'un ni l'autre, la sortie va dans `target/<paquet>`.
