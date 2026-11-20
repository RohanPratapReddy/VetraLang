# =============================================================================
# win_x86_32_start.inc : PE32 entry (no CRT). The loader calls the entry like a thread start: [esp] = return address.
# PEB -> state, resolve the API table, allocate a 192 KiB workspace, UTF-8 argv / environment, vt_main(argc, argv, envp), ExitProcess.
# =============================================================================
VAR vt_state, VS_SIZE, 16
VAR vt_start_stack, 4, 4
FUNC mainCRTStartup
    mov [vt_start_stack], esp
    mov eax, fs:[0x30]
    mov [vt_state + VS_AUX], eax
    mov ecx, [eax + 8]
    mov [vt_state + VS_IMAGE], ecx
    mov dword ptr [vt_state + VS_PAGE], 4096
    mov dword ptr [vt_state + VS_EXTRA], offset vt_win_slots
    and esp, -16
    push H_ntdll
    call vt_win_find_module
    add esp, 4
    mov [vt_state + VS_SYSINFO], eax
    call vt_win_resolve_all
    push 4
    push 0x3000
    push 0x30000
    push 0
    WCALL W_VirtualAlloc
    test eax, eax
    jz 9f
    mov ebx, eax
    WCALL W_GetCommandLineW
    push ebx
    push eax
    call vt_win_cmdline
    add esp, 8
    mov esi, eax
    WCALL W_GetEnvironmentStringsW
    lea ecx, [ebx + 65536]
    push ecx
    push eax
    call vt_win_env_build
    add esp, 8
    mov edi, eax
    mov [vt_state + VS_ARGC], esi
    mov [vt_state + VS_ARGV], ebx
    mov [vt_state + VS_ENVP], edi
    sub esp, 4
    push edi
    push ebx
    push esi
    call vt_main
    push eax
    call vt_sys_exit
9:  push 0xc0000017
    WCALL W_ExitProcess
    int3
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
