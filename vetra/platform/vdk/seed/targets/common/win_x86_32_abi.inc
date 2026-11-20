# win_x86_32_abi.inc : Windows i386 border trampolines. stdcall: arguments right to left, callee pops, eax result; ebx ebp esi edi preserved by callees.
# vt_win2vt32(target, a0, a1, a2) : stdcall entry (callbacks, thread procs) that calls the seed (cdecl) function target(a0, a1, a2); the callee pops 16 bytes.
FUNC vt_win2vt32
    push ebx
    push esi
    push edi
    push ebp
    sub esp, 12
    mov eax, [esp + 36]
    mov [esp], eax
    mov eax, [esp + 40]
    mov [esp + 4], eax
    mov eax, [esp + 44]
    mov [esp + 8], eax
    call dword ptr [esp + 32]
    add esp, 12
    pop ebp
    pop edi
    pop esi
    pop ebx
    ret 16
