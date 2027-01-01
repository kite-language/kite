# Benchmarks

The same four programs in Kite (both back ends), C, Rust, Go and Zig. `python3 benchmarks/run.py` builds them and measures the best time of five
runs, the peak memory (GNU time) and the size of the stripped binary.

## Results for 1.7.0

One machine (x86-64 Linux, 1 core), gcc 13, rustc 1.75, Go 1.22, Zig 0.17. Read them as orders of magnitude.

| | Kite native | Kite llvm | C | Rust | Go | Zig |
|---|---|---|---|---|---|---|
| hello: binary (KB) | 0.4 | 15.7 | 14.1 | 366 | 1204 | 218 |
| hello: memory (MB) | 0.3 | 1.6 | 1.3 | 2.2 | 1.5 | 0.4 |
| fib(35): time (s) | 0.055 | 0.023 | 0.018 | 0.027 | 0.043 | 0.023 |
| sieve of 20 M: time (s) | 1.07 | 0.56 | 0.40 | 0.44 | 0.71 | 0.47 |
| sieve of 20 M: memory (MB) | 409 | 258 | 154 | 155 | 554 | 153 |
| 100 lists of 100 000 records: time (s) | 0.069 | 0.051 | 0.011 | 0.012 | 0.145 | 0.030 |
| 100 lists of 100 000 records: memory (MB) | 4 | 5 | 3 | 4 | 9 | 2 |

## What this says

- Small programs: the native back end gives the smallest binary and memory use measured here.
- A list that stays inside its function is freed. One that is passed, returned or stored is still never freed.
- The native back end is 2 to 4 times slower than C; use `--backend llvm` when speed matters.
