# bump allocation without a header, for the string routines: rax = size in bytes -> rdx = the block (clobbers rax).
# The arena is r15 (next free byte) .. r14 (end of the allocatable part); an exhausted arena exits with status 1.
.macro BUMP
  add rax,15
  and rax,-16
  mov rdx,r15
  add r15,rax
  cmp r15,r14
  jbe 9f
  mov edi,1
  mov eax,60
  syscall
9:
.endm
