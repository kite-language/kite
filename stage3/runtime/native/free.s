.intel_syntax noprefix
.text
.include "bump.inc"
# free: rax = a block from alloc (or 0): it goes onto the free list of its size class
free:
  test rax,rax
  jz 1f
  mov rcx,[rax-16]
  mov rdx,rcx
  cmp rdx,16
  jae 2f
  mov edx,16
2:
  dec rdx
  bsr rdx,rdx
  inc edx
  mov rcx,[r14+rdx*8]
  mov [rax],rcx
  mov [r14+rdx*8],rax
1:
  ret
