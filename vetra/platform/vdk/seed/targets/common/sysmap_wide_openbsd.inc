// sysmap_wide_openbsd.inc : the OpenBSD table plus the logical names of the wide kits.
.include "common/sysmap_openbsd_aarch64.inc"
NRFILL openat, 321
NRFILL unlinkat, 325
NRFILL mkdirat, 318
NRSET openat, openat
NRSET unlinkat, unlinkat
NRSET mkdirat, mkdirat
NRSET texit, __threxit
NRSET gettid, getthrid
NRFILL getentropy, 7
NRSET getrandom, getentropy
NRSET dup2, dup2
NRSET rt_sigaction, sigaction
NRSET rt_sigprocmask, sigprocmask
NRSET accept4, accept4
