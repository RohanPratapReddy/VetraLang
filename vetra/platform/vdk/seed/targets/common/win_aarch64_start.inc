// =============================================================================
// win_aarch64_start.inc : PE entry for Windows on ARM64 (no CRT). The loader calls the entry like a thread start (sp 16-byte aligned, x18 = TEB).
// Steps: PEB -> state, resolve the API table, TlsAlloc for the seed thread pointer, allocate a 192 KiB workspace, split GetCommandLineW into
// narrow argv (the low byte of each UTF-16 unit; quotes group words), empty environment, call vt_main(argc, argv, envp), ExitProcess with its result.
// State block: VS_AUX = PEB, VS_IMAGE = image base, VS_EXTRA = API slot table, VS_TLS = TLS index.
// =============================================================================
VAR vt_state, VS_SIZE, 16
VAR vt_start_stack, 8, 8
VAR vt_env_empty, 16, 8

WFUNC mainCRTStartup
    ADRS x1, vt_start_stack
    mov x2, sp
    str x2, [x1]
    ADRS x19, vt_state
    ldr x0, [x18, #0x60]
    str x0, [x19, #VS_AUX]
    ldr x1, [x0, #0x10]
    str x1, [x19, #VS_IMAGE]
    mov x1, #4096
    str x1, [x19, #VS_PAGE]
    ADRS x1, vt_win_slots
    str x1, [x19, #VS_EXTRA]
    bl vt_win_resolve_all
    WCALL W_TlsAlloc
    str x0, [x19, #VS_TLS]
    mov x0, xzr
    MOVC x1, 0x30000
    MOVC x2, 0x3000
    mov x3, #4
    WCALL W_VirtualAlloc
    cbz x0, 9f
    mov x20, x0
    WCALL W_GetCommandLineW
    mov x1, x20
    bl vt_win_cmdline
    mov x21, x0
    str x21, [x19, #VS_ARGC]
    str x20, [x19, #VS_ARGV]
    ADRS x22, vt_env_empty
    str x22, [x19, #VS_ENVP]
    mov x0, x21
    mov x1, x20
    mov x2, x22
    bl vt_main
    bl vt_sys_exit
9:  MOVC x0, 0xc0000017                 // STATUS_NO_MEMORY
    WCALL W_ExitProcess
    brk #0xf000
ENDW

// vt_win_cmdline(utf16*, dst) -> argc : argv pointers at dst[0..], NULL terminated (at most 62 words); the strings follow at dst + 0x200.
FUNC vt_win_cmdline
    mov x2, x1
    add x3, x1, #0x200
    mov x4, xzr
1:  ldrh w5, [x0]                       // skip blanks
    cbz w5, 8f
    cmp w5, #32
    b.ne 2f
    add x0, x0, #2
    b 1b
2:  cmp x4, #62
    b.hs 8f
    str x3, [x2], #8
    add x4, x4, #1
    mov w6, wzr
3:  ldrh w5, [x0]
    cbz w5, 7f
    cmp w5, #34
    b.ne 4f
    eor w6, w6, #1
    add x0, x0, #2
    b 3b
4:  cbnz w6, 5f
    cmp w5, #32
    b.eq 7f
5:  strb w5, [x3], #1
    add x0, x0, #2
    b 3b
7:  strb wzr, [x3], #1
    b 1b
8:  str xzr, [x2]
    mov x0, x4
    ret
ENDF vt_win_cmdline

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
