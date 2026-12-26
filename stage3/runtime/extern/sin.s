.intel_syntax noprefix
.text
.include "bump.inc"
sin:
  fld qword ptr [rsp+8]
  fsin
  fstp qword ptr [rsp-8]
  mov rax,[rsp-8]
  ret
