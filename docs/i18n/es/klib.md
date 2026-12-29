# Bibliotecas de Kite (`.klib`)

Un `.klib` es código Kite compilado que un programa carga al arrancar. Solo Linux x86-64 y back end nativo.

## Compilar

```bash
kite build --lib-kite          # target/debug/<paquete>.klib
```

Se exportan las funciones del archivo de entrada, salvo `main` y los nombres que empiezan por `_`.

## Usar

```kite
extern klib "mathlib.klib":
    make add(a: int, b: int) -> int

make main():
    print(mathlib.add(1, 2))
```

- Las llamadas se comprueban al compilar y las firmas al arrancar.
- Una ruta relativa parte de la carpeta **del programa**. La compilación no copia la biblioteca: colócala tú.
- Solo pasan `int`, `float`, `bool` y `string`. La forma `mathlib.add` solo vale en el archivo que declara el bloque.
- El hash SHA-256 **no** se comprueba al arrancar: una biblioteca es código nativo, carga solo las de confianza.
