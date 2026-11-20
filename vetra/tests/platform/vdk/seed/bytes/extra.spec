# extra.spec : byte goldens beyond the seed-contract table rows (boundaries, other registers, other forms).
# Line formats (fields separated by '|'):
#   name|<intel asm, ';' separates instructions>        bytes computed by GNU as (gen_extra.sh)
#   name|=<hex bytes>|<expected objdump text>           raw bytes, verified by decoding with objdump (forms GNU as
#                                                        cannot be forced to produce, e.g. disp8 of 0, imm32 sub)
mov_rbx_rax|mov rbx, rax
push_rax|push rax
pop_rax|pop rax
pop_rcx|pop rcx
pop_rdx|pop rdx
pop_rsi|pop rsi
pop_rdi|pop rdi
pop_r8|pop r8
pop_r9|pop r9
syscall|syscall
setcc_be|setbe al; movzx eax, al
setcc_a|seta al; movzx eax, al
mov_eax_imm32_max|mov eax, 0xFFFFFFFF
mov_eax_imm32_zero|mov eax, 0
mov_rax_simm32_min|mov rax, -0x80000000
mov_rax_simm32_m1|mov rax, -1
mov_rax_imm64_m1|movabs rax, -1
mov_rax_imm64_0|movabs rax, 0
mov_rax_imm64_hi|movabs rax, 0x8000000000000000
load_local_s15|mov rax, qword ptr [rbp-128]
load_local_s16|mov rax, qword ptr [rbp-136]
store_local_s15|mov qword ptr [rbp-128], rax
store_local_s16|mov qword ptr [rbp-136], rax
store_local_s24|mov qword ptr [rbp-200], rax
lea_local_s0|lea rax, [rbp-8]
lea_local_s15|lea rax, [rbp-128]
lea_local_s16|lea rax, [rbp-136]
lea_local_s24|lea rax, [rbp-200]
load_field_i0|=488B4000|mov rax,QWORD PTR [rax+0x0]
load_field_i15|mov rax, qword ptr [rax+120]
load_field_i16|mov rax, qword ptr [rax+128]
store_field_i0|=48894800|mov QWORD PTR [rax+0x0],rcx
store_field_i3|mov qword ptr [rax+24], rcx
store_field_i15|mov qword ptr [rax+120], rcx
store_field_i16|mov qword ptr [rax+128], rcx
spill_rcx_s3|mov qword ptr [rbp-32], rcx
spill_r8_s4|mov qword ptr [rbp-40], r8
spill_r9_s5|mov qword ptr [rbp-48], r9
spill_rdi_s16|mov qword ptr [rbp-136], rdi
spill_r8_s20|mov qword ptr [rbp-168], r8
call_ph|call 1f; 1:
call_back|1: call 1b
jmp_ph|jmp.d32 1f; 1:
jcc_ph_ne|jne.d32 1f; 1:
jcc_ph_l|jl.d32 1f; 1:
prologue_imm32|=554889E54881EC00000000|push rbp;mov rbp,rsp;sub rsp,0x0
prologue_patched_64|=554889E54881EC40000000|push rbp;mov rbp,rsp;sub rsp,0x40
