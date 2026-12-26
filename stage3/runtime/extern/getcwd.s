.intel_syntax noprefix
.text
.include "bump.inc"
getcwd:
  mov rdi,[rsp+8]
  mov rsi,[rsp+16]
  mov eax,79
  syscall
  test rax,rax
  jns 1f
  xor eax,eax
  ret
1: mov rax,[rsp+8]
  ret
