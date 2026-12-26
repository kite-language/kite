.intel_syntax noprefix
.text
.include "bump.inc"
getpid:
  mov eax,39
  syscall
  ret
