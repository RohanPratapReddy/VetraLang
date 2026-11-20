# =============================================================================
# selftest_unix_x86_32.inc : exit-code self test for the i386 kits (cdecl). vt_main returns 0 when every check passes, else the failing check number.
# =============================================================================
.macro EXPECT cc, n
    j\cc 8f
    push \n
    call st_fail
8:
.endm
.macro SKIP_IF_NOSYS
    cmp eax, -ENOSYS
    je 7f
.endm
SECT_RODATA
st_msg:
    .ascii "vt selftest ok\n"
.set st_msg_len, 15
st_devnull:
.ifdef OS_WINDOWS
    .asciz "NUL"
.else
    .asciz "/dev/null"
.endif
SECT_DATA
.balign 16
st_flag:        .long 0
st_sig_flag:    .long 0
st_futex_word:  .long 7
st_ctx_flag:    .long 0
st_cas64:       .quad 5
.balign 16
st_buf:         .zero 128
st_ctx_main:    .zero 32
st_ctx_co:      .zero 32
.text
LFUNC st_fail
    push dword ptr [esp + 4]
    call vt_sys_exit
LFUNC st_thread_fn
    mov eax, [esp + 4]
    mov dword ptr [eax], 1
    xor eax, eax
    ret
LFUNC st_sig_handler
    mov dword ptr [st_sig_flag], 1
    ret
LFUNC st_coroutine
    mov dword ptr [st_ctx_flag], 1
    mov eax, offset st_ctx_co
    mov edx, offset st_ctx_main
    CALL2 vt_ctx_switch, eax, edx
    ud2
LFUNC st_five_args              # (a,b,c,d,e) -> a + 2b + 3c + 4d + 5e  (cdecl)
    mov eax, [esp + 4]
    mov ecx, [esp + 8]
    lea eax, [eax + ecx*2]
    mov ecx, [esp + 12]
    imul ecx, ecx, 3
    add eax, ecx
    mov ecx, [esp + 16]
    shl ecx, 2
    add eax, ecx
    mov ecx, [esp + 20]
    imul ecx, ecx, 5
    add eax, ecx
.ifdef OS_WINDOWS
    ret 20                      # stdcall flavour used by vt_call_stdcall
.else
    ret
.endif
FUNC vt_interp_resume
    ret

FUNC vt_main
    push ebx
    push esi
    push edi
    sub esp, 80
    CALL0 vt_sys_getpid
    test eax, eax
    EXPECT g, 1
    mov eax, offset st_devnull
    CALL3 vt_sys_open, eax, O_WRONLY, 0
    test eax, eax
    EXPECT ns, 2
    mov esi, eax
    mov eax, offset st_msg
    CALL3 vt_sys_write, esi, eax, st_msg_len
    cmp eax, st_msg_len
    EXPECT e, 3
    CALL1 vt_sys_close, esi
    test eax, eax
    EXPECT e, 4
    CALL6 vt_sys_mmap, 0, 8192, PROT_RW, "MAP_PRIVATE | MAP_ANON", -1, 0
    cmp eax, -4095
    EXPECT b, 5
    mov esi, eax
    mov dword ptr [esi + 4096], 0x11223344
    cmp dword ptr [esi + 4096], 0x11223344
    EXPECT e, 6
    CALL2 vt_sys_munmap, esi, 8192
    test eax, eax
    EXPECT e, 7
    lea esi, [esp + 32]
    CALL2 vt_sys_clock_gettime, CLOCK_REALTIME, esi
    test eax, eax
    EXPECT e, 8
    cmp dword ptr [esp + 32], 1000000000
    EXPECT g, 9
    mov eax, offset st_buf
    CALL2 vt_sys_getrandom, eax, 32
    cmp eax, 32
    EXPECT e, 10
    mov eax, [st_buf]
    or eax, [st_buf + 4]
    or eax, [st_buf + 8]
    or eax, [st_buf + 12]
    EXPECT ne, 11
    mov eax, offset st_flag
    CALL2 vt_atomic_xchg32, eax, 5
    test eax, eax
    EXPECT e, 12
    mov eax, offset st_flag
    CALL3 vt_atomic_cas32, eax, 5, 9
    cmp eax, 5
    EXPECT e, 13
    mov eax, offset st_flag
    CALL2 vt_atomic_fetch_add32, eax, 3
    cmp eax, 9
    EXPECT e, 14
    mov eax, offset st_flag
    CALL1 vt_atomic_load32, eax
    cmp eax, 12
    EXPECT e, 15
    mov eax, offset st_flag
    CALL2 vt_atomic_fetch_or32, eax, 0xf0
    mov eax, offset st_flag
    CALL2 vt_atomic_fetch_and32, eax, 0xff
    cmp eax, 0xfc
    EXPECT e, 16
    mov eax, offset st_cas64
    CALL5 vt_atomic_cas64, eax, 5, 0, 50, 7
    cmp eax, 5
    EXPECT e, 17
    cmp dword ptr [st_cas64], 50
    EXPECT e, 18
    cmp dword ptr [st_cas64 + 4], 7
    EXPECT e, 19
    mov eax, offset st_futex_word
    CALL3 vt_sys_futex_wait, eax, 99, 0
    SKIP_IF_NOSYS
    cmp eax, -EAGAIN
    EXPECT e, 20
    mov eax, offset st_futex_word
    CALL2 vt_sys_futex_wake, eax, 1
    test eax, eax
    EXPECT ns, 21
7:
    lea esi, [esp + 48]
    CALL1 vt_sys_pipe, esi
    test eax, eax
    EXPECT e, 22
    mov edi, [esp + 52]
    mov eax, offset st_msg
    CALL3 vt_sys_write, edi, eax, 4
    cmp eax, 4
    EXPECT e, 23
    mov edi, [esp + 48]
    mov eax, offset st_buf
    CALL3 vt_sys_read, edi, eax, 4
    cmp eax, 4
    EXPECT e, 24
    cmp dword ptr [st_buf], 0x73207476
    EXPECT e, 25
    mov edi, [esp + 48]
    CALL1 vt_sys_close, edi
    mov edi, [esp + 52]
    CALL1 vt_sys_close, edi
    mov eax, offset st_sig_handler
    CALL4 vt_sys_sigaction, SIGUSR1, eax, 0, 0
    test eax, eax
    EXPECT e, 26
    CALL0 vt_sys_getpid
    CALL2 vt_sys_kill, eax, SIGUSR1
    cmp dword ptr [st_sig_flag], 1
    EXPECT e, 27
    CALL0 vt_tls_alloc_main
    test eax, eax
    EXPECT ne, 28
    mov esi, eax
    CALL2 vt_tls_set, 8, 0x1234
    CALL1 vt_tls_get, 8
    cmp eax, 0x1234
    EXPECT e, 29
    CALL0 vt_tls_base
    cmp eax, esi
    EXPECT e, 30
    CALL6 vt_sys_mmap, 0, 65536, PROT_RW, "MAP_PRIVATE | MAP_ANON", -1, 0
    cmp eax, -4095
    EXPECT b, 31
    lea ecx, [eax + 65536]
    mov eax, offset st_ctx_co
    mov edx, offset st_coroutine
    CALL4 vt_ctx_make, eax, ecx, edx, 0
    mov eax, offset st_ctx_main
    mov edx, offset st_ctx_co
    CALL2 vt_ctx_switch, eax, edx
    cmp dword ptr [st_ctx_flag], 1
    EXPECT e, 32
    mov dword ptr [esp + 0], 1
    mov dword ptr [esp + 4], 2
    mov dword ptr [esp + 8], 3
    mov dword ptr [esp + 12], 4
    mov dword ptr [esp + 16], 5
    lea esi, [esp]
.ifdef OS_WINDOWS
    mov eax, offset st_five_args
    CALL3 vt_call_stdcall, eax, esi, 5
.else
    mov eax, offset st_five_args
    CALL3 vt_call_cdecl, eax, esi, 5
.endif
    cmp eax, 1 + 4 + 9 + 16 + 25
    EXPECT e, 33
    CALL1 vt_jit_alloc, 4096
    cmp eax, -4095
    EXPECT b, 34
    mov esi, eax
    CALL2 vt_jit_write_begin, esi, 4096
    test eax, eax
    EXPECT e, 35
    mov dword ptr [esi], 0x2ab8
    mov dword ptr [esi + 4], 0xc300
    CALL2 vt_jit_write_end, esi, 4096
    test eax, eax
    EXPECT e, 36
    call esi
    cmp eax, 42
    EXPECT e, 37
    mov dword ptr [st_flag], 0
    CALL6 vt_sys_mmap, 0, 65536, PROT_RW, "MAP_PRIVATE | MAP_ANON", -1, 0
    cmp eax, -4095
    EXPECT b, 38
    mov edx, offset st_thread_fn
    mov ebx, offset st_flag
    CALL5 vt_sys_thread_create, edx, ebx, eax, 65536, 0
    SKIP_IF_NOSYS
    test eax, eax
    EXPECT g, 39
    mov ecx, 100000000
2:  cmp dword ptr [st_flag], 1
    je 3f
    pause
    dec ecx
    jnz 2b
    push 40
    call st_fail
3:
7:
    mov eax, offset st_msg
    CALL3 vt_sys_write, STDOUT_FD, eax, st_msg_len
    xor eax, eax
    add esp, 80
    pop edi
    pop esi
    pop ebx
    ret
FOOTER
