.intel_syntax noprefix
.text
.include "bump.inc"
write_file:
  mov r8,rax
  mov r10,rcx
  mov eax,2
  mov rdi,r8
  mov esi,0x241
  mov edx,0x1b6
  syscall
  test rax,rax
  js 3f
  mov r9,rax
  mov rsi,r10
1:
  cmp byte ptr [rsi],0
  je 2f
  inc rsi
  jmp 1b
2:
  sub rsi,r10
  mov rbx,rsi
  xor r8d,r8d
6:
  cmp r8,rbx
  jge 7f
  mov eax,1
  mov rdi,r9
  lea rsi,[r10+r8]
  mov rdx,rbx
  sub rdx,r8
  syscall
  test rax,rax
  jle 7f
  add r8,rax
  jmp 6b
7:
  mov eax,3
  mov rdi,r9
  syscall
  xor eax,eax
  cmp r8,rbx
  sete al
  ret
3:
  xor eax,eax
  ret
