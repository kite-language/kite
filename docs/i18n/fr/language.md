# Référence du langage Kite

Kite se lit comme Python, se compile via LLVM en code machine de classe C et garde un minimum de sécurité à la Rust (listes vérifiées aux bornes,
pointeurs typés, vérifications de débordement en mode debug). Cette page liste tout le langage ; le [guide](/guide/first-project/) l'enseigne pas à pas.

## Bases
- Les blocs sont indentés (4 espaces). Les commentaires commencent par `//`.
- Tout commence à 0 : listes, `char_at`, `substr(s, début, fin)` (fin exclue), `arg(0)` est le premier argument de la ligne de commande.
- Les variables se créent par assignation, gardent un seul type et vivent dans la fonction. `const NOM = expr` crée une constante en lecture seule, au premier niveau ou dans une fonction.
- Boucles : `while cond:` / `until cond:` (s'arrête quand c'est vrai) / `for x in xs:` / `for i = a to b:` (fin exclue) / `infinit:` ; `break`, `continue`.
- Conditions : `if` / `orif` / `else`. Opérateurs : `+ - * / %`, comparaisons (aussi sur les chaînes), `and or not`, opérateurs binaires `& | ^ << >> ~` et toutes les formes composées (`+= -= *= /= %= &= |= ^= <<= >>=`) ; `x.incr()` / `x.decr()`.
- Mots réservés : `to in int float string bool ptr null` (et les noms intégrés). `from use type class match case enum thread try except failed finally` ne sont des mots-clés que là où leur sens s'applique et servent de noms ordinaires ailleurs.

## Types
`int` (64 bits) `float` `bool` `string` `num` (un `int` ou un `float`) `[T]` (liste) `(A, B)` (tuple de scalaires) `ptr<T>` `fn(A, B) -> R` (valeur de fonction), records, classes, enums, et records génériques `Box<int>`.

### `num`
`x: num = 3` et `x: num = 2.5` sont tous deux valides ; un `int` ou un `float` est converti là où un `num` est attendu. `+ - * / %`, les comparaisons et le `-` unaire acceptent `num` : int avec int donne un int, tout ce qui contient un float donne un float.
`x.as_int()`, `x.as_float()`, `x.is_float()` ; `print`, `str` et les f-strings l'affichent.

## Chaînes
- f-strings : `f"hello {name}, {n + 1} {{accolades littérales}}"` ; échappements `\n \t \r \0 \e \\ \" \x41`.
- `str(x)` convertit `int`/`float`/`bool`/`num` ; `+` concatène.
- Aides du prélude (compilées seulement si utilisées) : `split join find trim starts_with ends_with contains_str replace_all repeat chr to_int is_space is_alpha is_digit is_alnum min max abs`.

## Fonctions
- Valeurs par défaut, arguments nommés, variadiques : `make f(a: int, b: int = 2, *rest: int)`, `f(1, b = 5)`. Plusieurs résultats avec un tuple : `a, b = pair()`.
- Les agrégats sont passés par référence (les modifications de l'appelée sont visibles), sauf si l'appelée réassigne le nom du paramètre (elle travaille alors sur une copie).
- Syntaxe d'appel uniforme : `valeur.f(args)` vaut `f(valeur, args)` quand la valeur n'est pas une instance de classe, ou n'a pas de méthode `f` ; les appels peuvent continuer à la ligne suivante en commençant par `.nom`.
- Fonctions de pièces : `piece.function(args)` (la fonction se nomme `<pièce>_<fonction>`) ; `use std.strings.{upper, lower}` ou `from std.strings import upper` importent des noms.

### Valeurs de fonction, lambdas, fermetures
- `f = double` (un nom de fonction est une valeur), `f(21)`, paramètres et résultats de type `fn(int) -> int` (`fn(string)` ne retourne rien).
- Lambdas `|x, y| x + y`, `|x: float| x / 2.0`, `|| 42` : les types des paramètres viennent du type attendu ou des annotations. Une lambda capture **une copie** des variables qu'elle utilise.
- Les valeurs de fonction prennent et retournent `int float bool string`, des pointeurs, des enums et des fonctions (E0131) ; les listes, records et `num` ne peuvent pas être capturés (E0139).

### Fonctions et records génériques
- `make first<T>(xs: [T]) -> T` : les paramètres de type sont déduits (`T`, `[T]`, `ptr<T>`, `fn(T) -> U`, `Box<T>`) ou donnés explicitement : `first<int>(xs)`, `zero<int>()`, `channel.new<int>()`. Une copie spécialisée par combinaison de types.
- `type Box<T>:` / `type Pair<A, B>:` sont des records génériques : `Box<int>()`, `[Box<int>]`, `Box<Box<int>>`. Pas encore de classes, enums ni méthodes génériques.
- Prêts à l'emploi : `Option<T>` (`std.option`), `Result<T, E>` (`std.result`), `Chan<T>` (`std.channel`).

## Collections
- Listes de scalaires, chaînes, records, listes : `append pop remove(xs, i) insert(xs, i, v) clear len` ; listes imbriquées `[[int]]`, champs de structs qui sont des listes ; liste vide typée `xs: [Tok] = []`.
- Tables de hachage `m = StrMap_int()` (`StrMap_string`, `StrMap_float`, `StrMap_bool`, `StrMap_<VotreStruct>`) : `m.set(k, v)`, `m.get(k)`, `m.has(k)`, `m.remove(k)`, `m.size()`, `m.keys` (ordre d'insertion).
- Tuples de scalaires `(1, "a")` et littéraux de dictionnaire `{"k": 1}` à clés littérales.

## Records, classes, enums
- `type Point:` des champs : un record, copié à l'assignation. `class Animal:` avec `make init(self, ...)` et des méthodes ; héritage simple `class Dog(Animal):`, les méthodes redéfinies sont aiguillées dynamiquement ; les classes sont passées par référence.
- `enum Color: Red, Green` (étiquettes entières) et enums à données `enum Expr: Num(v: int)  Add(l: ptr<Expr>, r: ptr<Expr>)  Nil`, construits avec `Expr.Num(3)` et décomposés avec `match x:` / `case Num(v):` / `else:`.

## Types nullables
`T?` est une valeur qui peut manquer : `age: int? = null`, `-> string?`. C'est le record générique `Option<T>` (champs `has`, `value`), donc tout `std.option` fonctionne dessus. `null` est une valeur vide, une valeur simple est enveloppée là où un `T?` est attendu,
`x == null` / `x != null` la testent, `a ?? b` vaut `a` sauf s'il est nul, et `x.unwrap_or(d)`, `x.unwrap()`, `x.is_some()`, `x.is_none()` sont disponibles.

## Erreurs
Échecs : exceptions (`raise`, `try`, `except`), ou valeurs `Result<T, E>` / `Option<T>` avec `x = f()?`; `x = f()?` retourne l'échec de `f()` depuis la fonction courante (E0141 à E0144 en cas de mauvais usage). `panic("message")` s'arrête avec `panic at main.ki:12: message` (fichier et ligne de l'appel, code de sortie 101) ; `assert(cond, "pourquoi")`.
`try: ... except nom as e: ... else: ... finally: ...` attrape les erreurs levées par `raise nom("message")` (voir les [exceptions](/reference/exceptions/)) ; `finally` s'exécute à chaque sortie.

## Pointeurs, mémoire, threads
- `p = alloc(T)`, `alloc_n(T, n)`, `*p = valeur`, `p[i]`, `p.champ` (déréférencement automatique), `&x`, `null` (typé par le contexte), `realloc_n copy_n zero_n ptr_to_int int_to_ptr free`.
- `spawn(f)` exécute une valeur de fonction sur un nouveau thread (`spawn(worker, 7)` marche aussi), `thread_join(h)` ; voir `std.threads` et `std.channel`.

## Débordement d'entiers
Les builds debug (`kite build`, `kite run`) vérifient `+ - * / %` sur les `int` et s'arrêtent avec `panic: integer overflow` / `division by zero` ; les builds release bouclent sur eux-mêmes. `wrapping_add`, `wrapping_sub`, `wrapping_mul` bouclent toujours.

## Pièces et visibilité
- `pub` devant `make`, `type`, `class`, `enum` ou `const` exporte un élément. Un fichier qui utilise `pub` au moins une fois est en mode explicite : ses autres éléments de premier niveau sont privés à la pièce (l'arbre `src/` où ils vivent) ; les fichiers sans `pub` gardent tout public. Utiliser un élément privé d'une autre pièce est l'erreur `E0080`.

## Compilation conditionnelle
`when windows:` ... `else:` garde le bloc pour cette cible et le retire pour les autres (éléments et instructions) ; conditions : `windows linux macos unix bare x86_64 aarch64 riscv64`, `os == "..."`, `arch == "..."`, avec `not and or`.

## Pas encore
Classes et enums génériques, traits, `async` / `await`, blocs `thread:`, `const` évalué une seule fois, tableaux de taille fixe, fermetures sur listes et records, clés de table autres que `string`. Voir la [feuille de route](/project/roadmap/).
