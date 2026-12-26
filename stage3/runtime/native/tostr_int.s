.intel_syntax noprefix
.text
.include "bump.inc"
tostr_int:

  mov r8,rax
  mov eax,32
  BUMP
  lea rsi,[rdx+31]
  mov byte ptr [rsi],0
  mov rax,r8
  xor r9d,r9d
  test rax,rax
  jns 1f
  neg rax
  mov r9d,1
1:
  mov rcx,10
2:
  xor edx,edx
  div rcx
  add dl,48
  dec rsi
  mov [rsi],dl
  test rax,rax
  jnz 2b
  test r9,r9
  jz 3f
  dec rsi
  mov byte ptr [rsi],45
3:
  mov rax,rsi
  ret
