.intel_syntax noprefix
.text
.include "bump.inc"
timespec_get:
  mov rsi,[rsp+8]
  xor edi,edi
  mov eax,228
  syscall
  test rax,rax
  jnz 1f
  mov eax,1
  ret
1: xor eax,eax
  ret
