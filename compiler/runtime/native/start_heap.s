.intel_syntax noprefix
.text
.include "bump.inc"
start_heap:

  mov eax,9
  xor edi,edi
  mov esi,ARENA_MIB << 20
  mov edx,3
  mov r10d,0x4022
  mov r8,-1
  xor r9d,r9d
  syscall
  test rax,rax
  jns 1f
  mov edi,1
  mov eax,60
  syscall
1:
  mov r15,rax
  lea r14,[rax+(ARENA_MIB << 20)-TABLE_BYTES]
