# VETRA EXECUTION, DEBUGGING, PROFILING & `load_from checkpoint` CLI

- **NOTE**: This specification defines **`vetra run` / `vetra exec`**, **`vetra debug`** (Time-Travel Debugging, DWARF, watchpoints, `$stmac` & `$vmem` inspection), **`vetra profile`**, and **`vetra load_from checkpoint` / `vetra checkpoint`** (Single-Slot Lossless Hypercompressed & AEAD-Encrypted Hot Checkpointing `E8314`) — implemented **100% in pure Vetra** (`vetra/cli/src/cmd_execute.vtra`, `cmd_debug.vtra`, `cmd_checkpoint_load.vtra`), aligned with [`execution-engine.md`](../engines/execution-engine.md), [`debug-engine.md`](../engines/debug-engine.md), [`memory-safety.md`](../engines/memory-safety.md), and [`std-profiler-library.md`](../std/core/std-profiler-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

---

# 1. `vetra run` / `vetra exec` — EXECUTION & `$vmem` RUNTIME CLI

```text
vetra run  <app.vtra | app_bin> [FLAGS] [-- APP_ARGS...]
vetra exec <app_bin>            [FLAGS] [-- APP_ARGS...]
```

| Execution Flag | Values / Default | Engine Behavior (`execution-engine.md`) |
| :--- | :--- | :--- |
| **`--vmem-host-ctrl`** | `singleton` (default) | Attaches to host/VPS singleton `$vetra_host_ctrl` & unified `$vmem` (`E8310`) |
| **`--clones=<auto\|N>`** | `auto` (`2^k` exponential) | Enables `vetragot` / worker auto-clone spawning & low-load despawn (`E8311`) |
| **`--coexec=<cpus,gpus,mpus>`** | `auto` | Asynchronous mixed CPU + GPU + MPU co-execution (`< 1 ns` fast-path) |
| **`--ecc=<mode>`** | `secded+crc32c` | Hardware ECC `CE`/`DUE` parity reconstruction & bit-flip scrubbing (`E8312`) |
| **`--tc-qos=<p0:p1:p2>`** | `60:25:15` | Traffic Controller `$tc` ring priority weights |
| **`--ckpt-enable`** | Boolean | Enables periodic single-slot atomic ping-pong (`Slot A <-> Slot B`) hot checkpointing in `$boot_hot_ckpt_zone` (`E8314`) |
| **`--ckpt-interval=<dur>`** | `30s` | Periodic async checkpoint rewrite cadence (plus `5–20 ms` `PWR_FAIL` `IST1`/`IST2` emergency flush, `E8313`) |
| **`--ckpt-ttl=<30m..7d>`** | `24h` | Fault-retention TTL (`30m` minimum to `7d` maximum) if task stops on error/interrupt; **immediate secure deletion on clean exit** |

---

# 2. `vetra debug` & `vetra profile` — TTD, DWARF & BIG-O PROFILING CLI

## 2.1 `vetra debug`
```text
vetra debug <app.vtra | app_bin> [FLAGS] [-- APP_ARGS...]
  --ttd                     Enable Time-Travel Debugging (reverse-step, record/replay)
  --break <fn|file:line>    Set initial breakpoint
  --watch <var|addr>        Set hardware memory watchpoint (DR0..DR3 / ARM64 watchpoint)
  --stmac-trace             Trace every `$stmac` transition and `$state_*` payload live
  --vmem-inspect            Enable live `$vmem` Tier 0..5 page & `$stackpointer` table inspection
  --deadlock-check          Monitor `$routine*` and `$chan` queues for stall cycles
  --dap                     Launch Debug Adapter Protocol (IDE) JSON-RPC server over stdio
```

### Interactive `vetra debug` REPL Commands
| REPL Command | Action |
| :--- | :--- |
| `step` / `next` / `cont` | Forward step-into, step-over, or continue |
| `rstep` / `rcont` (`--ttd`) | Reverse step or reverse continue to previous breakpoint/watchpoint |
| `stmac list` / `stmac history <id>` | Inspect live `$stmac` current `$state_*` struct and transition history |
| `vmem map` / `vmem tier <0..5>` | Dump `$vmem` tier allocations, `Origin ± Delta` dedup ratio, and ECC scrub counters |
| `routines` / `chans` | List active `$routine`/`$micro_routine`/`$nano_routine` & `$chan` backpressure |

## 2.2 `vetra profile`
```text
vetra profile <app.vtra | app_bin> [--big-o] [--vmem-heatmap] [--flamegraph=out.svg] [-- APP_ARGS...]
```
Reports CPU/GPU/MPU utilization, RAM/VRAM/CXL/ZRAM/NVMe tier residency, sub-sampling Big-O time/space complexity extrapolation, and memory-leak audit (`std-profiler-library.md`).

---

# 3. `vetra load_from checkpoint` & `vetra checkpoint` CLI (`E8314`)

Resumes interrupted/crashed executions or migrates running tasks across different hardware architectures from the single-slot lossless hypercompressed, backend-AEAD-encrypted hot checkpoint stored in `$boot_hot_ckpt_zone`.

## 3.1 `vetra load_from checkpoint` Syntax & Flags
```text
vetra load_from checkpoint <CKPT_ID | SLOT_PATH> [FLAGS] [-- NEW_APP_ARGS...]
```

| Flag | Default / Values | Behavior |
| :--- | :--- | :--- |
| **`--verify-ecc`** | `true` | Verifies AEAD tag (`AES-256-GCM` / `XChaCha20-Poly1305`) + CRC32C/SECDED parity before decompression |
| **`--target-arch=<arch>`** | `auto`, `x86_64`, `aarch64` | Enables portable cross-ISA migration (`x86_64 <-> aarch64`) via canonical VIR frame remapping |
| **`--migrate-host`** | Boolean | Rebinds `$vmem`, `$tc` rings, and `$process` descriptors to new host topology (different GPU/VRAM/RAM) |
| **`--cpu-fallback`** | Boolean | Resumes GPU/MPU tensor & kernel state transparently onto CPU AVX-512/NEON fallback if target has no GPU |
| **`--ttl-extend=<dur>`** | `30m..7d` | Extends remaining fault-retention TTL before automatic cleanup |
| **`--dry-run`** | Boolean | Decrypts header + verifies hypercompression integrity & hardware compatibility without launching execution |

## 3.2 `vetra checkpoint` Management Subcommands
```text
vetra checkpoint list    [--zone=$boot_hot_ckpt_zone] [--json]
vetra checkpoint inspect <CKPT_ID>                   # Header metadata, slot A/B epoch, TTL remaining, compression ratio
vetra checkpoint verify  <CKPT_ID>                   # Backend-key AEAD auth + lossless 4-stage decompress dry-check
vetra checkpoint prune   [--expired-only | --id=ID]  # Securely wipes expired or selected checkpoint slot
vetra checkpoint export  <CKPT_ID> -o <bundle.vckpt> # Re-wraps encrypted slot for cold/cross-host transfer
vetra checkpoint import  <bundle.vckpt>              # Validates & stages bundle into local $boot_hot_ckpt_zone
```

## 3.3 `$CheckpointLoadFSM` (`$stmac`)
```vetra
$struct: $state_ckpt_locating { $var: ckpt_id: string; $var: zone_path: string; }
$struct: $state_ckpt_authenticating { $var: slot_epoch: uint64; $var: aead_alg: string; }
$struct: $state_ckpt_decompressing { $var: compressed_bytes: uint64; $var: raw_bytes: uint64; }
$struct: $state_ckpt_remapping { $var: src_arch: string; $var: dst_arch: string; $var: cpu_fallback: bool; }
$struct: $state_ckpt_resumed { $var: task_ns_id: uint64; }
$struct: $state_ckpt_failed { $var: err_code: string; $var: reason: string; }

$stmac: $CheckpointLoadFSM {
    $states: [
        $state_ckpt_locating, $state_ckpt_authenticating, $state_ckpt_decompressing,
        $state_ckpt_remapping, $state_ckpt_resumed, $state_ckpt_failed
    ];
    $initial: $state_ckpt_locating;
    $transitions: [
        $state_ckpt_locating -> $state_ckpt_authenticating,
        $state_ckpt_authenticating -> $state_ckpt_decompressing,
        $state_ckpt_decompressing -> $state_ckpt_remapping,
        $state_ckpt_remapping -> $state_ckpt_resumed,
        $state_ckpt_locating -> $state_ckpt_failed,
        $state_ckpt_authenticating -> $state_ckpt_failed,
        $state_ckpt_decompressing -> $state_ckpt_failed,
        $state_ckpt_remapping -> $state_ckpt_failed
    ];
}
```

---

# 4. PURE-VETRA IMPLEMENTATION (`cmd_checkpoint_load.vtra`)

```vetra
$pkg: "vetra-cli";
$import: { $std::io; $std::errors; }

$fn: run_load_from(parsed: CliMatches, opts: GlobalCliOpts) -> int32 {
    $var: sub = parsed.positional(0);
    $if (sub != "checkpoint") {
        $std::io::eprintln(f"[ERR_CLI_019] Expected 'checkpoint' after load_from, got: {sub}");
        $ret 2;
    }
    $var: ckpt_id = parsed.positional(1);
    $var: target_arch = parsed.flag_or("target-arch", "auto");
    $var: cpu_fallback = parsed.has_flag("cpu-fallback");
    $var: dry_run = parsed.has_flag("dry-run");
    # 1. Locate active ping-pong Slot A/B in $boot_hot_ckpt_zone and verify TTL not expired
    # 2. Authenticate & decrypt strictly with Vetra backend engine key (AES-256-GCM / XChaCha20-Poly1305)
    # 3. Lossless 4-stage decompress (stack-pointer pre-trim -> zero-RLE -> Origin±Delta -> Zstd/FSE)
    # 4. Remap VM frames, $stmac states, $tc queues, $process descriptors & $vmem to target_arch / cpu_fallback
    # 5. Resume execution (or exit 0 if dry_run)
    $ret 0;
}
```

---

# 5. EXECUTION, DEBUG & CHECKPOINT CLI ERROR CODES (`ERR_CLI_019`–`ERR_CLI_032`)

| Error Code | Condition |
| :--- | :--- |
| `ERR_CLI_019` | Invalid `load_from` target (expected `checkpoint`) or missing `<ckpt_id>` |
| `ERR_CLI_020` | Checkpoint slot not found in `$boot_hot_ckpt_zone` or already deleted on clean finish |
| `ERR_CLI_022` | Checkpoint TTL (`30m..7d`) expired and auto-reaped |
| `ERR_CLI_024` | Backend AEAD authentication tag mismatch (tampered or non-Vetra-engine key) |
| `ERR_CLI_026` | Lossless 4-stage decompression or ECC/CRC32C parity verification failure (`E8312`/`E8314`) |
| `ERR_CLI_028` | Cross-ISA / topology migration failed without `--cpu-fallback` when GPU/MPU absent |
| `ERR_CLI_030` | `--ckpt-ttl` outside permitted `30m`..`7d` bounds |
| `ERR_CLI_032` | `vetra debug --ttd` trace ring buffer unavailable on `--profile=$baremetal` |

```vetra
$export: {
    run_exec, run_debug, run_profile, run_load_from, run_checkpoint_mgmt,
    $CheckpointLoadFSM, $state_ckpt_locating, $state_ckpt_authenticating,
    $state_ckpt_decompressing, $state_ckpt_remapping, $state_ckpt_resumed, $state_ckpt_failed
}
```


---

# 6. SUPPLEMENTAL REFERENCE: EXECUTION, DEBUG, PROFILE & CHECKPOINT

## 6.1 `vetra run` vs `vetra exec`
| Aspect | `vetra run` | `vetra exec` |
| :--- | :--- | :--- |
| Input | `.vtra` source (JIT/AOT-on-demand) or built binary | Prebuilt binary only |
| Compile step | Implicit `vetra build --profile=$dev` unless a binary is given | None |
| Analogue | `python script.py`, `cargo run`, `java Main.java` | `./a.out`, `java -jar` |
| Exit status | Forwarded from `$main` (see [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) §5.3) | Same |

## 6.2 Debugger Capability Matrix (vs. gdb / lldb / pdb / rust-gdb / jdb)
| Capability | `vetra debug` | gdb/lldb | pdb | jdb |
| :--- | :--- | :--- | :--- | :--- |
| Forward step / next / continue | `step` / `next` / `cont` | yes | yes | yes |
| Reverse execution | `rstep` / `rcont` with `--ttd` | `rr` / `reverse-step` | no | no |
| Hardware watchpoints | `--watch` (DR0..DR3 / ARM64) | yes | no | field watch |
| State-machine introspection | `stmac list` / `stmac history <id>` | — | — | — |
| Unified memory inspection | `vmem map` / `vmem tier <0..5>` | `info proc mappings` | — | `heap` tools |
| IDE protocol | `--dap` | MI / DAP adapters | DAP via debugpy | JDWP |

- Breakpoints accept `<fn>` or `<file>:<line>`; multiple `--break` flags may be given.
- `--ttd` requires the `__dbg_ttd__` trace ring; on `--profile=$baremetal` it fails with `ERR_CLI_032`.

## 6.3 Profiling Output Contract
| Flag | Output | Stream |
| :--- | :--- | :--- |
| `--big-o` | Fitted time/space complexity class per `$fn` | `stdout` |
| `--vmem-heatmap` | Tier 0..5 residency over time | `stdout` (text) |
| `--flamegraph=out.svg` | Folded-stack SVG | file |
- Profiling never changes program semantics; when `--profile=$release` inlining hides frames, profile data is attributed to the outermost non-inlined `$fn`.

## 6.4 Checkpoint Command Quick Reference
| Subcommand | Effect | Error Codes |
| :--- | :--- | :--- |
| `vetra checkpoint list` | Enumerate live slots and TTL remaining | `ERR_CLI_020` |
| `vetra checkpoint inspect <id>` | Show header metadata (never plaintext state) | `ERR_CLI_019`, `ERR_CLI_020` |
| `vetra checkpoint verify <id>` | AEAD + ECC/CRC32C verification | `ERR_CLI_024`, `ERR_CLI_026` |
| `vetra checkpoint prune` | Reap TTL-expired slots | `ERR_CLI_022` |
| `vetra checkpoint export` / `import` | Move sealed checkpoints across hosts | `ERR_CLI_028` |

- Clean exit securely deletes the slot immediately; a fault retains it for the `--ckpt-ttl` window (`30m`–`7d`).
- **Reserved Checkpoint/Debug CLI Error Slots (`GAP-CLI-03`)**: Error codes `ERR_CLI_021`, `ERR_CLI_023`, `ERR_CLI_025`, `ERR_CLI_027`, `ERR_CLI_029`, and `ERR_CLI_031` are explicitly **`RESERVED`** by the Vetra registrar for future checkpoint/TTD diagnostics and MUST NOT be assigned to unrelated CLI subcommands.

## 6.5 Test & Benchmark Guidance
- `vetra test --vmem-ecc-inject --ckpt-roundtrip` must: start an app with `--ckpt-enable`, kill it, run `vetra load_from checkpoint`, and assert identical logical `$vmem` addresses.
- Benchmark `vetra debug --ttd` overhead with `vetra bench --iters=1000 --baseline=main`; regressions beyond the baseline threshold exit `4`.
- Debug sessions under `--dap` must emit only DAP JSON-RPC on `stdout`; all other text goes to `stderr`.

## 6.6 Platform Notes
- Hardware watchpoints are limited to 4 concurrent on x86-64 (DR0..DR3); extra `--watch` flags fall back to software single-stepping and are marked `slow` in the REPL.
- GPU/MPU co-execution flags (`--coexec`) on hosts without such devices degrade to `cpus` only unless `--strict` semantics are requested by the profile.
