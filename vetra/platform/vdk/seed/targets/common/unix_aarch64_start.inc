// =============================================================================
// unix_aarch64_start.inc : process entry for Linux / Android / FreeBSD / NetBSD / OpenBSD / macOS / iOS (aarch64, static, no libc).
// Kernel entry: [sp] = argc, then argv[argc], NULL, envp..., NULL, then auxv (ELF systems except OpenBSD) or apple[] (Apple).
// vt_start_main contract with the program: it defines vt_main(argc, argv, envp) (AAPCS64, returns the exit code).
// Exports: vt_state (see aarch64.inc VS_*), vt_start_stack (original sp), vt_environ(), vt_argv_get(i), vt_c_main_entry(argc, argv, envp).
// =============================================================================
.ifdef FMT_ELF
    .ifdef OS_FREEBSD
        .section .note.tag, "a", %note
        .balign 4
        .long 8, 4, 1
        .asciz "FreeBSD"
        .balign 4
        .long 1400097
    .endif
    .ifdef OS_NETBSD
        .section .note.netbsd.ident, "a", %note
        .balign 4
        .long 7, 4, 1
        .asciz "NetBSD"
        .balign 4
        .long 900000000
    .endif
    .ifdef OS_OPENBSD
        .section .note.openbsd.ident, "a", %note
        .balign 4
        .long 8, 4, 1
        .asciz "OpenBSD"
        .balign 4
        .long 0
    .endif
    .ifdef OS_ANDROID
        .section .note.android.ident, "a", %note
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
VAR vt_start_stack, 8, 8

// _start / start (Mach-O LC_UNIXTHREAD names it "start").
.ifdef OS_MACOS
FUNC start
.else
FUNC _start
.endif
    mov x29, xzr
    mov x30, xzr
    mov x9, sp
    ADRS x10, vt_start_stack
    str x9, [x10]
    ldr x0, [sp]                            // argc
    add x1, sp, #8                          // argv
    add x2, x1, x0, lsl #3
    add x2, x2, #8                          // envp
    and x9, x9, #-16
    mov sp, x9
    b vt_start_common
.ifdef OS_MACOS
ENDF start
.else
ENDF _start
.endif

// vt_c_main_entry(argc, argv, envp): entry for loaders that call a C-style main.
FUNC vt_c_main_entry
    mov x9, sp
    and x9, x9, #-16
    mov sp, x9
    b vt_start_common
ENDF vt_c_main_entry

// vt_start_common: x0 = argc, x1 = argv, x2 = envp, sp 16-byte aligned
FUNC vt_start_common
    mov x19, x0
    mov x20, x1
    mov x21, x2
    ADRS x22, vt_state
    str x0, [x22, #VS_ARGC]
    str x1, [x22, #VS_ARGV]
    str x2, [x22, #VS_ENVP]
.ifdef OS_MACOS
    mov x3, #0x4000                         // Apple arm64 pages are 16 KiB
.else
    mov x3, #4096
.endif
    str x3, [x22, #VS_PAGE]
    mov x3, x2
1:  ldr x4, [x3], #8                        // find the end of envp
    cbnz x4, 1b
    str x3, [x22, #VS_AUX]
.ifndef OS_OPENBSD
 .ifndef OS_MACOS
2:  ldp x4, x5, [x3], #16                   // auxv pairs
    cbz x4, 6f
    cmp x4, #6                              // AT_PAGESZ
    b.ne 3f
    str x5, [x22, #VS_PAGE]
3:
  .ifdef OS_LINUXLIKE
    cmp x4, #25                             // AT_RANDOM
    b.ne 4f
    str x5, [x22, #VS_RANDOM]
4:  cmp x4, #33                             // AT_SYSINFO_EHDR (vdso)
    b.ne 5f
    str x5, [x22, #VS_SYSINFO]
5:
  .endif
    b 2b
 .endif
.endif
6:  mov x0, x19
    mov x1, x20
    mov x2, x21
    bl vt_main
    bl vt_sys_exit
    brk #0
ENDF vt_start_common

FUNC vt_environ
    ADRS x0, vt_state
    ldr x0, [x0, #VS_ENVP]
    ret
ENDF vt_environ
FUNC vt_argv_get
    ADRS x1, vt_state
    ldr x2, [x1, #VS_ARGC]
    cmp x0, x2
    b.hs 1f
    ldr x1, [x1, #VS_ARGV]
    ldr x0, [x1, x0, lsl #3]
    ret
1:  mov x0, xzr
    ret
ENDF vt_argv_get
