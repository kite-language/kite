.intel_syntax noprefix
.text
.include "bump.inc"
access:
  mov rdi,[rsp+8]
  mov rsi,[rsp+16]
  mov eax,21
  syscall
  test rax,rax
  jns 1f
  mov rax,-1
1: ret
