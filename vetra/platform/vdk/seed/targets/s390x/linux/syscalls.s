// syscalls.s : s390x linux kit.
#include "target.inc"
#define UNIT_SYSCALLS 1
.include "sysall.inc"
#include "common/sysmap_wide_linux_classic.inc"
#include "common/isa_s390x.inc"
#include "common/wide_portable.inc"
FOOTER
