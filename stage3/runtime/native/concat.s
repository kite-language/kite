.intel_syntax noprefix
.text
.include "bump.inc"
concat:

  mov r8,rax
  mov r9,rcx
  mov rsi,r8
1:
  cmp byte ptr [rsi],0
  je 2f
  inc rsi
  jmp 1b
2:
  sub rsi,r8
  mov r10,rsi
  mov rdi,r9
3:
  cmp byte ptr [rdi],0
  je 4f
  inc rdi
  jmp 3b
4:
  sub rdi,r9
  mov r11,rdi
  lea rax,[r10+r11+1]
  BUMP
  mov rdi,rdx
  mov rsi,r8
  mov rcx,r10
  rep movsb
  mov rsi,r9
  mov rcx,r11
  rep movsb
  mov byte ptr [rdi],0
  mov rax,rdx
  ret
