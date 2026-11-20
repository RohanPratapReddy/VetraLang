// =============================================================================
// unix_arm32_start.inc : process entry for Linux / Android / FreeBSD (arm32, ARM state, static, no libc).
// Kernel entry: [sp] = argc, then argv[argc], NULL, envp..., NULL, then auxv. vt_main(argc, argv, envp) is the contract with the program.
// Exports: vt_state, vt_start_stack, vt_environ(), vt_argv_get(i), vt_c_main_entry(argc, argv, envp).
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
VAR vt_start_stack, 4, 4

FUNC _start
    mov r11, #0
    mov lr, #0
    ADRS r3, vt_start_stack
    str sp, [r3]
    ldr r0, [sp]                            // argc
    add r1, sp, #4                          // argv
    add r2, r1, r0, lsl #2
    add r2, r2, #4                          // envp
    mov r3, sp
    bic r3, r3, #7
    mov sp, r3
    b vt_start_common
ENDF _start

FUNC vt_c_main_entry
    mov r3, sp
    bic r3, r3, #7
    mov sp, r3
    b vt_start_common
ENDF vt_c_main_entry

// vt_start_common: r0 = argc, r1 = argv, r2 = envp, sp 8-byte aligned
FUNC vt_start_common
    mov r4, r0
    mov r5, r1
    mov r6, r2
    ADRS r8, vt_state
    str r0, [r8, #VS_ARGC]
    str r1, [r8, #VS_ARGV]
    str r2, [r8, #VS_ENVP]
    mov r3, #4096
    str r3, [r8, #VS_PAGE]
    mov r3, r2
1:  ldr r0, [r3], #4                        // find the end of envp
    cmp r0, #0
    bne 1b
    str r3, [r8, #VS_AUX]
2:  ldmia r3!, {r0, r1}                     // auxv pairs
    cmp r0, #0
    beq 6f
    cmp r0, #6                              // AT_PAGESZ
    streq r1, [r8, #VS_PAGE]
.ifdef OS_LINUXLIKE
    cmp r0, #25                             // AT_RANDOM
    streq r1, [r8, #VS_RANDOM]
    cmp r0, #33                             // AT_SYSINFO_EHDR (vdso)
    streq r1, [r8, #VS_SYSINFO]
.endif
    b 2b
6:  mov r0, r4
    mov r1, r5
    mov r2, r6
    bl vt_main
    bl vt_sys_exit
    udf #0
ENDF vt_start_common

FUNC vt_environ
    ADRS r0, vt_state
    ldr r0, [r0, #VS_ENVP]
    bx lr
ENDF vt_environ
FUNC vt_argv_get
    ADRS r1, vt_state
    ldr r2, [r1, #VS_ARGC]
    cmp r0, r2
    movhs r0, #0
    bxhs lr
    ldr r1, [r1, #VS_ARGV]
    ldr r0, [r1, r0, lsl #2]
    bx lr
ENDF vt_argv_get
