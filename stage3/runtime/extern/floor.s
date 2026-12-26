.intel_syntax noprefix
.text
.include "bump.inc"
floor:
  movq xmm0,[rsp+8]
  roundsd xmm0,xmm0,9
  movq rax,xmm0
  ret
