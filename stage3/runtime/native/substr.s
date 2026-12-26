.intel_syntax noprefix
.text
.include "bump.inc"
substr:

  mov r8,rax
  mov r9,rcx
  mov r10,rdx
  sub r10,r9
  lea rax,[r10+1]
  BUMP
  lea rsi,[r8+r9]
  mov rdi,rdx
  mov rcx,r10
  rep movsb
  mov byte ptr [rdi],0
  mov rax,rdx
  ret
