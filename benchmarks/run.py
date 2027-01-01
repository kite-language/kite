#!/usr/bin/env python3
"""Builds the same programs in Kite, C, Rust, Go and Zig, then measures run time, peak memory and binary size.

usage: benchmarks/run.py [--kite PATH] [--runs N]   (Linux; a language whose compiler is missing is skipped)
"""
import argparse, os, shutil, subprocess, sys, tempfile, time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
PROGRAMS = ["hello", "fib", "sieve", "records"]


def zig():
    if shutil.which("zig"):
        return ["zig"]
    probe = subprocess.run([sys.executable, "-m", "ziglang", "version"], capture_output=True)
    return [sys.executable, "-m", "ziglang"] if probe.returncode == 0 else None


def build(language, name, work, kite):
    source = os.path.join(HERE, "programs", name + "." + {"rust": "rs"}.get(language.split()[0], language.split()[0]))
    out = os.path.join(work, name)
    if language.startswith("ki "):
        os.makedirs(os.path.join(work, "src"))
        shutil.copy(source, os.path.join(work, "src", "main.ki"))
        with open(os.path.join(work, "kite.toml"), "w") as f:
            f.write('[package]\nname = "%s"\nversion = "0.1.0"\n' % name)
        backend = language.split()[1]
        subprocess.run([kite, "build", "--release", "--backend", backend, "-q"], cwd=work, check=True, capture_output=True)
        return os.path.join(work, "target", "release", name)
    command = {
        "c": ["gcc", "-O2", "-s", "-o", out, source],
        "rust": ["rustc", "-C", "opt-level=3", "-C", "strip=symbols", "-o", out, source],
        "go": ["go", "build", "-ldflags=-s -w", "-o", out, source],
        "zig": (zig() or []) + ["build-exe", "-O", "ReleaseFast", "-fstrip", "-femit-bin=" + out, source],
    }[language]
    subprocess.run(command, cwd=work, check=True, capture_output=True)
    return out


def measure(binary, runs):
    """Best time and peak memory. The memory comes from GNU time: a child of this script would inherit its size."""
    best, memory, output = None, 0, None
    for _ in range(runs):
        with tempfile.TemporaryDirectory() as d:
            report, log = os.path.join(d, "rss"), os.path.join(d, "out")
            with open(log, "wb") as out:
                start = time.perf_counter()
                status = subprocess.run(["/usr/bin/time", "-f", "%M", "-o", report, binary], stdout=out, stderr=out).returncode
                elapsed = time.perf_counter() - start
            text = open(log, "rb").read().decode().strip()
            if status != 0:
                raise RuntimeError("%s failed: %s" % (os.path.basename(binary), text[-200:]))
            memory = max(memory, int(open(report).read().split()[-1]))
            output = text
        best = elapsed if best is None else min(best, elapsed)
    return best, memory / 1024, output


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--kite", default=os.path.join(ROOT, "compiler", "target", "kitec"))
    parser.add_argument("--runs", type=int, default=5)
    args = parser.parse_args()
    languages = ["ki native", "ki llvm"]
    languages += [l for l, tool in (("c", "gcc"), ("rust", "rustc"), ("go", "go")) if shutil.which(tool)]
    if zig():
        languages.append("zig")
    print("| program | language | time (s) | memory (MB) | binary (KB) |\n|---|---|---|---|---|")
    for name in PROGRAMS:
        expected = None
        for language in languages:
            label = language.replace("ki ", "Kite ")
            with tempfile.TemporaryDirectory() as work:
                try:
                    binary = build(language, name, work, os.path.abspath(args.kite))
                    seconds, megabytes, output = measure(binary, args.runs)
                except (subprocess.CalledProcessError, RuntimeError) as error:
                    detail = getattr(error, "stderr", b"") or str(error).encode()
                    print("| %s | %s | failed | | |" % (name, label))
                    print(detail.decode(errors="replace")[:600], file=sys.stderr)
                    continue
                expected = expected or output
                if output != expected:
                    sys.exit("%s in %s prints %r, expected %r" % (name, label, output, expected))
                print("| %s | %s | %.3f | %.1f | %.1f |" % (name, label, seconds, megabytes, os.path.getsize(binary) / 1024), flush=True)


if __name__ == "__main__":
    main()
