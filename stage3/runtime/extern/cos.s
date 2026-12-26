.intel_syntax noprefix
.text
.include "bump.inc"
cos:
  fld qword ptr [rsp+8]
  fcos
  fstp qword ptr [rsp-8]
  mov rax,[rsp-8]
  ret
