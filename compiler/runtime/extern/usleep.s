.intel_syntax noprefix
.text
.include "bump.inc"
usleep:
  mov rax,[rsp+8]
  xor edx,edx
  mov rcx,1000000
  div rcx
  sub rsp,16
  mov [rsp],rax
  imul rdx,rdx,1000
  mov [rsp+8],rdx
  mov rdi,rsp
  xor esi,esi
  mov eax,35
  syscall
  add rsp,16
  xor eax,eax
  ret
