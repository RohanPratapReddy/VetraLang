# atomics.s : x86_16 bios kit.
.include "target.inc"
.include "common/x86_16.inc"
# atomics, spin locks and the TLS table live in bios_misc.inc (tls.s); this unit keeps the fences only.
FUNC vt_fence_acquire
    ret
FUNC vt_fence_release
    ret
FOOTER
