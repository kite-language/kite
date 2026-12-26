.intel_syntax noprefix
.text
.include "bump.inc"
memset:
  mov rdi,[rsp+8]
  mov rax,[rsp+16]
  mov rcx,[rsp+24]
  rep stosb
  mov rax,[rsp+8]
  ret
