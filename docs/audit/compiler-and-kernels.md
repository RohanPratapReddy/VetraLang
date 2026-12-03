# Compiler and kernels

## Compiler (`vetra/vdk/tools/vetrac/compl`)
- Last published fixpoint: the commit "compl: sync tags": language layer 242/242, ssa and python layers green (bypass 110/0, sync 99/0), fuzz 500/0. History: `notes/compiler-status.md`.
- Sync tags (docs/conventions/sync-regions.md): recognised, checked and generated for hosted x86-64 at wait scope task (`compl/common/_sync.vtra`); containers (VBF section 23, DCVBF tag items) and the held and stopped wait scopes are refused with E1-2449.
- Found on the way: a module whose core form cannot be written (one system call number used with two argument lists, for example `$sys_call` beside `$sys_mmap`) falls back to the private function section, where `$throw` is refused by the x86 back end (E1-1302).
- Work was still in progress in an agent on the original machine when this was written; pull again for later commits.
- Remaining areas: type rules, other back ends, optimizer, library failures and probes.
- Linux x86_64 only (needs `as`, `ld`, `sha256sum`, `python3` for some test layers).

## Why library compiling stopped
The compiler reserves a large virtual arena at start (`ARENA_VIRTUAL` is 8 GiB in `compl/common/base.vtra`, plus a further reservation reported at 4 GiB). Agents had been
limited to about 3 to 4 GB of virtual memory after an out of memory incident, so the compiler exited with "cannot map the arena". Reservations are not resident memory:
**do not use `ulimit -v` below about 16 GB**; limit resident memory instead if needed.

## Kernel move (commit `afd12046`)
`vetra/vdk/kernels` moved to `vetra/vdk/tools/vetrac/kernels`. Every `$import` resolves to the same target as before (4,564 checked, 4 were already missing). **Nothing was
compiled after the move.** Before the move the priority suite and the kernels facade already failed on `vlib/_base/errors/errors.vtra` (E11125, E11200) and E11200 at
`vpi.vtra` 22:43. Rerun the kernel suites first.
