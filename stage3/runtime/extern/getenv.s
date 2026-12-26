.intel_syntax noprefix
.text
.include "bump.inc"
getenv:
  mov rsi,[rsp+8]
  lea r8,[r13+r12*8+8]
1:
  mov rdx,[r8]
  test rdx,rdx
  jz 5f
  mov rcx,rsi
2:
  mov al,[rcx]
  test al,al
  jz 3f
  cmp al,[rdx]
  jne 4f
  inc rcx
  inc rdx
  jmp 2b
3:
  cmp byte ptr [rdx],61
  jne 4f
  lea rax,[rdx+1]
  ret
4:
  add r8,8
  jmp 1b
5:
  xor eax,eax
  ret
