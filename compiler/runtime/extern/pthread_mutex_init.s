.intel_syntax noprefix
.text
.include "bump.inc"
pthread_mutex_init:
  mov rax,[rsp+8]
  mov qword ptr [rax],0
  xor eax,eax
  ret
