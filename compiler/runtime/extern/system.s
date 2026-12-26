.intel_syntax noprefix
.text
.include "bump.inc"
system:
  mov r8,[rsp+8]
  mov eax,57
  syscall
  test rax,rax
  js 3f
  jnz 2f
  sub rsp,32
  lea rax,[rip+sh_name]
  mov [rsp],rax
  lea rax,[rip+dash_c]
  mov [rsp+8],rax
  mov [rsp+16],r8
  mov qword ptr [rsp+24],0
  lea rdi,[rip+sh_path]
  mov rsi,rsp
  lea rdx,[r13+r12*8+8]
  mov eax,59
  syscall
  mov edi,127
  mov eax,60
  syscall
2:
  mov rdi,rax
  sub rsp,16
  mov rsi,rsp
  xor edx,edx
  xor r10d,r10d
  mov eax,61
  syscall
  mov eax,dword ptr [rsp]
  add rsp,16
  ret
3: mov rax,-1
  ret
sh_path: .asciz "/bin/sh"
sh_name: .asciz "sh"
dash_c: .asciz "-c"
