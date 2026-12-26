.intel_syntax noprefix
.text
.include "bump.inc"
sched_yield:
  mov eax,24
  syscall
  ret
