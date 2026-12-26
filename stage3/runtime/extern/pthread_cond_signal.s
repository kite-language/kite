.intel_syntax noprefix
.text
.include "bump.inc"
pthread_cond_signal:
  mov rax,[rsp+8]
  lock inc dword ptr [rax]
  xor eax,eax
  ret
