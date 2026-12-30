.intel_syntax noprefix
.text
.include "bump.inc"
# the address of one word of the pending error (`raise`). Each thread has its own table at r14: the free lists only
# use its first half, the error words sit at its end.
kite_errflag:
  lea rax,[r14+TABLE_BYTES-24]
  ret
