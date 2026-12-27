#!/usr/bin/env python3
"""Loads a .klib the way docs/klib.md describes and calls its exports (Linux x86-64; needs `as` and `objcopy`)."""
import ctypes, hashlib, mmap, os, struct, subprocess, sys, tempfile

# tramp(function, arguments, count, arena): the C ABI on one side, Kite's on the other (arguments on the stack,
# first one on top; a Kite function keeps only rsp and rbp; r15 = next free byte of the heap, r14 = end of the heap; result in rax).
TRAMPOLINE = """.intel_syntax noprefix
push rbp; mov rbp,rsp; push rbx; push r12; push r13; push r14; push r15; push rcx
mov r15,[rcx]; mov r14,[rcx+8]; mov rax,rdx
1: dec rax; js 2f; push qword ptr [rsi+rax*8]; jmp 1b
2: call rdi
mov rcx,[rbp-48]; mov [rcx],r15; lea rsp,[rbp-40]; pop r15; pop r14; pop r13; pop r12; pop rbx; pop rbp; ret
"""

def executable(code):
    m = mmap.mmap(-1, len(code), prot=mmap.PROT_READ | mmap.PROT_WRITE | mmap.PROT_EXEC)
    m.write(code)
    return m, ctypes.addressof(ctypes.c_char.from_buffer(m))

def trampoline():
    with tempfile.TemporaryDirectory() as d:
        src, obj, raw = (os.path.join(d, n) for n in ("t.s", "t.o", "t.bin"))
        open(src, "w").write(TRAMPOLINE)
        subprocess.run(["as", "-o", obj, src], check=True)
        subprocess.run(["objcopy", "-O", "binary", "-j", ".text", obj, raw], check=True)
        return open(raw, "rb").read()

def read(path):
    data = open(path, "rb").read()
    head, sep, image = data.partition(b"\nend\n")
    assert sep, "no end of header"
    lines = head.decode().split("\n")
    assert lines[0] == "KLIB 1", lines[0]
    fields, exports = {}, {}
    for line in lines[1:]:
        key, value = line.split(" ", 1)
        if key == "export":
            offset, signature = value.split(" ", 1)
            name = signature.split("(")[0]
            exports[name] = (int(offset), signature)
        else:
            fields[key] = value
    assert fields["abi"] == "1" and fields["arch"] == "x86_64-linux"
    assert int(fields["image"]) == len(image), "image length"
    assert hashlib.sha256(image).hexdigest() == fields["sha256"], "image hash"
    return image, exports

def main(path):
    image, exports = read(path)
    signatures = sorted(s for _, s in exports.values())
    assert signatures == ["add(int,int)->int", "greet(string)->string", "half(float)->float", "is_even(int)->bool",
                          "total(int)->int"], signatures
    _keep1, base = executable(image)
    _keep2, entry = executable(trampoline())
    heap = mmap.mmap(-1, 64 << 20)
    start = ctypes.addressof(ctypes.c_char.from_buffer(heap))
    arena = (ctypes.c_uint64 * 2)(start, start + (64 << 20) - 4096)
    call = ctypes.CFUNCTYPE(ctypes.c_uint64, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint64, ctypes.c_void_p)(entry)

    def run(name, *args):
        values = (ctypes.c_uint64 * max(1, len(args)))(*args)
        return call(base + exports[name][0], values, len(args), arena)

    assert run("add", 40, 2) == 42
    bits = run("half", struct.unpack("<Q", struct.pack("<d", 5.0))[0])
    assert struct.unpack("<d", struct.pack("<Q", bits))[0] == 2.5
    text = ctypes.create_string_buffer(b"monde")
    assert ctypes.string_at(run("greet", ctypes.addressof(text))) == b"bonjour monde"
    for _ in range(200):
        assert run("total", 1000) == 500500
    assert run("is_even", 10) == 1 and run("is_even", 7) == 0
    print("klib: ok")

main(sys.argv[1])
