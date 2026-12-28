.intel_syntax noprefix
.text
.include "bump.inc"
# klib_bind: rax = the mapped library, rdx = its image, rcx = " name(types)->type\n" (zero-terminated) -> rax = the
# address of that export. The signature must match exactly, otherwise the program ends with a message.
klib_bind:
1:
  cmp rax,rdx
  jae 6f
  mov rsi,rax
  mov rdi,rcx
2:
  mov bl,[rdi]
  test bl,bl
  jz 3f
  cmp bl,[rsi]
  jne 7f
  inc rsi
  inc rdi
  jmp 2b
7:
  inc rax
  jmp 1b
3:
  # the offset is the number just before the match
  mov rsi,rax
4:
  movzx edi,byte ptr [rsi-1]
  sub edi,48
  cmp edi,9
  ja 5f
  dec rsi
  jmp 4b
5:
  xor r8d,r8d
8:
  cmp rsi,rax
  jae 9f
  movzx edi,byte ptr [rsi]
  sub edi,48
  imul r8,r8,10
  add r8,rdi
  inc rsi
  jmp 8b
9:
  lea rax,[rdx+r8]
  ret
6:
  push rcx
  lea rsi,[rip+m_head]
  mov edx,42
  mov edi,2
  mov eax,1
  syscall
  pop rsi
  mov rdx,rsi
10:
  cmp byte ptr [rdx],0
  je 11f
  inc rdx
  jmp 10b
11:
  sub rdx,rsi
  mov edi,2
  mov eax,1
  syscall
  mov edi,1
  mov eax,60
  syscall
m_head: .ascii "kite: a library lacks the declared export:"
