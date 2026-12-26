.intel_syntax noprefix
.text
.include "bump.inc"
pthread_mutex_lock:
  mov rdx,[rsp+8]
1:
  xor eax,eax
  mov ecx,1
  lock cmpxchg dword ptr [rdx],ecx
  jz 2f
  mov eax,24
  syscall
  jmp 1b
2:
  xor eax,eax
  ret
