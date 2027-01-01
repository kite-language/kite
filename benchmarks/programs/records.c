#include <stdio.h>
#include <stdlib.h>
typedef struct { long x, y; } P;
int main(void) {
    long total = 0;
    for (long round = 0; round < 100; round++) {
        P *v = 0; long cap = 0, len = 0;
        for (long i = 0; i < 100000; i++) {
            if (len == cap) { cap = cap ? cap * 2 : 1; v = realloc(v, cap * sizeof *v); if (!v) return 1; }
            v[len++] = (P){i, round};
        }
        for (long i = 0; i < len; i++) total += v[i].x + v[i].y;
        free(v);
    }
    printf("%ld\n", total);
    return 0;
}
