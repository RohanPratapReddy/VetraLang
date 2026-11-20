// sysmap_wide_freebsd.inc : the FreeBSD table (machine independent numbers) plus the logical names of the wide kits.
.include "common/sysmap_freebsd_aarch64.inc"
NRFILL openat, 499
NRFILL unlinkat, 503
NRFILL mkdirat, 496
NRSET openat, openat
NRSET unlinkat, unlinkat
NRSET mkdirat, mkdirat
NRSET texit, thr_exit
NRSET gettid, thr_self
NRSET futex, _umtx_op
NRSET dup2, dup2
NRSET rt_sigaction, sigaction
NRSET rt_sigprocmask, sigprocmask
NRSET accept4, accept4
