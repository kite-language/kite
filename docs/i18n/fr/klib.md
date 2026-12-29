# Bibliothèques Kite (`.klib`)

Un `.klib` est du code Kite compilé qu'un programme charge à son démarrage. Linux x86-64 et back end natif uniquement.

## Construire

```bash
kite build --lib-kite          # target/debug/<paquet>.klib
```

Sont exportées les fonctions du fichier d'entrée, sauf `main` et les noms commençant par `_`.

## Utiliser

```kite
extern klib "mathlib.klib":
    make add(a: int, b: int) -> int

make main():
    print(mathlib.add(1, 2))
```

- Les appels sont vérifiés à la construction, les signatures sont vérifiées au démarrage.
- Un chemin relatif part du dossier **du programme**. La construction ne copie pas la bibliothèque : placez-la vous-même.
- Seuls `int`, `float`, `bool` et `string` passent. La forme `mathlib.add` ne vaut que dans le fichier qui déclare le bloc.
- L'empreinte SHA-256 n'est **pas** vérifiée au démarrage : une bibliothèque est du code natif, ne chargez que celles auxquelles vous faites confiance.
