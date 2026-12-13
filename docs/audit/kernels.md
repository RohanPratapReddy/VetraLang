# Kernels (`vetra/vdk/tools/vetrac/kernels`)

Kept from the page "Compiler and kernels" (dated 2026-12-04 and 2026-12-05); the compiler part is now [compl.md](compl.md). Nothing here was recounted or compiled in the 2026-12-13 pass.

## Bypass and sync tags in `vetrac/kernels` (outside `vmem`)

No tag was added. Two facts, each checked on 2026-12-04, apply to every kernel:

* **Bypass.** The compiler gate is `refuse` by default, also for sources of the tree: a valid tag then stops the build (E1-2409), and `--bypass=permit` needs
  `--bypass-level` and `--bypass-manifest`. A tag in a kernel would therefore break every program and test that imports it until each of those builds passes the three
  options. Code generation inside a region drops only the index and slice bounds, overflow and container checks; raw loads and stores have no check to drop.
  **Waiting for the owner:** whether kernel consumers are to be built with a permit gate and a manifest.
* **Sync.** No kernel here uses `$spawn`, `$async`, `$await`, routines, `$yld`, `$select` or channels, so a region would be accepted and generate nothing.

| Kernel | Indexing sites (approximate; where a bounds bypass could apply) | Raw memory words | Tags |
| :--- | :--- | :--- | :--- |
| `callback`, `combin`, `crypto`, `elementary`, `isa_encode`, `modular`, `numerical`, `reduce`, `sets` | 0 | 1 to 144 each | none: nothing for a bypass to remove |
| `priority/__vctrl__` | about 2250 | 7 | none: gate (above) |
| `priority/__pipeline__` | about 1590 | 0 | none: gate (above) |
| `priority/__vetragot__`, `priority/__vmmu__` | 11 each | about 2650 and 940 | none: gate (above); the code works on raw memory |
| `priority/__tc__` and the files directly in `priority` | 2 each | 0 | none |
| the other `priority` kernels (`__agce__`, `__autograd__`, `__boot__`, `__cachee__`, `__comp__`, `__dbe__`, `__dbg__`, `__dsae__`, `__exec__`, `__hw__`, `__maoe__`, `__mesh__`, `__mk__`, `__nete__`, `__vm__`) | 0 | at most 1 | none |

## Why library compiling stopped
The compiler reserves a large virtual arena at start (`ARENA_VIRTUAL` is 8 GiB in `compl/common/base.vtra`, plus a further reservation reported at 4 GiB). Agents had been
limited to about 3 to 4 GB of virtual memory after an out of memory incident, so the compiler exited with "cannot map the arena". Reservations are not resident memory:
**do not use `ulimit -v` below about 16 GB**; limit resident memory instead if needed.

## Kernel move (commit `afd12046`)
`vetra/vdk/kernels` moved to `vetra/vdk/tools/vetrac/kernels`. Every `$import` resolves to the same target as before (4,564 checked, 4 were already missing). **Nothing was
compiled after the move.** Before the move the priority suite and the kernels facade already failed on `vlib/_base/errors/errors.vtra` (E11125, E11200) and E11200 at
`vpi.vtra` 22:43. Rerun the kernel suites first.
