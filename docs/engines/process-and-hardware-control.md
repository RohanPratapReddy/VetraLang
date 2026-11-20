# END-TO-END PROCESS LIFECYCLE, HARDWARE TIMERS & CONTROL SIGNALS SPECIFICATION

- **NOTE**: This specification defines the complete process control lifecycle, hardware clock and counter synchronization, peripheral enabling/disabling, interrupt vectors, and embedded tiny-pointer conventions of **Vetra**.
- **NOTE (controller)**: placement of process and thread work on CPU, GPU or memory tier is decided by the Ring-0 dunder `__vctrl__` (distinct from `__pipeline__`, which only orders and queues, and `__vetragot__`); `$vmem`, user code and engines never name it (`E0801`..`E0808`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code and converted to the `$xxx` form; engine dunders (`__pipeline__`, `__stackpointer__`, ...) appear only in prose here, never in examples.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`); see [`state-machines.md`](../conventions/state-machines.md).
- **NOTE (execution model)**: Hyper-Async with minimal internal/backend synchronous gates. Every operation in this document is classified `ASYNC` (returns `$handle[T]`, completes through `$intr` / `$intr_cycle`), `SYNC-GATE` (one of: top-half ISR ack, atomic `__pipeline__` slot commit, TLB/page-table commit, capability/ECC trap, constant-time zeroization, strict durability fence), or `COMPUTE` (pure, non-blocking). The classification column appears in every table; the gate inventory is in Section 7.7.
- **NOTE (scope)**: this document is the *language/engine* contract for the primitives `$process`, `start`/`pause`/`restart`/`hlt`, `$counter`/`count`/`clock`/`trigger`, `en`/`dis-en`/`intr`, and `$tny-ptr`. The library layers are specified elsewhere: [`std-process-library.md`](../std/systems/std-process-library.md) (`$std::process`: `Command`, `ChildProcess`, IPC, affinity, signals), [`std-time-library.md`](../std/core/std-time-library.md) (`$std::time`: clocks, `Instant`, `Duration`), [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md) (`$std::interrupts`: vector tables, controllers, `InterruptDisableGuard`), [`std-kernel-library.md`](../std/systems/std-kernel-library.md), [`std-driver-library.md`](../std/systems/std-driver-library.md), [`std-firmware-library.md`](../std/systems/std-firmware-library.md); memory/checkpoint mechanics are in [`memory-safety.md`](memory-safety.md) (Sections 8-10).
- **NOTE (errors)**: all engine errors of this document live in the `ENGSEC` band `E9700`-`E9899`: `ProcError` (`E9710..E9739`, Section 8.4) plus the legacy fault `E9701` `ERR_PROC_TINY_PTR_OUT_OF_RANGE` (historical code, keeps its number); fallible operations return `Result[T, ProcFailure]`, the umbrella of both.

## Table of Contents

| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Process lifecycle management (`$process`, `start`, `pause`, `restart`, `checkpoint`) | 5 | State-machine synchronization integration (`$stmac`) |
| 2 | Hardware clocks, timers & counters (`$counter`, `count`, `clock`, `trigger`) | 6 | SMT topology, PMU telemetry & clocked nano-routines |
| 3 | Peripherals, interrupts & CPU sleep (`en`, `dis-en`, `intr`, `hlt`) | 7 | Hyper-async process/thread lifecycle, pre-arming, OS giveaway & recovery |
| 4 | Embedded constrained tiny pointers (`$tny-ptr`) | 8 | Reference supplement: contracts, errors, edge cases, parity, tests |

---

# 1. PROCESS LIFECYCLE MANAGEMENT ($process, start, pause, restart)

Vetra provides direct operating system process orchestration and containerized execution controls through the `$process` primitive. A `$process` is a *typed, owned* handle to one OS process (or one bare-metal execution unit on `$baremetal` targets); its lifecycle is an `$stmac` (Section 5/7) and every control is non-blocking.

## 1.1 Process Declaration & Resource Allocation
- `$process` declares an isolated execution unit bound to dedicated system resources:

```vetra
$process: ($name <- "telemetry_daemon"){
    $binary: "./telemetry_service.bin";
    $priority: realtime;             # Options: idle, normal, high, realtime
    $affinity: [0, 1, 2, 3];         # CPU cores 0-3
    $memory_limit_mb: 1024;
    $vmem_pool: "global_unified_vmem";
}
```

### 1.1.1 Declaration keys

| Key | Type | Default | Meaning / mapping | Status |
| :--- | :--- | :--- | :--- | :--- |
| `$name` | `str` | required | process identity; unique within the owning `$vetra_host_ctrl` tenant | defined |
| `$binary` | `str` (path) | required | executable image (`.vexe`, ELF, PE, Mach-O); resolved relative to the declaring package unless absolute | defined |
| `$priority` | `idle` \| `normal` \| `high` \| `realtime` | `normal` | scheduling class, Section 1.4 | defined |
| `$affinity` | `[uint]` | all online CPUs | hard CPU set (`sched_setaffinity` / `SetProcessAffinityMask` / `thread_policy_set` hint) | defined |
| `$memory_limit_mb` | `uint` | unlimited | hard per-process cap on `$vmem` use across all tiers (not RSS): exceeding it fails *allocation* with `ERR_VMEM_FALLBACK_CHAIN_EXHAUSTED`, it never OOM-kills | defined |
| `$vmem_pool` | `str` | host controller's `"global_unified_vmem"` | `$vmem` controller to attach to (tenant of the singleton host controller, [`memory-safety.md`](memory-safety.md) Section 9.4) | defined |
| `$args` | `[str]` | `[]` | argv tail | proposed |
| `$env` | `{str: str}` | inherited | environment overrides; `$env_clear: true` starts empty | proposed |
| `$cwd` | `str` | parent's | working directory | proposed |
| `$stdio` | `{stdin, stdout, stderr: inherit \| piped \| null \| file(path)}` | `inherit` | stream wiring (same enum as `StdioConfig` of `$std::process::exec`) | proposed |
| `$restart` | `never` \| `on_failure(max, backoff_ms)` \| `always` | `never` | supervisor policy for `restart` after abnormal exit | proposed |
| `$ckpt_enable` | `bool` | `false` | enrol in the single-slot checkpoint scheme (Section 1.2, `memory-safety.md` Section 10) | proposed |

> **PENDING CONVENTION (R2-B1-07)**: the keys marked *proposed* (`$args`, `$env`, `$cwd`, `$stdio`, `$restart`, `$ckpt_enable`) are not defined by `docs/conventions/` (which defines only `$binary`, `$priority`, `$affinity`, `$memory_limit_mb`, `$vmem_pool`). They mirror `Command` of [`std-process-library.md`](../std/systems/std-process-library.md) and `systemd`/`supervisord` unit semantics; until the owner confirms them, programs that need them use the `Command` builder instead.

## 1.2 Process Lifecycle Controls (`start`, `pause`, `restart`, `checkpoint`, `resume_ckpt`, `migrate_hw`)
- `start`: Initiates execution of a configured process, worker thread, or hardware timer.
- `pause`: Suspends execution, preserving CPU/GPU/MPU register context and freezing `$vmem` state without killing the process.
- `restart`: Gracefully terminates the active execution context, clears ephemeral state, and restarts execution from the entry point.
- `checkpoint` / `resume_ckpt` / `migrate_hw`: Triggers or restores the task's **single lossless hypercompressed, backend-AEAD-encrypted checkpoint** in `$boot_hot_ckpt_zone` (updated via periodic ping-pong atomic overwrite with `E8312` ECC scrubbing and `PWR_FAIL` `IST1`/`IST2` emergency flush `E8313`; mechanics in [`memory-safety.md`](memory-safety.md) Section 10)--deleting immediately upon clean exit or retaining **`30 min`-`7 days`** on fault/interrupt before auto-reaping so the process can revive after reboot or migrate cleanly onto different hardware (`E8314`).

```vetra
# Process lifecycle commands
start telemetry_daemon;

# Yield CPU and suspend execution during low activity
pause telemetry_daemon;

# Re-initialize process state after configuration update
restart telemetry_daemon;
```

### 1.2.1 Control semantics, exec classes & preconditions

| Control | Effect | Valid from state | Exec class | Failure |
| :--- | :--- | :--- | :---: | :--- |
| `start p` | spawn (`posix_spawn`/`clone3`+`execveat`/`CreateProcessW`), attach `$vmem` tenant, apply `$priority`/`$affinity`/limits, enter `running` | `defined`, `exited`, `reaped` | `ASYNC` (`$handle[Pid]`); the *table* commit of the new tenant is a `SYNC-GATE` | `ERR_PROC_BINARY_NOT_FOUND`, `ERR_PROC_PERMISSION_DENIED`, `ERR_PROC_SPAWN_FAILED`, `ERR_PROC_RESOURCE_LIMIT` |
| `pause p` | `SIGSTOP`/cgroup v2 freezer (`cgroup.freeze`)/`NtSuspendProcess`; Vetra-aware children additionally quiesce at the next safepoint so the `$vmem` epoch is consistent; GPU/MPU queues are drained, not killed | `running` | `ASYNC` | `ERR_PROC_INVALID_STATE` |
| `resume p` (inverse of `pause`; same keyword family) | `SIGCONT`/thaw; re-arms hardware queues | `paused` | `ASYNC` | `ERR_PROC_INVALID_STATE` |
| `restart p` | graceful stop (`SIGTERM` + `$grace_ms`, then `SIGKILL`), reap, then `start` with a fresh `$vmem` tenant epoch | `running`, `paused`, `failed` | `ASYNC` | as `start` |
| `hlt p` | stop and release the `$process` entry (state machine `hlt`, [`state-machines.md`](../conventions/state-machines.md) Section 1.4) | any | `ASYNC` | none |
| `checkpoint p` | take an epoch snapshot into the task's ping-pong slot | `running`, `paused` | `ASYNC` + strict durability fence (`SYNC-GATE`) | `ERR_PROC_CHECKPOINT_UNSUPPORTED`, `E8317` quota |
| `resume_ckpt p` | restore from the slot (same host or different silicon) | `defined`, `failed`, `exited` with retained slot | `ASYNC` | `E8314`, `ERR_VMEM_CHECKPOINT_NOT_FOUND` |
| `migrate_hw p, target` | checkpoint here, restore on `target` (arch/GPU may differ) | `running`, `paused` | `ASYNC` | `ERR_PROC_MIGRATION_TARGET_INCOMPATIBLE` |

A control issued while a previous control on the same `$process` is still in flight is *queued* on the process's event ring (MPSC `$chan_ring`) and executed in order; the statement forms above are fire-and-observe shorthand (the `$handle` is dropped) unless the result is bound (`$var: $handle[void] h <- start telemetry_daemon;`).

## 1.3 Process Identity, Ownership, Handles & Reaping

- `$own $process` is the unique owner of a child. Dropping it without `detach()` terminates the child (`SIGTERM`, grace, `SIGKILL`) and reaps it; `detach()` hands supervision to the host controller (daemonization without `double-fork`).
- Identity is **pidfd-class**: a `$process` holds a stable descriptor (Linux `pidfd_open`/`clone3 CLONE_PIDFD`, Windows process `HANDLE`, macOS `proc_pidinfo` + start-time cookie) rather than a bare numeric PID, so a recycled PID can never be signalled by mistake (`ERR_PROC_NOT_FOUND`).
- Zombies cannot leak: the exit notification (`pidfd` readability / `SIGCHLD` converted to an `$intr`) completes the lifecycle `$handle`; `wait` on a reaped process returns the cached `ExitStatus`.
- `ExitStatus { exit_code: i32, terminated_signal: Option[i32], core_dumped: bool, rusage: ResourceUsage }`; `success == (exit_code == 0 && terminated_signal.is_none())`.

## 1.4 Scheduling Classes, Priorities & Real-Time Behaviour

| `$priority` | Linux | Windows | macOS | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `idle` | `SCHED_IDLE` | `IDLE_PRIORITY_CLASS` | `QOS_CLASS_BACKGROUND` | runs only when nothing else wants the CPU |
| `normal` | `SCHED_OTHER`, nice `0` (EEVDF/CFS) | `NORMAL_PRIORITY_CLASS` | `QOS_CLASS_DEFAULT` | default |
| `high` | `SCHED_OTHER`, nice `-10` (needs `CAP_SYS_NICE` or `RLIMIT_NICE`) | `HIGH_PRIORITY_CLASS` | `QOS_CLASS_USER_INITIATED` | falls back to `normal` + warning if unprivileged |
| `realtime` | `SCHED_FIFO` priority `50` (configurable `1-99`; `RLIMIT_RTPRIO`/`CAP_SYS_NICE`) | `REALTIME_PRIORITY_CLASS` (needs privilege; else `HIGH`) | `THREAD_TIME_CONSTRAINT_POLICY` | unprivileged request degrades to `high` and is reported by `ERR_PROC_RESOURCE_LIMIT` only under `strict_realtime` |

`SCHED_DEADLINE`/EDF (runtime, deadline, period) and `SCHED_BATCH` have no `$priority` spelling; they are reachable through `$tc` real-time lanes of the routine model (`@realtime` routines) rather than OS classes.

> **PENDING CONVENTION (R2-B1-08)**: `$priority` has four fixed classes; there is no key for the numeric real-time priority (`1-99`), `SCHED_DEADLINE` parameters or CPU-bandwidth caps (cgroup `cpu.max`). Proposed: `$rt_priority: uint` and `$cpu_quota: (runtime_us, period_us)`.

Guarantees on `realtime`: memory is pre-populated (`$policy: realtime` of the `$vmem` controller, no lazy faults on the hot lane), `mlockall`-class locking is implied for the process's tier-2 pages, and the OS-fairness giveaway of Section 7.3 is *bounded* (a `realtime` process yields at most `$giveaway_us` per period, default `50 us` per `1 ms`) so hard deadlines hold while the host stays responsive.

## 1.5 Resource Control, Isolation & Limits

| Resource | Declaration | Enforcement mechanism (Linux / Windows / macOS) | Violation |
| :--- | :--- | :--- | :--- |
| CPU set | `$affinity` | `sched_setaffinity` / affinity mask / hint | `ERR_PROC_INVALID_AFFINITY` for an offline CPU id |
| `$vmem` bytes | `$memory_limit_mb` | per-tenant quota inside the `$vmem` controller (all tiers), mirrored to cgroup v2 `memory.max` / job `ProcessMemoryLimit` as a backstop | allocation error; host never OOM-kills |
| Open files / procs | std-process `set_resource_limit` | `RLIMIT_NOFILE`, `RLIMIT_NPROC` / job limits | `ERR_PROC_RESOURCE_LIMIT` |
| Capabilities / syscalls | sandbox profile (non-std library) | Linux capabilities, `seccomp-bpf`, Landlock / AppContainer / Seatbelt | `ERR_PROC_PERMISSION_DENIED` |
| Namespaces / cgroups | container profile | `clone3` namespaces, cgroup v2 | see [`lib-sys-proc-sandbox-library.md`](../non-std/sys/lib-sys-proc-sandbox-library.md) |
| `$vmem` isolation | tenant `PKEY` domain + `task_namespace_id` | Intel MPK / ARM POE-MPAM | `ERR_VMEM_PROTECTION_CONFLICT` |

## 1.6 Signals, Exit Status & Fault Mapping

| Event | POSIX | Windows | Vetra surface |
| :--- | :--- | :--- | :--- |
| graceful stop request | `SIGTERM` | `CTRL_CLOSE_EVENT` / `WM_CLOSE` | `$process` event `terminate_requested`; `restart` sends it, waits `$grace_ms` |
| interactive interrupt | `SIGINT` | `CTRL_C_EVENT` | `$intr` event `interrupt`; routines receive a cancellation token |
| forced kill | `SIGKILL` | `TerminateProcess` | `hlt p` after grace, or `kill()` |
| stop / continue | `SIGSTOP` / `SIGCONT` | `NtSuspendProcess` / `NtResumeProcess` | `pause` / `resume` |
| child exited | `SIGCHLD` / `pidfd` | process handle signalled | `$handle` completion with `ExitStatus` |
| segmentation / bus fault | `SIGSEGV` / `SIGBUS` | `EXCEPTION_ACCESS_VIOLATION` | translated, never delivered raw ([`memory-safety.md`](memory-safety.md) Section 11.4) |
| floating-point / illegal instruction | `SIGFPE` / `SIGILL` | `EXCEPTION_FLT_*` / `ILLEGAL_INSTRUCTION` | `HardwareFault` via `$std::interrupts::errors` |
| hang-up, user signals | `SIGHUP`, `SIGUSR1/2`, real-time signals | n/a | `SignalType` of `$std::process::signals` (`signalfd`-style delivery to a routine, never an async-signal-unsafe handler) |

Async-signal safety does not exist as a user concern: signals are converted to `$intr` events delivered to a routine; a Vetra program has no handler context in which `malloc`, locks or `printf` are forbidden.

## 1.7 IPC, Pipes & Shared Memory (pointer)

Inter-process communication is a library concern: pipes (`StdioConfig::Piped`), Unix domain sockets with `SCM_RIGHTS`, shared-memory SPSC channels, and `pidfd`-based waiting are specified in [`std-process-library.md`](../std/systems/std-process-library.md). The engine guarantees that a `$vmem` buffer shared between two `$process` tenants is always a `FrozenBuffer`/`Origin`-shared immutable region or a `$chan_ring` hand-off with `$move` semantics ([`memory-safety.md`](memory-safety.md) Sections 5.3 and 14.1); there is no unsynchronised shared-mutable memory between processes.

## 1.8 Worked Example: Supervised Worker with Checkpointing

```vetra
$process: ($name <- "ingest_worker"){
    $binary: "./ingest.vexe";
    $priority: high;
    $affinity: [2, 3];
    $memory_limit_mb: 4096;
    $vmem_pool: "global_unified_vmem";
}

# Supervisor routine: keep the worker alive, checkpoint it every minute, resume after a crash.
$async $fn:"supervise_ingest"() -> Result[void, ProcFailure] {
    $var: $handle[Pid] h <- start ingest_worker;           # ASYNC: returns immediately
    ($await h)?;

    $loop {
        $select {
            case st <- ingest_worker.exit_events(): {          # completes through the pidfd/$intr
                $if (st.success) { $ret Ok(()); }
                ($await (resume_ckpt ingest_worker))?;         # revive from the retained slot (E8314 if tampered)
            }
            case $timeout(60_000ms): {                         # monotonic timer, no OS thread blocked
                ($await (checkpoint ingest_worker))?;
            }
        }
    }
}
```

## 1.9 Migration Table: Process Control in C / C++ / Java / Python / Rust -> Vetra

| Task | C / POSIX | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| spawn | `fork`+`exec`, `posix_spawn`, `clone3` | `std::system` (blocking), `boost::process` | `ProcessBuilder.start()` | `subprocess.Popen` | `std::process::Command::spawn` | `start p` / `Command.spawn()` (`ASYNC`) |
| wait | `waitpid`, `waitid`, `pidfd` + `poll` | `std::system` return | `Process.waitFor()` / `onExit()` | `Popen.wait()` | `Child::wait`, `tokio::process::Child` | `$await p.exited()` (parks the routine only) |
| signal | `kill`, `sigqueue` | `std::raise` | `Process.destroy()` / `destroyForcibly()` | `Popen.send_signal` | `nix::sys::signal::kill` | `ChildProcess.send_signal`, `pause`/`resume`/`hlt` |
| suspend | `kill(SIGSTOP)`, cgroup freezer | n/a | n/a | `psutil.Process.suspend()` | `nix` | `pause p` / `resume p` |
| limits | `setrlimit`, `prlimit`, cgroups | same | `-Xmx`, `Runtime.maxMemory()` (self only) | `resource.setrlimit` | `rlimit` crate | `$memory_limit_mb`, `set_resource_limit` |
| affinity | `sched_setaffinity`, `pthread_setaffinity_np` | same | none (JNI) | `os.sched_setaffinity` | `core_affinity` | `$affinity`, `set_process_affinity` |
| priority | `setpriority`, `sched_setscheduler` | same | `Thread.setPriority` (threads only) | `os.nice`, `os.sched_setscheduler` | `libc` | `$priority` |
| checkpoint/restore | CRIU, DMTCP | same | CRaC | `dill` (data only) | none | `checkpoint` / `resume_ckpt` / `migrate_hw` |
| daemonize | double fork + `setsid` | same | n/a | `daemon` module | `daemonize` crate | `detach()` |
| exit | `exit`, `_exit`, `atexit` | `std::exit`, `quick_exit` | `System.exit`, shutdown hooks | `sys.exit`, `atexit` | `std::process::exit` | `$ret` from `$main`, `$defer`, `hlt` |

---

# 2. HARDWARE CLOCKS, TIMERS & COUNTERS ($counter, $count, clock, trigger)

Vetra provides hardware-level timing and synchronization primitives designed for multi-instruction, multi-function, and multi-system synchronization.

## 2.1 Hardware & Software Counters ($counter)
- A `$counter` acts as an autonomic timing and control circuit that maintains state and triggers events when specific count thresholds or clock ticks are reached. The convention-defined declaration is `$counter: ($name <- "..."; $init <- 0; $step <- 1);` with members `.count`, `.overflow`, `reset`, `set` ([`datatypes,buffers,registers-and-containers.md`](../conventions/datatypes,buffers,registers-and-containers.md) Section 7.10). The richer form below adds threshold behaviour (`$mode`, `$start_val`, `$auto_reload`, `$on_zero`) used by this document:

```vetra
$counter: ($name <- "watchdog_timer"){
    $mode: down;                     # Options: up, down, continuous, one_shot
    $start_val: 10000;
    $step: 1;
    $auto_reload: true;
    $on_zero: $fn:"trigger_watchdog_reset"(){
        log("Watchdog expired! Triggering hardware recovery.");
        intr(0x01);                  # trigger debug interrupt
    };
}
```

> **PENDING CONVENTION (R2-B1-09)**: the threshold/reload keys `$mode`, `$start_val`, `$auto_reload`, `$on_zero` (and `$source`, `$width`, `$prescale` of Section 2.1.1) extend the `$init`/`$step` form of the conventions and are proposed here; `$counter` of the conventions is monotone with wrap-around and `.overflow`. `$mode: down` with `$start_val` is equivalent to `$init <- 10000; $step <- -1` plus a zero-compare.

### 2.1.1 Counter model, sources & widths

| Property | Value |
| :--- | :--- |
| Value type | unsigned integer of `$width` bits (`8`, `16`, `32`, `64`, default `64`); signed only when `$step < 0` and `$mode: continuous` |
| Overflow | wraps and sets `.overflow = true` (never traps); a `$on_overflow` hook may be attached |
| Sources (`$source`) | `software` (advanced by `clock c;` only), `cycles` (CPU cycle counter), `time` (monotonic ns), `pmu(<event>)` (Section 6.2), `external(pin)` (peripheral edge counter) |
| Prescale | `$prescale: N` divides the source by `N` (power of two preferred; non-powers use a rational accumulator) |
| Atomicity | `.count` loads are atomic and wait-free (64-bit aligned); `clock`/`trigger` from several routines are serialized by the counter's owner routine |
| Exec class | `clock`/`trigger`/`.count`: `COMPUTE` for software and PMU counters; hardware timer *arming* is `SYNC-GATE` (capability trap) only when it touches privileged MMIO/MSR, otherwise `ASYNC` through the `$tc` timer wheel |
| Placement | register / `$tier0_cache` |

## 2.2 Querying Counts ($count)
- `count`: An intrinsic expression that queries the current value of a counter, the number of processed elements in a stream, or hardware loop iterations:

```vetra
uint64 current_ticks = count(watchdog_timer);
uint64 queue_items   = count(telemetry_queue);
```

`count(x)` is `COMPUTE`, wait-free, and equivalent to `x.count` for counters; for streams/queues it returns a relaxed-consistency snapshot (it never blocks to wait for in-flight producers).

## 2.3 Synchronous Clock Pulses (clock)
- `clock`: Emits a synchronous clock pulse that advances all attached counters, shift registers (`SISO`, `PIPO`), and synchronous state machines (`$stmac`) by exactly one cycle:

```vetra
# Advancing hardware units by one clock pulse
clock watchdog_timer;
clock core_state_machine;
```

`clock` on a `$stmac` is `ASYNC` (it enqueues one run-to-completion step and returns a handle; the active-state-pointer commit is the single-CAS gate), on a software counter it is `COMPUTE`. A bulk form `clock arr;` steps every element of an array of counters/machines in `SIME` lock-step.

## 2.4 Asynchronous Edge & Level Triggers (trigger)
- `trigger`: Emits an asynchronous trigger signal across hardware peripherals, interrupt lines, or state machine event guards:

```vetra
# Triggering event across multiple synchronized subsystems
trigger sensor_sampling_trigger;
trigger core_state_machine(START_TRANSACTION);
```

`trigger` is `ASYNC`: edge/level semantics are properties of the target (a peripheral line is edge- or level-sensitive per its controller descriptor; a state-machine trigger delivers the named signal and evaluates event-driven transitions immediately). Triggers are *not* lost while the target is masked: they are latched in the target's pending bit/ring and delivered on `en`.

## 2.5 Hardware Time Sources & What Backs a `$counter`

| Source | ISA/platform | Resolution / width | Read | Notes |
| :--- | :--- | :--- | :--- | :--- |
| TSC (invariant) | x86-64 | CPU-base frequency, 64-bit | `RDTSC`, `RDTSCP` (ordered), `LFENCE;RDTSC` | constant-rate and non-stop on modern CPUs (`CPUID.80000007H:EDX[8]`); calibrated by [`std-time-library.md`](../std/core/std-time-library.md) cycle clock |
| LAPIC timer | x86-64 | bus/core crystal, 32-bit | MMIO/MSR | one-shot, periodic, **TSC-deadline** (`IA32_TSC_DEADLINE`, MSR `0x6E0`) modes |
| HPET | x86 platforms | `>= 10 MHz`, 64-bit main counter | MMIO | slow reads (`~1 us`); fallback only |
| ACPI PM / PIT 8254 | legacy x86 | `3.579545 MHz` / `1.193182 MHz` | port I/O | legacy fallback only |
| Generic Timer | ARM64 (`CNTFRQ_EL0`, `CNTVCT_EL0`, `CNTV_CVAL_EL0`/`CNTV_CTL_EL0`) | system counter `1-50 MHz` typical (`1 GHz` from ARMv9.1 / FEAT_ECV) | `MRS` | per-core compare registers; virtual and physical views for VMs |
| PMU cycle counter | ARM64 `PMCCNTR_EL0`, x86 fixed counter 1, RISC-V `mcycle` | core clock | `RDPMC` / `MRS` / CSR | needs user-access enabled; affected by DVFS unless `CPU_CLK_UNHALTED.REF_TSC` |
| `time` CSR / `mtime` | RISC-V (CLINT/ACLINT `mtime`/`mtimecmp`; `Sstc`: `stimecmp`) | platform (`10 MHz` typical) | CSR read / SBI `set_timer` | M-mode compare via SBI unless `Sstc` |
| SysTick / DWT CYCCNT | Cortex-M | 24-bit down counter / 32-bit cycle counter | MMIO | `SYST_CSR/RVR/CVR`; `DWT->CYCCNT` for cycles |

`$counter` with `$source: time` resolves at *link time* to the best available source for the target (TSC-deadline > LAPIC > HPET on x86-64; Generic Timer on ARM64; `Sstc`/SBI on RISC-V; SysTick on Cortex-M). The source choice is observable through `$std::time::clock::source()` and never changes the counter's semantics.

## 2.6 Software Timers, Deadlines & Determinism

- Software timers (`sleep_until(Instant)`, `$timeout(d)` select arms, `Deadline`; [`std-time-library.md`](../std/core/std-time-library.md) Section 7.4) use a hierarchical timing wheel in the routine scheduler; arming is `COMPUTE` (`O(1)`), expiry is an `$intr_cycle` event on the owner's lane. Resolution is the platform tick (`1 us` hosted, one timer period bare-metal); periodic loops built on `sleep_until(next += period)` are drift-free (they schedule against the previous *deadline*, not the previous *wake time*).
- `realtime` deterministic builds replace the hosted wheel by a fixed-slot table so jitter is bounded by the interrupt latency of the chosen source; the `$bench` target `clock+trigger` jitter `< 50 ns` p99 (Section 8.6) is measured with the TSC-deadline/Generic-Timer path.
- Leap seconds, wall-clock steps and NTP slew never affect a `$counter` or `$tc` timer (they use the monotonic source); wall-clock use is confined to `$std::time::datetime`.

## 2.7 Watchdogs

A watchdog is a `$counter` with `$on_zero` bound to a recovery action plus a *kick* operation (`reset watchdog_timer;`). Three levels exist: (1) a **software watchdog** per routine (`$tc` deadline monitor; expiry cancels the routine), (2) the **process watchdog** of the supervisor (Section 1.8; expiry applies `$restart`), (3) the **hardware watchdog** (SBSA generic watchdog, Intel iTCO/TCO, i.MX/STM IWDG): arming and kicking its MMIO register is a backend-necessary `SYNC-GATE` (Section 7.7) because a late kick resets the machine; the kick path is `$noexcept`, allocation-free and runs from a dedicated `$p0` nano-routine.

## 2.8 Worked Example: Rate-Limited Sampling with a Hardware-Backed Counter

```vetra
$counter: ($name <- "sample_ticks"; $init <- 0; $step <- 1);

$struct: Sample { uint64 tick; float32 value; }

$async $fn:"sample_loop"($mut_ref(&mut $chan_ring[Sample]) out, usize n) -> Result[void, ProcFailure] {
    $var: usize produced <- 0;
    $var: Instant next <- Instant::now();
    $while (produced < n) {
        next <- next + Duration::from_micros(1000);
        $await sleep_until(next);                 # drift-free 1 kHz tick (absolute deadline), no OS thread blocked
        clock sample_ticks;                       # COMPUTE: advance the software counter
        out <- Sample { tick <- count(sample_ticks), value <- read_adc() };
        produced <- produced + 1;
    }
    $ret Ok(());
}

$test: "counter_wraps_and_flags_overflow" {
    $counter: ($name <- "c8"; $init <- 254; $step <- 1; $width <- 8);
    clock c8; clock c8; clock c8;                 # 255, 0 (wrap), 1
    assert_eq(count(c8), 1u64);
    assert(c8.overflow);
}
```

---

# 3. PERIPHERALS, INTERRUPTS & CPU SLEEP (en, dis-en, intr, hlt)

- **Full Standard Library Interrupts & Controllers**: For the complete multi-architecture vector tables (`x86-64`, `ARM64`, `RISC-V`, `Cortex-M NVIC`), programmable controllers (`IdtBuilder`, `LocalApic`, `IoApic`, `MsiXTable`, `GicV3Controller`, `RiscvPlic`, `ArmNvic`), RAII `InterruptDisableGuard`, `TimerInterrupt`, `CustomInterruptBuilder`, `$@ InterruptHandler` decorators, and `$std::errors` fault bridges, see [`$std::interrupts`](../std/systems/std-interrupts-library.md).

## 3.1 Peripheral & Interrupt Line Enables (en, dis-en)
- `en`: Enables a specified hardware peripheral, global interrupt line, or direct memory access (DMA) channel.
- `dis-en`: Disables a specified hardware peripheral or globally masks interrupts to create an atomic, non-preemptible critical section.

```vetra
# Enter atomic critical section
dis-en intr;                         # globally mask interrupts
atomic_hardware_register_update();
en intr;                             # re-enable interrupts

# Peripheral control
en dma_channel_0;
dis-en uart_receiver;
```

### 3.1.1 Meaning per execution profile

| Profile | `dis-en intr` / `en intr` | `en <peripheral>` / `dis-en <peripheral>` | Exec class |
| :--- | :--- | :--- | :---: |
| `$baremetal` / kernel / firmware | masks/unmasks the local core's interrupts (`CLI`/`STI`, `MSR DAIFSet/DAIFClr`, `csrc/csrs mstatus.MIE`, `CPSID i`/`CPSIE i`); nesting counter per core | writes the peripheral's enable bit / clock gate (`std-bus`, `std-driver` descriptors) | **`SYNC-GATE`** (top-half ISR/critical-section class) |
| hosted user space (Linux/Windows/macOS) | **virtual** interrupt mask: masks delivery of Vetra `$intr` events to the *current routine's lane* and disables preemption of the routine by the `$tc` scheduler until `en`; real hardware interrupts are untouched (user mode cannot execute `CLI`) | operates on an owned *device handle* (VFIO/UIO/`/dev/*`, DMA engine through IOMMU); an unowned device is `ERR_PROC_HOSTED_PRIVILEGE` | `COMPUTE` (virtual mask) / `ASYNC` (device enable) |
| hosted kernel module / driver (`std-driver`) | real mask (as bare-metal) | as bare-metal | `SYNC-GATE` |

Rules (enforced statically): a `dis-en intr` region is *bounded*: no `$await`, `$select`, unbounded loop or call to a non-`@noyield` function inside it (`E_CRITICAL_SECTION_SUSPEND`, [`conditional,control-and-loops.md`](../conventions/conditional,control-and-loops.md) Section 19); regions nest with a per-core depth counter and only the outermost `en intr` re-enables; an unbalanced pair at routine exit is `ERR_PROC_CRITICAL_SECTION_UNBALANCED` (debug) / repaired by `$defer` (the RAII `InterruptDisableGuard` is the preferred spelling).

## 3.2 Software & Hardware Interrupt Traps (intr)
- `intr(code)` dispatches a direct software trap or defines the entry vector for hardware interrupt service routines (ISR):
  - `intr(0x80)`: Native OS system call invocation.
  - `intr(0x01)`: Debug single-step trap.
  - `intr(0x03)`: Software breakpoint trap (`0xCC` / `BRK #0`).
  - `intr(0x0E)`: Page fault exception.
  - `intr(0xFA)`: MISE multi-core consensus voting disparity fault.

```vetra
$fn:"handle_hardware_fault"() {
    if (voltage_critical){
        intr(0xFA);                  # dispatch critical emergency trap
    }
}
```

### 3.2.1 Vector code -> architecture mapping

`intr(code)` addresses the Vetra software vector space (`0x00`-`0xFF`); the backend maps each code to the architecture's trap mechanism. Codes `0x00`-`0x1F` mirror the x86 exception numbering, `0x20`-`0x7F` are external-device vectors allocated by the controller descriptors, `0x80`-`0xFF` are software vectors.

| Vetra code | Meaning | x86-64 | ARM64 | RISC-V | Handler class |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `0x01` | debug / single-step | `#DB` (`INT1`, `RFLAGS.TF`) | software step / `BRK` debug exception | `ebreak` to debug mode / `dcsr.step` | top half `SYNC-GATE` |
| `0x03` | software breakpoint | `INT3` (`0xCC`) | `BRK #0` (`0xD4200000`) | `ebreak` (`0x00100073`) | top half |
| `0x0E` | page fault | `#PF` (CR2 = address) | data/instruction abort (`FAR_EL1`) | load/store/inst page fault (`cause 12/13/15`, `stval`) | translated by `$vmem` ([`memory-safety.md`](memory-safety.md) Section 11.4) |
| `0x80` | native OS system call | `SYSCALL` (`INT 0x80` legacy 32-bit) | `SVC #0` | `ecall` | `ASYNC` call through the syscall bridge |
| `0xFA` | MISE vote disparity | software IPI + vector `0xFA` | `SGI` (GIC) | `msip`/`ssip` software interrupt | top half raises event; handler is an `ASYNC` routine |

`intr(n)` itself is `SYNC-GATE`: it raises the top-half acknowledge and returns once the trap entry is latched; the *work* the vector triggers runs in a bottom-half routine. Using an unallocated vector is `ERR_PROC_IRQ_VECTOR_INVALID`.

## 3.3 Processor Halt & Low-Power States (hlt)
- `hlt`: Suspends processor execution immediately, placing the core or hardware controller into a low-power sleep state until the next hardware interrupt or clock pulse awakens it:

```vetra
# Halting execution in embedded wait loop
while (waiting_for_sensor_data){
    hlt;                             # sleep until hardware IRQ wakes up core
}
```

| Profile | Lowering | Wake source |
| :--- | :--- | :--- |
| `$baremetal` x86-64 | `HLT` (C1), `MONITOR`/`MWAIT` (deeper C-states, with a monitored `$chan_ring` tail word), `PAUSE` in bounded spin | any unmasked interrupt, write to the monitored line |
| `$baremetal` ARM64 | `WFI` (wake on interrupt), `WFE` (wake on event; paired with `SEV`/exclusive-monitor loss) | IRQ/FIQ, `SEV`, event stream |
| `$baremetal` RISC-V | `wfi` | any pending enabled interrupt (even when globally masked) |
| Cortex-M | `WFI`/`WFE` (+ `SLEEPDEEP` for stop modes) | NVIC pending, event |
| hosted | `$yield` + `$await` on the next `$intr`/timer event (power-aware parking; the OS thread sleeps in `futex`/`epoll_wait`/`WaitForMultipleObjects`/`kevent`) | event, timer, completion |

`hlt` is `SYNC-GATE` under `$baremetal` and a plain park (`ASYNC`) in hosted profiles; a `hlt` with interrupts masked and no wake source configured is rejected statically when provable (`ERR_PROC_CRITICAL_SECTION_UNBALANCED` class lint `L_HLT_NO_WAKE`).

## 3.4 Worked Example: Interrupt-Safe Register Update with a Bounded Critical Section

```vetra
$fn:"update_status_register"(HardwareRegister reg, u32 set_mask) -> void {
    dis-en intr;                       # outermost region: depth 0 -> 1 (bounded, no await inside)
    $var: u32 v <- reg.read_volatile();
    reg.write_volatile(v | set_mask);
    en intr;                           # depth 1 -> 0 re-enables hardware interrupts
}

$test: "nested_critical_sections_reenable_only_at_depth_zero" {
    dis-en intr; dis-en intr;
    en intr;
    assert(interrupts_masked());       # still depth 1
    en intr;
    assert(!interrupts_masked());
}
```

---

# 4. EMBEDDED CONSTRAINED TINY POINTERS ($tny-ptr)

For memory-constrained microcontrollers, digital signal processors (DSPs), and specialized hardware caches, Vetra introduces **Tiny Pointers** (`tny-ptr`).

## 4.1 Tiny Pointer Architecture
- Standard 64-bit pointers consume 8 bytes of storage, which creates unacceptable overhead in systems with only 16 KB-64 KB of total RAM.
- `tny-ptr`: A compact **8-bit or 16-bit** offset-based pointer that references memory relative to an arena base address (`$vmem` arena anchor) ([`datatypes,buffers,registers-and-containers.md`](../conventions/datatypes,buffers,registers-and-containers.md) Section 8.2, [`containers-and-constants.md`](../conventions/containers-and-constants.md) Section 10.1). The offset width is fixed by the arena, not spelled per variable.

| Pointer Type | Storage Size | Addressable Range | Typical Use Case |
| :--- | :--- | :--- | :--- |
| `tny-ptr` (8-bit arena) | 1 byte (8-bit) | 256 bytes relative to base (256 slots when the arena slot size is 1; `256 x slot_size` with slotted arenas) | Local scratchpad registers, SIMD micro-structs |
| `tny-ptr` (16-bit arena) | 2 bytes (16-bit) | 64 KB relative to base (`65536 x slot_size` with slotted arenas) | Microcontrollers (ARM Cortex-M0, RISC-V RV32E), `$micro_frame` continuations |
| 32-bit offset | 4 bytes (32-bit) | 4 GB relative to base | **not a `$tny-ptr`**: use a 32-bit index into an arena or `Option[u32]` handle (see below) |

> **PENDING CONVENTION (R2-B1-10)**: earlier revisions of this document listed a `tny-ptr:32` (4 GB) width and the spellings `tny-ptr:8` / `tny-ptr:16`; the conventions define only the 8-bit and 16-bit forms with the width fixed by the arena. Proposed: keep 8/16 only; 32-bit relative references are an ordinary `u32` arena index. Also note that `struct,classes-and-functions.md` Section 2.4 lists `$tny-ptr` among 8-byte scalars while the datatypes document gives 1 or 2 bytes (the latter is authoritative here); logged for the owner of the struct document.

## 4.2 Tiny Pointer Usage & Base Pointer Anchoring

```vetra
# Base arena anchored in $vmem
$vmem_arena: ($name <- "embedded_sram"; $base <- 0x20000000; $size <- 64KB);

# Declaring a tiny pointer into that arena (16-bit offset because the arena is 64 KB)
tny-ptr sensor_reading_ptr = &embedded_sram[0x0400];

# Dereferencing automatically computes: Base (0x20000000) + Offset (0x0400)
int32 value = *sensor_reading_ptr;
```

### 4.2.1 Semantics & checks

| Aspect | Rule |
| :--- | :--- |
| Representation | `offset = (addr - arena.base) / arena.slot_size`; the arena anchor (base, slot size, length, tier) lives in the arena descriptor, never in the pointer |
| Dereference | `COMPUTE`: `base + offset * slot_size`, bounds-checked against the arena length (elided when the offset type cannot exceed it, e.g. a 16-bit offset into a 64 KB arena) |
| Construction | from a reference into the arena: checked narrowing; a constant offset beyond the width is rejected at compile time, a dynamic one traps with `ERR_PROC_TINY_PTR_OUT_OF_RANGE` (`E9701`) |
| Arithmetic | `p + n` is checked against both the arena length and the offset width; wrap-around is an error, never silent |
| Null niche | offset `0` is a valid slot; `Option[tny-ptr]` uses a separate reserved sentinel (`0xFF`/`0xFFFF`) so the arena has `2^w - 1` addressable slots when optional pointers are used |
| Cross-arena | a `tny-ptr` is only meaningful with its arena; mixing arenas is a type error (the arena is part of the pointer's static type) |
| Relocation | the arena base may move (`$dfrag`/migration); offsets stay valid because they are base-relative (this is the point of the encoding) |
| GC | offsets are scanned through the arena base (exact roots); no conservative scanning |
| Atomicity | 8/16-bit offsets are naturally atomic on all targets; `compare_exchange` on a `tny-ptr` lowers to the 16-bit CAS (`LOCK CMPXCHG16`, `CASH`, `amocas.h` with `Zabha`) |

---

# 5. STATE MACHINE SYNCHRONIZATION INTEGRATION ($stmac)

The hardware control primitives (`clock`, `trigger`, `counter`, `hlt`) drive state machine execution:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_offline {
    $id: 0;
    $name: "OFFLINE";
    $power_state: "sleep";
}

$struct: $state_active {
    $id: 1;
    $name: "ACTIVE";
    $power_state: "full";
}

$struct: $state_clock_pulsing {
    $id: 2;
    $name: "CLOCK_PULSING";
    $cycle_tick: uint64;
}

$struct: $state_interrupt_masked {
    $id: 3;
    $name: "INTERRUPT_MASKED";
    $irq_vector: uint8;
}

$struct: $state_watchdog_triggered {
    $id: 4;
    $name: "WATCHDOG_TRIGGERED";
    $remaining_ticks: uint64;
}

$struct: $state_halted_low_power {
    $id: 5;
    $name: "HALTED_LOW_POWER";
    $wake_mask: uint32;
}

$stmac: ($name <- "hardware_power_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_offline;

    $transition: ($from <- &$state_offline, $to <- &$state_active, $guard <- (wakeup_signal == true)){
        $current_state <- &$state_active;
        en dma_channel_0;            # enable hardware peripheral on transition
    }

    $transition: ($from <- &$state_active, $to <- &$state_clock_pulsing, $guard <- (clock_edge == true)){
        $current_state <- &$state_clock_pulsing;
    }

    $transition: ($from <- &$state_clock_pulsing, $to <- &$state_interrupt_masked, $guard <- (critical_section == true)){
        $current_state <- &$state_interrupt_masked;
    }

    $transition: ($from <- &$state_interrupt_masked, $to <- &$state_watchdog_triggered, $guard <- (counter_zero == true)){
        $current_state <- &$state_watchdog_triggered;
    }

    $transition: ($from <- &$state_active, $to <- &$state_halted_low_power, $guard <- (sleep_signal == true)){
        $current_state <- &$state_halted_low_power;
        dis-en dma_channel_0;
        hlt;                         # halt CPU into low-power sleep
    }
}
```

## 5.1 Execution Class & Semantics of the Power FSM

| Aspect | Rule |
| :--- | :--- |
| Guards | pure boolean expressions over latched flags (`wakeup_signal`, `clock_edge`, ...); a guard with side effects is rejected (`ERR_STMAC_IMPURE_GUARD`) |
| Transition bodies | may contain `en`/`dis-en`/`hlt`; each such statement keeps the exec class of Section 3 (peripheral enable `ASYNC`/`COMPUTE` hosted, `SYNC-GATE` bare-metal) |
| `hlt` inside a transition | the machine commits `$current_state` *before* halting (the state-pointer CAS is the only gate); wake-up resumes after the `hlt` statement with the target state already active |
| Event delivery | `clock hardware_power_fsm;` / `trigger hardware_power_fsm(sleep_signal);` enqueue; a `trigger` raised while the machine is in `$state_halted_low_power` is the wake source when the signal is wired to an unmasked interrupt line |
| Determinism | for a fixed event sequence the trajectory is bit-identical across x86-64/ARM64 (no floating point in guards) |

---

# 6. SMT HYPERTHREAD TOPOLOGY, PMU PIPELINE TELEMETRY & CLOCKED NANO-ROUTINES

To ground multi-scale routines and microprocessor-style pipelines directly in silicon topology, hardware control exposes SMT sibling discovery, Performance Monitoring Unit (PMU) hazard counters, and clocked latch synchronization:

## 6.1 SMT Hyperthread Sibling Discovery & Core Isolation
- Enumerates physical cores and logical SMT sibling pairs (`thread_siblings_list` / CPUID `0x1F` / MPIDR affinity) so `$tc` steals cache-warm tasks between siblings sharing L1/L2 caches before touching remote cores. The library form is `get_smt_topology() -> SmtTopology` of [`std-process-library.md`](../std/systems/std-process-library.md).

```vetra
$struct: SmtCorePair {
    uint16 physical_core_id;
    uint16 primary_ht_id;
    uint16 sibling_ht_id;
    uint32 l2_cache_kb;
}

# Pin real-time $nano_routine $p0 worker exclusively to primary HT while sibling drains telemetry
@smt_affinity(sibling = false)
$nano_routine: "pinned_irq_poll"(HardwareRegister status_reg) -> uint32 {
    dis-en intr;
    $var: uint32 val <- status_reg.read_volatile();
    en intr;
    $ret val;
}
```

| Source of topology | x86-64 | ARM64 | RISC-V | Notes |
| :--- | :--- | :--- | :--- | :--- |
| logical -> core map | CPUID leaf `0x1F` (V2 extended topology) / `0x0B`; Linux `thread_siblings_list` | `MPIDR_EL1` Aff0-Aff3 (MT bit) / device tree `cpu-map` | `hartid` + device tree `cpu-map` | cluster/die levels exposed to `$tc` as steal domains |
| shared caches | CPUID leaf `4` / `0x8000001D` | `CLIDR_EL1`, `CCSIDR_EL1` | device tree `cache-*` | sizes feed the `l2_cache_kb` field |
| NUMA | ACPI SRAT/SLIT | ACPI SRAT / DT `numa-node-id` | DT | consumed by `__vmem_numa__` ([`memory-safety.md`](memory-safety.md) Section 4.6) |
| isolation | `isolcpus`, `nohz_full`, cgroup cpuset | same | same | an isolated core is never used for background `$p2` work |

`@smt_affinity(sibling = false)` keeps the sibling hyperthread *idle for Vetra work* (no co-scheduled routine) so the `$p0` worker owns the core's execution ports and L1; `sibling = true` allows cache-warm steals between the pair.

## 6.2 PMU Pipeline Stall & IPC Counters + Clocked `$latch` Synchronization
- `$counter` binds directly to hardware PMU events (`INST_RETIRED`, `CPU_CLK_UNHALTED`, `IDQ_UOPS_NOT_DELIVERED`, `RESOURCE_STALLS`, `BR_MISP_RETIRED`), feeding `$tc` congestion governors and `$debug` timeline traces.
- `$clock` pulses advance synchronous `$latch[IF_ID..MEM_WB]` registers and trigger lockstep `SIME` `$nano_routine` execution waves; 16-bit `$tny-ptr` indices compactly reference `$micro_frame` continuations inside L1-resident scratch slabs.

### 6.2.1 Portable PMU event names

| Vetra event | Meaning | x86-64 (Intel / AMD) | ARM64 (architected event number) | RISC-V |
| :--- | :--- | :--- | :--- | :--- |
| `INST_RETIRED` | retired instructions | `INST_RETIRED.ANY` (fixed ctr 0) / `ex_ret_instr` | `INST_RETIRED` `0x08` | `instret` CSR |
| `CPU_CLK_UNHALTED` | core cycles | `CPU_CLK_UNHALTED.THREAD` (fixed ctr 1), `.REF_TSC` (fixed ctr 2) | `CPU_CYCLES` `0x11` | `cycle` CSR |
| `BR_MISP_RETIRED` | mispredicted retired branches | `BR_MISP_RETIRED.ALL_BRANCHES` (`0xC5`) | `BR_MIS_PRED_RETIRED` `0x22` | `hpmcounter` (vendor event) |
| `IDQ_UOPS_NOT_DELIVERED` | front-end starvation | `IDQ_UOPS_NOT_DELIVERED.CORE` (`0x9C`) | `STALL_FRONTEND` `0x23` | vendor |
| `RESOURCE_STALLS` | back-end stall cycles | `RESOURCE_STALLS.ANY` / `CYCLE_ACTIVITY.STALLS_TOTAL` | `STALL_BACKEND` `0x24` | vendor |
| `L1D_MISS` | L1 data misses | `MEM_LOAD_RETIRED.L1_MISS` (`0xD1`, umask `0x08`) | `L1D_CACHE_REFILL` `0x03` | vendor |
| `LLC_MISS` | last-level misses | `LONGEST_LAT_CACHE.MISS` (`0x2E`, umask `0x41`) | `LL_CACHE_MISS_RD` `0x37` | vendor |
| `DTLB_MISS` | data TLB walks | `DTLB_LOAD_MISSES.WALK_COMPLETED` | `L1D_TLB_REFILL` `0x05` | vendor |

Event availability differs per micro-architecture; `$counter ($source <- pmu(NAME))` on an unsupported event fails at *open* with `ERR_PROC_PMU_UNAVAILABLE` (never silently returns zero). Reads are `COMPUTE` (`RDPMC` with `CR4.PCE`, `MRS PMEVCNTRn_EL0` with `PMUSERENR_EL0`, CSR reads with `mcounteren`); opening/programming a counter on hosted Linux goes through `perf_event_open` (`ASYNC`, one-time).

---

# 7. HYPER-ASYNC PROCESS/THREAD LIFECYCLE WITH MINIMAL SYNC GATES, HARDWARE PRE-ARMING, OS GIVEAWAY & CATASTROPHIC RECOVERY

Vetra unifies operating system process orchestration, hardware accelerators, and bare-metal execution units into a **Hyper-Async Control Plane with Minimal Internal/Backend Synchronous Gates** ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)). Only required, necessary, and important Vetra-internal and backend-necessary control tasks--critical signal/trap masking (`dis-en intr`), Ring-0 MMIO memory barriers (`mfence`/`dsb sy`), and bare-metal hardware watchdog kicks--execute synchronously so hardware and ABI invariants never break. **Everything else**--process spawning, IPC/RPC, GPU/TPU/NPU kernel launches, DMA ring submissions, and completion callbacks--executes **asynchronously via `$intr` / `$intr_cycle` interrupts and non-blocking `$async` / `$handle[T]` calls**.

## 7.1 Asynchronous Process & Thread Lifecycle Primitives
- **Non-Blocking Control (`$process`, `$start`, `$pause`, `$restart`)**: Process instantiation, suspension, and resumption execute completely asynchronously without blocking the calling context or halting the OS scheduler.
- **Ring-0 `__pipeline__` Waitlist Coordination**: High-volume asynchronous process and thread commands are sequenced inside the Ring-0 internal waitlist pipeline `__pipeline__` on a **Priority-Based First-Come-First-Executed (PB-FCFE)** basis, preventing thread explosion and resource exhaustion. `__pipeline__` is an engine dunder (registered, required, Ring-0; never named in user code): the user-visible effect is that `start`/`pause`/`restart`/`checkpoint` return a `$handle` whose completion order within one priority class equals submission order.
- **Back-pressure**: when the waitlist exceeds `$spawn_burst` (default `64` in-flight spawns per tenant, `256` per host) further `start` handles complete with `ERR_PROC_RESOURCE_LIMIT` *after* waiting up to `$spawn_wait_ms` (default `0`: fail fast; configurable per `$process`).

## 7.2 Asynchronous Multi-Step Lookahead & Hardware Pipeline Pre-Arming
- Coordinated through `$spec_predict`, the hardware controller monitors upcoming instruction sequences $K$ steps in advance:
  - **MPU Systolic Arrays & Matrix Units**: Pre-configured with matrix tile dimensions, precision formats, and memory pointers before the calling thread reaches the dispatch boundary (e.g. AMX `LDTILECFG`, Hopper `wgmma` descriptors, TPU program load).
  - **GPU Warps & Context Queues**: Pre-warmed and allocated in advance to eliminate launch latency.
  - **Zero-Loss Near-Miss Locality Retention**: If a process branches or alters its trajectory, the pre-armed hardware configurations and staged registers are immediately repurposed for adjacent execution paths with zero cycle loss.
- Pre-arming is *advisory and revocable*: configuration state is held in shadow registers/descriptors that are committed only at the real dispatch; a mispredicted pre-arm costs only the background bandwidth already spent (bounded by `$bg_bw_cap_pct`), never correctness.

## 7.3 Traffic Controller OS-Fairness Invariant ("Priority-Based Giveaway")
- Vetra's hardware and process scheduling strictly enforces system friendliness: **Vetra tasks will never choke, starve, or freeze host OS background tasks, system services, or external applications**.
- When the runtime senses OS CPU/GPU pressure or receives high-priority OS interrupts, it triggers **Cooperative Priority Giveaway**:
  - Automatically yields CPU execution slices and reduces GPU kernel submission rates.
  - Pauses background fibers and defers lower-priority `__pipeline__` waitlist instructions until host system load normalizes.

| Pressure signal | Source | Threshold (default) | Action |
| :--- | :--- | :--- | :--- |
| host CPU run-queue length / PSI `cpu.some` (Linux), `\Processor\% Processor Time` (Windows) | `/proc/pressure/cpu`, PDH | `> 20 %` stall for `100 ms` | halve `$p2` submissions; yield one slice per `$giveaway_us` |
| host memory PSI `memory.some`, low-memory notification | `/proc/pressure/memory`, `MEMORY_RESOURCE_NOTIFICATION` | `> 10 %` | shrink `$tier2_dram` working set (demote to tier 4), pause dedup scans |
| GPU compositor/display deadline | driver telemetry | frame budget at risk | cap kernel batch size, insert `$giveaway_us` gaps (tensor engine Section 5) |
| thermal / power cap | RAPL / `thermal_zone`, `PROCHOT#` | trip - 5 C | reduce `$p1`/`$p2`, never touch synchronous gates |

Giveaway never preempts a `$p0` hard-deadline lane below its declared floor (`$giveaway_us` is the only bounded concession of `realtime` processes, Section 1.4).

## 7.4 Internal Interrupt Cycles (`$intr_cycle`) & Event Coordination
- Process state changes, timer expirations (`$clock`, `$trigger`), and hardware DMA signals trigger internal interrupt cycles:
  - **Top-half ISR (`$intr` / `$noexcept`)**: Latches status registers into zero-heap cache rings within sub-nanosecond intervals.
  - **Bottom-half routines**: Dispatch process continuation routines immediately upon hardware readiness.

## 7.5 Catastrophic Process Fault Recovery & Deterministic Synchronous Fallback
- If a process encounters an unrecoverable kernel panic, illegal hardware instruction fault, or deadlocked interrupt cascade:
  1. The system intercepts the panic via the Interrupt Supervisor and prevents an ungraceful system halt.
  2. Degrades the faulted process domain to a **deterministic synchronous fallback mode**: pauses async pipelines, serializes active worker threads, and executes diagnostic checkpoints.
  3. Safely terminates or resets the faulted process context, reclaims its unallocated `$vmem` resources, and restores overall system stability.
- Containment level `L1`-`L5` of the `$vmem` ladder ([`memory-safety.md`](memory-safety.md) Section 9.3) applies to the *memory* side of a faulted process (`E8309` for `L4`/`L5`); the process side is the state machine of Section 7.6.

## 7.6 Formal Process Lifecycle State Machine (`$stmac`)

```vetra
# Explicit structs for each process state-machine phase (E4001 compliance)
$struct: $state_proc_idle {
    u64 timestamp;
}

$struct: $state_proc_pipeline_waitlist {
    u32 process_id;
    u8  priority_tier;
    u32 queue_position;
}

$struct: $state_proc_hardware_prearmed {
    u32 process_id;
    u32 mpu_tile_mask;
    u32 gpu_stream_id;
}

$struct: $state_proc_async_running {
    u32 process_id;
    u32 active_fiber_count;
}

$struct: $state_proc_os_yielding {
    u32 process_id;
    u8  os_load_level;
    u64 yield_cycles;
}

$struct: $state_proc_catastrophic_trap {
    u32 process_id;
    u32 hardware_trap_code;
}

$struct: $state_proc_sync_fallback {
    u32 process_id;
    bool recovered_clean;
}

# Edge-list (Form E) syntax; every event name is a named signal delivered by an $intr top half.
$stmac: ($name <- "AsyncProcessLifecycleFSM"; $model <- "finite-state-machines") {
    $states: [$struct:$state_proc_idle, $struct:$state_proc_pipeline_waitlist,
              $struct:$state_proc_hardware_prearmed, $struct:$state_proc_async_running,
              $struct:$state_proc_os_yielding, $struct:$state_proc_catastrophic_trap,
              $struct:$state_proc_sync_fallback];
    $init: $struct:$state_proc_idle;

    $transition: (from: $state_proc_idle,               to: $state_proc_pipeline_waitlist, on: process_spawn_surge);
    $transition: (from: $state_proc_pipeline_waitlist,  to: $state_proc_hardware_prearmed, on: lookahead_prearm);
    $transition: (from: $state_proc_hardware_prearmed,  to: $state_proc_async_running,     on: dispatch_execution);
    $transition: (from: $state_proc_async_running,      to: $state_proc_os_yielding,       on: os_starvation_sensed);
    $transition: (from: $state_proc_os_yielding,        to: $state_proc_async_running,     on: os_starvation_cleared);
    $transition: (from: $state_proc_async_running,      to: $state_proc_catastrophic_trap, on: fatal_process_fault);
    $transition: (from: $state_proc_catastrophic_trap,  to: $state_proc_sync_fallback,     on: engage_synchronous_recovery);
    $transition: (from: $state_proc_sync_fallback,      to: $state_proc_idle,              on: process_reset_complete);
}
```

This FSM models the *supervisor view* of one process dispatch; the per-process lifecycle visible to user code (`defined`, `running`, `paused`, `exited`, `failed`, `reaped`) is the typed `ProcState` exposed by `p.state()` and is a refinement of `async_running`/`os_yielding`.

## 7.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Control Operation | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| Critical signal/trap masking & nesting counter | **Sync Gate (Vetra-Internal)** | `dis-en intr` / `en intr` | Prevents re-entrant interrupt corruption on per-core status structures |
| Ring-0 MMIO doorbell & DMA descriptor barrier | **Sync Gate (Backend-Necessary)** | `mfence` / `dsb sy` / `fence iorw,iorw` (surface: `$fence`) | Orders descriptor writes in RAM before MMIO register kick |
| Bare-metal hardware watchdog kick & panic trap | **Sync Gate (Backend-Necessary)** | Watchdog MMIO write + `$noexcept` | Guarantees hardware timer reset and deterministic fault capture |
| New-tenant table commit on `start` (`$vmem` attach, PKEY assign) | **Sync Gate (Backend-Necessary)** | atomic table commit | No process runs with a half-built tenant record |
| Strict durability fence of `checkpoint` | **Sync Gate (Backend-Necessary)** | `FUA`/`FLUSH` | Superblock flip is durable before `checkpoint` completes |
| Process spawn, pause, restart & IPC/RPC | **Async Call (`$async`, `$handle[T]`)** | `__pipeline__` PB-FCFE submit | Non-blocking process orchestration without stalling caller fibers |
| GPU/TPU/NPU kernel launch & DMA ring submit | **Async Call & Interrupt** | `$async` + `$intr_cycle` | Submits hardware work and resumes continuation on completion IRQ |
| Bottom-half timer (`$clock`/`$trigger`) & PMU dispatch | **Async Interrupt (`$intr_cycle`)** | `$nano_routine` drain | Delivers timer/PMU events to worker fibers without polling |
| `count(x)`, `.count`, software `clock` | **Compute** | wait-free load / add | no gate |

### Pure-Vetra Sync-Gate + Async-Hardware Control Example

```vetra
# SYNC-GATE: IRQ mask + descriptor/MMIO ordering. Everything after it is ASYNC.
# `ring_doorbell` and `device_completion` are driver-library symbols ([std-driver-library.md]); they are not engine dunders.
$async $fn:"launch_accelerator_with_mmio_gate"(u64 desc_addr, u32 device_id) -> Result[u64, ProcFailure] {
    # 1. Minimal backend-necessary sync gate: mask local IRQ + order descriptor writes before the MMIO kick
    dis-en intr;
    $fence;                              # mfence / dsb sy / fence iorw,iorw: descriptor visible before doorbell
    ring_doorbell(device_id, desc_addr); # MMIO write (device handle must be owned: ERR_PROC_HOSTED_PRIVILEGE otherwise)
    en intr;

    # 2. Everything else runs asynchronously via $async + $intr_cycle completion
    $var: u64 status <- ($await device_completion(device_id, desc_addr))?;
    $ret Ok(status);
}
```

### Failure & Stability Invariants
- **Strict Top-Half `$noexcept`**: Synchronous top-half `$intr` handlers cannot allocate, lock, or `$await`; all heavy work is deferred to bottom-half `$nano_routine` / `$micro_routine` workers.
- **OS Fairness Under Load**: Cooperative Priority Giveaway (`$state_proc_os_yielding`) throttles async submissions whenever host OS pressure rises, without touching synchronous trap gates.
- **No lost wakeups**: every `trigger`/`$intr` raised while a consumer is masked or halted is latched and delivered on `en`/wake (Section 2.4).
- **Exactly-one-owner**: a `$process` has one owner routine; control calls from other routines enqueue, they do not race.

---

# 8. REFERENCE SUPPLEMENT: PROCESS & HARDWARE CONTROL API CONTRACTS, INTERRUPT SAFETY & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md); process/timer/IRQ control symbols below live in `$std::runtime::proc` and are re-exported by `$std::process` / `$std::time` / `$std::interrupts` for their library users.

## 8.1 Cross-Language Process & Hardware Control Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`$process` / `$clock` / `$intr`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Process spawn / control | `fork` / `exec` / `posix_spawn` | `std::process` (none; OS API) | `subprocess.Popen` | `std::process::Command` | `ProcessBuilder` | `$process` + `start` / `pause` / `restart` / `checkpoint` |
| Process handle / identity | `pid_t`, `pidfd_open` | n/a | `Popen.pid` | `Child::id` | `ProcessHandle` | pidfd-class `$process` handle (no PID reuse hazard) |
| Signals & interrupts | `signal` / `sigaction` / `signalfd` | `<csignal>` | `signal` | `signal-hook` / `nix` | `sun.misc.Signal` | `$intr` / `$intr_cycle` + `en` / `dis-en` (signals become events) |
| High-res clocks & timers | `clock_gettime` / `timerfd` / `timer_create` | `std::chrono` | `time.monotonic_ns` | `std::time::Instant` | `System.nanoTime` | `$counter` / `$count` / `clock` / `trigger`, `sleep_until`, `$timeout` |
| CPU affinity / SMT | `sched_setaffinity` | `pthread_setaffinity_np` | `os.sched_setaffinity` | `core_affinity` | JNI | `@smt_affinity` + `$affinity` + `$hw_pu_map` |
| Real-time scheduling | `sched_setscheduler`, `SCHED_DEADLINE` | same | `os.sched_setscheduler` | `libc` | none | `$priority: realtime`, `@realtime` routines |
| PMU / perf counters | `perf_event_open` | same | `perf` bindings | `perf-event` | JFR | `$counter` bound to hardware PMU events (`$source <- pmu(...)`) |
| Interrupt masking | `cli`/`sti` (ring 0), `sigprocmask` (signals) | same | n/a | `cortex-m` `interrupt::free` | n/a | `dis-en intr` / `en intr` / `InterruptDisableGuard` |
| CPU sleep | `HLT`, `WFI`, `pause()` | `std::this_thread::sleep_for` | `time.sleep` | `cortex-m::asm::wfi` | `Thread.sleep` | `hlt` (park in hosted profiles) |
| Watchdogs | `/dev/watchdog` | n/a | n/a | `embedded-hal` `Watchdog` | n/a | `$counter` + `$on_zero`, hardware watchdog gate |
| Compact pointers | `uint16_t` offset | `offset_ptr` | n/a | `NonZeroU16` index | compressed oops | `$tny-ptr` (8/16-bit base-anchored `$vmem` offset) |
| Embedded RTOS timers | FreeRTOS `xTimerCreate`, Zephyr `k_timer` | n/a | n/a | RTIC monotonics | n/a | `$counter` + `$tc` timer wheel, `$baremetal` SysTick backing |
| Not provided in Vetra | `fork` without `exec`, async-signal handlers, `vfork` | `std::thread::detach` of unowned threads | GIL-dependent signal semantics | `process::abort` as flow control | `Runtime.halt`, `Thread.stop` | raw async-signal handlers, unowned detached threads, orphan zombies |

## 8.2 Process & Hardware Control API Reference & Contracts

| Symbol | Signature (Proposed) | Complexity | Thread-Safety | Memory Ownership | Exec |
| :--- | :--- | :---: | :--- | :--- | :---: |
| `proc_spawn` | `$async $fn:"proc_spawn"(ProcSpec spec) -> Result[$own $process, ProcFailure]` | `O(1)` enqueue | Thread-safe `__pipeline__` submit | Caller owns `$process` handle; reaps on `$drop` | `ASYNC` |
| `proc_pause` / `proc_resume` | `$async $fn:"proc_pause"($ref $process p) -> Result[void, ProcFailure]` | `O(1)` + quiesce | owner or enqueue | none | `ASYNC` |
| `proc_restart` | `$async $fn:"proc_restart"($mut_ref $process p, uint32 grace_ms) -> Result[void, ProcFailure]` | `O(1)` + grace | exclusive `$mut_ref` | new tenant epoch | `ASYNC` |
| `proc_wait` | `$async $fn:"proc_wait"($ref $process p) -> Result[ExitStatus, ProcFailure]` | `O(1)` | any routine | none | `ASYNC` |
| `proc_checkpoint` | `$async $fn:"proc_checkpoint"($ref $process p, str slot) -> Result[uint64, ProcFailure]` | `O(dirty_pages)` | Quiescent epoch barrier | Writes to `$boot_hot_ckpt_zone`; non-destructive | `ASYNC` + durability fence |
| `proc_resume_ckpt` | `$async $fn:"proc_resume_ckpt"($mut_ref $process p) -> Result[uint64, ProcFailure]` | `O(state)` | exclusive | new tenant, fresh `__vetragot__` epoch | `ASYNC` |
| `proc_migrate_hw` | `$async $fn:"proc_migrate_hw"($mut_ref $process p, TargetArch dst) -> Result[void, ProcFailure]` | `O(state)` | Exclusive `$mut_ref` on `$process` | Preserves invariant `$vmem` addresses across hosts | `ASYNC` |
| `proc_set_priority` | `$fn:"proc_set_priority"($mut_ref $process p, Priority c) -> Result[void, ProcFailure]` | `O(1)` syscall | exclusive | none | `ASYNC` |
| `proc_stats` | `$fn:"proc_stats"($ref $process p) -> ResourceUsage` | `O(1)` | atomic snapshot | value copy | `COMPUTE` |
| `counter_read` | `$fn:"counter_read"($ref $counter c) -> uint64` | `O(1)` | wait-free | value | `COMPUTE` |
| `counter_arm` | `$async $fn:"counter_arm"($mut_ref $counter c, TimerMode m, Duration d) -> Result[$handle[void], ProcFailure]` | `O(1)` wheel insert | exclusive owner | none | `ASYNC` (`SYNC-GATE` only for privileged MMIO/MSR arming) |
| `irq_mask` / `irq_unmask` | `$fn:"irq_mask"() -> IrqState` / `$fn:"irq_unmask"(IrqState s) -> void` | `O(1)` | per-core | none | `SYNC-GATE` (bare-metal) / `COMPUTE` (hosted virtual mask) |
| `pmu_open` | `$fn:"pmu_open"(PmuEvent ev, PmuScope scope) -> Result[$own PmuCounter, ProcFailure]` | one-time `perf_event_open` | owner | handle owns fd/MSR slot | `ASYNC` |
| `pmu_read` | `$nano_routine:"pmu_read"($ref $counter c) -> uint64` | `O(1)` (`RDPMC`/`MRS`) | Lock-free per-core | Value return; zero heap allocation | `COMPUTE` |
| `tny_ptr_from_offset` | `$fn:"tny_ptr_from_offset"(&ArenaBase base, usize off) -> Result[tny-ptr, ProcFailure]` | `O(1)` | pure | value | `COMPUTE` |
| `tny_ptr_deref` | `$nano_routine:"tny_ptr_deref"[T]($ref ArenaBase base, $tny-ptr off) -> Result[$ref T, ProcFailure]` | `O(1)` (`base + off`) | Safe under `$borrow_checker` | Borrows `base` lifetime; bounds-checked | `COMPUTE` |

## 8.3 Interrupt Safety, Failure Modes & Edge Cases

1. **Nested `dis-en intr` critical sections**: Maintain a per-core nesting depth counter; `en intr` only re-enables hardware interrupts when depth reaches `0`, preventing premature unlock.
2. **ISR allocation prohibition (`$noexcept`)**: Top-half `$intr` handlers MUST NOT allocate heap memory, acquire blocking mutexes, or call `$await` (enforced statically at compile time).
3. **Zombie / orphan process prevention**: Dropping `$own $process` without explicit `detach()` automatically reaps or terminates the child process and releases its `$vmem` pages.
4. **`$tny-ptr` window overflow**: Computing an offset beyond the arena's offset width (`>= 65536` slots for a 16-bit arena) raises `ERR_PROC_TINY_PTR_OUT_OF_RANGE` (`E9701`, `ProcFailure::Fault`) at compile time (when constant) or runtime trap.
5. **OS priority starvation**: If host CPU load exceeds threshold, `AsyncProcessLifecycleFSM` transitions to `$state_proc_os_yielding` so host OS daemons and SSH remain responsive.
6. **`pause` of a process holding a device lease**: the lease holder's DMA queues are drained first; if a queue cannot drain within `$pause_timeout_ms` the pause fails with `ERR_PROC_INVALID_STATE` and the process keeps running (a half-paused accelerator is never exposed).
7. **`restart` racing `checkpoint`**: the restart waits for the in-flight slot flip (a torn slot is impossible, [`memory-safety.md`](memory-safety.md) Section 10.6.2).
8. **`migrate_hw` to an ISA/accelerator the binary has no VIR for**: rejected before any state moves (`ERR_PROC_MIGRATION_TARGET_INCOMPATIBLE`).
9. **Timer source change under DVFS / VM migration**: counters with `$source: time` use the invariant monotonic source and are unaffected; `cycles`-sourced counters set `.overflow`-like `.discontinuity = true` if the TSC frequency changes (VM live migration).
10. **PID/handle reuse**: operations on a `$process` whose underlying process was reaped return the cached status or `ERR_PROC_NOT_FOUND`; they can never affect an unrelated process.
11. **Signals during `dis-en intr`**: delivery is deferred and coalesced per signal number; `SIGKILL`/`SIGSTOP` are not deferrable (they act on the process, not the routine mask).
12. **Hosted `hlt` with no wake source**: parks forever unless a timer/event is armed; the `L_HLT_NO_WAKE` lint reports it when provable.

## 8.4 Error Codes & Registry Bands

All errors of this document live in the `ENGSEC` band `E9700`-`E9899` of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) (Section 8.12): legacy fault `E9701` (struct-style, kept verbatim) and enum slot `ProcError` `E9710..E9739` (new symbolic members numbered sequentially, absolute discriminants). The library-level `ProcessError` (`E10101..E10130`) of `$std::process` is a separate enum; `$std::process` maps the overlapping conditions (`ErrBinaryNotFound` <-> `ERR_PROC_BINARY_NOT_FOUND`, `ErrSpawnFailed` <-> `ERR_PROC_SPAWN_FAILED`, `ErrInvalidAffinityMask` <-> `ERR_PROC_INVALID_AFFINITY`, `ErrResourceLimitDenied` <-> `ERR_PROC_RESOURCE_LIMIT`) with `From[ProcFailure] for ProcessError`.

```vetra
# Legacy fault set: struct-style, code kept verbatim (E9701 is a reserved legacy code of the registry).
$struct: ProcFaultCode {
    u32 code;
    str error_id;                       # always "E" + code
    str symbol;
}
$const: ProcFaultCode ERR_PROC_TINY_PTR_OUT_OF_RANGE <- ProcFaultCode { code <- 9701u, error_id <- "E9701", symbol <- "ERR_PROC_TINY_PTR_OUT_OF_RANGE" };
# E9701: tny-ptr offset beyond the arena's offset width (historical code, kept; formerly spelled ProcError::TinyPtrOutOfRange)

# New symbolic members: enum slot E9710..E9739, absolute discriminants.
@error_band("E9710..E9739")
$enum: ProcError : uint16 {
    ERR_PROC_SPAWN_FAILED = 9710,           # OS refused to create the process (errno / Win32 code in the payload log)
    ERR_PROC_BINARY_NOT_FOUND,              # 9711  $binary does not exist or is not resolvable
    ERR_PROC_PERMISSION_DENIED,             # 9712  non-executable image / insufficient privilege for the requested class
    ERR_PROC_INVALID_STATE,                 # 9713  control not valid in the current ProcState (pause of exited, ...)
    ERR_PROC_RESOURCE_LIMIT,                # 9714  rlimit / quota / spawn back-pressure / unprivileged realtime under strict_realtime
    ERR_PROC_INVALID_AFFINITY,              # 9715  $affinity names an offline or non-existent CPU
    ERR_PROC_NOT_FOUND,                     # 9716  process reaped / handle no longer resolves
    ERR_PROC_WAIT_TIMEOUT,                  # 9717  wait with deadline expired
    ERR_PROC_SIGNAL_INVALID,                # 9718  signal number/name not valid on this OS
    ERR_PROC_CHECKPOINT_UNSUPPORTED,        # 9719  process not enrolled ($ckpt_enable) or holds un-checkpointable resources
    ERR_PROC_MIGRATION_TARGET_INCOMPATIBLE, # 9720  no VIR/ISA support or tier inventory mismatch on the target
    ERR_PROC_TIMER_INVALID,                 # 9721  zero/negative period, source unavailable for this target
    ERR_PROC_IRQ_VECTOR_INVALID,            # 9722  intr(code) with an unallocated vector
    ERR_PROC_CRITICAL_SECTION_UNBALANCED,   # 9723  en/dis-en depth mismatch at routine exit
    ERR_PROC_WATCHDOG_EXPIRED,              # 9724  hardware/process watchdog fired
    ERR_PROC_HOSTED_PRIVILEGE,              # 9725  en/dis-en on an unowned device or real interrupt mask in a hosted profile
    ERR_PROC_PMU_UNAVAILABLE                # 9726  PMU event not supported / counter slot exhausted / access disabled
}

# Umbrella error of every fallible operation of this document.
$enum: ProcFailure {
    Fault(ProcFaultCode),                   # E9701
    Engine(ProcError)                       # E9710..E9726
}
```

| Code | Identifier | Stage | Trigger | Required behaviour |
| :--- | :--- | :---: | :--- | :--- |
| `E9701` | `ERR_PROC_TINY_PTR_OUT_OF_RANGE` | compile (const) / run | `$tny-ptr` offset outside the arena width | trap / compile error, never wrap |
| `E9710`-`E9726` | other `ERR_PROC_*` | run | see enum | handle completes with `Err`; supervisor policy (`$restart`) may react |

## 8.5 Pure-Vetra Worked Example: PMU-Monitored Process Checkpoint

```vetra
$struct: $state_pmu_sampling {
    uint32 proc_id;
    uint64 cycles;
}

$struct: $state_pmu_checkpointing {
    uint32 proc_id;
    uint64 ckpt_epoch;
}

$struct: $state_pmu_resumed {
    uint32 proc_id;
}

$stmac: ($name <- "pmu_ckpt_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pmu_sampling;
    $transition: ($from <- &$state_pmu_sampling, $to <- &$state_pmu_checkpointing, $guard <- (cycles >= 1000000)) {
        $current_state <- &$state_pmu_checkpointing;
    }
    $transition: ($from <- &$state_pmu_checkpointing, $to <- &$state_pmu_resumed, $guard <- (ckpt_ok == true)) {
        $current_state <- &$state_pmu_resumed;
    }
}

$async $fn:"monitor_and_checkpoint"($ref $process p, $ref $counter clk_ctr) -> Result[uint64, ProcFailure] {
    uint64 cycles = pmu_read(&clk_ctr);
    if (cycles >= 1000000) {
        uint64 epoch = ($await proc_checkpoint(&p, "periodic_slot"))?;
        $ret Ok(epoch);
    }
    $ret Ok(0);
}
```

## 8.6 Performance, Platform & Test Guidance

- **Performance notes**: Use `$nano_routine` for ISR top-halves and PMU reads (`RDPMC` on x86-64, `MRS PMCCNTR_EL0` on ARM64); anchor `$micro_frame` continuations with `$tny-ptr` inside L1-resident 64 KB slabs. Spawn cost is dominated by `execve` + image mapping (`~0.3-1 ms`); batch spawns through the waitlist rather than looping `start`.
- **Platform notes**: Linux uses `clone3`/`pidfd`/`perf_event_open`/cgroup v2 freezer; Windows uses `CreateProcess`/Job Objects/ETW; macOS uses `posix_spawn`/`proc_pidinfo`/`kperf`; bare-metal targets use direct APIC/GICv3 interrupt controllers and `WFI`/`HLT`.
- **Test & benchmark guidance**: Verify ISR `$noexcept` rules with static compiler checks; benchmark `clock` + `trigger` jitter (`< 50 ns` p99) using `$bench`; test `proc_checkpoint`/`resume_ckpt` across simulated power-loss traps.

```vetra
$bench: "clock_trigger_jitter"(iterations: 1_000_000, warmup: 10_000) {
    $counter: ($name <- "jit"; $init <- 0; $step <- 1);
    clock jit;
    black_box(count(jit));
}

$test: "tiny_ptr_out_of_range_traps_with_E9701" {
    $vmem_arena: ($name <- "small"; $base <- 0x1000; $size <- 256);        # 8-bit arena
    $var: Result[tny-ptr, ProcFailure] r <- tny_ptr_from_offset(&small, 300);
    assert_eq(r.unwrap_err(), ProcFailure::Fault(ERR_PROC_TINY_PTR_OUT_OF_RANGE));
}

$test: "pause_on_exited_process_is_invalid_state" {
    $var: $own $process p <- ($await proc_spawn(spec_for("true"))).unwrap();
    ($await proc_wait(&p)).unwrap();
    assert_eq(($await proc_pause(&p)).unwrap_err(), ProcFailure::Engine(ProcError::ERR_PROC_INVALID_STATE));
}
```

| Test area | Case | Pass condition |
| :--- | :--- | :--- |
| lifecycle | spawn / pause / resume / restart / hlt in every `ProcState` | transitions match Section 1.2.1; illegal ones return `ERR_PROC_INVALID_STATE` |
| identity | kill a reaped process id after PID wrap | `ERR_PROC_NOT_FOUND`, victim untouched |
| zombies | drop 10^5 `$process` handles under churn | zero zombies, bounded fd count |
| priority | request `realtime` unprivileged | degrades to `high` (default) or fails (`strict_realtime`) |
| counters | 8/16/32/64-bit wrap, `.overflow` | exact wrap value; flag set |
| timers | 1 kHz `sleep_until` loop for 60 s | drift `< 1 us` cumulative |
| critical sections | nested `dis-en`/`en` depth | re-enable only at depth 0 |
| tiny pointers | offsets at `0`, `max`, `max+1`, optional sentinel | exact bounds behaviour |
| PMU | unsupported event | `ERR_PROC_PMU_UNAVAILABLE`, never zero |
| checkpoint | power-loss simulator during `checkpoint` | previous or new slot restores; tamper -> `E8314` |

## 8.7 Upstream Surfaces Triaged for this Document

| Upstream | Surface | Disposition |
| :--- | :--- | :--- |
| POSIX / Linux | `fork`, `vfork`, `posix_spawn`, `exec*`, `clone3`, `wait*`, `pidfd_*`, `prctl`, `setsid`, `sched_*`, `setrlimit`, cgroups v2, namespaces, `seccomp`, Landlock | spawn/wait/pidfd/sched/rlimit/cgroup mapped (Sections 1.2-1.5); `fork`/`vfork` **not provided**; sandbox primitives deferred to the non-std sandbox library |
| POSIX signals / timers | `sigaction`, `sigprocmask`, `signalfd`, real-time signals, `timer_create`, `timerfd`, `clock_gettime` clock ids | signals -> `$intr` events (Section 1.6); timers -> Section 2 |
| Windows | `CreateProcessW`, Job Objects, `NtSuspendProcess`, console control events, ETW, waitable timers | mapped in the tables of Sections 1.2.1, 1.4, 1.6 |
| C++ | `<chrono>`, `<thread>` sleeps, `std::jthread`, `<csignal>` | `$std::time`, routines; `<csignal>` replaced by events |
| Java | `ProcessBuilder`, `ProcessHandle`, `Runtime.exec`, `ScheduledExecutorService`, shutdown hooks | Sections 1.9, 2.6; `$defer`/`$drop` replace hooks |
| Python | `subprocess`, `signal`, `os.sched_*`, `resource`, `threading.Timer`, `sched` | Section 1.9 |
| Rust | `std::process`, `nix`, `tokio::process`, `embedded-hal` `CountDown`/`Watchdog`, `cortex-m` `interrupt::free`/`asm::wfi` | Sections 1.9, 2.7, 3 |
| Hardware | TSC/LAPIC/HPET/PIT, ARM Generic Timer, RISC-V `mtime`/`Sstc`, SysTick/DWT, `HLT`/`MWAIT`/`WFI`/`WFE`, PMU events | Sections 2.5, 3.3, 6.2 |
| RTOS | FreeRTOS timers/tickless idle, Zephyr `k_timer`, RTIC | Section 2.6 (`$baremetal` backing) |

## 8.8 Cross-Links
[`execution-engine.md`](execution-engine.md) · [`memory-safety.md`](memory-safety.md) · [`debug-engine.md`](debug-engine.md) · [`../conventions/conditional,control-and-loops.md`](../conventions/conditional,control-and-loops.md) · [`../conventions/state-machines.md`](../conventions/state-machines.md) · [`../std/systems/std-process-library.md`](../std/systems/std-process-library.md) · [`../std/systems/std-interrupts-library.md`](../std/systems/std-interrupts-library.md) · [`../std/core/std-time-library.md`](../std/core/std-time-library.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Hardware control for accelerators is the worker side of the unified layer: device discovery produces a `BackendCaps` descriptor (doc 30 Section 5), thermal and power telemetry feed `thermal_headroom` and the package `power_cap` (doc 32 Section 8), device loss raises `E9903` and quarantines the device, `RESIZE_POOL` grows or shrinks streams and workers (doc 33 Section 4).

Set: [`30`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
