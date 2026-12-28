#!/usr/bin/env python3
"""Fuzzing of the compiler: valid programs are damaged at random and `kite check` (or `kite build`) must answer with a diagnostic, never
with a crash. A case fails when the compiler is killed by a signal, hangs, exits with a status other than 0 or 1, or shows one of its own
internal errors (a list index out of range inside the compiler, a failed internal check).

  scripts/fuzz.py [--cases N] [--seed S] [--build] [--kite PATH] [--keep DIR] [--jobs J]

The failing programs are kept in --keep (default: fuzz-failures/) so that they can be reduced and turned into tests
(see stdlib/tests/fuzz_regressions/).
"""
import argparse, os, random, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INTERNAL = re.compile(r"out of range for a list|internal error|native back end: internal|Segmentation|panicked at|stack overflow", re.I)
TOKENS = ["(", ")", "[", "]", ":", ",", ".", "=", "==", "+", "-", "*", "/", "%", "<", ">", "!", "?", "??", "\"", "'", "#", "\\", "{", "}",
          "make", "class", "if", "orif", "else", "while", "for", "in", "return", "use", "const", "null", "true", "false", "int", "float",
          "string", "bool", "[int]", "int?", "fn(int) -> int", "|x|", "0", "1", "-1", "9999999999999999999", "1.5", "\"x\"", "f\"{", "}\"",
          "\t", "    ", "\n", "\n    ", "\n        ", "\u00e9", "\x00", "\r\n"]

def corpus():
    out = []
    for d in ("examples", "stdlib/tests/native", "stdlib/tests/lang_test", "stdlib/tests/konfig_project/src", "stdlib/tests/fuzz_regressions", "stdlib/tests/errors"):
        p = os.path.join(ROOT, d)
        for dp, _, fs in os.walk(p):
            for f in fs:
                if f.endswith(".ki"):
                    try:
                        s = open(os.path.join(dp, f), encoding="utf-8").read()
                    except Exception:
                        continue
                    if 20 < len(s) < 6000:
                        out.append(s)
    return out

def mutate(src, rnd):
    lines = src.split("\n")
    for _ in range(rnd.choice([1, 1, 1, 2, 3, 5])):
        k = rnd.randrange(9)
        if k == 0 and len(lines) > 1:                       # delete a line
            del lines[rnd.randrange(len(lines))]
        elif k == 1:                                        # duplicate a line
            i = rnd.randrange(len(lines)); lines.insert(i, lines[i])
        elif k == 2:                                        # swap two lines
            i, j = rnd.randrange(len(lines)), rnd.randrange(len(lines)); lines[i], lines[j] = lines[j], lines[i]
        elif k == 3:                                        # insert a token somewhere in a line
            i = rnd.randrange(len(lines)); l = lines[i]; p = rnd.randint(0, len(l)); lines[i] = l[:p] + rnd.choice(TOKENS) + l[p:]
        elif k == 4:                                        # delete a few characters
            i = rnd.randrange(len(lines)); l = lines[i]
            if l:
                p = rnd.randrange(len(l)); lines[i] = l[:p] + l[p + rnd.randint(1, 4):]
        elif k == 5:                                        # truncate the program
            lines = lines[:max(1, rnd.randrange(len(lines)))]
        elif k == 6:                                        # change the indentation of a line
            i = rnd.randrange(len(lines)); lines[i] = rnd.choice(["", "    ", "        ", "\t"]) + lines[i].lstrip()
        elif k == 7:                                        # replace a number or an identifier by another token
            i = rnd.randrange(len(lines)); words = re.split(r"(\W+)", lines[i])
            if len(words) > 1:
                w = rnd.randrange(len(words)); words[w] = rnd.choice(TOKENS + [x for x in words if x.strip()]); lines[i] = "".join(words)
        else:                                               # paste a line from elsewhere in the corpus
            i = rnd.randrange(len(lines)); lines.insert(i, rnd.choice(rnd.choice(CORPUS).split("\n")))
    return "\n".join(lines)

CORPUS = []

def run_case(args):
    n, src, kite, build, keep, env = args
    d = tempfile.mkdtemp(prefix="fuzz")
    try:
        os.makedirs(os.path.join(d, "src"))
        open(os.path.join(d, "kite.toml"), "w").write('[package]\nname = "fz"\nversion = "0.1.0"\nedition = "2026"\n')
        open(os.path.join(d, "src", "main.ki"), "w", encoding="utf-8", errors="replace").write(src)
        cmd = [kite, "build", "--release", "-q"] if build else [kite, "check"]
        why = ""
        try:
            p = subprocess.run(cmd, cwd=d, capture_output=True, timeout=20, env=env)
            text = (p.stdout + p.stderr).decode("utf-8", "replace")
            if p.returncode < 0 or p.returncode > 1: why = f"exit status {p.returncode}"
            elif INTERNAL.search(text): why = "internal error: " + INTERNAL.search(text).group(0)
        except subprocess.TimeoutExpired:
            why = "timeout"
        if why:
            os.makedirs(keep, exist_ok=True)
            f = os.path.join(keep, f"case{n}.ki"); open(f, "w", encoding="utf-8", errors="replace").write(src)
            return (n, why, f)
        return None
    finally:
        shutil.rmtree(d, ignore_errors=True)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cases", type=int, default=500); ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--build", action="store_true"); ap.add_argument("--kite", default=os.path.join(ROOT, "compiler", "target", "kitec"))
    ap.add_argument("--keep", default=os.path.join(ROOT, "fuzz-failures")); ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    CORPUS.extend(corpus())
    if not CORPUS: sys.exit("no corpus")
    rnd = random.Random(a.seed)
    env = dict(os.environ, KITE_PIECES=os.path.join(ROOT, "pieces"))
    jobs = [(i, mutate(rnd.choice(CORPUS), rnd), a.kite, a.build, a.keep, env) for i in range(a.cases)]
    bad = []
    with ThreadPoolExecutor(a.jobs) as ex:
        for r in ex.map(run_case, jobs):
            if r: bad.append(r); print(f"FAIL case {r[0]}: {r[1]}  ({r[2]})", flush=True)
    print(f"fuzz: {a.cases} cases, {len(bad)} failure(s) (seed {a.seed}, {'build' if a.build else 'check'})")
    sys.exit(1 if bad else 0)

main()
