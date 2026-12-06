# Pièces (paquets)

Une **pièce** est une bibliothèque Kite : un projet avec `src/lib.ki` et un `kite.toml`. Les pièces sont les crates de Kite :
le langage lui-même est « fait de pièces » : les pièces par défaut (`std.*`) vivent dans le même registre que celles de tout le monde.

## Le registre
Le registre est le dossier `pieces/` du dépôt Kite, en deux niveaux clairement séparés :

- `pieces/std/<nom>/<version>/` : les **pièces par défaut**, maintenues avec le langage. Elles n'ont besoin d'aucune déclaration :
  `use std.<nom>`. Elles sont installées avec le compilateur.
- `pieces/community/<nom>/<version>/` : les **pièces tierces**, ajoutées par pull request. Elles se déclarent dans
  `[dependencies]` et s'importent par leur nom. Une pièce communautaire ne peut pas prendre le nom d'une pièce par défaut.

Les versions **communautaires** publiées sont **immuables**. Les pièces par défaut sont versionnées avec le langage (chaque version
remplace le dossier de la précédente : `pieces/std/<nom>/0.9.0/`), elles sont donc exemptées du contrôle d'immuabilité.
kite le trouve par `$KITE_PIECES`, un dossier `pieces/` (avec un fichier `REGISTRY`)
au-dessus du projet, `~/.kite/pieces` ou `/usr/share/kite/pieces` (installé avec le `.deb`/`.rpm`/l'archive).

## Utiliser des pièces
```
kite search json          # cherche dans les noms, descriptions, mots-clés
kite info semver          # métadonnées et versions
kite add sha256           # écrit `sha256 = "0.9.0"` dans [dependencies] et met à jour kite.lock
kite add semver@^0.4      # une contrainte : "1.2" / "^1.2" / "~1.2.3" / ">=1.0" / "=1.2.3" / "*"
kite tree                 # arbre des dépendances (les dépendances transitives sont détectées et résolues)
kite update               # re-résout et réécrit kite.lock
kite remove sha256
```
`kite.toml` accepte aussi des pièces locales : `mylib = { path = "../mylib" }` (non publiables).
`kite.lock` enregistre le nom, la version, la source et une somme de contrôle sha256 de chaque pièce du registre ; une différence avec la
copie du registre arrête la compilation.

Dans le code : `use sha256` (une dépendance communautaire déclarée), `use mylib.sub` (un module d'une pièce, `src/sub.ki`),
et `use std.fs` pour les **pièces par défaut** (l'équivalent de `std::` en Rust). Le `src/<nom>.ki` d'un projet
l'emporte sur une pièce du même nom. `kite add fs` répond que `fs` est une pièce par défaut.

**Appels qualifiés** : appelez la fonction d'une pièce avec `piece.function(...)` : `fs.read(path)`, `sha256.hex(text)`,
`types.clamp(v, 0, 10)`. Cela désigne la fonction nommée `<pièce>_<fonction>` (la convention de nommage des pièces :
`fs_read`), ou à défaut une fonction appelée `<fonction>` définie par cette pièce. Les noms préfixés continuent de fonctionner. Le nom
n'est une pièce que dans les fonctions qui ne l'utilisent pas comme variable (une locale appelée `fs` masque la pièce), et
seulement dans les fichiers qui importent la pièce ; une fonction inconnue est une erreur qui liste les noms cherchés.
Les fonctions partagent encore un seul espace de noms global en interne : nommez donc les fonctions de votre pièce `<pièce>_<fonction>`.

## Pièces par défaut (`std.*`)
| pièce | ce qu'elle offre |
|-------|------------------|
| `sys` | accroches libc (`system`, `access`, `isatty`, `getpid`), `sys_sh`, `sys_capture`, `sys_quote` |
| `types` | `types_min max abs clamp sign gcd pow`, `types_is_int`, `types_parse_int/bool`, aides de casse |
| `error` | `Error` (code, message, chaîne de contexte), `error_wrap`, `error_describe`, `ResultInt/Str/Bool` |
| `channel` | canaux génériques entre threads : `new<T>`, `send`, `recv`, `close`, `len` |
| `iter` | `map`, `filter`, `reduce`, `each`, `any`, `all`, `count`, `range` sur des listes avec des valeurs de fonction |
| `option`, `result` | records génériques `Option<T>` et `Result<T, E>` avec `some`, `unwrap`, `unwrap_or`, `ok`, `err` |
| `mem` | `mem_new get set grow copy zero fill equal free`, `IntVec` extensible (`intvec_*`) |
| `threads` | mutex (`mutex_*`), entiers atomiques (`atomic_*`), `thread_sleep_ms` ; les threads eux-mêmes sont les fonctions intégrées `spawn`/`thread_join` |
| `time` | `time_now_ns/ms/secs`, `time_sleep_ms`, `time_format`, `time_elapsed_ms` |
| `fs`, `path`, `process`, `term`, `args`, `fmt` | fichiers, chemins, programmes/environnement, couleurs, analyse de la ligne de commande, formatage |
| `toml`, `json`, `semver`, `sha256`, `git`, `test` | TOML plat, lecteur JSON, versions, hachage, enveloppe de git, assertions |
| `math`, `stats` | fonctions libm et conversions ; moyenne / médiane / variance / écart type |
| `random`, `uuid` | générateur xorshift64 (intervalles, mélanges, chaînes) ; UUID version 4 |
| `strings`, `utf8`, `glob`, `csv`, `url` | aides de texte (lignes, retour à la ligne, comptage, casse, troncature) ; points de code UTF-8 ; correspondance `*`/`?` ; lignes CSV ; parties d'URL et encodage pourcent |
| `collections`, `bits` | piles, files, ensembles, tri et aides de listes pour entiers et chaînes ; astuces binaires |
| `hex`, `base64`, `crc32` | codecs de chaînes d'octets et somme de contrôle CRC-32 |
| `datetime`, `log`, `io`, `http` | arithmétique de calendrier UTC et horodatages ISO ; lignes de journal à niveaux ; entrée standard ; HTTP via `curl` |

Pièces communautaires livrées dans le dépôt (déclarez-les dans `[dependencies]`) : `table` (tableaux de texte alignés),
`ini` (lecteur INI), `progress` (barres de progression), `diff` (différence de lignes).

## Importer des noms et visibilité
`use std.strings.{upper, lower}` (ou `from std.strings import upper, lower`) permet d'écrire `upper(...)` au lieu de `strings.upper(...)` dans ce fichier. Une pièce peut marquer ce qu'elle
exporte avec `pub` (`pub make`, `pub type`, `pub const`, ...) : dans un fichier qui utilise `pub`, les autres éléments sont privés à la pièce (erreur `E0080` depuis l'extérieur). `piece.string(...)`, `glob.match(...)`, `job.thread` sont valides : après un `.`, tout mot est accepté.

## Mémoire et threads dans les pièces
Mémoire : `alloc(T)`, `alloc_n(T, n)`, `free(p)` (existants) plus `realloc_n(p, n)`, `copy_n(dst, src, n)`,
`zero_n(p, n)`, `ptr_to_int(p)`, `int_to_ptr(n)` (un `ptr<int>`) ; arithmétique de pointeurs `p + i`, `*p`.
Threads : `h = spawn(worker, arg)` exécute `make worker(arg: int)` (ne retourne rien ou un `int`) sur un nouveau thread
(pthreads) et `thread_join(h)` l'attend. Partagez des données en passant `ptr_to_int(bloc)` et en le reconstruisant avec
`int_to_ptr` ; protégez-les avec la pièce `threads`.

## Métadonnées du paquet dans le code
La section `[package]` de `kite.toml` accepte `description`, `authors`, `license`, `repository`, `homepage`, `readme`,
`keywords`. Elles sont disponibles pour les programmes : `pkg_name()`, `pkg_version()`, `pkg_edition()`, `pkg_description()`,
`pkg_authors()`, `pkg_license()`, `pkg_repository()`, `pkg_homepage()`, `pkg_keywords()` (compilées seulement si utilisées).

## Écrire et publier une pièce
Écrivez les fonctions de la pièce sous la forme `<pièce>_<fonction>` (elles partagent un seul espace de noms global) ; les fonctions et records génériques marchent aussi dans les pièces (`std.option`, `std.result`, `std.channel`, `std.iter` sont du code générique).
```
kite init --lib my-piece   # src/lib.ki, kite.toml avec métadonnées (auteurs depuis la config de git)
kite verify                # mêmes contrôles que la CI du registre
export KITE_PIECES=~/src/kite/pieces      # votre clone du dépôt Kite
kite publish               # valide, compile, copie dans pieces/community/my-piece/<version>/ et affiche les commandes
```
`kite publish` n'exécute jamais git et ne touche pas à GitHub : il affiche `git checkout -b`, `git add`, `git commit`,
`git push` et `gh pr create` pour que vous les lanciez. La pull request est vérifiée par `.github/workflows/pieces.yml`
(`scripts/verify-pieces.sh`) : métadonnées complètes (`description`, `license`, `authors`, nom et semver valides),
les noms de dossiers correspondent à `kite.toml` (`pieces/<niveau>/<nom>/<version>`), la pièce compile avec ses dépendances, et aucune version existante n'a changé.
Une pièce publiée ne peut dépendre que de pièces du registre (pas de dépendances `path`).

## Sortie de compilation (comme cargo)
`target/debug/<nom>` ou `target/release/<nom>` (`--release` = optimisé, `-O3`), avec l'LLVM IR à côté et
une empreinte (version du compilateur, options, chaque fichier source du paquet et de ses pièces). Quand rien n'a changé,
kite affiche `Fresh` et saute la compilation. `--target <t>` compile dans `target/<t>/<profil>/`.

## Le compilateur utilise lui-même les pièces par défaut
`compiler/src/` importe `std.sys`, `std.fs`, `std.path`, `std.process`, `std.term`, `std.time`, `std.fmt`, `std.types`, `std.toml`, `std.semver` et `std.sha256` au lieu de garder des copies privées
(ce qui reste dans `sysx.ki` est l'affichage d'état à la cargo). Pour que ce soit possible, la graine Rust résout aussi `use std.<pièce>` et les appels `piece.function()` (`KITE_PIECES`, ou le
dossier `pieces/` le plus proche contenant un fichier `REGISTRY` au-dessus de `src/`). Les pièces que le compilateur importe ne doivent pas utiliser de fonctions que la graine n'a pas (génériques, lambdas, `pub`, `num`, l'échappement de chaîne `\x1b`, ...) :
`term` construit ESC avec `chr_byte(27)`.
