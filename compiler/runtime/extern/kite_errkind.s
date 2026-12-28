.intel_syntax noprefix
.text
.include "bump.inc"
# the address of one word of the pending error (`raise`); shared by the threads of a native program
kite_errkind:
  lea rax,[rip+1f]
  ret
  .balign 8
1: .quad 0
