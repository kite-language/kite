.intel_syntax noprefix
.text
.include "bump.inc"
calloc:
  mov rax,[rsp+8]
  imul rax,[rsp+16]
  BUMP
  mov rax,rdx
  ret
