.intel_syntax noprefix
.text
.include "bump.inc"
pthread_mutex_destroy:
  xor eax,eax
  ret
