.intel_syntax noprefix
.text
.include "bump.inc"
isatty:
  sub rsp,64
  mov rdi,[rsp+72]
  mov esi,0x5401
  mov rdx,rsp
  mov eax,16
  syscall
  add rsp,64
  test rax,rax
  jnz 1f
  mov eax,1
  ret
1: xor eax,eax
  ret
