// =============================================================================
// win_thumb_start.inc : PE entry for Windows on ARM (Thumb-2, no CRT). The loader calls the entry like a thread start (sp 8-byte aligned).
// Steps: PEB (TEB + 0x30) -> state, resolve the API table, TlsAlloc for the seed thread pointer, allocate a 192 KiB workspace, split
// GetCommandLineW into narrow argv (the low byte of each UTF-16 unit; quotes group words), empty environment, call vt_main(argc, argv, envp),
// ExitProcess with its result. State block: VS_AUX = PEB, VS_IMAGE = image base, VS_EXTRA = API slot table, VS_TLS = TLS index.
// =============================================================================
VAR vt_state, VS_SIZE, 16
VAR vt_start_stack, 4, 4
VAR vt_env_empty, 8, 4

FUNC mainCRTStartup
    ADRS r1, vt_start_stack
    str sp, [r1]
    ADRS r6, vt_state
    mrc p15, 0, r0, c13, c0, 2
    ldr r0, [r0, #0x30]
    str r0, [r6, #VS_AUX]
    ldr r1, [r0, #0x08]
    str r1, [r6, #VS_IMAGE]
    mov r1, #4096
    str r1, [r6, #VS_PAGE]
    ADRS r1, vt_win_slots
    str r1, [r6, #VS_EXTRA]
    bl vt_win_resolve_all
    WCALL W_TlsAlloc
    str r0, [r6, #VS_TLS]
    mov r0, #0
    MOVC r1, 0x30000
    MOVC r2, 0x3000
    mov r3, #4
    WCALL W_VirtualAlloc
    cmp r0, #0
    beq 9f
    mov r7, r0
    WCALL W_GetCommandLineW
    mov r1, r7
    bl vt_win_cmdline
    mov r8, r0
    str r8, [r6, #VS_ARGC]
    str r7, [r6, #VS_ARGV]
    ADRS r9, vt_env_empty
    str r9, [r6, #VS_ENVP]
    mov r0, r8
    mov r1, r7
    mov r2, r9
    bl vt_main
    bl vt_sys_exit
9:  MOVC r0, 0xc0000017                 // STATUS_NO_MEMORY
    WCALL W_ExitProcess
    udf #0
ENDF mainCRTStartup

// vt_win_cmdline(utf16*, dst) -> argc : argv pointers at dst[0..], NULL terminated (at most 62 words); the strings follow at dst + 0x100.
FUNC vt_win_cmdline
    push {r4-r6}
    mov r2, r1
    add r3, r1, #0x100
    mov r4, #0
1:  ldrh r5, [r0]                       // skip blanks
    cmp r5, #0
    beq 8f
    cmp r5, #32
    bne 2f
    add r0, r0, #2
    b 1b
2:  cmp r4, #62
    bhs 8f
    str r3, [r2], #4
    add r4, r4, #1
    mov r6, #0
3:  ldrh r5, [r0]
    cmp r5, #0
    beq 7f
    cmp r5, #34
    bne 4f
    eor r6, r6, #1
    add r0, r0, #2
    b 3b
4:  cmp r6, #0
    bne 5f
    cmp r5, #32
    beq 7f
5:  strb r5, [r3], #1
    add r0, r0, #2
    b 3b
7:  mov r5, #0
    strb r5, [r3], #1
    b 1b
8:  mov r5, #0
    str r5, [r2]
    mov r0, r4
    pop {r4-r6}
    bx lr
ENDF vt_win_cmdline

FUNC vt_environ
    ADRS r0, vt_state
    ldr r0, [r0, #VS_ENVP]
    bx lr
ENDF vt_environ
FUNC vt_argv_get
    ADRS r1, vt_state
    ldr r2, [r1, #VS_ARGC]
    cmp r0, r2
    bhs 1f
    ldr r1, [r1, #VS_ARGV]
    ldr r0, [r1, r0, lsl #2]
    bx lr
1:  mov r0, #0
    bx lr
ENDF vt_argv_get
