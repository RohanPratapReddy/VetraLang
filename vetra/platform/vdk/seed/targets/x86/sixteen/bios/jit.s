# jit.s : x86_16 bios kit.
.include "target.inc"
.include "common/x86_16.inc"
# the code cache helpers live in bios_misc.inc (tls.s): real mode has no page protection to flip.
FUNC vt_jit_patch_jmp5
    mov bx, sp
    mov bx, [bx + 2]
    mov byte ptr [bx], 0xe9
    xor ax, ax
    ret
FOOTER
