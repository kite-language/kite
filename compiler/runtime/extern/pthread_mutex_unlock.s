.intel_syntax noprefix
.text
.include "bump.inc"
pthread_mutex_unlock:
  mov rdx,[rsp+8]
  xor eax,eax
  xchg dword ptr [rdx],eax
  xor eax,eax
  ret
