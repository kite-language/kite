# Amorçage : Kite compilé par Kite

```
stage0  archive/rust-stage0   compilateur graine en Rust (conservé pour toujours)
stage1  compiler/             le compilateur écrit en Kite, compilé PAR stage0
stage2  stage2/               stage1 se compilant lui-même
stage3  stage3/               stage2 se compilant lui-même : stage1 = stage2 = stage3 (même LLVM IR)
```

```
./build.sh          # stage0 → stage1 → stage2 → stage3 (point fixe)
./build.sh test     # + tests différentiels Kite contre Rust, exemples, tests des pièces et du langage, contrôles des nouveautés
./build.sh status   # quelles phases sont portées
```

## État
Toutes les phases sont portées (depuis la 0.4.0) et `./build.sh` prouve le point fixe : stage1 (kitec compilé par la graine Rust) compile `compiler/` en stage2, stage2 le compile en stage3, et l'IR
LLVM des trois est identique (stage1 est comparé avec ses constantes de chaîne triées, car Rust les émet dans l'ordre d'une HashMap). Le `kite` livré est le compilateur stage 3 ; il n'a besoin que de libc et de clang.

## Comment un portage est vérifié
Chaque phase est comparée à celle de Rust sur tous les fichiers `.ki` du dépôt au moyen de *dumps canoniques* (`scripts/difftest.sh`) :
`kitec tokens|ast|desugar|inject|sema|ir|ll FICHIER`. Les fonctions que seul le compilateur Kite possède (génériques, lambdas, `num`, `when`, `?`, ...) sont testées par `stdlib/tests/lang_test`.

## Garder la graine compatible
Les sources du compilateur sont d'abord compilées par la graine, elles ne doivent donc pas utiliser de fonctions que seul le compilateur Kite possède : pas de génériques, lambdas, `?`, `when`, `pub`, `num`, pas d'échappements
`\x`/`\e`/`\r`/`\0` dans les chaînes (le lexer de la graine les lit comme de simples lettres : utilisez `chr_byte(n)`), et les pièces par défaut que le compilateur importe (`sys fs path process term time fmt types toml semver sha256`) doivent rester compatibles avec la graine.

## Pièges rencontrés en chemin
- **Réallocation de l'arène** pendant qu'on tient un pointeur dedans : les boucles sur `ast.nodes[i].kids` demandent des copies locales, et `ast.nodes[i].champ = <expression qui crée des nœuds>` calcule l'adresse de la cible *avant*
  d'évaluer la partie droite : calculez d'abord la valeur dans une variable locale (un plantage qui n'apparaît que dans le compilateur auto-compilé).
- Dans `sema_program`, `ast` est une copie de l'en-tête de l'arène et devient périmée après toute instanciation : lisez via `s.ast` ou rafraîchissez `ast.nodes = s.ast.nodes`.
- Construction de chaînes quadratique : utilisez des listes + `join`.
