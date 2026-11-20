# =============================================================================
# win_x86_64_start.inc : PE entry for Windows x86_64 (no CRT). The loader calls the entry like a thread start: rsp = 8 mod 16, rcx = PEB.
# Steps: PEB -> state, resolve the API table from ntdll/kernel32, allocate a 192 KiB workspace, split GetCommandLineW into UTF-8 argv,
# convert the environment block, call vt_main(argc, argv, envp) (seed convention) and ExitProcess with its result.
# Window of the state block: VS_AUX = PEB, VS_IMAGE = image base, VS_SYSINFO = ntdll base, VS_EXTRA = API slot table.
# =============================================================================
VAR vt_state, VS_SIZE, 16
VAR vt_start_stack, 8, 8

FUNCW mainCRTStartup
    sub rsp, 0x28
    .seh_stackalloc 0x28
    .seh_endprologue
    mov [rip + vt_start_stack], rsp
    mov rax, gs:[0x60]
    lea rbx, [rip + vt_state]
    mov [rbx + VS_AUX], rax
    mov rcx, [rax + 0x10]
    mov [rbx + VS_IMAGE], rcx
    mov qword ptr [rbx + VS_PAGE], 4096
    lea rcx, [rip + vt_win_slots]
    mov [rbx + VS_EXTRA], rcx
    mov edi, H_ntdll
    call vt_win_find_module
    mov [rbx + VS_SYSINFO], rax
    call vt_win_resolve_all
    xor ecx, ecx
    mov edx, 0x30000
    mov r8d, 0x3000
    mov r9d, 4
    WCALL W_VirtualAlloc
    test rax, rax
    jz 9f
    mov r12, rax
    WCALL W_GetCommandLineW
    mov rdi, rax
    mov rsi, r12
    call vt_win_cmdline
    mov r13, rax
    WCALL W_GetEnvironmentStringsW
    mov rdi, rax
    lea rsi, [r12 + 65536]
    call vt_win_env_build
    mov r14, rax
    mov [rbx + VS_ARGC], r13
    mov [rbx + VS_ARGV], r12
    mov [rbx + VS_ENVP], r14
    mov rdi, r13
    mov rsi, r12
    mov rdx, r14
    call vt_main
    mov edi, eax
    call vt_sys_exit
9:  mov ecx, 0xc0000017              # STATUS_NO_MEMORY
    WCALL W_ExitProcess
    int3
ENDW

# vt_environ() -> char** (UTF-8) ; vt_argv_get(i) -> char* or 0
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
