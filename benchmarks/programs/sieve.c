#include <stdio.h>
#include <stdlib.h>
int main(void) {
    long n = 20000000, cap = 0, len = 0, count = 0, *v = 0;
    for (long i = 0; i < n; i++) {
        if (len == cap) { cap = cap ? cap * 2 : 1; v = realloc(v, cap * sizeof *v); if (!v) return 1; }
        v[len++] = 0;
    }
    for (long i = 2; i < n; i++)
        if (!v[i]) { count++; for (long j = i * i; j < n; j += i) v[j] = 1; }
    printf("%ld\n", count);
    return 0;
}
