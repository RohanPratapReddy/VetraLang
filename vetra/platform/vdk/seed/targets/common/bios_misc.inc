# =============================================================================
# bios_misc.inc : atomics (80486 lock cmpxchg / xadd; interrupts-off fallback documented), thread-local slots, code cache and header data
# for the x86_16 kit. There is one CPU and one thread: "TLS" is a table in the data segment, "W^X" does not exist in real mode.
# =============================================================================
FUNC vt_atomic_load16
    mov bx, sp
    mov bx, [bx + 2]
    mov ax, [bx]
    ret
FUNC vt_atomic_store16
    mov bx, sp
    mov ax, [bx + 4]
    mov bx, [bx + 2]
    xchg [bx], ax
    ret
FUNC vt_atomic_xchg16
    mov bx, sp
    mov ax, [bx + 4]
    mov bx, [bx + 2]
    xchg [bx], ax
    ret
FUNC vt_atomic_cas16                # (addr, expected, desired) -> old
    mov bx, sp
    mov dx, [bx + 6]
    mov ax, [bx + 4]
    mov bx, [bx + 2]
    lock cmpxchg [bx], dx
    ret
FUNC vt_atomic_fetch_add16
    mov bx, sp
    mov ax, [bx + 4]
    mov bx, [bx + 2]
    lock xadd [bx], ax
    ret
FUNC vt_atomic_fetch_sub16
    mov bx, sp
    mov ax, [bx + 4]
    neg ax
    mov bx, [bx + 2]
    lock xadd [bx], ax
    ret
FUNC vt_atomic_load32
    mov bx, sp
    mov bx, [bx + 2]
    mov eax, [bx]
    mov edx, eax
    shr edx, 16
    ret
FUNC vt_atomic_cas32                # (addr, expected_lo, expected_hi, desired_lo, desired_hi) -> old (dx:ax)
    mov bx, sp
    mov eax, [bx + 4]
    mov edx, [bx + 8]
    mov bx, [bx + 2]
    lock cmpxchg [bx], edx
    mov edx, eax
    shr edx, 16
    ret
FUNC vt_atomic_fetch_add32
    mov bx, sp
    mov eax, [bx + 4]
    mov bx, [bx + 2]
    lock xadd [bx], eax
    mov edx, eax
    shr edx, 16
    ret
FUNC vt_fence_seq_cst
    lock or word ptr [esp], 0
    ret
FUNC vt_cpu_pause
    pause
    ret
FUNC vt_spin_lock
    mov bx, sp
    mov bx, [bx + 2]
1:  mov ax, 1
    xchg [bx], ax
    test ax, ax
    jnz 1b
    ret
FUNC vt_spin_unlock
    mov bx, sp
    mov bx, [bx + 2]
    mov word ptr [bx], 0
    ret
# interrupt-masking fallback for 8086 / 80286: vt_atomic_add16_irq(addr, v) -> old
FUNC vt_atomic_add16_irq
    mov bx, sp
    mov cx, [bx + 4]
    mov bx, [bx + 2]
    pushf
    cli
    mov ax, [bx]
    add [bx], cx
    popf
    ret

VAR vt_tls_slots, 2*16, 2
FUNC vt_tls_alloc_main
    mov ax, offset vt_tls_slots
    ret
FUNC vt_tls_base
    mov ax, offset vt_tls_slots
    ret
FUNC vt_tls_get
    mov bx, sp
    mov bx, [bx + 2]
    mov ax, [vt_tls_slots + bx]
    ret
FUNC vt_tls_set
    mov bx, sp
    mov ax, [bx + 4]
    mov bx, [bx + 2]
    mov [vt_tls_slots + bx], ax
    xor ax, ax
    ret

# Code cache: a bump region handed out by vt_sys_mmap; flipping "writable/executable" only has to flush the prefetch queue.
FUNC vt_jit_alloc
    jmp vt_sys_mmap6
FUNC vt_sys_mmap6
    push bp
    mov bp, sp
    push 0
    push 0
    push 0
    push 0
    push word ptr [bp + 4]
    push 0
    call vt_sys_mmap
    add sp, 12
    pop bp
    ret
FUNC vt_jit_write_begin
    xor ax, ax
    ret
FUNC vt_jit_write_end
    jmp 1f                          # near jump discards the prefetch queue (self-modifying code rule on 8086 / 386)
1:  xor ax, ax
    ret
FUNC vt_jit_icache_flush
    jmp 1f
1:  xor ax, ax
    ret
