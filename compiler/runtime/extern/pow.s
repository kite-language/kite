.intel_syntax noprefix
.text
.include "bump.inc"
pow:
  xor r9d,r9d
  movq xmm0,[rsp+8]
  movq xmm1,[rsp+16]
  xorpd xmm2,xmm2
  mov rax,0x3FF0000000000000
  movq xmm3,rax
  ucomisd xmm0,xmm3
  jp 1f
  je .Lone
1:
  ucomisd xmm1,xmm2
  jp .Lnan
  je .Lone
  ucomisd xmm0,xmm2
  jp .Lnan
  je .Lzero
  jae .Lgen
  cvttsd2si rax,xmm1
  cvtsi2sd xmm3,rax
  ucomisd xmm3,xmm1
  jp .Lnan
  jne .Lnan
  mov r9,rax
  and r9d,1
  movq rax,xmm0
  btr rax,63
  movq xmm0,rax
.Lgen:
  movq [rsp-8],xmm1
  movq [rsp-16],xmm0
  fld qword ptr [rsp-8]
  fld qword ptr [rsp-16]
  fyl2x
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
  test r9,r9
  jz 2f
  btc rax,63
2: ret
.Lone:
  mov rax,0x3FF0000000000000
  ret
.Lnan:
  mov rax,0x7FF8000000000000
  ret
.Lzero:
  ucomisd xmm1,xmm2
  ja 3f
  mov rax,0x7FF0000000000000
  ret
3: xor eax,eax
  ret
