.intel_syntax noprefix
.text
.include "bump.inc"
# alloc: rax = size -> rax = a zeroed block (free list of its size class or bumped), header = requested size
alloc:
  mov r8,rax
  lea rdx,[rax+16]
  cmp rdx,32
  jae 1f
  mov edx,32
1:
  dec rdx
  bsr rdx,rdx
  inc edx
  mov rsi,[r14+rdx*8]
  test rsi,rsi
  jz 2f
  mov rdi,[rsi]
  mov [r14+rdx*8],rdi
  mov rcx,rdx
  mov edx,1
  shl rdx,cl
  sub rdx,16
  mov rcx,rdx
  mov rdi,rsi
  xor eax,eax
  rep stosb
  mov [rsi-16],r8
  mov rax,rsi
  ret
2:
  mov ecx,edx
  mov edx,1
  shl rdx,cl
  mov rax,r15
  add r15,rdx
  cmp r15,r14
  ja 3f
  mov [rax],r8
  add rax,16
  ret
3:
  mov edi,1
  mov eax,60
  syscall
