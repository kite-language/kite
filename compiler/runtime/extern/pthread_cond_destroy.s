.intel_syntax noprefix
.text
.include "bump.inc"
pthread_cond_destroy:
  xor eax,eax
  ret
