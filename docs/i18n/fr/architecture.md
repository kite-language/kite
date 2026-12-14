# Comment le compilateur est construit

```
source (.ki) ─ lexer ─ passes sur les jetons ─ parseur ─ chargeur ─ desugar (+ prélude) ─ sema ─ shake ─ IR ─ LLVM IR (.ll) ─ clang ─ exécutable
```

| étape | rôle | Kite (`compiler/src/`) |
|---|---|---|
| lexer | jetons, indentation → `Indent`/`Dedent` | `lexer.ki` |
| passes sur les jetons | retire les blocs `when` des autres cibles (`cfgwhen.ki`), mots utilisables comme noms (`soften_keywords`), `Box<int>(` fusionné en un seul nom (`merge_generic_names`) | `cfgwhen.ki`, `parser.ki` |
| parseur | arène d'AST, f-strings, classes, types, lambdas, `?` | `parser.ki` |
| chargeur | imports, pièces, contrôles `pub`, réécriture des noms pour `use piece.{a, b}` | `resolve.ki`, `pieces.ki`, `project.ki` |
| desugar | valeurs par défaut, arguments nommés, `*args`, dépaquetage, classes → structs + fonctions, `match`, enums à données, syntaxe d'appel uniforme, expansion de `?` | `desugar.ki` |
| prélude | ajoute les fonctions du prélude qu'un programme utilise (et `num`, les contrôles de débordement) | `prelude.ki`, `prelude_data.ki` |
| sema | types, erreurs, instanciation des génériques, extraction des lambdas, réécriture de `num` | `sema.ki`, `types.ki` |
| shake | `--storage` : retire les fonctions que personne ne peut appeler | `shake.ki` |
| IR | abaissement vers une petite IR (agrégats par pointeur, `sret`, fermetures) | `ir.ki`, `irdef.ki` |
| codegen | texte LLVM IR (et le backend x86-64 expérimental `native.ki`) | `codegen.ki`, `native.ki` |
| pilote | CLI, projets, `clang`, cache, tests, formateur | `driver.ki`, `cli.ki`, `devtools.ki` |

Le compilateur est écrit en Kite et se compile lui-même (voir [Bootstrap](/project/bootstrap/)) ; les sources Rust du premier compilateur vivent dans
`archive/rust-stage0/` (la *graine*). Dans le compilateur, l'AST est une **arène** de nœuds uniformes `(kind, text, span, kids)` (voir `compiler/src/ast.ki`).

## Règles de conception
- Chaque étape ne connaît que son entrée et sa sortie ; le pilote est le seul endroit qui connaît l'ordre.
- Les erreurs sont collectées (`Diags`) pour qu'une exécution en signale le plus possible.
- Le code généré est de l'IR LLVM simple : les agrégats sont passés par pointeur et retournés par un pointeur de sortie caché,
  chaque `alloca` est remontée à l'entrée de la fonction, les listes sont `{len, cap, data*}`, une valeur de fonction pointe vers un bloc `[pointeur de code, valeurs capturées...]`.
