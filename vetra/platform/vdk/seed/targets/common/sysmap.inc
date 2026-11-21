# sysmap.inc : NRSET logical, osname binds NR_<logical> to SYS_<osname> from the generated sysall.inc, or to -1 (wrapper returns -ENOSYS).
.macro NRSET logical, osname
.ifdef SYS_\osname
    .set NR_\logical, SYS_\osname
.else
    .set NR_\logical, -1
.endif
.endm
# NRFILL osname, number : value from the platform headers recalled by hand when the reference table lacks the row (listed in docs/.vetra/platform/vdk/seed/targets/GAPS.md).
.macro NRFILL osname, number
.ifndef SYS_\osname
    .set SYS_\osname, \number
.endif
.endm
