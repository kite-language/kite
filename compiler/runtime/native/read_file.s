.intel_syntax noprefix
.text
.include "bump.inc"
read_file:
  mov r8,rax
  mov eax,2
  mov rdi,r8
  xor esi,esi
  xor edx,edx
  syscall
  test rax,rax
  js 5f
  mov r9,rax
  mov eax,8
  mov rdi,r9
  xor esi,esi
  mov edx,2
  syscall
  mov r10,rax
  test r10,r10
  js 4f
  mov eax,8
  mov rdi,r9
  xor esi,esi
  xor edx,edx
  syscall
  lea rax,[r10+1]
  BUMP
  mov rbx,rdx
  xor r8d,r8d
1:
  cmp r8,r10
  jge 2f
  xor eax,eax
  mov rdi,r9
  lea rsi,[rbx+r8]
  mov rdx,r10
  sub rdx,r8
  syscall
  test rax,rax
  jle 2f
  add r8,rax
  jmp 1b
2:
  mov byte ptr [rbx+r10],0
  mov eax,3
  mov rdi,r9
  syscall
  mov rax,rbx
  ret
4:
  mov eax,3
  mov rdi,r9
  syscall
5:
  lea rax,[rip+empty]
  ret
empty: .byte 0
