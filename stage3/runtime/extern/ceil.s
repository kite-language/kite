.intel_syntax noprefix
.text
.include "bump.inc"
ceil:
  movq xmm0,[rsp+8]
  roundsd xmm0,xmm0,10
  movq rax,xmm0
  ret
