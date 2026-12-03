# Compiler and kernels

## Compiler (`vetra/vdk/tools/vetrac/compl`)
- Last published fixpoint: the commit "compl: one signature per system call": language layer 243/243, ssa and python layers green, fuzz 500/0. History: `notes/compiler-status.md`.
- Sync tags (docs/conventions/sync-regions.md): recognised, checked and generated for hosted x86-64 at wait scope task (`compl/common/_sync.vtra`); containers (VBF section 23, DCVBF tag items) and the held and stopped wait scopes are refused with E1-2449.
- The numeric kernels of the first stage dialect build as libraries with `--seed-dialect` and `--with=<the kernel they call>`.
- Linux x86_64 only (needs `as`, `ld`, `sha256sum`, `python3` for some test layers).

## Fixed and pending (running table)
| Item | State | Evidence or reason |
|---|---|---|
| One system call number with two argument lists (core form not written, `$throw` refused) | fixed | every system call carries six integer arguments; `lang/syscall_signatures` |
| Derived `==` errors pointing into generated text | fixed | reported at the derive |
| `fabric.vtra` undefined `PipelineKernel` | fixed by its owner | `--lib` of `kernels/priority/fabric.vtra` has no diagnostics |
| Six numeric kernels failing as libraries | fixed | `--lib --seed-dialect` (`--with=modular.vtra` for combin and crypto, `--with=elementary.vtra` for numerical and callback); elementary, numerical and callback kernel checks of the seed tests pass with compl builds |
| Library files compiling (rebaseline, compiler causes) | pending | |
| Documentation code samples compiling (rebaseline) | pending | |
| Bypass: further code generation, VBF section 22 and recovery | pending | |
| Sync: VBF section 23, bit 21, revision 7, check 21, DCVBF items | pending | containers refused (E1-2449) |
| Sync: worker and process wait, budgets, other refused modes | pending | refused (E1-2449) |
| Sync: effect inference and lints | pending | |
| Optimization passes -O1..-O3 | pending | |
| Back ends ARM64, RISC-V, Windows PE, macOS Mach-O, BSD | pending | |

## Why library compiling stopped
The compiler reserves a large virtual arena at start (`ARENA_VIRTUAL` is 8 GiB in `compl/common/base.vtra`, plus a further reservation reported at 4 GiB). Agents had been
limited to about 3 to 4 GB of virtual memory after an out of memory incident, so the compiler exited with "cannot map the arena". Reservations are not resident memory:
**do not use `ulimit -v` below about 16 GB**; limit resident memory instead if needed.

## Kernel move (commit `afd12046`)
`vetra/vdk/kernels` moved to `vetra/vdk/tools/vetrac/kernels`. Every `$import` resolves to the same target as before (4,564 checked, 4 were already missing). **Nothing was
compiled after the move.** Before the move the priority suite and the kernels facade already failed on `vlib/_base/errors/errors.vtra` (E11125, E11200) and E11200 at
`vpi.vtra` 22:43. Rerun the kernel suites first.
