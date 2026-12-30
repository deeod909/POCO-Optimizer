.intel_syntax noprefix
.section .text
.global _start
_start:
 sub rsp, 56
 xor ecx, ecx
 lea rdx, [rip+directory]
 mov r8d, 32768
 call QWORD PTR [rip+iat_kernel]
 test eax,eax
 jz fail
 cmp eax,32768
 jae fail
 lea r10,[rip+directory]
 lea r11,[r10+rax*2]
find_slash:
 cmp r11,r10
 jbe fail
 sub r11,2
 cmp WORD PTR [r11],92
 jne find_slash
 mov WORD PTR [r11+2],0
 lea rcx,[rip+system_path]
 mov edx,32768
 call QWORD PTR [rip+iat_kernel+8]
 test eax,eax
 jz fail
 cmp eax,32600
 jae fail
 lea r10,[rip+system_path]
 lea r10,[r10+rax*2]
 lea r11,[rip+suffix]
copy_suffix:
 mov ax,WORD PTR [r11]
 mov WORD PTR [r10],ax
 add r11,2
 add r10,2
 test ax,ax
 jne copy_suffix
 xor ecx,ecx
 xor edx,edx
 lea r8,[rip+system_path]
 lea r9,[rip+params]
 lea rax,[rip+directory]
 mov QWORD PTR [rsp+32],rax
 mov QWORD PTR [rsp+40],0
 call QWORD PTR [rip+iat_shell]
 cmp rax,32
 jbe fail
 xor ecx,ecx
 call QWORD PTR [rip+iat_kernel+16]
fail:
 xor ecx,ecx
 lea rdx,[rip+err_text]
 lea r8,[rip+err_title]
 mov r9d,16
 call QWORD PTR [rip+iat_user]
 mov ecx,1
 call QWORD PTR [rip+iat_kernel+16]
.org 0x1000
iat_kernel: .zero 32
iat_shell: .zero 16
iat_user: .zero 16
.org 0x1400
suffix: .short 92,87,105,110,100,111,119,115,80,111,119,101,114,83,104,101,108,108,92,118,49,46,48,92,112,111,119,101,114,115,104,101,108,108,46,101,120,101,0
params: .short 45,78,111,76,111,103,111,32,45,78,111,80,114,111,102,105,108,101,32,45,83,84,65,32,45,87,105,110,100,111,119,83,116,121,108,101,32,72,105,100,100,101,110,32,45,69,120,101,99,117,116,105,111,110,80,111,108,105,99,121,32,66,121,112,97,115,115,32,45,70,105,108,101,32,34,46,92,97,112,112,46,112,115,49,34,0
err_text: .short 67,111,117,108,100,32,110,111,116,32,115,116,97,114,116,32,80,79,67,79,32,68,105,97,103,110,111,115,116,105,99,115,46,32,79,112,101,110,32,82,117,110,45,68,105,97,103,110,111,115,116,105,99,115,46,99,109,100,32,102,111,114,32,100,101,116,97,105,108,115,46,0
err_title: .short 80,79,67,79,32,68,105,97,103,110,111,115,116,105,99,115,0
.org 0x2000
directory: .zero 65536
system_path: .zero 65536
