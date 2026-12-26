.intel_syntax noprefix
.text
.include "bump.inc"
atan2:
  fld qword ptr [rsp+8]
  fld qword ptr [rsp+16]
  fpatan
  fstp qword ptr [rsp-8]
  mov rax,[rsp-8]
  ret
