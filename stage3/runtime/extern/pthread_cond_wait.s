.intel_syntax noprefix
.text
.include "bump.inc"
pthread_cond_wait:
  mov r8,[rsp+8]
  mov r9,[rsp+16]
  mov r10d,dword ptr [r8]
  xor eax,eax
  xchg dword ptr [r9],eax
1:
  cmp r10d,dword ptr [r8]
  jne 2f
  mov eax,24
  syscall
  jmp 1b
2:
  xor eax,eax
  mov ecx,1
  lock cmpxchg dword ptr [r9],ecx
  jz 3f
  mov eax,24
  syscall
  jmp 2b
3:
  xor eax,eax
  ret
