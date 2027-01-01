# Benchmarks

The same four programs in Kite (both back ends), C, Rust, Go and Zig. `python3 benchmarks/run.py` builds them and measures the best time of five
runs, the peak memory (GNU time) and the size of the stripped binary.

## Results for 1.6.1

One machine (x86-64 Linux, 1 core), gcc 13, rustc 1.75, Go 1.22, Zig 0.17. Read them as orders of magnitude.

| | Kite native | Kite llvm | C | Rust | Go | Zig |
|---|---|---|---|---|---|---|
| hello: binary (KB) | 0.4 | 15.7 | 14.1 | 366 | 1204 | 218 |
| hello: memory (MB) | 0.3 | 1.6 | 1.3 | 2.2 | 1.5 | 0.4 |
| fib(35): time (s) | 0.069 | 0.026 | 0.017 | 0.029 | 0.046 | 0.023 |
| sieve of 20 M: time (s) | 0.91 | 0.45 | 0.35 | 0.33 | 0.58 | 0.36 |
| sieve of 20 M: memory (MB) | 409 | 258 | 154 | 155 | 620 | 153 |
| 100 lists of 100 000 records: time (s) | 0.090 | 0.065 | 0.011 | 0.016 | 0.129 | 0.027 |
| 100 lists of 100 000 records: memory (MB) | 155 | 156 | 3 | 4 | 9 | 2 |

## What this says

- Small programs: the native back end gives the smallest binary and memory use measured here.
- Memory is Kite's weak point: a list is not freed when it goes out of scope (the last line).
- The native back end is 2 to 4 times slower than C; use `--backend llvm` when speed matters.
