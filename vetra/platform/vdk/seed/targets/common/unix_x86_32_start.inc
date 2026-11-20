# =============================================================================
# unix_x86_32_start.inc : process entry for Linux / Android / FreeBSD i386 (static, no libc).
# Kernel entry: [esp] = argc, argv[], NULL, envp[], NULL, auxv. Linux/Android: AT_SYSINFO (32) is stored as the vdso syscall gate.
# The program supplies vt_main(argc, argv, envp) (cdecl) and gets its result as the exit status.
# =============================================================================
.ifdef FMT_ELF
    .ifdef OS_FREEBSD
        .section .note.tag, "a", @note
        .balign 4
        .long 8, 4, 1
        .asciz "FreeBSD"
        .balign 4
        .long 1400097
    .endif
    .ifdef OS_ANDROID
        .section .note.android.ident, "a", @note
        .balign 4
        .long 8, 132, 1
        .asciz "Android"
        .balign 4
        .short 24
        .short 0
        .zero 128
    .endif
.endif

VAR vt_state, VS_SIZE, 16
VAR vt_start_stack, 4, 4

FUNC _start
    xor ebp, ebp
    mov [vt_start_stack], esp
    mov eax, [esp]                  # argc
    lea ecx, [esp + 4]              # argv
    lea edx, [ecx + eax*4 + 4]      # envp
    and esp, -16
    sub esp, 4
    push edx
    push ecx
    push eax
    mov dword ptr [vt_state + VS_ARGC], eax
    mov dword ptr [vt_state + VS_ARGV], ecx
    mov dword ptr [vt_state + VS_ENVP], edx
    mov dword ptr [vt_state + VS_PAGE], 4096
    mov esi, edx
1:  cmp dword ptr [esi], 0
    lea esi, [esi + 4]
    jne 1b
    mov [vt_state + VS_AUX], esi
2:  mov eax, [esi]
    test eax, eax
    jz 6f
    cmp eax, 6                      # AT_PAGESZ
    jne 3f
    mov ecx, [esi + 4]
    mov [vt_state + VS_PAGE], ecx
3:
.ifdef OS_LINUXLIKE
    cmp eax, 25                     # AT_RANDOM
    jne 4f
    mov ecx, [esi + 4]
    mov [vt_state + VS_RANDOM], ecx
4:  cmp eax, 32                     # AT_SYSINFO: __kernel_vsyscall
    jne 5f
    mov ecx, [esi + 4]
    mov [vt_state + VS_SYSINFO], ecx
    mov [vt_ksys_ptr], ecx
5:
.endif
    add esi, 8
    jmp 2b
6:  call vt_main
    push eax
    call vt_sys_exit
    hlt
ENDF _start

FUNC vt_environ
    mov eax, [vt_state + VS_ENVP]
    ret
FUNC vt_argv_get
    mov ecx, [esp + 4]
    cmp ecx, [vt_state + VS_ARGC]
    jae 1f
    mov eax, [vt_state + VS_ARGV]
    mov eax, [eax + ecx*4]
    ret
1:  xor eax, eax
    ret
FOOTER
