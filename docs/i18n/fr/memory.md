# Mémoire

**La version courte :** dans le code de tous les jours, vous ne gérez pas la mémoire. Il n'y a ni `new`/`delete` ni durée de vie à surveiller :

```
make main():
    name = "Kite"
    greeting = "Hello, " + name + "!"
    print(greeting)
```

Rien ici ne demande de code de nettoyage, que ce soit pour des nombres, des chaînes, des listes ou des records. La suite de cette page s'adresse à ceux qui veulent savoir ce qui se passe en dessous.

## Ce que « vous ne la gérez pas » veut dire aujourd'hui
Kite n'a **pas de ramasse-miettes** :

- Les nombres, les `bool` et les records vivent sur la **pile** et disparaissent au retour de la fonction.
- Les chaînes et les listes vivent sur le **tas** (`malloc`) car leur taille n'est connue qu'à l'exécution.
- La mémoire du tas des chaînes et des listes n'est **pas libérée automatiquement** : un programme perd les chaînes et listes qu'il crée pendant toute la vie du processus, sauf qu'une liste qui dépasse son tampon libère l'ancien tampon après la copie.
  Les blocs qui contiennent les valeurs capturées par une fermeture ne sont pas libérés non plus.

Pour un outil en ligne de commande ou un script qui traite une quantité de données bornée puis se termine, cela n'a pas d'importance : le système d'exploitation récupère tout. Un programme de longue durée (un serveur) qui alloue sans cesse dans une boucle grossit sans limite. Un ramasse-miettes, ou une autre
stratégie de récupération, reste à faire.

« Allouer, ne jamais libérer » est la stratégie la plus simple qui soit correcte pour des programmes courts : elle ne peut jamais planter à cause d'un bug mémoire (pas de double libération, pas d'utilisation après libération), elle ne convient simplement pas encore aux programmes qui tournent indéfiniment.

## Valeurs et partage
- Les records (`type`) sont des **valeurs** : `b = a` copie ; passé à une fonction, l'appelée reçoit l'original tant qu'elle ne fait que lire et travaille sur une copie dès qu'elle réassigne le paramètre.
- Les listes, tables et classes tiennent leurs données par un pointeur : **assigner une classe ou une liste copie l'en-tête, pas les données**, donc ajouter via la copie peut libérer le tampon de l'original. Écrivez `self.items.append(x)` plutôt que `items = self.items`, et ne gardez pas deux noms pour une classe tenue dans un champ.
- Un champ `string` d'un record fraîchement créé est un pointeur nul tant que vous ne l'avez pas renseigné : renseignez-le avant d'appeler `len()` ou de le comparer.

## Pointeurs
La mémoire que vous gérez vous-même (`alloc`, `free`, arithmétique de pointeurs, `ptr_to_int`) est décrite dans le chapitre du guide [Mémoire, pointeurs et threads](/guide/memory/).

## La vue de bas niveau
`kite build` écrit l'LLVM IR généré à côté de la sortie (`target/.../<nom>.ll`) : le lire est la réponse la plus exacte à « que fait ceci en mémoire ».

- Une **liste** est un en-tête `{ i64 longueur, i64 capacité, T* données }` plus un tampon alloué séparément ; sa capacité double quand elle est pleine. Chaque indice est vérifié aux bornes.
- Un **record** est une simple structure LLVM, un champ par champ déclaré dans l'ordre ; les listes de records et les champs de record qui sont des listes sont stockés en ligne.
- Une **chaîne** est un `i8*`, une chaîne C terminée par un nul (c'est pourquoi une `string` va vers une fonction C sans conversion).
- Une **valeur de fonction** pointe vers un bloc `[pointeur de code, valeurs capturées...]`.
- Les allocations du tas utilisent de simples `malloc`/`free`, déclarés en haut de chaque fichier `.ll` ; les builds `--freestanding` continuent de les appeler (vous les fournissez, ou utilisez `--runtime core`, un allocateur « bump » qui ne libère jamais).
- L'indexation commence à **0** partout (`substr(s, début, fin)` est semi-ouvert).

## Enregistrements et listes dans une liste

Une liste range ses éléments côte à côte, sans surcoût. Un seul cas demande plus : une fonction qui reçoit `a[i]` alors qu'elle peut ajouter,
insérer ou retirer dans une liste du même genre. Le compilateur repère ces cas à la construction, et seulement pour ces types d'éléments chacun
reçoit son propre bloc, pour ne jamais bouger. Les blocs des éléments retirés ne sont pas libérés. La variable d'un `for` est une copie.

Une liste qui ne sort jamais de sa fonction (jamais passée, renvoyée, rangée ni copiée) est libérée quand elle est reconstruite et au retour de la
fonction. Les autres listes ne sont pas encore libérées.
