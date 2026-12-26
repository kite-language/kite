.intel_syntax noprefix
.text
.include "bump.inc"
sqrt:
  movq xmm0,[rsp+8]
  sqrtsd xmm0,xmm0
  movq rax,xmm0
  ret
