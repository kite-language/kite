.intel_syntax noprefix
.text
.include "bump.inc"
arg_fail:
  push rbp
  mov rbp,rsp
  sub rsp,64
  mov r12,rax
  mov r13,rcx
  lea rsi,[rip+m1]
  mov edx,12
  call wr
  mov rax,r12
  call wint
  lea rsi,[rip+m2]
  mov edx,18
  call wr
  mov rax,r13
  call wint
  lea rsi,[rip+m3]
  mov edx,47
  call wr
  mov edi,1
  mov eax,60
  syscall
wr:
  mov eax,1
  mov edi,1
  syscall
  ret
wint:
  lea rsi,[rbp-1]
  xor r8d,r8d
  test rax,rax
  jns 3f
  neg rax
  mov r8d,1
3:
  mov rcx,10
4:
  xor edx,edx
  div rcx
  add dl,48
  mov [rsi],dl
  dec rsi
  test rax,rax
  jnz 4b
  test r8,r8
  jz 5f
  mov byte ptr [rsi],45
  dec rsi
5:
  inc rsi
  mov rdx,rbp
  sub rdx,rsi
  mov eax,1
  mov edi,1
  syscall
  ret
m1: .ascii "kite: index "
m2: .ascii " out of range for "
m3: .ascii " command-line argument(s) (arg() is 0-indexed)\n"
