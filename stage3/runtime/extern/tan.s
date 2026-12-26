.intel_syntax noprefix
.text
.include "bump.inc"
tan:
  fld qword ptr [rsp+8]
  fptan
  fstp st(0)
  fstp qword ptr [rsp-8]
  mov rax,[rsp-8]
  ret
