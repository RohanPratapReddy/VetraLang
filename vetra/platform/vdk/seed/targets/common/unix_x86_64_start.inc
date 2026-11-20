# =============================================================================
# unix_x86_64_start.inc : process entry for Linux / Android / FreeBSD / NetBSD / OpenBSD / macOS (x86_64, static, no libc).
# Kernel entry: [rsp] = argc, then argv[argc], NULL, envp..., NULL, then auxv (ELF systems except OpenBSD) or apple[] (macOS).
# vt_start_main(argc, argv, envp) is the contract with the program: it must define vt_main (SysV, returns the exit code).
# Also exports: vt_state (see x86_64.inc VS_*), vt_start_stack (original rsp), vt_environ(), vt_argv_get(i).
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
    .ifdef OS_NETBSD
        .section .note.netbsd.ident, "a", @note
        .balign 4
        .long 7, 4, 1
        .asciz "NetBSD"
        .balign 4
        .long 900000000
    .endif
    .ifdef OS_OPENBSD
        .section .note.openbsd.ident, "a", @note
        .balign 4
        .long 8, 4, 1
        .asciz "OpenBSD"
        .balign 4
        .long 0
    .endif
    .ifdef OS_ANDROID
        .section .note.android.ident, "a", @note
        .balign 4
        .long 8, 132, 1
        .asciz "Android"
        .balign 4
        .short 24                     # ndk api level
        .short 0
        .zero 128                     # ndk version string + build id (empty)
    .endif
.endif

VAR vt_state, VS_SIZE, 16
VAR vt_start_stack, 8, 8

# _start / start : static entry (Mach-O LC_UNIXTHREAD names it "start").
.ifdef OS_MACOS
FUNC start
.else
FUNC _start
.endif
    xor ebp, ebp
    lea r12, [rip + vt_start_stack]
    mov [r12], rsp
    mov rdi, [rsp]                          # argc
    lea rsi, [rsp + 8]                      # argv
    lea rdx, [rsi + rdi*8 + 8]              # envp
    and rsp, -16
    jmp vt_start_common
ENDF _start

# vt_c_main_entry(argc, argv, envp): entry for loaders that call a C-style main (dyld LC_MAIN, bionic crt through vt_bionic_main).
FUNC vt_c_main_entry
    and rsp, -16
    jmp vt_start_common
ENDF vt_c_main_entry

# vt_start_common: rdi = argc, rsi = argv, rdx = envp, rsp 16-byte aligned, rcx = apple (only for vt_c_main_entry)
FUNC vt_start_common
    lea rbx, [rip + vt_state]
    mov [rbx + VS_ARGC], rdi
    mov [rbx + VS_ARGV], rsi
    mov [rbx + VS_ENVP], rdx
    mov qword ptr [rbx + VS_PAGE], 4096
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    mov rax, rdx
1:  cmp qword ptr [rax], 0                  # find the end of envp
    lea rax, [rax + 8]
    jne 1b
    mov [rbx + VS_AUX], rax
.ifdef OS_OPENBSD
    jmp 6f                                  # no auxv on OpenBSD static programs
.endif
.ifdef OS_MACOS
    jmp 6f                                  # apple[] strings, no auxv
.endif
2:  mov rcx, [rax]
    test rcx, rcx
    jz 6f
    cmp rcx, 6                              # AT_PAGESZ
    jne 3f
    mov rdx, [rax + 8]
    mov [rbx + VS_PAGE], rdx
3:
.ifdef OS_LINUXLIKE
    cmp rcx, 25                             # AT_RANDOM
    jne 4f
    mov rdx, [rax + 8]
    mov [rbx + VS_RANDOM], rdx
4:  cmp rcx, 33                             # AT_SYSINFO_EHDR (vdso)
    jne 5f
    mov rdx, [rax + 8]
    mov [rbx + VS_SYSINFO], rdx
5:
.endif
    add rax, 16
    jmp 2b
6:  mov rdi, r12
    mov rsi, r13
    mov rdx, r14
    call vt_main
    mov edi, eax
    call vt_sys_exit
    hlt
ENDF vt_start_common

# vt_environ() -> char** ; vt_argv_get(i) -> char* or 0
FUNC vt_environ
    lea rax, [rip + vt_state]
    mov rax, [rax + VS_ENVP]
    ret
FUNC vt_argv_get
    lea rax, [rip + vt_state]
    cmp rdi, [rax + VS_ARGC]
    jae 1f
    mov rax, [rax + VS_ARGV]
    mov rax, [rax + rdi*8]
    ret
1:  xor eax, eax
    ret
FOOTER
