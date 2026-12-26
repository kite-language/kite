.intel_syntax noprefix
.text
.include "bump.inc"
fabs:
  mov rax,[rsp+8]
  btr rax,63
  ret
