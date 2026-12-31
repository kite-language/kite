#!/usr/bin/env python3
"""Runs a program and fails when its peak memory goes over a limit in megabytes."""
import os, subprocess, sys

binary, limit = sys.argv[1], int(sys.argv[2])
p = subprocess.Popen([binary], stdout=subprocess.DEVNULL)
_, status, usage = os.wait4(p.pid, 0)
used = usage.ru_maxrss // 1024
print(f"memory: {used} MB (limit {limit})")
sys.exit(0 if status == 0 and used <= limit else 1)
