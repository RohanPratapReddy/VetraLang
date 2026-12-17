# GPU `$par_for` and the device fabric: hand-off for a session on a machine with a GPU

Written 2026-12-17 on a VPS with no GPU. Branch `staging`. The work below is committed (last commit 1d2d9806f and the ones before it); **nothing in the GPU path has ever run on a GPU**. The target machine is a laptop with an RTX 4070 (8 GB, compute capability 8.9). The files to run are in `.temp/laptop/` (start with `.temp/README.md`).

## 1. What exists

| Piece | Where | State |
|---|---|---|
| `$par_for` over cpu threads | `compl/bytecode/sugar.vtra` (`sg_par_for`), runtime `vlib/_base/concurrency/execution/par.vtra` | tested, 4.4x on 6 cores |
| `$pool <- "shard"` | same, `par_range_shard`, `fabric/shard.vtra` | tested over scattered processes |
| `$pool <- "gpu"` | `sugar.vtra` (`sg_par_gpu`), runtime `vlib/_base/hw/gpu/par_gpu.vtra`, launcher `vvm/exec/fabric/launchers/par_kernel.vtra`, PTX step in `tools/vetrac/compile_native.sh` | written, tested only with a stand-in launcher |
| Older launchers | `fabric/launchers/cuda.vtra` (container to PTX, one thread), `amd.vtra`, `remote.vtra` | cuda/amd tested only up to the driver |
| Device inventory, pools, policy, weights, memory budget, reaper | `vvm/exec/fabric/*`, `vvm/exec/kernel_host/main.vtra` | tested (job host 10, reaper 9, fabric host 31) |
| Job containers in the VRAM tier of `$vmem` | `kernel_host/main.vtra`, `assign()` | tested; tier 1 is host memory on every host so far |

Details of the fabric are in `vetra/vdk/vre/vvm/exec/fabric/README.md`.

## 2. How the GPU loop works

```
$par_for: (x in a..b; $pool <- "gpu"; $in <- (p: bytes); $out <- (q: bytes); $inout <- (r: bytes); $args <- (k)) { body }
```
1. compl (`sg_par_gpu`) rewrites the text. For a GPU target (`--target=nvptx64|amdgcn|spirv`, tested with `target_ptx/target_amd/target_spirv`) it appends `$unsafe $fn: par_kernel_<n>(par_lo, par_n, <clause names>)`; item = `par_lo + (ctaid.x * ntid.x + tid.x)`; threads past `par_n` return. For a native build the kernel is **not** written (the native back end refuses GPU operations) and the loop becomes a call of `par_gpu_run` followed by the same loop on `par_range` (cpu threads) for the answers 1 to 3.
2. `compile_native.sh` then runs compl and pbc again with `--target=nvptx64 --entry=par_kernel_<n>` for each `$pool <- "gpu"` found in the main source and writes `<program>.par_kernel_<n>.ptx` beside the program.
3. At run time `par_gpu_run` (`vlib/_base/hw/gpu/par_gpu.vtra`) reads `par_kernel_<n>.ptx` from `VETRA_PTX_DIR` (current folder when unset) with the portable `$sys_open/$sys_read`, and calls the CUDA driver **in the same process** through `vlib/_base/hw/gpu/dispatch.vtra` / `cuda_driver.vtra` (`dlopen` via the target's loader): init, load module, get function, allocate and copy the `$in/$inout` buffers, launch blocks of 256 threads (`grid = ceil(n/256)`), sync, copy `$out/$inout` back, free. Nothing in it names an operating system: the module holds the loader code only under `@cfg(not(any(target_arch = "nvptx64", "amdgcn", "spirv")))` and a stub otherwise, because the GPU back ends refuse programs with foreign symbols and the same source builds the PTX.

Return of `par_gpu_run`: 0 done; 1 no CUDA driver; 2 no device; 3 no PTX file (these three: the loop runs on the cpu and a line says so); 4 the driver refused the PTX; 5 no such entry; 6 no device memory; 7 the launch failed (4 to 7: the program stops with status 70 + code).

## 3. What was verified, and what was not

Verified on the VPS: compl rewrite and diagnostics; the PTX file is produced and has the five `.param .u64` (lo, n, a, b, k), `%ctaid/%ntid/%tid`, a bounds guard; no GPU gives the cpu fallback and a line saying so. Suites: compl 558 pass / 15 fail (older failures, same set before and after), fabric host 29/29.

**Never verified**: the PTX text as accepted by `ptxas`/the driver; `gpu_init`, `gpu_load_module`, `gpu_get_kernel`, `gpu_launch` of `dispatch.vtra` against a real libcuda, and the new in-process code in `par_gpu.vtra` (device allocations, copies, the parameter table); kernel parameter passing (`table` is an array of pointers to 8-byte words: the driver API `cuLaunchKernel` expects `void** kernelParams` with one pointer per parameter, which is what is built; check against `dispatch.vtra` `gpu_launch`); the `ld`/`st` of device addresses with generic `ld.u64` (generic addressing is expected to work for global pointers, if not use `.global`); any speed.

## 4. Where it will probably fail, in the order to try

1. **libcuda not found** (code 1, the program says no gpu): `cuda_driver.vtra` `dlopen`s `libcuda.so.1`, then `libcuda.so`. Add `nvcuda.dll` for Windows and the loader name of other targets there (pbc lowers `dlopen`); under WSL the library is in `/usr/lib/wsl/lib`: set `LD_LIBRARY_PATH`. If step 02 says no gpu although the card works, also check that `par_kernel_1.ptx` is in `VETRA_PTX_DIR` (a missing file gives code 3 and the same message).
2. **PTX refused (exit 4 -> status 74)**: run `.temp/laptop/procedures/03_ptx_check.sh` (needs `ptxas`) and read the message: it names the line. Likely: `.version`/`.target sm_NN` line too new or too old for the driver (see `ptx_min_ver_for_sm` in `tools/vetrac/pbc/compile/gpu/ptx/code.vtra`); a type mismatch in generic `ld`/`st`; a `.local` depot declared with a size or alignment the driver does not accept; `trap` predicates. The back end is `pbc/compile/gpu/ptx/code.vtra` (about 1500 lines); its tests are in `tests/vdk/tools/gpu_ptx/run_ptx_tests.sh`.
3. **No entry (75)**: the entry name is `par_kernel_<n>`; pbc `--entry=` decides it. Compare with `grep -n "\.entry" <ptx>`.
4. **Launch fails (77)**: parameter table or sizes; blocks of 256 are fine on every device; `local` memory use (`__local_depot`) per thread may be large (the PTX keeps every value in a local depot): check its size in the PTX and the stack limit; a kernel with a large depot over many threads can fail to launch for lack of local memory. If so, fix the PTX back end to keep temporaries in registers (also the main speed fix).
5. **Wrong results**: the program checks its own sum (exit 1). Compare against the stand-in launcher in `.temp/laptop/tests/fabric_host.sh`.
6. **Device memory (76)**: 8 GB; the bench uses 2 x 64 MB.

## 5. Speed (after it is correct)

The PTX is naive: every value is stored to and loaded from `__local_depot`, and every add/mul has an overflow check with `trap`. Ordered by gain: (a) register allocation in the PTX back end (keep virtual registers; `ptxas` does not undo local-memory traffic reliably), (b) skip the checks for `$unsafe` kernels or use `add.cc` forms, (c) pinned host memory for the copies, (d) keep the context and module between launches (each loop loads the module again), (e) 2D/3D grids and shared memory are not exposed by `$par_for`. `05_bench.sh` prints cpu and gpu times for 8 million items.

## 6. The other open items from the same list

- A launcher for AMD exists (`amd.vtra`), tested only to the driver; `$par_for` has no AMD path (the kernel step only builds nvptx64).
- TPU/NPU: no pbc back end, so no launcher. DPU: `remote.vtra` runs a container on an Arm device through a transport (`VETRA_REMOTE`, e.g. `ssh root@dpu`), tested with a local transport only.
- `vbf_exec` is still single-device; the job host places whole jobs on devices.
- `$vmem` tier 1 ("VRAM") is host memory under that name; there is no address space inside the device. `dev_used` in `kernel_host/main.vtra` is host-side bookkeeping.
- A `$par_for: (` inside a `#` comment is rewritten by `sugar.vtra`; avoid or fix it (skip comments in `sg_rewrite`).
- Only the first module's `$pool <- "gpu"` loops get a PTX file (`compile_native.sh` counts them in the main source); two modules with a loop each would both be `par_kernel_1`, and two programs built into one `VETRA_PTX_DIR` overwrite each other's PTX (name the kernels by program, or embed the PTX in the program).

## 7. The 15 older compl failures (same before and after; not caused by this work)

array_bounds_trap, async_words, divzero_trap, err_attr_section, err_internal_member, err_layout_unknown_statement, err_modify_unknown_struct, err_repr_align, float_to_int_trap, float_to_unsigned_trap, layout_classes, list_view_escapes_kept, overflow_trap_dev, slice_bounds, sync_marks. `atomic_128_misaligned` timed out once under load and passes alone.

## 8. How to work

- Procedures: `sh .temp/laptop/procedures/00_env.sh` ... `06_suites.sh` in order (set `OUT` to the folder for the build, default `~/.tmp/laptop`; `vbf_exec` and `job_host` for step 06 are built as in `tests/vdk/vre/vvm/fabric_host.sh` and `job_host.sh`).
- Compiler build: `sh .dmp/.scripts/vdk/tools/vcmd/build_compl.sh <dir>/compl` (about 5 minutes; yields compl, pbc, pbc_core). Compile: `COMPL=.. PBC=.. sh vetra/vdk/tools/vetrac/compile_native.sh [--privilege=off] src.vtra -o out`.
- Rules: commit own files by explicit path (`git commit -- <paths>`) and push `staging`; never merge, never `main`, never force push; names inside `vetra/` carry no numbers/phase wording and are snake_case; every test run shows a progress bar; tests are Vetra code or shell under `tests/`; keep scratch out of `/tmp`; do not load kernel modules or run Vetra kernels in ring 0.
- When the GPU path is correct: add a test that skips when there is no GPU (`nvidia-smi` missing), remove `.temp/`, update `fabric/README.md` ("never run on a GPU") and the memory note.

## 9. Portability (checked 2026-12-17)

The GPU runtime uses no operating-system calls of its own (only the portable `$sys_open/read/write/close/mmap/munmap/exit`, `getenv` and `dlopen` through the C `$extern`). Compiling `$par_for` programs for other targets with pbc shows what is still missing **underneath** it; none of it is in the GPU code, a program with a plain `$par_for` and no GPU fails the same way:

| Target | plain program (`$sys_mmap`, `$sys_write`) | with `$par_for` (thread library) |
|---|---|---|
| aarch64-linux | ok | refused: a system call with no translation (thread library: clone/futex numbers differ) |
| riscv64-linux | ok | same |
| aarch64-macos | ok | pbc: no routine for the Linux system call number 202 (futex) |
| x86_64-freebsd, x86_64-netbsd | ok | refused: system call with no translation |
| x86_64-windows, x86_64-openbsd | pbc segfaulted on every program; **fixed** (state slots overlapped trap stubs; see `pbc-host-boundary.md`) | now as the other targets: the thread library has no translation |

So the single point that has to change is pbc (and the thread library's use of raw system calls): translate the thread/futex/clone family per target (or give the thread library portable operations that pbc lowers per OS), (the Windows and OpenBSD crash is fixed). The full plan is `docs/audits/pbc-host-boundary.md`. Reproduce with `.temp/laptop/procedures/07_portability.sh`.
