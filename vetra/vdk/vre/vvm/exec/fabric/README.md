# fabric: devices, pools and placement for the job host

The job host (`../kernel_host/main.vtra`) runs containers through worker processes. The fabric decides which devices exist and which one a job runs on.

## What is there

| Piece | File | What it does |
|---|---|---|
| Inventory | `devices.vtra` | Finds processor groups (one per NUMA node, cores from sysfs), PCI GPUs, TPUs, DPUs and NPUs (by class, vendor, device number), and reads `<root>/etc/vetra/fabric.devices`. `--root` makes the probe read a described host instead of this one. |
| Policy | `policy.vtra` | A *want* (`cpu`, `gpu,cpu`, `gpu:1`, `any`) picks a kind or device; the least loaded for its weight is chosen. `fw_split` shares shards over devices by weight (largest remainder). |
| Pools | `../kernel_host/main.vtra` | One worker per core (pinned with `sched_setaffinity`) for each processor group, one worker per other device that has a launcher. Jobs wait for a worker of their own device and do not block jobs for other devices. |
| Memory | host + `$vmem` | A job placed on a non-CPU device has its container frozen and shared to the unit of that device (GPU 2, TPU and NPU 8, DPU 16) before it starts. |

Commands: `run [on <want>] <file>`, `after <job> [on <want>] <file>`, `scatter <shards> [on <want>] <file>`, `pools`, `stop`. A job whose want names no device that can run work is refused at submission; it is never moved to another kind. The environment of a job carries `VETRA_DEVICE`, `VETRA_DEVICE_UNITS`, `VETRA_CORE`, `VETRA_SHARD`, `VETRA_SHARDS`, `VETRA_GROUP`.

## A device and its launcher

A processor group runs jobs itself. Any other device runs a job through its **launcher**: an executable started as `launcher <executor> <container path>` with the device in its environment. The file of devices gives one:

```
bind gpu 0 /opt/vetra/launch_gpu     # a launcher for a device the probe found
device npu 4 1073741824 300 /opt/vetra/launch_npu   # kind units memory weight launcher: a device the probe cannot see
weight gpu 1 900
down dpu 0
```

A device found without a launcher is listed as `detected` and gets no work.

## What is not there

- No GPU, TPU or DPU has run here: this host has none. The routing, environment, memory visibility and failure handling are tested with a described host and a launcher script, not with hardware.
- Nothing in this tree talks to a driver. Running compiled code on a device (the `nvptx64`, `amdgcn`, `spirv` outputs of `pbc`) is the launcher's job and is not written.
- `$vmem` tier 1 is host memory reserved under that name; it is not device memory, and no per-device address space exists yet. Visibility is a unit bit on the buffer.
- Weights are nominal (and settable); nothing measures a device and corrects them.
- One program does not yet spread itself over devices (no `$par_for` lowering): `scatter` runs one container as independent shards.

Tests: `tests/vdk/vre/vvm/fabric/devices_policy.sh`, `tests/vdk/vre/vvm/fabric_host.sh`.
