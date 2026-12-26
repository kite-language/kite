.intel_syntax noprefix
.text
.include "bump.inc"
log:
  fldln2
  fld qword ptr [rsp+8]
  fyl2x
  fstp qword ptr [rsp-8]
  mov rax,[rsp-8]
  ret
