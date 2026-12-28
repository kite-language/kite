.intel_syntax noprefix
.text
.include "bump.inc"
# klib_open: rax = path of a .klib -> rax = the mapped file, rdx = its image (executable). A relative path is taken from
# the directory of the program. Any problem ends the program with a message. Keeps r12-r15, rbp.
klib_open:
  push rbp
  mov rbp,rsp
  sub rsp,4112
  mov rbx,rax
  mov rdi,rsp
  cmp byte ptr [rbx],47
  je 3f
  lea rdi,[rip+self]
  mov rsi,rsp
  mov edx,2048
  mov eax,89
  syscall
  test rax,rax
  jns 1f
  xor eax,eax
1:
  test rax,rax
  jz 2f
  cmp byte ptr [rsp+rax-1],47
  je 2f
  dec rax
  jmp 1b
2:
  lea rdi,[rsp+rax]
3:
  mov rsi,rbx
  lea rdx,[rsp+4095]
4:
  cmp rdi,rdx
  jae e_open
  mov al,[rsi]
  mov [rdi],al
  inc rsi
  inc rdi
  test al,al
  jnz 4b
  mov rdi,rsp
  xor esi,esi
  mov eax,2
  syscall
  test rax,rax
  js e_open
  mov r8,rax
  mov rdi,rax
  xor esi,esi
  mov edx,2
  mov eax,8
  syscall
  cmp rax,40
  jl e_format
  mov r9,rax
  xor edi,edi
  mov rsi,rax
  mov edx,7
  mov r10d,2
  push r9
  xor r9d,r9d
  mov eax,9
  syscall
  pop r9
  cmp rax,-4096
  ja e_map
  mov r10,rax
  mov rdi,r8
  mov eax,3
  syscall
  mov rsi,r10
  lea rdi,[rip+magic]
  mov ecx,31
  repe cmpsb
  jne e_format
  # the header ends with "\nend\n"
  mov rsi,r10
  lea rdx,[r10+r9-5]
5:
  cmp rsi,rdx
  ja e_format
  cmp dword ptr [rsi],0x646e650a
  jne 6f
  cmp byte ptr [rsi+4],10
  je 7f
6:
  inc rsi
  jmp 5b
7:
  lea rdx,[rsi+5]
  # "\nimage N" must account for the rest of the file
  mov rsi,r10
8:
  cmp rsi,rdx
  jae e_format
  cmp dword ptr [rsi],0x616d690a
  jne 9f
  cmp dword ptr [rsi+3],0x20656761
  je 10f
9:
  inc rsi
  jmp 8b
10:
  add rsi,7
  xor ecx,ecx
11:
  movzx eax,byte ptr [rsi]
  sub eax,48
  cmp eax,9
  ja 12f
  imul rcx,rcx,10
  add rcx,rax
  inc rsi
  jmp 11b
12:
  add rcx,rdx
  lea rax,[r10+r9]
  cmp rcx,rax
  jne e_format
  mov rax,r10
  leave
  ret
e_open:
  lea rsi,[rip+m_open]
  jmp fail
e_map:
  lea rsi,[rip+m_map]
  jmp fail
e_format:
  lea rsi,[rip+m_format]
fail:
  push rsi
  lea rsi,[rip+m_head]
  call say
  mov rsi,rbx
  call say
  pop rsi
  call say
  mov edi,1
  mov eax,60
  syscall
# say: write the zero-terminated text at rsi to stderr
say:
  mov rdx,rsi
13:
  cmp byte ptr [rdx],0
  je 14f
  inc rdx
  jmp 13b
14:
  sub rdx,rsi
  mov edi,2
  mov eax,1
  syscall
  ret
self: .asciz "/proc/self/exe"
magic: .ascii "KLIB 1\nabi 1\narch x86_64-linux\n"
m_head: .asciz "kite: library "
m_open: .asciz ": cannot be opened\n"
m_map: .asciz ": cannot be mapped as executable memory\n"
m_format: .asciz ": not a Kite library this program can load\n"
