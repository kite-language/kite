.intel_syntax noprefix
.text
.include "bump.inc"
exp:
  fld qword ptr [rsp+8]
  fldl2e
  fmulp st(1),st
  fld st(0)
  frndint
  fsub st(1),st
  fxch st(1)
  f2xm1
  fld1
  faddp st(1),st
  fscale
  fstp st(1)
  fstp qword ptr [rsp-8]
  mov rax,[rsp-8]
  ret
