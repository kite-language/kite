# Memoria

**La versión corta:** en el código de cada día no gestionas la memoria. No hay `new`/`delete` ni tiempos de vida que vigilar:

```
make main():
    name = "Kite"
    greeting = "Hello, " + name + "!"
    print(greeting)
```

Nada de esto necesita código de limpieza, ni para números, ni para cadenas, ni para listas o registros. El resto de esta página es para quien quiera saber qué ocurre por debajo.

## Qué significa hoy «no la gestionas»
Kite **no tiene recolector de basura**:

- Los números, los `bool` y los registros viven en la **pila** y desaparecen cuando la función vuelve.
- Las cadenas y las listas viven en el **heap** (`malloc`) porque su tamaño solo se conoce en ejecución.
- La memoria del heap de cadenas y listas **no se libera automáticamente**: un programa pierde las cadenas y listas que crea durante toda la vida del proceso, salvo que una lista que desborda su búfer libera el búfer antiguo tras copiar.
  Los bloques que guardan los valores capturados por un cierre tampoco se liberan.

Para una herramienta de línea de comandos o un script que maneja una cantidad de datos acotada y termina, esto no importa: el sistema operativo lo recupera todo. Un programa de larga duración (un servidor) que sigue asignando en un bucle crece sin límite. Un recolector de basura, u otra
estrategia de recuperación, es trabajo futuro.

«Asignar y no liberar nunca» es la estrategia más simple que es correcta para programas cortos: nunca puede fallar por un error de memoria (sin doble liberación, sin uso tras liberar), simplemente todavía no sirve para programas que corren para siempre.

## Valores y compartición
- Los registros (`type`) son **valores**: `b = a` copia; al pasarlo a una función, la función recibe el original mientras solo lea y trabaja con una copia en cuanto reasigna el parámetro.
- Las listas, tablas y clases guardan sus datos mediante un puntero: **asignar una clase o una lista copia la cabecera, no los datos**, así que añadir a través de la copia puede liberar el búfer del original. Usa `self.items.append(x)` en lugar de `items = self.items`, y no tengas dos nombres para una clase guardada en un campo.
- Un campo `string` de un registro recién creado es un puntero nulo hasta que lo asignas: asígnalo antes de llamar a `len()` o compararlo.

## Punteros
La memoria que gestionas tú mismo (`alloc`, `free`, aritmética de punteros, `ptr_to_int`) se describe en el capítulo de la guía [Memoria, punteros e hilos](/guide/memory/).

## La vista de bajo nivel
`kite build` escribe el LLVM IR generado junto a la salida (`target/.../<nombre>.ll`): leerlo es la respuesta más exacta a «qué hace esto en memoria».

- Una **lista** es una cabecera `{ i64 longitud, i64 capacidad, T* datos }` más un búfer asignado aparte; su capacidad se duplica cuando se llena. Cada índice se comprueba contra los límites.
- Un **registro** es una simple estructura LLVM, un campo por cada campo declarado en orden; las listas de registros y los campos de registro que son listas se guardan en línea.
- Una **cadena** es un `i8*`, una cadena de C terminada en nulo (por eso una `string` va a una función de C sin conversión).
- Un **valor de función** apunta a un bloque `[puntero de código, valores capturados...]`.
- Las asignaciones del heap usan `malloc`/`free` normales, declarados al principio de cada archivo `.ll`; las compilaciones `--freestanding` siguen llamándolos (tú los aportas, o usas `--runtime core`, un asignador «bump» que nunca libera).
- La indexación empieza en **0** en todas partes (`substr(s, inicio, fin)` es semiabierto).

## Registros y listas dentro de una lista

Una lista guarda sus elementos uno al lado del otro, sin coste añadido. Solo un caso necesita más: una función que recibe `a[i]` y puede añadir,
insertar o quitar en una lista del mismo tipo. El compilador detecta estos casos al compilar y, solo para esos tipos de elementos, cada uno tiene
su propio bloque, para no moverse nunca. Los bloques de los elementos quitados no se liberan. La variable de un `for` es una copia.

Una lista que nunca sale de su función (nunca pasada, devuelta, guardada ni copiada) se libera al reconstruirla y al volver de la función. Las demás
listas todavía no se liberan.
