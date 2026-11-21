// syscalls.s : riscv32 linux kit.
#include "target.inc"
#define UNIT_SYSCALLS 1
.include "sysall.inc"
#include "common/sysmap_wide_linux_generic.inc"
#include "common/isa_riscv.inc"
#include "common/wide_portable.inc"
FOOTER
