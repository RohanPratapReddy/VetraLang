# fabric: devices, pools and placement for the job host

The job host (`../kernel_host/main.vtra`) runs containers through worker processes. The fabric decides which devices exist and which one a job runs on.

## What is there

| Piece | File | What it does |
|---|---|---|
| Inventory | `devices.vtra` | Finds processor groups (one per NUMA node, cores from sysfs), PCI GPUs, TPUs, DPUs and NPUs (by class, vendor, device number), and reads `<root>/etc/vetra/fabric.devices`. `--root` makes the probe read a described host instead of this one. |
| Policy | `policy.vtra` | A *want* (`cpu`, `gpu,cpu`, `gpu:1`, `any`) picks a kind or device; the least loaded for its weight is chosen. `fw_split` shares shards over devices by weight (largest remainder). |
| Pools | `../kernel_host/main.vtra` | One worker per core (pinned with `sched_setaffinity`) for each processor group, one worker per other device that has a launcher. Jobs wait for a worker of their own device and do not block jobs for other devices. |
| Memory | host + `$vmem` | A job placed on a non-CPU device has its container frozen and shared to the unit of that device (GPU 2, TPU and NPU 8, DPU 16) before it starts. |

Options: `--root <folder>` (describe the host), `--state <folder>` (books of the host), `--workers <n>`. Commands: `run [on <want>] <file>`, `after <job> [on <want>] <file>`, `scatter <shards> [on <want>] <file>`, `pools`, `stop`. A job whose want names no device that can run work is refused at submission; it is never moved to another kind. The environment of a job carries `VETRA_DEVICE`, `VETRA_DEVICE_UNITS`, `VETRA_CORE`, `VETRA_SHARD`, `VETRA_SHARDS`, `VETRA_GROUP`.

## A device and its launcher

A processor group runs jobs itself. Any other device runs a job through its **launcher**: an executable started as `launcher <executor> <container path>` with the device in its environment. The file of devices gives one:

```
bind gpu 0 /opt/vetra/launch_gpu     # a launcher for a device the probe found
device npu 4 1073741824 300 /opt/vetra/launch_npu   # kind units memory weight launcher: a device the probe cannot see
weight gpu 1 900
down dpu 0
```

A device found without a launcher is listed as `detected` and gets no work.

## Clean-up of dead hosts (`reaper.vtra`)

A host that dies must not leave processes or files that stay for ever. Four layers, so that no single mechanism has to be perfect:

1. A worker asks the kernel to be killed with its host, checks at once that the host is still its parent (the request is useless if the host died a moment before it was made), and then checks once a second while it waits for an order. A job does the same toward its worker. A worker also leads a process group of its own, so what it started can be ended with it.
2. While a host lives it keeps `host.<pid>` (itself and its workers, each by process number and start time) and `journal.<pid>` (every job submitted, placed and ended, and `exit` on the way out) in its state folder: `--state <folder>`, by default `<root>/run/vetra/hosts`. A host that ends well removes both.
3. Any host that starts, and every host every two seconds, looks at the other hosts' files. When the process named in a file is gone, the host died without leaving: workers that still run are ended (a number that now belongs to another process is left alone, because the start time differs), a post-mortem is printed (`postmortem host <pid> workers_killed <n> in_flight <n>`) and written to `postmortem.<time>.<pid>.txt` (which jobs were running on which device, which were waiting, whether the host said it was leaving), and the two files are removed. The newest sixteen post-mortems are kept.
4. A state folder that cannot be made does not stop the host; it runs without books and layers 1 to 3 of its own files are skipped (layer 1 still holds).

## Weights and memory

- After a `scatter`, the weights of the devices that ran shards are moved halfway to the shares their measured speeds give (workers divided by the mean time of a shard), with the sum kept, and each change is printed (`weight gpu:0 500 -> 554`). One group moves them only halfway so that a noisy group cannot turn them over. They are kept in the file `weights` of the state folder and stand over the manifest the next time a host starts.
- A job placed on a device has its container moved into tier 1 of `$vmem` (the memory of devices; `vmem_migrate`, the address does not change; `place ... vram <bytes>` says so), and when that tier has no room the job waits for one to end. Then the container is frozen and shown to the unit of the device. On this host tier 1 is host memory under that name.
- A device with a known memory is a budget: a container larger than the memory is refused, one that does not fit next to the jobs already there waits for one to end (`pools` shows `used`). This is bookkeeping of the host, not an address space inside `$vmem`.

## Launchers

A launcher is started as `launcher <executor> <container>` with `VETRA_DEVICE`, `VETRA_SHARD`, `VETRA_SHARDS` in its environment, and its exit status is the status of the job.

- `launchers/cuda.vtra` (NVIDIA): `pbc --target=nvptx64` makes PTX from the container, the CUDA driver (found at run time) loads it, the entry `main` is launched on one thread. No driver: 81. System calls in the container: 90 (the back end refuses them).
- `launchers/amd.vtra` (AMD): the same with `pbc --target=amdgcn` (an AMDHSA code object for gfx900) and the HIP runtime. No runtime: 81; system calls: 90; a device of another generation refuses the object: 85.
- `launchers/remote.vtra` (a DPU, or any board that is a computer of its own): the container is compiled for the architecture of the device (`VETRA_TARGET`, aarch64-linux by default), sent through the transport named in `VETRA_REMOTE` (for a DPU `ssh root@<its management address>`), run there, and the status of the program is the status of the job. Without a transport: 92. This is the way a BlueField card's Arm cores are used: they run ordinary programs.

The CUDA and AMD launchers have never run on a GPU, and neither has the PTX or AMDGCN back end; they are tested up to the driver. The remote launcher is tested end to end with a local transport; it has not been used against a real DPU. There is no launcher for TPUs or NPUs: `pbc` has no back end for them.

## One program over devices

- **`$par_for`** (compiler, `compl/bytecode/sugar.vtra`): `$par_for: (x in a..b; $chunk <- c) { body }` (or `a..=b`) becomes a call of `par_range` (`vlib/_base/concurrency/execution/par.vtra`) with the body as a closure over pieces of the range; the program imports that file. The pieces are taken from a shared counter by one thread for each cpu the process may use, the calling thread included. The body must write disjoint items or use atomics, `$ret` is refused in it. On six cores a loop of heavy iterations runs 4.4 times faster than the same loop written with `$while`.
- **`$pool <- "shard"`** makes the loop take only the part of the range that belongs to this shard of a job that the host scatters (`par_range_shard`): `scatter 9 on any prog` runs the program as nine processes, devices that weigh more get more of them, and each process runs its part on its own threads. The shards are processes, so what a shard writes must be where the others can read it (a file, a shared buffer).
- **`$pool <- "gpu"`** makes the loop a kernel: `$par_for: (x in a..b; $pool <- "gpu"; $in <- (p: bytes); $out <- (q: bytes); $inout <- (r: bytes); $args <- (k)) { body }`. For a GPU target compl writes `par_kernel_<n>(par_lo, par_n, p, q, r, k)` behind the module (one thread per item, `x = par_lo + thread`, the body as written with raw loads and stores, so the loop is in an `$unsafe` function); for the native build it writes only the call, `par_gpu_run` (`vlib/_base/hw/gpu/par_gpu.vtra`), and the same loop on the cpu threads for when it answers that there is no gpu. `compile_native.sh` also builds `<program>.par_kernel_<n>.ptx` for each loop (the first module only). At run time `par_gpu_run` puts the buffers of the clauses into a memory file and runs the launcher `launchers/par_kernel.vtra` (installed as `vetra_par_kernel` beside the program, or `/usr/libexec/vetra/par_kernel`), which loads the PTX with the CUDA driver, copies the buffers to the device, launches blocks of 256 threads, waits and copies the `$out` and `$inout` buffers back. The program holds no foreign symbol (the GPU back ends refuse them), which is why the driver is in the launcher. No driver, no device, no launcher or no PTX file: the loop runs on the cpu threads and a line says so; a driver or launch failure stops the program with status 70 + the code. The body writes disjoint items of the `$out` buffers; reading outer variables other than the clause names is not carried to the device. The PTX is checked arithmetic with every value in local memory (`ptxas` lowers it), so it is slow; it has never run on a GPU.
- `shard.vtra` gives a program that does not use `$par_for` the same part by hand (`shard_start`, `shard_end`).

## What is not there

- No GPU, TPU or DPU has run here: this host has none. The routing, environment, memory budgets, learned weights and failure handling are tested with a described host and launcher scripts; the CUDA launcher is tested up to the driver (no driver: status 81; system calls: status 90), not past it.
- `$vmem` tier 1 is host memory reserved under that name; it is not device memory and there is no per-device address space. Visibility is a unit bit on the buffer; the budget above is kept by the host.
- `$par_for` runs on the threads of the cpus and, with the pool `shard`, over the processes that the host scatters; with the pool `gpu` it is a kernel launched through the CUDA driver (never run on a GPU, no AMD or other device path yet); `vbf_exec` itself is not multi-device.
- No launcher for TPUs or NPUs.

Tests: `tests/vdk/vre/vvm/fabric/devices_policy.sh`, `tests/vdk/vre/vvm/fabric_host.sh`, `tests/vdk/vre/vvm/reaper_host.sh`.
