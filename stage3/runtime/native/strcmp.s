.intel_syntax noprefix
.text
.include "bump.inc"
strcmp:

1:
  movzx edx,byte ptr [rax]
  movzx esi,byte ptr [rcx]
  cmp edx,esi
  jne 2f
  test edx,edx
  je 3f
  inc rax
  inc rcx
  jmp 1b
2:
  sub rdx,rsi
  mov rax,rdx
  ret
3:
  xor eax,eax
  ret
