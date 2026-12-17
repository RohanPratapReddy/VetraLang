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

- After a `scatter`, the weights of the devices that ran shards are moved halfway to the shares their measured speeds give (workers divided by the mean time of a shard), with the sum kept, and each change is printed (`weight gpu:0 500 -> 554`). One group moves them only halfway so that a noisy group cannot turn them over. They live in the host, not on disk.
- A device with a known memory is a budget: a container larger than the memory is refused, one that does not fit next to the jobs already there waits for one to end (`pools` shows `used`). This is bookkeeping of the host, not an address space inside `$vmem`.

## Launchers

`launchers/cuda.vtra` (NVIDIA): `pbc --target=nvptx64` turns the container into PTX, the CUDA driver (`libcuda`, found at run time through the library `vlib/_base/hw/gpu`) loads it, the entry `main` is launched on one thread. Without a driver it ends with 81; a container that makes system calls is refused with 90 (the PTX back end does not support them); the other codes are in the file. **It has never run on a GPU.** No launcher exists yet for AMD (the AMDGCN back end is there), TPUs or DPUs.

## One program over devices (`shard.vtra`)

`scatter` starts the same container as several shards. A program that cuts its work with `shard_start` and `shard_end` (from `VETRA_SHARD`, `VETRA_SHARDS`) takes a part that tiles the range exactly with the others; devices that weigh more get more shards, so more of the range. This spreads one program over processes and devices; it is not `$par_for`.

## What is not there

- No GPU, TPU or DPU has run here: this host has none. The routing, environment, memory budgets, learned weights and failure handling are tested with a described host and launcher scripts; the CUDA launcher is tested up to the driver (no driver: status 81; system calls: status 90), not past it.
- `$vmem` tier 1 is host memory reserved under that name; it is not device memory and there is no per-device address space. Visibility is a unit bit on the buffer; the budget above is kept by the host.
- `$par_for` is a word of the language that no compiler lowers: a loop does not yet become a grid of work over devices, and `vbf_exec` itself is not multi-device.
- No launcher for AMD, TPU, DPU or NPU.

Tests: `tests/vdk/vre/vvm/fabric/devices_policy.sh`, `tests/vdk/vre/vvm/fabric_host.sh`, `tests/vdk/vre/vvm/reaper_host.sh`.
