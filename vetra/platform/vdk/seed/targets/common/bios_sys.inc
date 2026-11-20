# =============================================================================
# bios_sys.inc : the seed OS layer on BIOS services (INT 10h video, 13h disk, 15h system, 16h keyboard, 1Ah clock). cdecl16, args at [bp+4...].
# Result ax >= 0, negative = -errno (BIOS error codes are returned as -ah only by vt_bios_disk). fd 0 = keyboard, 1 = text console, 2 = serial COM1,
# 3 = boot drive as a raw 512-byte sector stream (vt_disk_pos). No processes, threads or sockets: those entry points return -ENOSYS.
# Signals are software/CPU interrupt vectors: SIGFPE = int 0, SIGTRAP = int 3, SIGILL = int 6, SIGINT = int 1Bh, SIGALRM = int 1Ch, SIGUSR1 = int 60h.
# =============================================================================
.set EPERM16, 1
.set ENOENT16, 2
.set EIO16, 5
.set EBADF16, 9
.set EAGAIN16, 11
.set ENOMEM16, 12
.set EINVAL16, 22
.set ETIMEDOUT16, 110
.set SIGILL, 4
.set SIGTRAP, 5
.set SIGFPE, 8
.set SIGINT, 2
.set SIGALRM, 14
.set SIGUSR1, 10

.macro ENOSYS_FN name
FUNC vt_sys_\name
    mov ax, -ENOSYS16
    ret
.endm
ENOSYS_FN thread_create
ENOSYS_FN execve
ENOSYS_FN wait4
ENOSYS_FN ioctl
ENOSYS_FN socket
ENOSYS_FN connect
ENOSYS_FN bind
ENOSYS_FN listen
ENOSYS_FN accept
ENOSYS_FN sendto
ENOSYS_FN recvfrom
ENOSYS_FN shutdown
ENOSYS_FN setsockopt
ENOSYS_FN getsockopt
ENOSYS_FN pipe
ENOSYS_FN dup2
ENOSYS_FN getdents
ENOSYS_FN rename
ENOSYS_FN unlink
ENOSYS_FN mkdir
ENOSYS_FN rmdir
ENOSYS_FN chdir
ENOSYS_FN getcwd
ENOSYS_FN readlink
ENOSYS_FN fcntl
ENOSYS_FN stat
ENOSYS_FN fstat
FUNC vt_sys_getpid
    mov ax, 1
    ret
FUNC vt_sys_gettid
    mov ax, 1
    ret
FUNC vt_sys_getppid
    xor ax, ax
    ret
FUNC vt_sys_madvise
    xor ax, ax
    ret
FUNC vt_sys_mprotect
    xor ax, ax
    ret
FUNC vt_sys_close
    xor ax, ax
    ret

VAR vt_disk_pos, 8, 4
VAR vt_dap, 16, 4
VAR vt_sig_table, 2*16, 2

# vt_putc(char) : text console, LF -> CR LF
LFUNC vt_putc
    push bp
    mov bp, sp
    push bx
    mov al, [bp + 4]
    cmp al, 10
    jne 1f
    mov ax, 0x0e0d
    mov bx, 7
    int 0x10
    mov al, 10
1:  mov ah, 0x0e
    mov bx, 7
    int 0x10
    pop bx
    pop bp
    ret

# vt_sys_write(fd, buf, n) -> n or -errno
FUNC vt_sys_write
    push bp
    mov bp, sp
    push si
    push bx
    mov si, [bp + 6]
    mov cx, [bp + 8]
    mov ax, [bp + 4]
    cmp ax, 1
    je 10f
    cmp ax, 2
    je 20f
    cmp ax, 3
    je 30f
    mov ax, -EBADF16
    jmp 99f
10: test cx, cx
    jz 11f
12: movzx ax, byte ptr [si]
    push cx
    push ax
    call vt_putc
    add sp, 2
    pop cx
    inc si
    dec cx
    jnz 12b
11: mov ax, [bp + 8]
    jmp 99f
20: test cx, cx
    jz 11b
21: mov dx, 0x3fd
22: in al, dx
    test al, 0x20
    jz 22b
    mov dx, 0x3f8
    lodsb
    out dx, al
    dec cx
    jnz 21b
    jmp 11b
30: push word ptr [bp + 8]
    push word ptr [bp + 6]
    push 0x43
    call vt_bios_disk
    add sp, 6
    jmp 99f
99: pop bx
    pop si
    pop bp
    ret

# vt_sys_read(fd, buf, n) -> bytes or -errno ; fd 0 = line from the keyboard (echoed), fd 3 = disk sectors
FUNC vt_sys_read
    push bp
    mov bp, sp
    push di
    push bx
    mov di, [bp + 6]
    mov cx, [bp + 8]
    mov ax, [bp + 4]
    test ax, ax
    jz 10f
    cmp ax, 3
    je 30f
    mov ax, -EBADF16
    jmp 99f
10: xor bx, bx
11: cmp bx, cx
    jae 14f
    xor ah, ah
    int 0x16
    cmp al, 13
    jne 12f
    mov al, 10
12: mov [di + bx], al
    inc bx
    push bx
    push cx
    push ax
    call vt_putc
    add sp, 2
    pop cx
    pop bx
    cmp byte ptr [di + bx - 1], 10
    jne 11b
14: mov ax, bx
    jmp 99f
30: push cx
    push di
    push 0x42
    call vt_bios_disk
    add sp, 6
99: pop bx
    pop di
    pop bp
    ret

# vt_bios_disk(op 0x42 read / 0x43 write, buf, n) -> n or -errno ; transfers whole sectors at vt_disk_pos, advances it
LFUNC vt_bios_disk
    push bp
    mov bp, sp
    push si
    push bx
    mov ax, [bp + 8]
    test ax, 511
    jnz 90f
    mov ax, [vt_disk_pos]
    test ax, 511
    jnz 90f
    mov cx, [bp + 8]
    shr cx, 9                      # sector count
    mov bx, [bp + 6]               # buffer
    mov eax, [vt_disk_pos]
    shr eax, 9
    mov edx, [vt_disk_pos + 4]
    mov esi, eax
1:  test cx, cx
    jz 8f
    mov byte ptr [vt_dap], 16
    mov byte ptr [vt_dap + 1], 0
    mov word ptr [vt_dap + 2], 1
    mov [vt_dap + 4], bx
    mov word ptr [vt_dap + 6], 0
    mov [vt_dap + 8], esi
    mov dword ptr [vt_dap + 12], 0
    mov ah, [bp + 4]
    xor al, al
    cmp ah, 0x43
    jne 2f
    mov al, 0
2:  mov dl, [vt_state + VS_BOOT_DRIVE]
    push cx
    mov si, offset vt_dap
    int 0x13
    pop cx
    jc 91f
    mov esi, [vt_dap + 8]
    inc esi
    add bx, 512
    dec cx
    jmp 1b
8:  mov ax, [bp + 8]
    add dword ptr [vt_disk_pos], eax
    jmp 99f
90: mov ax, -EINVAL16
    jmp 99f
91: mov ax, -EIO16
99: pop bx
    pop si
    pop bp
    ret

# vt_sys_open(path, flags, mode) : "/dev/disk" -> fd 3, anything else -ENOENT
FUNC vt_sys_open
    push bp
    mov bp, sp
    push si
    push di
    mov si, [bp + 4]
    mov di, offset path_disk
1:  lodsb
    cmp al, [di]
    jne 2f
    inc di
    test al, al
    jnz 1b
    mov ax, 3
    mov dword ptr [vt_disk_pos], 0
    mov dword ptr [vt_disk_pos + 4], 0
    jmp 3f
2:  mov ax, -ENOENT16
3:  pop di
    pop si
    pop bp
    ret
SECT_RODATA
path_disk: .asciz "/dev/disk"
.text

# vt_sys_lseek(fd, off_lo, off_hi, whence) -> position low word (disk only; whence 0 / 1)
FUNC vt_sys_lseek
    push bp
    mov bp, sp
    cmp word ptr [bp + 4], 3
    jne 9f
    mov eax, [bp + 6]
    mov cx, [bp + 10]
    cmp cx, 1
    jne 1f
    add eax, [vt_disk_pos]
1:  cmp cx, 1
    ja 9f
    mov [vt_disk_pos], eax
    mov dword ptr [vt_disk_pos + 4], 0
    mov edx, eax
    shr edx, 16
    pop bp
    ret
9:  mov ax, -EINVAL16
    pop bp
    ret

# Memory: bump allocator in the flat 64 KiB data segment (vt_state heap fields).
# vt_sys_mmap(addr, len, prot, flags, fd, off) -> pointer (16-byte aligned) or -ENOMEM ; vt_sys_munmap(addr, len) frees only the top block; vt_sys_brk(addr)
FUNC vt_sys_mmap
    push bp
    mov bp, sp
    mov cx, [bp + 6]
    add cx, 15
    jc 8f
    and cx, -16
    mov ax, [vt_state + VS_HEAP]
    mov dx, ax
    add dx, cx
    jc 8f
    cmp dx, [vt_state + VS_HEAP_END]
    ja 8f
    mov [vt_state + VS_HEAP], dx
    push di
    mov di, ax
    push ax
    xor ax, ax
    shr cx, 1
    rep stosw
    pop ax
    pop di
    pop bp
    ret
8:  mov ax, -ENOMEM16
    pop bp
    ret
FUNC vt_sys_munmap
    push bp
    mov bp, sp
    mov ax, [bp + 4]
    mov cx, [bp + 6]
    add cx, 15
    and cx, -16
    add cx, ax
    cmp cx, [vt_state + VS_HEAP]
    jne 1f
    mov [vt_state + VS_HEAP], ax
1:  xor ax, ax
    pop bp
    ret
FUNC vt_sys_brk
    push bp
    mov bp, sp
    mov ax, [bp + 4]
    test ax, ax
    jz 1f
    cmp ax, [vt_state + VS_HEAP_END]
    ja 1f
    mov [vt_state + VS_HEAP], ax
1:  mov ax, [vt_state + VS_HEAP]
    pop bp
    ret

# vt_sys_exit(code) : power off through the emulator / ACPI / APM ports, then halt. Exit code goes to the isa-debug-exit port 0F4h.
FUNC vt_sys_exit
    push bp
    mov bp, sp
    cli
    mov al, [bp + 4]
    out 0xf4, al
    mov dx, 0x604
    mov ax, 0x2000
    out dx, ax                      # QEMU / ACPI power off
    mov dx, 0xb004
    out dx, ax                      # Bochs / older QEMU
    mov ax, 0x5301                  # APM: connect, version, power state off
    xor bx, bx
    int 0x15
    mov ax, 0x530e
    xor bx, bx
    mov cx, 0x0102
    int 0x15
    mov ax, 0x5307
    mov bx, 1
    mov cx, 3
    int 0x15
1:  hlt
    jmp 1b

# vt_sys_clock_gettime(clock, ts*) : ts = { uint32 sec, uint32 nsec } from the BIOS tick counter (18.2065 Hz since midnight)
FUNC vt_sys_clock_gettime
    push bp
    mov bp, sp
    push bx
    xor ah, ah
    int 0x1a
    movzx eax, cx
    shl eax, 16
    movzx edx, dx
    or eax, edx                     # ticks
    mov ecx, 54945
    mul ecx                         # edx:eax = ticks * 54.945 ms * 1000
    mov ecx, 1000000
    div ecx                         # eax = milliseconds
    xor edx, edx
    mov ecx, 1000
    div ecx                         # eax = seconds, edx = ms
    imul edx, edx, 1000000
    mov bx, [bp + 6]
    mov [bx], eax
    mov [bx + 4], edx
    xor ax, ax
    pop bx
    pop bp
    ret

# vt_sys_nanosleep(ts*, rem*) : INT 15h AH=86h (microseconds in cx:dx)
FUNC vt_sys_nanosleep
    push bp
    mov bp, sp
    push bx
    mov bx, [bp + 4]
    mov eax, [bx]
    imul eax, eax, 1000000
    mov edx, [bx + 4]
    shr edx, 0
    push eax
    mov eax, edx
    xor edx, edx
    mov ecx, 1000
    div ecx
    pop ecx
    add eax, ecx
    mov dx, ax
    shr eax, 16
    mov cx, ax
    mov ah, 0x86
    int 0x15
    xor ax, ax
    pop bx
    pop bp
    ret

# vt_sys_getrandom(buf, len) -> len ; RDRAND when cpuid reports it, otherwise PIT counter + BIOS ticks mixed by xorshift (NOT cryptographic)
FUNC vt_sys_getrandom
    push bp
    mov bp, sp
    push di
    push bx
    mov di, [bp + 4]
    mov cx, [bp + 6]
    mov eax, 1
    cpuid
    bt ecx, 30
    setc bl
    mov cx, [bp + 6]
    mov dx, 0x40
    in al, dx
    mov ah, al
    in al, dx
    xchg al, ah
    shl eax, 16
    push eax
    xor ah, ah
    int 0x1a
    pop eax
    xor ax, dx
    or eax, 1
1:  test cx, cx
    jz 3f
    test bl, bl
    jz 2f
    .byte 0x0f, 0xc7, 0xf0          # rdrand eax
    jnc 2f
    jmp 4f
2:  mov edx, eax                    # xorshift32
    shl edx, 13
    xor eax, edx
    mov edx, eax
    shr edx, 17
    xor eax, edx
    mov edx, eax
    shl edx, 5
    xor eax, edx
4:  mov [di], al
    inc di
    dec cx
    shr eax, 8
    jmp 1b
3:  mov ax, [bp + 6]
    pop bx
    pop di
    pop bp
    ret

# vt_sys_futex_wait(addr, expected, timeout_ticks_or_0) : single CPU, woken by interrupt handlers that change *addr
FUNC vt_sys_futex_wait
    push bp
    mov bp, sp
    push bx
    mov bx, [bp + 4]
    mov ax, [bp + 6]
    cmp [bx], ax
    jne 7f
1:  sti
    hlt
    cmp [bx], ax
    jne 2f
    mov cx, [bp + 8]
    test cx, cx
    jz 1b
    dec word ptr [bp + 8]
    jnz 1b
    mov ax, -ETIMEDOUT16
    jmp 9f
2:  xor ax, ax
    jmp 9f
7:  mov ax, -EAGAIN16
9:  pop bx
    pop bp
    ret
FUNC vt_sys_futex_wake
    xor ax, ax
    ret

# vt_sys_e820(buf, max_entries) -> entries : 24-byte records from INT 15h EAX=E820h
FUNC vt_sys_e820
    push bp
    mov bp, sp
    push di
    push bx
    mov di, [bp + 4]
    xor ebx, ebx
    xor si, si
1:  mov eax, 0xe820
    mov edx, 0x534d4150
    mov ecx, 24
    int 0x15
    jc 3f
    cmp eax, 0x534d4150
    jne 3f
    inc si
    add di, 24
    test ebx, ebx
    jz 3f
    cmp si, [bp + 6]
    jb 1b
3:  mov ax, si
    pop bx
    pop di
    pop bp
    ret

# vt_a20_enable() : INT 15h AX=2401h, then port 92h fast gate
FUNC vt_a20_enable
    mov ax, 0x2401
    int 0x15
    in al, 0x92
    test al, 2
    jnz 1f
    or al, 2
    and al, 0xfe
    out 0x92, al
1:  ret

# Signals as interrupt vectors. vt_sys_sigaction(sig, handler, flags, old_out) ; vt_sys_kill(pid, sig) raises the vector through its stub.
.macro SIGSTUB name, sig
LFUNC \name
    pusha
    push es
    push ds
    push 0
    push 0
    push \sig
    mov bx, [vt_sig_table + \sig*2]
    call bx
    add sp, 6
    pop ds
    pop es
    popa
    iret
.endm
SIGSTUB sigstub_fpe, SIGFPE
SIGSTUB sigstub_trap, SIGTRAP
SIGSTUB sigstub_ill, SIGILL
SIGSTUB sigstub_int, SIGINT
SIGSTUB sigstub_alrm, SIGALRM
SIGSTUB sigstub_usr1, SIGUSR1
SECT_RODATA
sig_vec:  .byte 0, 0, 0x1b, 0, 6, 3, 0, 0, 0, 0, 0x60, 0, 0, 0, 0x1c, 0
sig_stub: .word 0, 0, sigstub_int, 0, sigstub_ill, sigstub_trap, 0, 0, sigstub_fpe, 0, sigstub_usr1, 0, 0, 0, sigstub_alrm, 0
.text
FUNC vt_sys_sigaction
    push bp
    mov bp, sp
    push bx
    mov bx, [bp + 4]
    cmp bx, 15
    ja 8f
    movzx ax, byte ptr [sig_vec + bx]
    test ax, ax
    jz 8f
    shl bx, 1
    mov cx, [bp + 10]
    test cx, cx
    jz 1f
    mov dx, [vt_sig_table + bx]
    push bx
    mov bx, cx
    mov [bx], dx
    pop bx
1:  mov dx, [bp + 6]
    mov [vt_sig_table + bx], dx
    mov cx, [sig_stub + bx]
    shl ax, 2
    mov bx, ax
    cli
    mov [bx], cx
    mov word ptr [bx + 2], 0
    sti
    xor ax, ax
    jmp 9f
8:  mov ax, -EINVAL16
9:  pop bx
    pop bp
    ret
FUNC vt_sys_kill
    push bp
    mov bp, sp
    push bx
    mov bx, [bp + 6]
    cmp bx, 15
    ja 8f
    shl bx, 1
    mov ax, [sig_stub + bx]
    test ax, ax
    jz 8f
    pushf
    call ax
    xor ax, ax
    jmp 9f
8:  mov ax, -EINVAL16
9:  pop bx
    pop bp
    ret
FUNC vt_sys_sigprocmask
    xor ax, ax
    ret
FUNC vt_sys_sigaltstack
    xor ax, ax
    ret
