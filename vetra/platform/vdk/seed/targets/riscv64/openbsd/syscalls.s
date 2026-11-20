// syscalls.s : riscv64 openbsd kit.
#include "target.inc"
#define UNIT_SYSCALLS 1
.include "sysall.inc"
#include "common/sysmap_wide_openbsd.inc"
#include "common/isa_riscv.inc"
#include "common/wide_portable.inc"
FOOTER
