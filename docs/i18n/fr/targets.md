# Cibles

```
kite target list                      # cibles connues et lesquelles sont installées
kite target add x86_64-unknown-none   # installe une cible (vérifie clang et LLD, écrit son script d'édition de liens)
kite target show x86_64-unknown-none
kite target remove x86_64-unknown-none
kite build --target x86_64-unknown-none [--release]
```
`[build] target = "..."` dans `kite.toml` fixe une valeur par défaut.

**Cibles hébergées** (`x86_64-unknown-linux-gnu`, `aarch64-unknown-linux-gnu`, `x86_64-pc-windows-msvc`,
`aarch64-apple-darwin`, `x86_64-apple-darwin`) : elles sont transmises telles quelles à clang (l'édition de liens croisée demande une chaîne d'outils pour
elles). Tout autre triplet est aussi transmis à clang.

**Cibles bare-metal** (`x86_64-unknown-none`, `aarch64-unknown-none`, `riscv64-unknown-none`) servent à écrire un
système d'exploitation. `kite target add` installe `~/.kite/targets/<nom>/{target.toml,link.ld}` (`$KITE_HOME` remplace
`~/.kite`) ; il faut un clang avec ce backend et `ld.lld`. La compilation est freestanding (pas de libc, pas de cas spécial pour `main`),
lie avec le script de la cible (entrée `_start`, adresse de base 0x100000 / 0x40080000 / 0x80000000)
et écrit `target/<nom>/<profil>/<paquet>.elf` :

```
make _start():
    ...        # le point d'entrée de votre noyau
```

## Compilations freestanding et runtime intégré

`kite build --freestanding` (un fichier objet) et chaque cible bare-metal produisent un module qui déclare et définit
**seulement ce que le programme utilise** : pas de `argc`/`argv`, pas de chaînes de format, pas de déclarations libc.

Le code généré a encore besoin de `malloc`, `memcpy`, `strlen`... pour les listes, chaînes et structs. Pour du code sans aucune libc,
ajoutez le **runtime core** : `--runtime core` (le défaut des cibles bare-metal) ou `[build] runtime = "core"` :

| fonction | comportement |
|----------|--------------|
| `malloc`, `realloc` | allocateur « bump » sur un tas statique (`--heap-size`, 1 Mio par défaut) ; retourne `null` quand il est plein |
| `free` | ne fait rien (le tas n'est jamais réutilisé) |
| `memcpy`, `memmove`, `memset`, `memcmp`, `strlen`, `strcmp` | simples boucles |
| `printf` | ne fait rien (un noyau affiche par son propre code de périphérique) |
| `exit` | s'arrête dans une boucle (c'est aussi là que finit un contrôle de bornes de liste raté) |

```
// noyau : pas de libc, point d'entrée _start, écrit « kite-boot » dans le tampon texte VGA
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
kite build --target x86_64-unknown-none      # target/x86_64-unknown-none/debug/<nom>.elf, aucun symbole non défini
```

Pour fournir votre propre allocateur, compilez avec `--runtime none` et définissez `malloc`, `free`, ... en fonctions C.

## Exécutables plus petits
`kite build --storage` (ou `[build] storage = true`) supprime toute fonction que le programme ne peut pas atteindre depuis `main` / `_start`, y compris les fonctions inutilisées des pièces
importées, puis compile pour la taille et laisse l'éditeur de liens retirer les sections et symboles inutilisés. Les objets freestanding et les bibliothèques sans
point d'entrée restent entiers. Voir la [commande kite](/reference/cli/).
