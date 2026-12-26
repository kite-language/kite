.intel_syntax noprefix
.text
.include "bump.inc"
strdup:
  mov r8,[rsp+8]
  mov rsi,r8
1: cmp byte ptr [rsi],0
  je 2f
  inc rsi
  jmp 1b
2: sub rsi,r8
  mov r9,rsi
  lea rax,[rsi+1]
  BUMP
  mov rdi,rdx
  mov rsi,r8
  mov rcx,r9
  rep movsb
  mov byte ptr [rdi],0
  mov rax,rdx
  ret
