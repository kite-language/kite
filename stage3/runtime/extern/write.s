.intel_syntax noprefix
.text
.include "bump.inc"
write:
  mov rdi,[rsp+8]
  mov rsi,[rsp+16]
  mov rdx,[rsp+24]
  mov eax,1
  syscall
  test rax,rax
  jns 1f
  mov rax,-1
1: ret
