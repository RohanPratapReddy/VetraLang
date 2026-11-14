# =============================================================================
# 06_hash.inc : FNV-1a 64 and symbol-table key/slot helpers (master 15.3, arch 2.2.5)
# Reused/tested source: docs/vetra/x86_64/4-std-core-file-others.md snippet 6 (vt_fnv1a64 ...)
# =============================================================================
.text
# s0_fnv1a64: RDI = ptr, RSI = len  ->  RAX = FNV-1a 64 (basis 0xCBF29CE484222325, prime 0x100000001B3)
# clobbers RDX, R8 (and the consumed RDI/RSI)
s0_fnv1a64:
    mov   rax, 0xCBF29CE484222325
    mov   r8, 0x100000001B3
.Lfnv_loop:
    test  rsi, rsi
    jz    .Lfnv_done
    movzx edx, byte ptr [rdi]
    xor   rax, rdx
    imul  rax, r8
    inc   rdi
    dec   rsi
    jmp   .Lfnv_loop
.Lfnv_done:
    ret

# s0_fnv1a64_update: RDI = running hash, RSI = ptr, RDX = len  ->  RAX = updated hash (same arithmetic, streaming)
# clobbers RDI, RSI, RDX, R8
s0_fnv1a64_update:
    mov   rax, rdi
    mov   r8, 0x100000001B3
.Lfnvu_loop:
    test  rdx, rdx
    jz    .Lfnvu_done
    movzx edi, byte ptr [rsi]
    xor   rax, rdi
    imul  rax, r8
    inc   rsi
    dec   rdx
    jmp   .Lfnvu_loop
.Lfnvu_done:
    ret

# s0_hash_mix: RDI = name hash, RSI = scope id  ->  RAX = symbol key = hash ^ (scope * 0x9E3779B97F4A7C15)
# (decision D-3: scope 0 = globals leaves the hash unchanged). Clobbers RDX.
s0_hash_mix:
    mov   rax, 0x9E3779B97F4A7C15
    imul  rax, rsi
    xor   rax, rdi
    ret

# s0_sym_index: RDI = key, RSI = capacity (power of two)  ->  RAX = initial slot index (folds the high half: FNV low bits are weak)
s0_sym_index:
    mov   rax, rdi
    shr   rax, 32
    xor   rax, rdi
    lea   rdx, [rsi - 1]
    and   rax, rdx
    ret
