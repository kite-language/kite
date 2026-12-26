# Fuzz regressions

Programs found by `scripts/fuzz.py` that made the compiler crash, hang or show an internal error. Each one must be handled
(accepted, or rejected with a diagnostic) without any internal error; once fixed, a file stays here as a regression test and
`build.sh` checks them.

| file | found | state |
|---|---|---|
| `inherit_check_crash.ki` | seed 7, case 466 (also cases 57, 481, 834 of the same run) | fixed: not an inheritance bug, a destination alias was taken before the value that grew its list |
