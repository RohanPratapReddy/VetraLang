# VETRA x86-64 PHASE-0 CONVERSION TABLE, GROUP E: `std/systems`, `net`, `db`, `crypto`, `science`, `backend`, `devtools`, `graphics-flow`, `graphs` (53 SPECIFICATIONS)

- **NOTE**: This file is group E of the x86-64-only phase-0 conversion tables ([`0-index.md`](0-index.md), language-level companion [`1-seed-contract.md`](1-seed-contract.md)). Each of the 53 documents under [`../../std/systems/`](../../std/systems/std-kernel-library.md) (10), [`../../std/net/`](../../std/net/std-net-library.md) (4), [`../../std/db/`](../../std/db/std-db-library.md) (5), [`../../std/crypto/`](../../std/crypto/std-crypto-library.md) (9), [`../../std/science/`](../../std/science/std-science-library.md) (7), [`../../std/backend/`](../../std/backend/std-backend-library.md) (6), [`../../std/devtools/`](../../std/devtools/std-devtools-library.md) (7), [`../../std/graphics-flow/`](../../std/graphics-flow/std-graphics-library.md) (2) and [`../../std/graphs/`](../../std/graphs/std-graph-tree-library.md) (3) gets one row saying how it is brought up on x86-64 from the phase-0 assembly seed. It is deeper than, and replaces for x86-64, the multi-arch tables [`../vetra-bootstrap-tables-std-sys-net-db-sci.md`](../vetra-bootstrap-tables-std-sys-net-db-sci.md) and [`../vetra-bootstrap-tables-std-backend-dev-graph.md`](../vetra-bootstrap-tables-std-backend-dev-graph.md); no non-x86 column is carried over.
- **NOTE (phase 0)**: "Phase 0" is the Stage-0 host compiler in x86-64 assembly (`vetra/bootstrap/primitive/primitive_x86_64.*`) plus the `Vetra-0` subset it compiles ([`../vetra-asm-self-hosting-bootstrap.md`](../vetra-asm-self-hosting-bootstrap.md) sections 3, 15, 16; register roles, syscalls and emitters in [`../vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md)). **None of the 52 libraries exists before Stage 2.** The seed provides only the six `$sys_*` intrinsics (`syscall`), `exit_group`, integer arithmetic, and (for Stage 1) FNV-1a and SHA-256; every other row therefore gives the minimal x86-64 primitive that the first use of the library needs.
- **NOTE (execution class)**: Stage 0 and Stage 1 are seed-synchronous. From Stage 2 the only `SYNC-GATE`s are the bounded O(1)-class commits of the Non-Blocking Contract ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) section 15.8, [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) section 18.8): ISR acknowledge, `lock cmpxchg`/`cmpxchg16b` slot or pointer commits, a TLB/W^X commit, `mfence` MMIO barriers, constant-time zeroization, and a strict durability fence. Everything else is `ASYNC` (returns `$handle`) or `COMPUTE`.
- **NOTE (determinism)**: floating-point paths of the science, graphics and dataframe rows run under MXCSR `0x1F80` with no FTZ/DAZ, no mul+add contraction to FMA unless a program calls `fma`, no `rcpps`/`rsqrtps`, no x87 transcendentals, and reductions in the canonical tree order of the specs; this is what makes the SSE2, AVX2 and AVX-512 paths bit-identical and the Stage-2 == Stage-3 `sha256` gate meaningful (master doc 6.1).
- **NOTE**: conventions follow the `$xxx` standard; this file contains no `vetra` fences. Assembly is in `asm` fences (Intel syntax, assemble with `as --64` after `.intel_syntax noprefix`). Licence: Apache-2.0.

## Table of Contents
1. [Scope, legend and reused error enums](#1-scope-legend-and-reused-error-enums)
2. [Seed subset and lowering order](#2-seed-subset-and-lowering-order)
3. [The conversion tables](#3-the-conversion-tables)
4. [CPUID and OS-state gates used by this group](#4-cpuid-and-os-state-gates-used-by-this-group)
5. [x86-64 facts behind the columns](#5-x86-64-facts-behind-the-columns)
6. [Seed snippets](#6-seed-snippets)
7. [Gap list, verify cells and inconsistencies](#7-gap-list-verify-cells-and-inconsistencies)
8. [Coverage check](#8-coverage-check)

# 1. Scope, legend and reused error enums

- **Row identity**: rows are numbered 1-53 in the order systems (1-9, plus the addendum row 53 of 3.10), net (10-13), db (14-18), crypto (19-27), science (28-34), backend (35-40), devtools (41-47), graphics-flow (48-49), graphs (50-52). Cross-references inside cells ("row 21", "block `ghash_mul`") use these numbers and the block names of section 6.
- **Syscall numbers** are the native x86-64 Linux numbers (`arch/x86/entry/syscalls/syscall_64.tbl`, arch doc 2.1.1); the register order is `RAX = number`, `RDI, RSI, RDX, R10, R8, R9` for arguments, `RCX` and `R11` clobbered, failure as `-errno` in `[-4095, -1]`. Windows and macOS lowerings are out of scope for this file (see the arch doc, sections 3.2 and 2.1.1).
- **Execution class legend**: `SYNC-GATE` = bounded O(1) commit (the cell states the instruction and why it cannot loop); `ASYNC` = returns `$handle[T]`, completes through `$intr`/`$intr_cycle`; `COMPUTE` = pure bounded CPU work that never parks (long loops `$yield` cooperatively); seed-synchronous = Stage 0/1 only.
- **"Verify against" cells**: a cell that says "verify" is also listed in section 7; no encoding in this file is guessed (mnemonic forms were assembled with GNU `as` and the byte forms quoted in section 5 were read back with `objdump`).

Error enums reused, none invented (each row keeps the enum of its own spec): systems `KernelError`, `FirmwareError`, `DriverError`, `BusError`, `InterruptExtError`, `ProcessError`, `DaemonError`, `SimdError`, `EngineError`; net `NetError`/`QuicError`/`DpdkError`, `HttpClientError`, `NetAutoError`, `BrowserCrawlError`; db `DataFrameError`/`DataFrameIoError`, `DbErrorKind`, `NoSqlErrorKind`, `OrmErrorKind`; crypto `CryptoError`/`CryptoEnclaveError`, `CipherError`, `HashKdfError`, `MathRngError`, `DhEccError`, `PqProtoError`, `X509PkiError`, `FheError`/`MpcError`, `TlsError`/`SslErrorKind`; science `ScienceSimError`, `PowerSystemsError`, `ElectrodynamicsError`, `MechanicsError`, `OpticsError`, `QuantumPhysicsError`, `ThermodynamicsError`; backend `BackendError`, `ApiError`, `FullstackError`, `OrmAuthError`, `DesktopError`, `WorkersError`; devtools `DevtoolsError`, `CliError`, `DevtoolsFirmwareError`, `DevtoolsGuiError`, `SysdevError`, `TuiError`, `WebuiError`; graphics `DispError`, `GraphicsError`; graphs `GraphStoreError`, `GraphAlgoError`, `TreeContainerError`. Bootstrap-level failures of the seed keep `ERR_BOOT_001`..`ERR_BOOT_016` (master doc 7); for example a failed arena `mmap` is `ERR_BOOT_002` and a Stage-2/Stage-3 SHA-256 mismatch is `ERR_BOOT_012`.

# 2. Seed subset and lowering order

**Which rows Stage 0/1 need.** Stage 0 (assembly) needs none of the 53 documents. Stage 1 (`bootstrap_compiler.vtra`, written in `Vetra-0`) needs only the following slices of group E, all of which are already inside the seed contract: row 6 (`$sys_exit` / `exit_group` 231), row 5 (the divisor pre-test that replaces a `#DE` handler, arch doc 2.2.3 and 9.2 item 8), row 8 (scalar `int64` only, no vectors, master doc 2.2) and row 21 (the Stage-1 `$std::hash` SHA-256, block `sha256_compress`, plus FNV-1a of arch doc 2.2.5). Everything else is first lowered by the Stage-2 compiler.

**Lowering order for Stage 2 and later (topological).** A row is lowered after the rows it needs; parent packages come before their members (the specs state the member relation: `std-crypto` 8-file package, `std-db` members #113-#116, `std-science` members #2-#7, `std-backend`, `std-devtools`, `std-graph-tree`).

| Step | Rows | What is built | Needs (cited dependency) |
| :-: | :--- | :--- | :--- |
| L0 | none of group E | the six `$sys_*` intrinsics and the `exit_group` epilogue ([`1-seed-contract.md`](1-seed-contract.md) section B, arch doc 2.1) | Stage 0 only |
| L1 | 6 (exit subset), 5 (divisor pre-test), 8 (scalar only), 21 (SHA-256 seed) | what `bootstrap_compiler.vtra` uses: `$sys_exit`, pre-tested `//` and `%`, `int64` ALU, FNV-1a and SHA-256 from the Stage-1 `$std::hash` (block `sha256_compress`) | master doc 15 (Vetra-0), core table row for `std-hash-library.md` |
| L2 | 19 (probe), 8 (`os_enabled`) | `x86_probe_e` feature mask with `XGETBV` gating | `cpuid`, `xgetbv`; needed by every dispatching row |
| L3 | 1, 9 (memory part), 6, 39, 40 | `mmap`/`mprotect` W^X flips, `futex` parking, `clone3` worker threads | arch doc 2.1.1 table of Stage 1+ syscalls |
| L4 | 10 then 11, 12, 13, 35 | sockets and the reactor (io_uring with epoll fallback), then clients and servers | `std-net-library.md` is the base of the net and backend rows |
| L5 | 21, 20, 22, 23, 24, 25, 27, 26 | hash and MAC and KDF first (HMAC, HKDF), then ciphers, then bignum/RNG, then curves, PQ, X.509, TLS, ZK/MPC/FHE | `std-crypto-library.md` (row 19) is the parent package of rows 20-27 |
| L6 | 15 then 16, 17, 18, 14 | drivers over L4/L5, then NoSQL, ORMs, SQLAlchemy (members #114-#116 of the `std-db` package), then dataframes | `std-db-library.md` is the package root; dataframes need row 8 and the file library |
| L7 | 36, 37, 38, 39, 40 | API, fullstack, ORM/auth, desktop, workers over L4-L6 | `std-backend-library.md` (row 35) is the parent package |
| L8 | 2, 3, 4, 7 | firmware, drivers, buses, daemons (hosted first, `$baremetal` last) | rows 5, 6 and the interrupt layer |
| L9 | 28-34, 41-47, 48-49, 50-52 | science, devtools, graphics, graphs (leaf libraries, nothing in the seed depends on them) | rows 8 and 21 only |

# 3. The conversion tables

Column legend is the brief's: stage and why, phase-0 seed equivalent, Stage-2+ lowering, execution class and gate bound, determinism and verification.

## 3.1 `std/systems` (rows 1-9)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | [`std-kernel-library.md`](../../std/systems/std-kernel-library.md) (`$std::kernel`) | Stage 2. Ring-0 capability/VM/IPC services need the full type pass (`$cls`, `$stmac`); the seed is a user-mode ELF and never runs at CPL 0. | None. The only kernel interface of the seed is the six `$sys_*` intrinsics lowered to `syscall` (read 0, write 1, close 3, mmap 9, openat 257, exit_group 231; [`1-seed-contract.md`](1-seed-contract.md) section B, arch doc 2.1.1). | Hosted profile: capability tables are plain memory, `$vmem` ops are `mmap` 9 / `mprotect` 10 / `munmap` 11 / `madvise` 28, IPC rendezvous parks on `futex` 202, optional protection keys `pkey_alloc` 330 + `pkey_mprotect` 329 (CPUID.7.0:ECX[3] PKU and ECX[4] OSPKE). `$baremetal` profile: `mov cr3`, `invlpg`/`invpcid` (CPUID.7.0:EBX[10]), PCID (CPUID.1:ECX[17]), `wrmsr` of `IA32_STAR` 0xC0000081 / `IA32_LSTAR` 0xC0000082 / `IA32_FMASK` 0xC0000084, `swapgs`, `syscall`/`sysret`, CDT slot commit with `lock cmpxchg16b` (16-byte aligned, `CX16`). | ASYNC for IPC call/wait and `revoke` sweep (preemptible, O(D)); SYNC-GATE only for the CDT slot commit and revoke root poisoning (one `lock cmpxchg16b` / `lock cmpxchg`, O(1), no loop, no allocation) and the TLB commit (`invlpg`/`invpcid`, one instruction). | Capability object layout, `ObjectKind` tags and `KernelError` values bit-identical; a misaligned `cmpxchg16b` must raise `#GP(0)` in the `$baremetal` test (arch doc 9.2 item 3). Check: slot-commit litmus test under two threads, CDT dump hash equal on two runs. |
| 2 | [`std-firmware-library.md`](../../std/systems/std-firmware-library.md) (`$std::firmware` (alias `$std::sys::pwr`)) | Stage 2. Table parsing is pure compute but the UEFI image and power writes need the PE32+ UEFI emitter and `$baremetal` linkage. | None. Stage 0 emits a user-mode console PE32+/ELF only (arch doc 3.1/3.2); a UEFI application needs a different PE subsystem value (10, `EFI_APPLICATION`; verify against the PE/COFF specification) and is a Stage-2 emitter target. | UEFI entry `efi_main(RCX=ImageHandle, RDX=SystemTable)` in the Microsoft x64 ABI (32-byte shadow space, arch doc 1.3), services through `call [rax+off]` function tables. ACPI: RSDP signature `RSD PTR ` (found from the EFI configuration table or by scanning 0xE0000-0xFFFFF on BIOS), XSDT 64-bit pointers, table checksum = byte sum mod 256 == 0. Power: `wbinvd`, `out dx, ax` to `PM1a_CNT` (`SLP_TYPa` and `SLP_EN`), `monitor`/`mwait` C-states (CPUID.01H:ECX[3]), P-state MSRs `IA32_PERF_CTL` 0x199 and HWP `IA32_PM_ENABLE` 0x770 / `IA32_HWP_REQUEST` 0x774. | COMPUTE for parsing (reads over firmware memory); ASYNC for waits on TPM/NVRAM/sleep; SYNC-GATE only for `HardwareWatchdog::kick`, the final `PM1a_CNT` write plus cache flush, `enter_c_state` and the P-state MSR commit: one MMIO/MSR/port access ordered by `mfence`, no loop, no allocation. | Parsed ACPI/SMBIOS structures identical for identical input bytes; checksum rule above. Check: golden RSDP/XSDT/MADT/FADT/MCFG blobs parse to the same structs; an MMIO trace of the sleep sequence matches the order of the spec section 4 table (steps 1-5). |
| 3 | [`std-driver-library.md`](../../std/systems/std-driver-library.md) (`$std::driver` (alias `$std::sys::driver`)) | Stage 2. Needs `$trait`/`$cls` driver model, `$stmac` lifecycle and MMIO bitfield codegen; the seed has no devices. | None. Seed device access is limited to `openat` 257 / `read` 0 / `write` 1 on ordinary files and pipes (01 section B). | Hosted userspace drivers: VFIO/UIO through `openat` + `ioctl` 16, BAR windows by `mmap` 9 of `/sys/bus/pci/devices/<bdf>/resource<N>` (MAP_SHARED, uncached by the kernel), port I/O only after `ioperm` 173 / `iopl` 172. MMIO accessors are plain `mov` with one access per field (no merging, no `rep movs` on registers); write-combining BARs use `movntdq`/`vmovntdq` then `sfence`; `memory_barrier` is `mfence`. x86 DMA is cache-coherent (no `clflush` needed for coherent buffers; verify against the platform notes for non-coherent root complexes). Descriptor rings use release stores (plain `mov` under TSO) before the doorbell write. | ASYNC for DMA completion and hot-plug; SYNC-GATE only for `memory_barrier` (one `mfence`) and the device-removed all-ones read trap (a load, a compare, an FSM commit), O(1). | Register bitfield accessors generated from the same table give identical masks/shifts on every build; the removed-device rule (vendor ID `0xFFFF`) is deterministic. Check: mock-BAR MMIO trace replay produces the same ordered (offset, width, value) log; `DriverError` values only. |
| 4 | [`std-bus-library.md`](../../std/systems/std-bus-library.md) (`$std::bus` (alias `$std::sys::bus`)) | Stage 2. Needs the async reactor and `$stmac` transaction FSM; the OS performs enumeration, so there is no seed need. | None (the OS owns PCIe/USB/I2C enumeration). | Hosted: I2C `/dev/i2c-N` `ioctl` 16 with `I2C_RDWR` (0x0707), SPI `/dev/spidevN.M` `SPI_IOC_MESSAGE`, UART `termios` `TCGETS` 0x5401 / `TCSETS` 0x5402, CAN as `socket(AF_CAN=29, SOCK_RAW=3, CAN_RAW=1)` (verify the `ioctl` numbers of GPIO v2 and SPI against the kernel UAPI headers). Bare-metal 16550 UART on COM1: `in al, dx` / `out dx, al` at 0x3F8..0x3FF, transmit-ready test on LSR 0x3FD bit 5. Frame CRCs (CAN CRC-15, I2C PEC CRC-8) are table or `pclmulqdq`-free software; GPIO edge interrupts arrive through the `$std::interrupts` top half (row 5). | ASYNC for every transfer (`$handle`); COMPUTE for register-level getters; SYNC-GATE only for the ISR top half plus RX slot commit (spec bound <= 1 us, one `lock cmpxchg` + one EOI) and the constant-time zeroization of secret-tagged transfer buffers (`rep stosb` + `mfence`). | Bus frames serialise bit-exactly (I2C address byte, CAN-FD DLC table, UART parity). Check: golden frame byte vectors per protocol; CRC-15 and CRC-8 KATs; loopback test over a pty pair for UART. |
| 5 | [`std-interrupts-library.md`](../../std/systems/std-interrupts-library.md) (`$std::interrupts` (alias `$std::irq`)) | Stage 2 for handlers (IDT, x2APIC, top/bottom halves). Stage 1 only needs the synchronous pre-test of divisors that avoids `#DE` (arch doc 9.2 item 8), which is already in the seed emitter. | Seed: no handler, no IDT. The `//` and `%` lowering tests the divisor before `idiv` (arch doc 2.2.3); `INT64_MIN // -1` is pre-tested too, so no signal handler exists. | Hosted: `rt_sigaction` 13 with `SA_SIGINFO` and `SA_RESTORER` (0x04000000), `sigaltstack` 131, restorer stub `mov eax, 15; syscall` (`rt_sigreturn`). `$baremetal`: 16-byte IDT gate descriptors, `lidt`, `iretq`; exception frame `SS, RSP, RFLAGS, CS, RIP [, error code]`, IST via TSS, `swapgs` on CPL change; x2APIC enable through `IA32_APIC_BASE` 0x1B bits 10 and 11 (CPUID.01H:ECX[21]), EOI by `wrmsr` to 0x80B, TSC-deadline MSR 0x6E0 (CPUID.01H:ECX[24]); idle `sti; hlt`; slot commit `lock cmpxchg` PARKED to READY. | SYNC-GATE: top half = controller EOI plus one `lock cmpxchg` slot commit, allocation-free, O(1) (arch doc 9.5 gives <50 ns for the ack, the spec gives <1 us for the whole top half). Bottom halves, `ThreadedIrqWorker` and calibration are ASYNC. | Vector numbering, gate layout and `InterruptExtError` (E8240..E8269) values fixed. Check: hosted signal-injection test (`kill`/`tgkill` 234) delivers each signal once; QEMU x86_64 IRQ replay compares the ordered completion ring (bare-metal, verify the harness in the sysdev row 45). |
| 6 | [`std-process-library.md`](../../std/systems/std-process-library.md) (`$std::process` (aliases `$std::ipc`, `$std::os`)) | Stage 1 for the exit-only subset (`$sys_exit`); Stage 2 for spawn, pipes, shared memory, affinity, signals. | `exit_group` (231) emitted by the `_start` epilogue (arch doc 2.1) and by `$sys_exit`; `execve`/`clone` are not in the seed. Stage 0 itself never forks. | `clone3` 435 (`CLONE_VM` + `CLONE_VFORK` spawn when no `pre_exec`) with `execveat` 322 or `execve` 59, `pidfd_open` 434 + `waitid` 247 (`P_PIDFD`), `pipe2` 293, `dup3` 292, `socketpair` 53, `kill` 62, `sched_setaffinity` 203, `prlimit64` 302, `prctl` 157 (`PR_SET_NAME` 15, `PR_SET_PDEATHSIG` 1), `memfd_create` 319 and `/dev/shm` `mmap` for rings; ring head/tail use plain `mov` release/acquire (TSO) on separate 64-byte lines, wake-ups by `futex` 202. Hybrid-core class from CPUID leaf 0x1A (EAX[31:24]); cache domains from leaf 4. | ASYNC for spawn/wait/send/recv (park, never spin); COMPUTE for getters and `try_send`/`try_recv` fast paths (zero syscalls); no SYNC-GATE in this library (spec section 1 table). | Exit status encoding (`status >> 8`, signal in low 7 bits) and argv/env marshalling byte-exact. Check: spawn `/bin/true` and `/bin/false` and compare statuses; SPSC ring litmus (no lost or duplicated item over 10^7 messages); exit codes map to the CLI table in the cli docs. |
| 7 | [`std-daemon-library.md`](../../std/systems/std-daemon-library.md) (`$std::daemon` (alias `$std::sys::daemon`)) | Stage 2. The seed is a foreground CLI process; supervision needs signals, sockets and the `$stmac` lifecycle. | None (foreground execution only). | `fork` 57 (or `clone` 56 with `SIGCHLD` = 17), `setsid` 112, second `fork`, `umask` 95, `chdir` 80, `dup2` 33 of `/dev/null` onto 0-2, `close_range` 436, PID file `flock` 73 with `LOCK_EX` + `LOCK_NB` (6), sd_notify as `sendto` 44 on an `AF_UNIX` `SOCK_DGRAM` socket, signals by `rt_sigprocmask` 14 + `signalfd4` 289, `prctl(PR_SET_CHILD_SUBREAPER = 36)`, privilege drop order `setgroups` 116, `setgid` 106, `setuid` 105 (then verify by trying to regain root). | ASYNC for supervision, notify, drain; COMPUTE for config; no SYNC-GATE (the spec defines none). | PID-file content and sd_notify datagram bytes (`READY=1`, `WATCHDOG=1`) exact. Check: double-fork leaves `getsid` != child pid and no controlling TTY; privilege-drop test asserts `setuid(0)` fails afterwards. |
| 8 | [`std-simd-library.md`](../../std/systems/std-simd-library.md) (`$std::simd`) | Stage 2 for vector types and dispatch. Stage 1 uses scalar 64-bit integers only (Vetra-0 has no vectors and no floats, master doc 2.2). | None. Scalar `int64` ALU lowering of [`1-seed-contract.md`](1-seed-contract.md) section A is the only arithmetic. | Baseline SSE2; gates (CPUID plus `XGETBV`): AVX2 (7.0:EBX[5], XCR0 bits 1-2), FMA3 (1:ECX[12]), AVX-512F (EBX[16], XCR0 bits 5-7), CD (EBX[28]) `vpconflictd`, BW/DQ/VL (EBX[30]/[17]/[31]), VBMI (ECX[1]), VBMI2 (ECX[6]) funnel shifts, VNNI (ECX[11]), IFMA (EBX[21]), VPOPCNTDQ (ECX[14]), BITALG (ECX[12]), GFNI (ECX[8]) `vgf2p8affineqb`, VPCLMULQDQ (ECX[10]), BMI2 `pext`/`pdep`. `vpgatherdd`/`vgatherdps` consume their mask register, scatter exists only in AVX-512F, `vpcompressd` for filters, `vzeroupper` before calls into SSE code (arch doc 1.1), `vmovntdq` + `sfence` for streaming stores. | COMPUTE for every vector operation (registers, no wait); no SYNC-GATE; large loops `$yield` at the spec granularity. | Integer lanes identical on every ISA path; float lanes are IEEE-754 round-to-nearest with no contraction of mul+add into FMA unless the program calls `fma` explicitly, reductions follow the canonical tree of the spec (independent of lane width). Check: property test scalar vs AVX2 vs AVX-512 on random data (bit equality); block `hist16_conflict` and `gather8_f32` of section 5. |
| 9 | [`std-engine-library.md`](../../std/systems/std-engine-library.md) (`$std::engine` (alias `$std::sys::engine`)) | Stage 2. Needs the interpreter/JIT tiers; the Stage-1 compile loop is an in-process synchronous loop. | The seed compiler is the "engine" of Stage 0/1: a single synchronous loop with a RW (never RWX) bump arena (arch doc 2.1); it never executes generated code. | Direct-threaded dispatch by `jmp qword ptr [table + rax*8]`; tier-2 JIT in an RW anonymous mapping then `mprotect` 10 to RX (block `jit_page_demo`), same-thread self-modifying code needs no explicit flush on x86 but cross-modifying code follows SDM Vol. 3A 8.1.3; guest memory faults through `rt_sigaction` 13 `SA_SIGINFO` (`si_addr`) over `PROT_NONE` guard pages; cycle counters from retired-instruction counts, not `rdtsc` (`lfence; rdtsc`, `rdtscp` CPUID.80000001H:EDX[27], invariant TSC CPUID.80000007H:EDX[8], `prctl(PR_SET_TSC = 26, PR_TSC_SIGSEGV = 2)` to trap `rdtsc` in replay mode). | ASYNC cooperative slices (`quantum_cycles`); SYNC-GATE only for `JitCompiler::install` (one release store or `lock cmpxchg` of the entry pointer), the W^X `mprotect` commit and the precise memory-permission trap: each O(1). | Guest-visible cycle counts and trap order are deterministic (counted, not timed); interpreter and JIT tiers must produce identical architectural state. Check: differential test interpreter vs tier-1 vs tier-2 over the same bytecode corpus, state hash equal. |

## 3.2 `std/net` (rows 10-13)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 10 | [`std-net-library.md`](../../std/net/std-net-library.md) (`$std::net`) | Stage 2. Needs the reactor, `$handle` and `$stmac` QUIC FSM; the bootstrap build is offline and uses zero sockets. | None (offline local build only). | `socket` 41, `connect` 42, `accept4` 288, `bind` 49, `listen` 50, `setsockopt` 54 (`SO_REUSEPORT` 15, `SO_ZEROCOPY` 60), `sendto` 44, `recvfrom` 45, `sendmsg` 46, `recvmsg` 47, `sendmmsg` 307, `recvmmsg` 299, `shutdown` 48; flags `SOCK_NONBLOCK` 0x800, `SOCK_CLOEXEC` 0x80000, `MSG_ZEROCOPY` 0x4000000. Reactor: `io_uring_setup` 425 / `io_uring_enter` 426 (multishot accept/recv on Linux >= 5.19, `SEND_ZC` >= 6.0) with `epoll_create1` 291 / `epoll_ctl` 233 / `epoll_wait` 232 fallback (the 12-byte packed `epoll_event`). Network byte order by `bswap` or `rol ax, 8` (`movbe`, CPUID.1:ECX[22]); Internet checksum is an `adc` chain; AF_XDP is `socket(44, ...)`. | ASYNC for every operation that can wait (completion by CQE/`epoll` readiness through `$intr`); COMPUTE for getters, `bind`, address math; no SYNC-GATE (NIC top half belongs to rows 3 and 5). | Wire bytes are network order and independent of host endianness; QUIC varints and packet numbers exact. Check: loopback echo through the io_uring backend and the epoll backend yields identical byte streams; RFC 9000 test vectors; blocks `tcp_listen_loopback`, `ep_add`, `uring_nop_roundtrip` of section 5. |
| 11 | [`std-http-client-library.md`](../../std/net/std-http-client-library.md) (`$std::http`, `$std::requests`, `$std::httpx`, `$std::urllib3`, `$std::curl_cffi`) | Stage 2. Needs net, TLS, crypto and the pool `$stmac`. | None. | Sockets as row 10; TLS as rows 27 and 19-23; HPACK/QPACK Huffman by table walk, gzip CRC-32 by `pclmulqdq` folding (the SSE4.2 `crc32` instruction is CRC-32C, not the gzip polynomial), pool counters `lock xadd`, timeouts from `clock_gettime` 228 (vDSO, `rdtsc` based), DNS over UDP port 53 through `sendto`/`recvfrom`; `curl_cffi` fingerprint mode reproduces ClientHello byte order exactly. | ASYNC for connect/TLS/send/read; the Python-shaped synchronous facades are written in awaited form (spec note); COMPUTE for header/URL/cookie logic; no SYNC-GATE. | Request serialisation (header order, casing, chunk framing) byte-exact. Check: golden HTTP/1.1 request/response transcripts, RFC 7541 HPACK vectors, RFC 7230 chunked parser corpus. |
| 12 | [`std-net-automation-library.md`](../../std/net/std-net-automation-library.md) (`$std::net::automation`, `$std::ssh`, `$std::netmiko`, `$std::napalm`, `$std::nornir`, `$std::netconf`) | Stage 2. SSH/NETCONF sessions need net + crypto + async runtime. | None. | SSH2 transport over rows 10 and 20-23 (curve25519-sha256, chacha20-poly1305, aes-gcm), serial consoles by `openat` with `O_NOCTTY` (0x100) + `ioctl` `TCGETS`/`TCSETS` + `ppoll` 271, SFTP over the SSH channel, TextFSM/Scrapli template matching is pure compute. No x86 instruction family beyond rows 20-23. | ASYNC for every socket/pipe/serial/SFTP/NETCONF operation; COMPUTE for parsers and `IpNetwork` math; `SFTPFile::fsync` is a remote durability fence, not a local SYNC-GATE. | SSH padding and nonces are random, so transcripts are byte-reproducible only with an injected RNG. Check: transcript replay against a recorded server with a fixed-seed RNG; paramiko/NETCONF RPC golden messages; IP network arithmetic KATs. |
| 13 | [`std-browser-scraping-library.md`](../../std/net/std-browser-scraping-library.md) (`$std::browser`, `$std::playwright`, `$std::selenium`, `$std::scrapy`, `$std::crawlee`) | Stage 2. Needs process spawn, sockets, WebSocket framing and the scheduler FSM. | None. | Browser children via row 6 (`clone3` 435, `execveat` 322, `pipe2` 293); DevTools protocol over TCP/WebSocket (row 36 masking, row 10 sockets); sandbox with `prctl(PR_SET_NO_NEW_PRIVS = 38)` and `seccomp` 317; HTML tokenising scans 32/64 bytes per step with `vpcmpeqb` + `vpmovmskb` + `tzcnt` (AVX2/AVX-512BW, gated as row 8). | ASYNC throughout (page loads, crawls, waits); COMPUTE for selectors/parsing; no SYNC-GATE. | Crawl frontier order is a pure function of keys and priorities. Check: replay a recorded HAR through the scheduler and compare the visited-URL sequence; selector engine vs reference corpus. |

## 3.3 `std/db` (rows 14-18)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 14 | [`std-dataframe-library.md`](../../std/db/std-dataframe-library.md) (`$std::dataframe` (alias `$std::pandas`)) | Stage 2. Needs generics, dtypes, `$vmem` tiers and file I/O; no tabular data in Stage 0/1. | None. | Column kernels use row 8 (compare to opmask `k`, `vpcompressd` filter, `vpgatherdd` take, `vpconflictd` group-by histogram, `popcnt`/`pext` over 1-bit validity bitmaps); Parquet/Arrow/Feather mapped by `mmap` 9 (`MAP_PRIVATE`) with `madvise` 28 (`MADV_SEQUENTIAL` 2, `MADV_WILLNEED` 3); strict durability `fdatasync` 75 for `to_*(fsync)`; NaN/NA semantics by `vcmppd` predicates (unordered handling explicit) under MXCSR 0x1F80 with FTZ/DAZ off. | Eager in-memory ops are COMPUTE (fan out to `$tc` workers); every reader/writer and `LazyFrame::collect` is ASYNC; the strict durability fence at the end of fsync writers is gate-adjacent only (spec 14), issued as one `fdatasync`/`IORING_OP_FSYNC` completion. | Integer/bool/string results identical on every ISA path; float aggregates use a fixed pairwise tree, never `-ffast-math`-style reassociation. Check: pandas-parity golden tables; SHA-256 of written Parquet/CSV equal across AVX2, AVX-512 and scalar builds. |
| 15 | [`std-db-library.md`](../../std/db/std-db-library.md) (`$std::db`, `$std::dbapi`, `$std::psycopg`, `$std::asyncpg`, `$std::pymysql`, `$std::oracledb`, `$std::pyodbc`, `$std::sqlite` bridge) | Stage 2. Needs net, TLS, crypto and the pool/transaction `$stmac`. | None. Seed file I/O is `openat`/`read`/`write` only (01 section B); no durable-write primitive. | Wire protocols over rows 10 and 27 (Unix sockets for local servers); SCRAM-SHA-256 = HMAC + PBKDF2 over row 21 (SHA-NI when `sha_ni`, spec section 4 platform note), integer parsing by AVX2 digit kernels; big-endian length prefixes by `bswap`. Embedded `$std::sqlite`/`$std::dbm` durability (see the file-library spec it re-exports): `openat` flags `O_DIRECT` 0x4000 and `O_DSYNC` 0x1000 for logs (buffer, length, offset multiples of 4096), `pwrite64` 18, `fdatasync` 75, `fallocate` 285, `flock` 73 / `fcntl` 72 byte-range locks; persistent-memory logs use `clwb` (CPUID.7.0:EBX[24]) or `clflushopt` (EBX[23]) then `sfence` (blocks `wal_open_direct`, `wal_commit`, `persist_range`). | ASYNC for connect/execute/commit; COMPUTE for statement building and parameter binding; no SYNC-GATE (password-buffer zeroization is the only constant-time gate and is not an API). | Protocol messages byte-exact (lengths big-endian, text encodings fixed); commit order = write then `fdatasync` then acknowledge. Check: PEP 249 conformance suite, golden protocol transcripts, SCRAM RFC 7677 vector, crash test that kills the process between `pwrite64` and `fdatasync` and verifies the log tail. |
| 16 | [`std-db-nosql-library.md`](../../std/db/std-db-nosql-library.md) (`$std::nosql` (`$std::pymongo`, `$std::redis`, `$std::cassandra`, `$std::neo4j`)) | Stage 2. Needs sockets and the retry/topology FSM. | None. | Wire encodings: BSON little-endian (`mov` loads, no swap on x86), RESP text, CQL and Bolt big-endian (`bswap`/`movbe`); Redis Cluster slot = CRC-16/XMODEM(key) mod 16384 (software table or `pclmulqdq` fold, there is no CRC-16 instruction); Cassandra Murmur3 partitioner with `imul` + `rol`; `WriteConcern.fsync`/`j` are server flags, no local barrier; TLS/auth as rows 27 and 21. | ASYNC for every socket operation; COMPUTE for BSON/RESP/CQL encoding, query builders, slot hashing; no SYNC-GATE (spec states none). | Document/field order and slot numbers fixed. Check: CRC-16/XMODEM("123456789") == 0x31C3 and slot("foo") == 12182; BSON round-trip corpus; golden RESP pipelines. |
| 17 | [`std-db-orm-library.md`](../../std/db/std-db-orm-library.md) (`$std::orm` (`$std::peewee`, `$std::tortoise`, `$std::pony`, `$std::sqlobject`)) | Stage 2. Needs classes, generics, generator-expression AST for Pony and the identity-map FSM. | None. | Pure compute above row 15: SQL text assembly by `rep movsb` (fast short moves where CPUID.7.0:EDX[4] FSRM) or vector copies, identity-map hashing with the core hash library, pool parking on `futex` 202; no instruction family of its own. | COMPUTE for model/query building, ASYNC for execution (via row 15), no SYNC-GATE (DSN password zeroization is a constant-time gate, not an API). | Generated SQL text is byte-identical for the same model (stable column and constraint order). Check: golden SQL per backend for a model corpus; `OrmErrorKind` values only. |
| 18 | [`std-db-sqlalchemy-library.md`](../../std/db/std-db-sqlalchemy-library.md) (`$std::sqlalchemy` (core, orm, asyncio), `$std::alembic`) | Stage 2. Needs expression AST, dialect compilers, unit-of-work FSM. | None. | Statement compilation is pure compute (same primitives as row 17); execution rides row 15; Alembic migration files are written with `openat`/`write`/`rename` 82 for atomic replace and `fdatasync` 75. | COMPUTE for `sa_select`/`compile`; ASYNC for `execute`/`commit`/`create_all`; no SYNC-GATE. | Compiled SQL and DDL strings byte-identical to the SQLAlchemy 2.0 reference for the dialect. Check: golden compile() corpus per dialect; migration revision files hash-stable. |

## 3.4 `std/crypto` (rows 19-27)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 19 | [`std-crypto-library.md`](../../std/crypto/std-crypto-library.md) (`$std::crypto` (package: `hw`, `ct`, `secure_mem`, `enclave`)) | Stage 2 for the package. Its SHA-256 dependency for the Stage-3 hash gate is the Stage-1 `$std::hash` function (core table), not this package. | None. The seed contains no CPUID probe; the only hash is the Stage-1 SHA-256 (block `sha256_compress` is its x86-64 form). | `HardwareCryptoCaps::detect` = `cpuid` leaves 1, 7 (sub-leaves 0 and 1) plus `xgetbv` (block `x86_probe_e`): AES-NI (1:ECX[25]), PCLMULQDQ (ECX[1]), RDRAND (ECX[30]), RDSEED (7:EBX[18]), SHA (EBX[29]), ADX/BMI2 (EBX[19]/[8]), VAES (ECX[9]), VPCLMULQDQ (ECX[10]), GFNI (ECX[8]), CET IBT (EDX[20], `endbr64`). Locked memory: `mlock` 149, `mlock2` 325, `madvise` `MADV_DONTDUMP` 16 and `MADV_WIPEONFORK` 18, `getrandom` 318. Constant-time rules: no secret-dependent branch, address or `div`/`idiv`; selects by mask (blocks `ct_select_u64`, `ct_bytes_eq`); on Intel the DOITM/DIT-style guarantee is enabled where CPUID reports it (verify against SDM Vol. 2/3 and the Intel DOITM guidance). | COMPUTE for all constant-time primitives and in-memory hashing; ASYNC for HSM/TPM/network; SYNC-GATE only for `zeroize_now`/`$secure_zero` (`rep stosb` + `mfence`, bounded by the key material size, wiped in slices of at most one page, no allocation). | Backend selection must never change output bits (portable, AES-NI, VAES give the same KAT results). Check: `force_backend` cross-check on every KAT; FIPS 140-3 power-on self-tests at provider load; constant-time audit by ctgrind-style tainted-memory run (secret bytes as uninitialised). |
| 20 | [`std-crypto-symmetric-library.md`](../../std/crypto/std-crypto-symmetric-library.md) (`$std::crypto::cipher`, `$std::crypto::fernet`) | Stage 2. Needs traits, nonce guards, `$stmac` key-lifetime FSM. | None. | AES-128/256: `aeskeygenassist`, `aesenc`/`aesenclast`, `aesdec`/`aesdeclast` with `aesimc` keys (blocks `aes128_expand_key`, `aes128_encrypt_block`); GCM = AES-CTR interleaved 4-8 blocks (`vaesenc` ymm/zmm with VAES, 16 blocks with 512-bit) plus GHASH by `pclmulqdq`/`vpclmulqdq` with aggregated reduction (block `ghash_mul`); ChaCha20 with AVX2 8 blocks / AVX-512 16 blocks (`vpshufb` rotates by 8 and 16, `vprold` otherwise), Poly1305 with `mulx`/`adcx`; XTS tweak doubling by `paddq` + `pcmpgtd` carry; POLYVAL for GCM-SIV by `pclmulqdq`. Gates: AES-NI 1:ECX[25], PCLMULQDQ ECX[1], VAES 7:ECX[9], VPCLMULQDQ ECX[10] (plus XCR0 for the wide forms). | COMPUTE (`$yield` once per 64 KiB); `*_async` twins for far-tier streams; SYNC-GATE only for round-key zeroization on drop (`rep stosb` + `mfence`). | Ciphertext and tag bit-identical across scalar, AES-NI, VAES paths; nonce policy refuses reuse. Check: FIPS-197 C.1 (`000102..0f` / `00112233..ff` gives `69c4e0d86a7b0430d8cdb78070b4c55a`, verified with `aes128_encrypt_block`), NIST GCM test case 2 for GHASH, RFC 8439, CAVP corpora. |
| 21 | [`std-crypto-hash-kdf-library.md`](../../std/crypto/std-crypto-hash-kdf-library.md) (`$std::crypto::hash`, `$std::crypto::mac`, `$std::crypto::kdf`) | Stage 2 as a library, but its SHA-256 must equal the Stage-1 `$std::hash` SHA-256 that the Stage-2 == Stage-3 gate uses (master doc 6.1, `ERR_BOOT_012`). | Stage-1 `$std::hash` seed: FNV-1a (arch doc 2.2.5) and a scalar SHA-256 compression, block `sha256_compress` (64 rounds, constants `K[t]` from the fractional parts of the cube roots of the first 64 primes, `ror` rotates, `bswap` loads). | SHA-1/SHA-256 with SHA-NI (`sha256rnds2`, `sha256msg1`, `sha256msg2`, CPUID.7.0:EBX[29], needs SSSE3 `pshufb` and SSE4.1 `pblendw`), multi-buffer AVX2; SHA-512 with AVX2/AVX-512 schedules (the SHA512/SM3/SM4 ISA extensions are CPUID.7.1:EAX bits 0-2, verify against SDM Vol. 2); Keccak-f[1600] with AVX-512 (`vpternlogq`, `vprolq`); BLAKE2/BLAKE3 with `vpshufb`/`vprord`; PBKDF2 = HMAC loop; scrypt/Argon2 with `vpmuludq`, `prefetcht0` and `MAP_POPULATE` locked memory. | COMPUTE below the cooperative-yield threshold; ASYNC for far-tier/streaming digests; SYNC-GATE only for the sponge/compression-state and Argon2/scrypt working-memory wipe. | Digest bytes are the standard. Check: SHA-256("abc") = `ba7816bf...15ad` (verified with `sha256_compress`), SHA-256("") = `e3b0c442...b855`, FIPS 180-4/202 KATs; `sha256sum` of the Stage-2 and Stage-3 binaries must match (hash gate). |
| 22 | [`std-crypto-math-rng-library.md`](../../std/crypto/std-crypto-math-rng-library.md) (`$std::crypto::math`, `$std::crypto::rng`) | Stage 2. Needs generics over `LIMBS`, `$const_time`, zeroizing types. | None. | `CtBigUint` limbs of 64 bits with `adc`/`sbb`, `mul` or `mulx` (BMI2) and the two-chain `adcx`/`adox` (ADX) for Montgomery CIOS, final conditional subtract by `cmovcc` (never a branch), Fermat inversion with a fixed addition chain; NTT (Kyber q=3329, Dilithium q=8380417) with AVX2 `vpmulhw`/`vpmullw` 16 x u16 lanes or `vpmuldq`, optional AVX-512 IFMA `vpmadd52luq`/`vpmadd52huq` (7.0:EBX[21]). RNG: `getrandom` 318, `rdrand`/`rdseed` mixed in but never the sole source (blocks `rdrand64_retry`, `rdseed64_retry`), CTR_DRBG with AES-NI, jitter entropy from `lfence; rdtsc`, `MADV_WIPEONFORK` for fork safety. | COMPUTE for all arithmetic and seeded generation; ASYNC for entropy waits and reseed; SYNC-GATE only for DRBG `uninstantiate` zeroization. | Arithmetic exact and constant time; seeded DRBG streams bit-identical. Check: CAVP DRBG KATs, Montgomery vs schoolbook cross-check on random operands, NTT forward/inverse round trip, SP 800-90B health-test cutoffs (RCT 21 for H=1.0, alpha=2^-20). |
| 23 | [`std-crypto-dh-ecc-library.md`](../../std/crypto/std-crypto-dh-ecc-library.md) (`$std::crypto::dh`, `$std::crypto::ecc`) | Stage 2. Needs field types, `$const_time` and zeroizing scalars. | None. | X25519/Ed25519 field arithmetic in radix 2^51 (5 limbs) with `mul`/`mulx` + `adcx`/`adox`, or radix 2^25.5 in AVX2; Montgomery ladder with mask-swap (xor-and-xor, as `ct_select_u64`), P-256/P-384 with BMI2+ADX, BLS12-381 pairing with 6 x 64-bit limbs, constant-time scalar multiplication with fixed windows and full-table scans by `cmov`; RFC 6979 HMAC-DRBG nonces; Ed25519 uses SHA-512 (row 21). | COMPUTE for every scalar multiplication, sign, verify, pairing; ASYNC `*_async` batches; SYNC-GATE only for scalar and ladder-state zeroization. | Public keys, signatures (deterministic Ed25519 and RFC 6979 ECDSA) bit-identical. Check: RFC 7748 X25519 vectors, RFC 8032 Ed25519 vectors, RFC 6979 A.2 vectors, Wycheproof corpora. |
| 24 | [`std-crypto-pq-protocols-library.md`](../../std/crypto/std-crypto-pq-protocols-library.md) (`$std::crypto::pq`, `$std::crypto::pki`, `$std::crypto::protocols`) | Stage 2. Needs NTT, SHAKE, hash-based signatures, handshake FSMs. | None. | ML-KEM/ML-DSA: NTT as row 22 (AVX2), SHAKE/SHA-3 via Keccak AVX2/AVX-512, SLH-DSA via SHA-256 (SHA-NI) or SHAKE; FN-DSA (Falcon) floating-point signing needs a pinned FP environment (MXCSR 0x1F80, no FTZ/DAZ, no FMA contraction; verify against the draft FIPS 206 text for the required arithmetic); RSA with `mulx` Montgomery and CRT fault check; Noise, Signal X3DH/Double Ratchet, TLS 1.3 key schedule use HKDF-SHA-256 and X25519/ChaCha20-Poly1305 (rows 20, 21, 23); age = X25519 + ChaCha20-Poly1305. | COMPUTE for every keygen/encaps/decaps/sign/verify/handshake step; ASYNC `*_async` batches; SYNC-GATE only for `$drop` zeroization of secrets and stack intermediates. | Outputs identical for identical seeds (ML-KEM/ML-DSA deterministic modes). Check: NIST ACVP/KAT for FIPS 203, 204, 205; Noise and Signal test vectors; RSA CRT fault-injection test returns an error, not a faulty signature. |
| 25 | [`std-crypto-x509-pki-library.md`](../../std/crypto/std-crypto-x509-pki-library.md) (`$std::crypto::x509`, `$std::crypto::pki`, `$std::crypto::serialization`, `$std::crypto::pkcs12`, `$std::crypto::pkcs7`) | Stage 2. Needs ASN.1 DER, signature verification, trust-store policy. | None. | DER TLV parsing and big-endian length reads with `bswap`/`movbe` (CPUID.1:ECX[22]); PEM base64 by AVX2 `vpshufb`/`vpmaddubsw` (row 8 kernel); signature verification through rows 22, 23, 24; OCSP/CRL/CT fetches use rows 10 and 11. No private-key operation here beyond serialisation, whose buffers are zeroized. | COMPUTE for parsing, encoding, signing, verification and path validation over a preloaded store; ASYNC for OCSP/CRL/AIA/CT/TSA; no SYNC-GATE (spec states none). | DER is canonical, so encode(decode(x)) == x for valid DER. Check: RFC 5280 path-validation vectors, x509-limbo corpus, OpenSSL `X509_V_ERR_*` mapping table, PKCS#12 round trip. |
| 26 | [`std-crypto-zk-mpc-fhe-library.md`](../../std/crypto/std-crypto-zk-mpc-fhe-library.md) (`$std::crypto::zk`, `$std::crypto::mpc`, `$std::crypto::fhe`) | Stage 2. Needs generic field types, MSM/NTT engines and prover pipelines. | None. | Prime-field arithmetic as row 22 (BLS12-381 Fr 4 x 64-bit, Fq 6 x 64-bit, `mulx`/`adcx`/`adox`), MSM bucket method with batched inversion, NTT over 2^32-smooth domains, AVX-512 IFMA 52-bit limbs (`vpmadd52luq`/`vpmadd52huq`) as an optional path, FHE modular multiply by Shoup/Barrett with `mulx`; MPC garbling uses fixed-key AES (`aesenc`) and bit-matrix transposes (`vpunpck*`); Keccak/Poseidon as row 21. GPU paths are non-x86 and out of scope here. | ASYNC for proving, verification of non-trivial proofs, keygen, homomorphic multiply, bootstrapping and every MPC round; COMPUTE below a few tens of microseconds; SYNC-GATE only for `$secure_zero` of witnesses/shares, `constant_time_compare` and the `__pipeline__` slot commit used by `$pl` stages (`lock cmpxchg16b`). | Proofs are deterministic for a fixed RNG seed; field and group arithmetic exact. Check: Groth16/KZG/Bulletproof verifier known-answer proofs, FHE decrypt(encrypt(m)) == m for the parameter sets, cross-check against the portable (non-IFMA) path. |
| 27 | [`std-ssl-tls-library.md`](../../std/crypto/std-ssl-tls-library.md) (`$std::ssl`, `$std::openssl`, `$std::net::tls`, `$std::certifi`) | Stage 2. Needs net, X.509, AEAD, key exchange. | None. | TLS 1.3 record layer = AEAD of row 20 (AES-GCM with AES-NI/PCLMUL, ChaCha20-Poly1305), key schedule HKDF over row 21, key shares X25519/ML-KEM hybrids (rows 23, 24), certificates via row 25; optional kernel offload `setsockopt(SOL_TCP, TCP_ULP, "tls")` then `SOL_TLS` `TLS_TX`/`TLS_RX` (verify option numbers against the kernel UAPI before use); trust store read with `openat`. Ticket keys live in locked memory and rotate by RCU-style pointer swap (`lock cmpxchg`). | ASYNC for handshake, record I/O, OCSP/CRL, trust-store load; COMPUTE for the sans-I/O state machines, record AEAD and key schedule; SYNC-GATE only for key/ticket zeroization on drop and expiry. | Record bytes identical for identical keys, nonces, and plaintext; handshake transcript identical with fixed randomness and clock. Check: RFC 8448 TLS 1.3 handshake trace vectors, record-layer KATs, downgrade-protection marker test. |

## 3.5 `std/science` (rows 28-34)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 28 | [`std-science-library.md`](../../std/science/std-science-library.md) (`$std::science` (package: `constants`, `units`, multiphysics FSM)) | Stage 2. Needs `$const` evaluation, dimensioned `Quantity` types, `$stmac` solver FSM. | None. Stage 1 has no floating point (master doc 2.2). | CODATA constants are compile-time `$const` bit patterns in `.rodata` (`movsd xmm0, [rip+k]`); dimensional exponents are integer arithmetic; Monte-Carlo uncertainty uses Philox4x32-10 (32 x 32 -> 64 `mul`, counter-based so any stream split is reproducible); scalar math is SSE2 `addsd`/`mulsd`/`divsd`/`sqrtsd` (correctly rounded), vector paths per row 8. FP policy: IEEE-754 round-to-nearest, MXCSR 0x1F80 (FTZ/DAZ off, arch doc 1.1), no mul+add to FMA contraction, no `rcpps`/`rsqrtps` (results differ between vendors), no x87 transcendentals (`fsin` etc. vary by CPU); transcendental functions are Vetra polynomial kernels with fixed coefficients. | COMPUTE for constants, units, Buckingham-Pi, GUM propagation; ASYNC actors for multiphysics and Monte-Carlo above 2^16 samples; one SYNC-GATE: the `$stmac` active-state pointer commit, a single `lock cmpxchg` on an 8-byte aligned pointer, O(1). | Constants bit-identical on x86-64 and ARM64; seeded streams reproducible. Check: SHA-256 of the emitted constants section equal on both ISAs; GUM propagation golden values; Philox known-answer vector from the Random123 paper (verify the counter/key values against the reference). |
| 29 | [`std-science-electrical-powersystems-library.md`](../../std/science/std-science-electrical-powersystems-library.md) (`$std::science::circuits`, `machines`, `powersystems`) | Stage 2. Needs complex types, sparse linear algebra, ODE solvers. | None. | Complex arithmetic on interleaved (re, im) doubles: `vmovddup` + `vpermilpd` + `vaddsubpd` (SSE3/AVX) so no FMA contraction is implied; Newton-Raphson AC load flow on CSR Jacobians with `vgatherqpd` for `x[col[e]]` (AVX2, with software `prefetcht0` ahead); Fortescue 3 x 3 complex transforms unrolled; IEEE-754 round-to-nearest, MXCSR 0x1F80 (FTZ/DAZ off, arch doc 1.1), no mul+add to FMA contraction, no `rcpps`/`rsqrtps` (results differ between vendors), no x87 transcendentals (`fsin` etc. vary by CPU); transcendental functions are Vetra polynomial kernels with fixed coefficients. | COMPUTE for closed forms and small solves; ASYNC `*_async` for large load-flow/stability runs; no SYNC-GATE (spec states none). | Scalar SSE2 path defines the golden bits; vector paths must reproduce them with the canonical reduction order. Check: IEEE 14/30-bus load-flow mismatch below the spec tolerance and identical iteration counts on both ISAs; symmetrical-component round trip. |
| 30 | [`std-science-electrodynamics-library.md`](../../std/science/std-science-electrodynamics-library.md) (`$std::science::electrodynamics`) | Stage 2. Needs vector-calculus operators and the FDTD `$pl` pipeline. | None. | Yee-lattice FDTD: unaligned `vmovupd` stencil loads, separate `vmulpd`/`vaddpd` (no `vfmadd` unless the build opts in), non-temporal `vmovntpd` + `sfence` for grids larger than the last-level cache, `prefetcht0`/`prefetchw` ahead of the sweep, `MAP_HUGETLB` or `madvise` `MADV_HUGEPAGE` 14 for the grids, first-touch NUMA placement; IEEE-754 round-to-nearest, MXCSR 0x1F80 (FTZ/DAZ off, arch doc 1.1), no mul+add to FMA contraction, no `rcpps`/`rsqrtps` (results differ between vendors), no x87 transcendentals (`fsin` etc. vary by CPU); transcendental functions are Vetra polynomial kernels with fixed coefficients. | COMPUTE for closed-form fields; ASYNC for grids >= 2^20 cells (`$pl` with `SIME`, serial pipelining); no SYNC-GATE. | The Yee update is pointwise on old values, so any tiling or thread order gives identical bits. Check: golden field energy after N steps, plane-wave dispersion error, tile-order independence test (hash of the grid for 1, 4, 16 tiles). |
| 31 | [`std-science-mechanics-kinematics-library.md`](../../std/science/std-science-mechanics-kinematics-library.md) (`$std::science::kinematics`, `rotational`, `lagrangian`, `mechanics::continuum`) | Stage 2. Needs matrix types, ODE integrators, quaternion math. | None. | RNEA/CRBA/ABA on 6 x 6 blocks with AVX2 `vmulpd`/`vaddpd`; quaternion normalisation with correctly rounded `sqrtsd`/`vsqrtpd` and a real `divsd` (not `rsqrtps`); symplectic fixed-step integrators; Lambert/Kepler root finding with fixed iteration counts; IEEE-754 round-to-nearest, MXCSR 0x1F80 (FTZ/DAZ off, arch doc 1.1), no mul+add to FMA contraction, no `rcpps`/`rsqrtps` (results differ between vendors), no x87 transcendentals (`fsin` etc. vary by CPU); transcendental functions are Vetra polynomial kernels with fixed coefficients. | COMPUTE for closed forms and single steps; ASYNC `*_async` for multi-step solvers; no SYNC-GATE. | Fixed-step results bit-reproducible; adaptive solvers use ISA-independent step control. Check: Kepler orbit energy drift golden, rigid-body energy/momentum conservation bound, RNEA vs CRBA cross-check on random chains. |
| 32 | [`std-science-optics-library.md`](../../std/science/std-science-optics-library.md) (`$std::science::optics`) | Stage 2. Needs complex matrices, FFT and ray/path routines. | None. | ABCD/Jones/Mueller 2 x 2 complex products unrolled; transfer-matrix thin films; angular-spectrum propagation through `$std::transforms` FFT2D with radix-4 butterflies (`vaddsubpd` complex multiply) and twiddle tables generated at build time (never `sincos` at run time); Zernike evaluation by fixed recurrences; IEEE-754 round-to-nearest, MXCSR 0x1F80 (FTZ/DAZ off, arch doc 1.1), no mul+add to FMA contraction, no `rcpps`/`rsqrtps` (results differ between vendors), no x87 transcendentals (`fsin` etc. vary by CPU); transcendental functions are Vetra polynomial kernels with fixed coefficients. | COMPUTE for closed-form optics; ASYNC for grid propagation; no SYNC-GATE (the `$stmac` state commit is a single `lock cmpxchg` in the spec table). | Twiddle tables and FFT order fixed, so propagation output is bit-identical across ISAs. Check: Gaussian-beam analytic waist/curvature, Fresnel coefficient identities, FFT round-trip bound, golden propagated field hash. |
| 33 | [`std-science-quantum-library.md`](../../std/science/std-science-quantum-library.md) (`$std::science::quantum`) | Stage 2. Needs complex tensors, ODE/FFT solvers, VQE loops. | None. | State-vector gate application on pairs separated by stride 2^k: AVX2/AVX-512 loads, `vpermpd`/`vpermt2pd` shuffles, complex multiply-add by `vaddsubpd` forms (no FMA contraction by default); Kronecker products and Lindblad ODE steps as dense/sparse complex kernels; VQE/QAOA sampling with Philox4x32-10; IEEE-754 round-to-nearest, MXCSR 0x1F80 (FTZ/DAZ off, arch doc 1.1), no mul+add to FMA contraction, no `rcpps`/`rsqrtps` (results differ between vendors), no x87 transcendentals (`fsin` etc. vary by CPU); transcendental functions are Vetra polynomial kernels with fixed coefficients. | COMPUTE for operator algebra and small evolutions; ASYNC for grid solvers (`solve_tise_1d`, split-step TDSE, Lindblad) and variational loops; no SYNC-GATE. | Gate sequence applied in program order gives identical amplitudes on every ISA path. Check: Bell/GHZ amplitudes and unit norm within 1 ulp, hydrogen energy levels, Pauli algebra identities, seeded VQE energy equality across runs. |
| 34 | [`std-science-thermodynamics-library.md`](../../std/science/std-science-thermodynamics-library.md) (`$std::science::thermodynamics`, `statmech`) | Stage 2. Needs property tables, polynomial evaluators, iterative solvers. | None. | IAPWS-IF97 region polynomials by Horner/Estrin evaluation with a fixed order (`mulsd`, `addsd`, no contraction), table lookups by integer index, flash/chemical-equilibrium Newton iterations with fixed convergence tests, partition functions by pairwise-sum trees; IEEE-754 round-to-nearest, MXCSR 0x1F80 (FTZ/DAZ off, arch doc 1.1), no mul+add to FMA contraction, no `rcpps`/`rsqrtps` (results differ between vendors), no x87 transcendentals (`fsin` etc. vary by CPU); transcendental functions are Vetra polynomial kernels with fixed coefficients. | COMPUTE (every function is pure-local unless section 9.1 marks `*_async`); ASYNC twins for flash, equilibrium, PDE stepping, Monte-Carlo; never a SYNC-GATE. | Same bits for the same inputs on every ISA. Check: IAPWS-IF97 verification tables for regions 1-5 to the published digits, ideal-gas and Carnot identities, mass/energy balance closure of the cycle pipeline. |

## 3.6 `std/backend` (rows 35-40)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 35 | [`std-backend-library.md`](../../std/backend/std-backend-library.md) (`$std::backend` (package: `http`, `middleware`, `di`)) | Stage 2. Needs net, TLS, async runtime, DI container. | None (CLI compiler only). | Per-core acceptors with `SO_REUSEPORT` 15 and `accept4` 288 (block `tcp_listen_loopback`), io_uring multishot accept/recv and `IORING_OP_SEND_ZC`, `sendfile` 40 or `splice` 275 for static files, `TCP_NODELAY`/`TCP_CORK`/`TCP_DEFER_ACCEPT`, kTLS as row 27; request-line and header scanning with `vpcmpeqb` + `vpmovmskb` + `tzcnt`; token-bucket limiter by `lock xadd`/`lock cmpxchg`; deadlines from `clock_gettime` 228 (vDSO). | ASYNC for listening, accept, read, write, shutdown; COMPUTE for routing, middleware ordering, DI resolution; no SYNC-GATE (the lifecycle `$stmac` commit is a single `lock cmpxchg`). | Response bytes (status line, header order, chunk framing) deterministic. Check: golden request/response transcripts, `413`/`429`/`503` behaviour matrix of spec section 10, path-traversal corpus for the sendfile handler. |
| 36 | [`std-backend-api-library.md`](../../std/backend/std-backend-api-library.md) (`$std::backend::api`) | Stage 2. Needs schemas, router, OpenAPI/GraphQL/gRPC engines, HMAC. | None. | JSON structural scan with AVX2/AVX-512 (nibble classification by `vpshufb`, `vpmovmskb`, quote-region prefix XOR by `pclmulqdq` against all-ones); radix-trie routing by byte compares; webhook HMAC-SHA-256 and constant-time compare (rows 21, 19); WebSocket frame masking by `vpxor` with the replicated 4-byte key and the handshake SHA-1 (`sha1rnds4`, SHA-NI); gRPC HPACK as row 11. | ASYNC for anything that waits; COMPUTE for extraction, validation, routing, OpenAPI generation; SYNC-GATE only inside the crypto primitive (constant-time compare). | JSON number and string handling exact per RFC 8259; OpenAPI document key order fixed. Check: RFC 6455 section 1.3 handshake (key `dGhlIHNhbXBsZSBub25jZQ==` gives accept `s3pPLMBiTxaQ9kYGzzhZRbK+xOo=`), JSON parsing corpus, golden OpenAPI output. |
| 37 | [`std-backend-fullstack-library.md`](../../std/backend/std-backend-fullstack-library.md) (`$std::backend::fullstack`) | Stage 2. Needs router conventions, RSC flight encoder, SSR renderer, caches. | None. | HTML assembly by `rep movsb`/vector copies into one buffer written with `writev` 20 or `sendfile`; HTML escaping by `vpcmpeqb` against the five special characters + `vpmovmskb` + `tzcnt`; chunked streaming with hexadecimal length prefix; ISR/PPR caches keyed by SHA-256/BLAKE3; Server Action IDs signed with HMAC (rows 21, 19); image decode kernels from row 8. | ASYNC for route scanning, rendering to a stream, cache fill; COMPUTE for manifest math and escaping; no SYNC-GATE. | Rendered HTML and flight chunks byte-identical for identical props and cache state. Check: golden SSR snapshots, escaping KATs (`<>&"'`), flight chunk framing corpus. |
| 38 | [`std-backend-orm-auth-library.md`](../../std/backend/std-backend-orm-auth-library.md) (`$std::backend::orm`, `$std::backend::auth`, `$std::backend::admin`) | Stage 2. Needs model derive, QuerySet AST, migrations FSM, password hashing, sessions. | None. | Argon2id (row 21) with the memory matrix in `mlock`-ed memory (`mlock` 149 or `MAP_LOCKED` 0x2000); JWT EdDSA/ES256/RS256 verify via rows 22-24 (AVX2/IFMA bignum on x86-64); TOTP HMAC-SHA-1; write-ahead admin audit made durable before the mutation (`fdatasync` 75, or `IORING_OP_FSYNC` opcode 3 with `IORING_FSYNC_DATASYNC`); constant-time token compare (block `ct_bytes_eq`). | ASYNC for DB, JWKS, sessions, audit; password hashing runs on the CPU pool; SYNC-GATE only for the constant-time compare, buffer zeroization and the audit durability fence (completion commit O(1); the fsync itself is submitted asynchronously). | Password hash strings and JWT bytes standard. Check: RFC 9106 Argon2 vectors, RFC 7519/8037 JWT vectors, RFC 6238 TOTP vectors, crash test that the audit row exists whenever the mutation exists. |
| 39 | [`std-backend-desktop-library.md`](../../std/backend/std-backend-desktop-library.md) (`$std::backend::desktop`) | Stage 2. Needs webview bridge, OS integration, sync, updater. | None. | Shared-memory IPC channel: `openat` on `/dev/shm`, `ftruncate` 77, `mmap` 9 `MAP_SHARED`, lock-free SPSC ring with head/tail on separate 64-byte lines, plain `mov` release/acquire (TSO) and `futex` 202 wake on empty/full; single-instance by `flock` 73 or an abstract Unix socket; local encrypted storage with row 20, signed updater manifests verified with Ed25519 (row 23), OS keyring over a Unix-domain socket (`sendmsg` 46 with `SCM_RIGHTS` for fd passing). | ASYNC for webview, keyring, network, updater; COMPUTE for `SharedMemIpcChannel::create` and capability ACL checks; no SYNC-GATE. | IPC frames and manifest bytes deterministic; signature check exact. Check: ring stress test with a TSO litmus checker (no torn or reordered frame), Ed25519 vectors, ACL deny-by-default corpus. |
| 40 | [`std-backend-workers-library.md`](../../std/backend/std-backend-workers-library.md) (`$std::backend::workers`) | Stage 2. Needs brokers, canvases, durable workflows, cron, outbox. | None. | In-memory broker = bounded lock-free MPMC rings: slot claim by `lock cmpxchg`, atomic dequeue commit = the `__pipeline__` slot commit `lock cmpxchg16b` (16-byte aligned, `CX16`, arch doc 9.1); cron/timers by `timerfd_create` 283 + `timerfd_settime` 286 or `clock_nanosleep` 230; outbox/workflow journal durability by `IORING_OP_FSYNC` (opcode 3, `IORING_FSYNC_DATASYNC`) or `fdatasync` 75 on a blocking-pool thread; BM25 postings by `mmap` 9 read-only; singleflight by `lock cmpxchg`. | ASYNC everywhere that waits; COMPUTE for backoff math and BM25 scoring; SYNC-GATE only for credential zeroization, the InMemory lease/dequeue commit (one `lock cmpxchg16b`) and the durability-fence completion commit (O(1)). | Task ordering within a lane is FIFO and a lease is granted once. Check: exactly-once-in-process test under 8 consumer threads, crash-before-fsync recovery test, golden backoff schedule. |

## 3.7 `std/devtools` (rows 41-47)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 41 | [`std-devtools-library.md`](../../std/devtools/std-devtools-library.md) (`$std::devtools` (package: `core`, build graph, LSP bridge, telemetry)) | Stage 2. Host tooling over the full language; needs diagnostics, hashing, watchers. | None. | Content-addressed build graph hashes with BLAKE3 (AVX2/AVX-512 `vpshufb`/`vprord`, row 21); telemetry frames end with CRC-32C by the SSE4.2 `crc32` instruction (CPUID.1:ECX[20], polynomial 0x1EDC6F41) and publish with one release store; file watching by `inotify_init1` 294 + `inotify_add_watch` 254; frame ring by `mmap` of shared memory; unix:// sockets as row 10. | COMPUTE for span math, diagnostic rendering, in-memory hashing, `try_publish`; ASYNC for watchers, sockets, LSP I/O; no SYNC-GATE (spec states one `$stmac` commit only). | Hashes and frames stable; diagnostics sorted by (file, span). Check: BLAKE3 KATs, CRC-32C("123456789") = 0xE3069283, SARIF/LSP golden output, incremental rebuild skips unchanged nodes. |
| 42 | [`std-devtools-cli-library.md`](../../std/devtools/std-devtools-cli-library.md) (`$std::devtools::cli`) | Stage 2. Needs derive decorators, terminal I/O, REPL FSM. (The `vetra` command line itself is the cli docs of group A.) | None. | Terminal control by `ioctl` 16: `TIOCGWINSZ` 0x5413, `TCGETS` 0x5401, `TCSETS` 0x5402 for raw mode; output by `write` 1 / `writev` 20; stdin readiness by `epoll` or `ppoll` 271; ANSI/hyperlink emission and Unicode width tables are pure compute; UTF-8 validation with row 8 kernels. | COMPUTE for parsing, help/man/completion rendering, formatting; ASYNC for prompts, REPL reads, pager/child spawn; no SYNC-GATE. | Help text, man pages and shell completions byte-identical for the same command tree. Check: golden help/man/completion files, exit-code table against the cli docs, multiline-continuation REPL transcript. |
| 43 | [`std-devtools-firmware-library.md`](../../std/devtools/std-devtools-firmware-library.md) (`$std::devtools::firmware`) | Stage 2. Host-side tools; target ISAs (Cortex-M, RISC-V) are not x86. | None. | x86-64 host needs only: read-only `mmap` of ELF files (`PROT_READ`, `MAP_PRIVATE`), hashing and signing (rows 21, 23; Ed25519 and RFC 6979 ECDSA are deterministic), probe access by `openat` + `ioctl` on `/dev/bus/usb` or `termios` serial, GDB remote protocol over TCP; image replacement by `write`, `fdatasync` 75, `rename` 82 and a directory `fsync` 74. | ASYNC for probe, serial, child (Renode/QEMU), file, network; COMPUTE for linker-script and SVD codegen; SYNC-GATE only for key zeroization after signing and the durability fence after writing a signed image. | Emitters sort symbols and sections and embed no timestamps, so outputs are byte-reproducible. Check: two builds give identical image SHA-256; signature verifies with the public key; WCET/stack analysis golden reports. |
| 44 | [`std-devtools-gui-library.md`](../../std/devtools/std-devtools-gui-library.md) (`$std::devtools::gui`) | Stage 2. Needs retained/immediate/MVU architectures, layout engine, GPU frame graph. | None. | Wayland/X11 over `AF_UNIX` sockets with `sendmsg` 46 + `SCM_RIGHTS` and `memfd_create` 319 for shared buffers; layout and colour conversion in f32/f64 with no FMA contraction so snapshots match across ISAs; SSIM snapshot comparison by vector kernels (row 8); GPU submission is not x86 (row 49). | COMPUTE for widget-tree mutation, layout, hit-testing, colour maths; ASYNC for GPU, display, shell, child processes; no SYNC-GATE. | Layout rectangles and rasterised snapshots identical across ISAs. Check: SSIM snapshot threshold of the spec testing section, layout-debugger goldens, accessibility-tree dump equality. |
| 45 | [`std-devtools-sysdev-library.md`](../../std/devtools/std-devtools-sysdev-library.md) (`$std::devtools::sysdev`) | Stage 2. Host-side daemon/kernel/engine/driver tooling. | None. | QEMU/Bochs harness by row 6 spawn and GDB remote protocol over TCP; hardware counters by `perf_event_open` 298 and user-space `rdpmc` through the perf mmap page; process debugging by `ptrace` 101 (debug registers DR0-DR7 via `PTRACE_POKEUSER`); MMIO trace logger = lock-free ring (`lock xadd` head, release store of the record); lock-usage analyser over `lock`-prefixed instruction sites. | ASYNC for QEMU, sockets, files, live daemons; COMPUTE for trace analysis; SYNC-GATE only for the MMIO trace record slot commit and durable writes of generated artefacts (strict durability fence). | Trace record layout and ordering deterministic per run. Check: `spawn_qemu_x86_64` boots the UKI and the serial log matches golden (bare-metal VM, verify availability on the build host), ring producer/consumer stress. |
| 46 | [`std-devtools-tui-library.md`](../../std/devtools/std-devtools-tui-library.md) (`$std::devtools::tui`) | Stage 2. Needs terminal backends, input parser, layout solver, diff renderer. | None. | Raw mode by `ioctl` `TCSETS`; resize by `rt_sigaction` 13 for `SIGWINCH` or `signalfd4` 289; input read through `epoll`; diff renderer compares 64-byte cell rows with `vpcmpeqb` + `vpmovmskb` + `tzcnt` (AVX2/AVX-512BW) and writes each frame with one `write` 1 / `writev` 20; UTF-8 validation as row 8. | COMPUTE for layout, buffer diff, rendering to a mock backend; ASYNC for terminal input and output; no SYNC-GATE. | Emitted escape sequences are a pure function of (previous frame, next frame). Check: headless mock-backend snapshot tests byte-equal, input parser corpus (CSI, SGR mouse, bracketed paste). |
| 47 | [`std-devtools-webui-library.md`](../../std/devtools/std-devtools-webui-library.md) (`$std::devtools::webui`) | Stage 2. Needs reactive graph, VDOM, CSSOM, router, bundler. | None. | Bundler content hashes by BLAKE3 (row 41), sourcemap VLQ base64 encoding by shifts/masks, file watching by `inotify` (row 41), DOM diff and string scans by row 8 kernels, WCAG/APCA contrast maths in f64 with a fixed `pow` implementation (no libm), CSP/PWA metadata generation as pure compute. | COMPUTE for diff, cascade, a11y audit; ASYNC for HMR, bundling, SSR streaming, tests; no SYNC-GATE. | Bundles and sourcemaps are byte-identical for the same inputs (sorted module order, content hashes). Check: golden bundle hash, WCAG ratios (black on white = 21:1), keyed-VDOM diff patch corpus. |

## 3.8 `std/graphics-flow` (rows 48-49)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 48 | [`std-disp-library.md`](../../std/graphics-flow/std-disp-library.md) (`$std::disp`) | Stage 2. Needs windowing, swapchains, compositor FSM and GPU command layer. | None. | Linux presentation through DRM/KMS: `openat` on `/dev/dri/card0`, `ioctl` 16 for mode-setting and atomic page flips (verify the request numbers against the kernel UAPI), dumb buffers by `mmap` 9 `MAP_SHARED`, vblank events read from the DRM fd through `epoll`/io_uring; framebuffer fills with `vmovntdq` + `sfence` on write-combining memory; damage-rectangle union in integer maths; frame pacing from `clock_gettime` 228 or `rdtscp` when invariant TSC (CPUID.80000007H:EDX[8]). | ASYNC for window, swapchain acquire/present, GPU submit and fences; COMPUTE for rect math and canvas fills; no SYNC-GATE (the display ISR only acknowledges and enqueues, engine-owned). | CPU-composited frames bit-identical for identical damage lists and inputs. Check: golden framebuffer SHA-256 of the software compositor, damage tracker invariants, vblank-ordering test with a fake DRM source. |
| 49 | [`std-graphics-library.md`](../../std/graphics-flow/std-graphics-library.md) (`$std::graphics`) | Stage 2. Needs f32 vector math, BVH, rasterizer, path tracer, render FSM. | None. | Rasterizer edge functions on 2 x 2 quads with `f32x4` steps and the top-left rule; MBVH8 slab tests with `vminps`/`vmaxps` (operand order fixed because x86 returns the second operand on NaN) and `vpermps` child compaction, triangle fetch by `vgatherdps`; Philox/PCG sampling with `mul`; BCn encoders and noise in row 8 kernels; no `rcpps`/`rsqrtps`; f32 operations IEEE round-to-nearest with FMA not contracted (spec numerics note). | COMPUTE for CPU kernels on `$worker_pool` lanes; ASYNC for GPU submission, readback, presentation, file I/O; no SYNC-GATE (spec 11.1). | Images identical across AVX2, AVX-512 and scalar CPU paths. Check: golden image SHA-256 per scene, watertight ray-triangle edge-case corpus, BVH traversal equals brute force on random rays. |

## 3.9 `std/graphs` (rows 50-52)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2: exact asm routine, syscall number, or "none") | Stage-2+ lowering on x86-64 (exact instruction families, ABI, registers, feature gate via CPUID bit) | Execution class (SYNC-GATE / ASYNC / COMPUTE / seed-synchronous) and gate bound | Determinism + verification check (what must be bit-identical, which test or hash) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 50 | [`std-graph-tree-library.md`](../../std/graphs/std-graph-tree-library.md) (`$std::graph`, `$std::tree`, `$std::graph::io`) | Stage 2. Needs generics, CSR/PMA stores, views, file formats. | None. | CSR neighbour scans stream `col_idx[e]`; `x[col_idx[e]]` by AVX2 `vgatherdps`/AVX-512 `vgatherdps zmm{k}` (block `gather8_f32`) with software `prefetcht0` ahead; bit-matrix rows by `popcnt` (CPUID.1:ECX[23]) and `tzcnt`/`blsr` set-bit iteration (BMI1, 7.0:EBX[3]; block `bitset_and_popcount`); `.vgr` header CRC-32C by SSE4.2 `crc32`, 64-byte aligned sections, zero-copy `mmap` 9 read-only (`MAP_PRIVATE`, `MAP_POPULATE` or `madvise` `MADV_WILLNEED`); durable write = data `pwrite64` then `fdatasync` 75. | COMPUTE for container operations; ASYNC for file, `mmap` and bulk-build APIs; the only SYNC-GATE is the optional strict durability fence of `write_vgr(durable <- true)`, one `fdatasync`-class commit after asynchronous writes (spec section 9.1). | Canonical vertex/edge order makes `.vgr` bytes identical for the same graph; CRC-32C detects corruption at mount. Check: write/read round trip, SHA-256 of the `.vgr` file equal across builds, NetworkX-parity golden graphs, common-neighbour counts vs naive. |
| 51 | [`std-graphs-algorithms-library.md`](../../std/graphs/std-graphs-algorithms-library.md) (`$std::graph::algo`, `$std::graph::gen`, `$std::graph::layout`) | Stage 2. Needs generic graph traits, priority queues, result structs. | None. | Direction-optimising BFS with frontier bitmaps (`tzcnt`, `popcnt`); scatter-min/scatter-add relaxations with AVX-512 `vpconflictd` so duplicate destination lanes are serialised (block `hist16_conflict` is the same pattern); parallel Delta-stepping and union-find with `lock cmpxchg` loops; PageRank with a fixed reduction tree; cooperative `$yield` every 4096 relaxations. | COMPUTE for every algorithm (never parks, never a SYNC-GATE); ASYNC only for IO-bound generators; cancellation at yield points. | Integer algorithms give identical results for any thread count; float algorithms (PageRank, centrality) use the fixed tree so bits match across ISAs. Check: karate-club and random-graph goldens against NetworkX, thread-count independence test, conflict-path vs scalar-path histogram equality. |
| 52 | [`std-trees-containers-library.md`](../../std/graphs/std-trees-containers-library.md) (`$std::tree::*`) | Stage 2. Needs generics, ordered-map traits, persistent structures. | None. | B+tree / ART node search with `vpcmpgtq` or `vpcmpuq k` + `vpmovmskb`/`kmov` + `tzcnt` inside 64-byte aligned nodes, ART node16 by `pcmpeqb` + `pmovmskb`, child `prefetcht0`; wavelet/succinct rank-select with `popcnt` and `pdep` + `tzcnt` select (BMI2, 7.0:EBX[8]); Merkle trees hash nodes with row 21 (domain-separated); persistent and disjoint-set structures publish by `lock cmpxchg`. | COMPUTE for every container operation (O(log N) class, never parks); ASYNC for bulk builds and proofs (`*_async`); no SYNC-GATE. | Iteration order and Merkle roots are pure functions of the content. Check: ordered-map invariants under random insert/delete, Merkle root equals reference implementation, rank/select equals naive on random bitvectors. |

## 3.10 `std/systems` addendum (row 53)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 | Stage-2+ lowering on x86-64 | Execution class and gate bound | Determinism + verification check |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 53 | [`std-ring0-synchronizers-library.md`](../../std/systems/std-ring0-synchronizers-library.md) (`$std::systems::supervisor_sync`) | Stage 2. Gates, rings and joins need the type pass and `$atomic` lowering; the seed is single-threaded user mode (`$sys_*` only) and needs no synchroniser. | None. Stage 0/1 are single-threaded; the seed never executes a `lock` instruction. | `lock cmpxchg` (commit gate), `lock cmpxchg16b` (CPUID.1:ECX[13], 16-byte aligned: `__pipeline__` slot commit), `lock xadd` (counters, dependency counter), `xchg` (mailbox take, inbox detach), plain `mov` release/acquire (TSO) for ring cells and seqlock, `pause` in bounded retries only, `mfence`/`lock or` for `SeqCst`, `cli`/`sti` or `pushfq`/`popfq` for the bounded masked section, `invlpg`/`invpcid` (CPUID.7.0:EBX[10]) + x2APIC `wrmsr` 0x830 for the acknowledged shootdown, AMD `invlpgb`/`tlbsync` where present; blocks 6.22. | `SYNC-GATE` for `lock cmpxchg`, `cmpxchg16b`, `lock xadd`, `xchg`; `COMPUTE` for bounded loops (at most the budget of the spec, Section 2); `ASYNC` for the IPI ticket; no instruction waits for another CPU. | Litmus SB (`mfence`/`xchg` forbid `0,0`), MP, LB, IRIW never violated; gate, join, ring, seqlock, mailbox exact under 4 to 6 threads (spec Section 20); privileged forms assembled only. |

# 4. CPUID and OS-state gates used by this group

Every row that needs more than baseline x86-64 is emitted behind a runtime gate (probe in block 6.7) or a `--mcpu` build flag ([`1-seed-contract.md`](1-seed-contract.md) section 4 lists the common gates; this table adds the group-specific ones). Both the CPUID bit and, for vector state, the `XCR0` bits must be set (arch doc 5.1).

| Gate | CPUID leaf and bit | OS-state gate | Rows that depend on it | Fallback when absent |
| :--- | :--- | :--- | :--- | :--- |
| `popcnt` | leaf 1 ECX[23] | none | 14, 50, 51, 52 | shift-and-mask popcount |
| SSE4.2 `crc32` (CRC-32C) | leaf 1 ECX[20] | none | 41, 50 | table CRC-32C |
| `movbe` | leaf 1 ECX[22] | none | 10, 25 | `mov` + `bswap` |
| AES-NI | leaf 1 ECX[25] | none | 19, 20, 22, 26 | bit-sliced constant-time AES |
| `pclmulqdq` | leaf 1 ECX[1] | none | 11, 20, 36 | bit-sliced GHASH (about 8x slower, spec) |
| `rdrand` | leaf 1 ECX[30] | none | 22 | `getrandom` 318 only |
| `rdseed` | leaf 7.0 EBX[18] | none | 22 | `getrandom` 318 only |
| SHA-NI | leaf 7.0 EBX[29] | none | 15, 21, 36 | scalar block `sha256_compress` |
| `clflush` | leaf 1 EDX[19] | none | 15 | `msync` 26 on the mapping |
| `clflushopt` / `clwb` | leaf 7.0 EBX[23] / EBX[24] | none | 15 | `clflush` + `sfence` |
| BMI1 / BMI2 / ADX | leaf 7.0 EBX[3] / [8] / [19] | none | 22, 23, 24, 26, 50, 52 | `mul` + `adc` chains, loop popcount |
| AVX2 | leaf 7.0 EBX[5] | `XCR0` bits 1-2 | 8, 14, 29, 33, 50 | SSE2 path |
| AVX-512F / CD / VL | leaf 7.0 EBX[16] / [28] / [31] | `XCR0` bits 1-2 and 5-7 (mask 0xE6) | 8, 14, 50, 51 | AVX2 path, scalar conflict loop |
| VAES / VPCLMULQDQ / GFNI | leaf 7.0 ECX[9] / [10] / [8] | `XCR0` bits 1-2 (256-bit), plus 5-7 (512-bit) | 19, 20 | AES-NI + PCLMULQDQ path |
| AVX-512 IFMA | leaf 7.0 EBX[21] | `XCR0` mask 0xE6 | 22, 26 | `mulx`/`adx` path |
| FSRM / ERMS | leaf 7.0 EDX[4] / EBX[9] | none | 17 | vector copy loop |
| PKU / OSPKE | leaf 7.0 ECX[3] / [4] | `CR4.PKE` (OS) | 1 | `mprotect` only |
| `x2APIC`, TSC-deadline | leaf 1 ECX[21], ECX[24] | OS/hypervisor enables | 5 | xAPIC MMIO, one-shot timer |
| `rdtscp`, invariant TSC | leaf 0x80000001 EDX[27], leaf 0x80000007 EDX[8] | none | 9, 48 | `clock_gettime` 228 |
| CET IBT | leaf 7.0 EDX[20] | OS enables | 19 | no `endbr64` requirement |
| SHA512/SM3/SM4 extensions | leaf 7.1 EAX[0]/[1]/[2] (verify against SDM Vol. 2A) | none | 21 | AVX2 SHA-512 schedule |

# 5. x86-64 facts behind the columns

One or two sentences per row, with the manual section behind the instruction families and numbers used. SDM = Intel Software Developer's Manual; APM = AMD architecture manual (same semantics for the instructions used); psABI = System V AMD64 ABI.

- **Row 1** (`std-kernel-library.md`): `syscall`/`sysret` are legal only in 64-bit mode with `EFER.SCE = 1` and are steered by `IA32_STAR`, `IA32_LSTAR`, `IA32_FMASK` (SDM Vol. 2B `SYSCALL`, Vol. 3A 5.8.8); `CMPXCHG16B` needs a 16-byte aligned operand or raises `#GP(0)` (Vol. 2A `CMPXCHG8B/CMPXCHG16B`); protection keys are Vol. 3A 4.6.2.
- **Row 2** (`std-firmware-library.md`): `CPUID.01H:ECX[3]` advertises `MONITOR`/`MWAIT` (Vol. 2A `CPUID`, Vol. 3B 8.10); `WBINVD` and `OUT` to `PM1a_CNT` are CPL 0 operations (Vol. 2B, ACPI specification section 4.8.3.2); the UEFI x64 calling convention is the Microsoft one (UEFI specification section 2.3.4).
- **Row 3** (`std-driver-library.md`): x86 PCI MMIO is ordered by the memory type (UC strongly ordered, WC needs `sfence`, Vol. 3A 11.3 and 8.2.5); `ioperm` bitmaps live in the TSS I/O permission map (Vol. 1 18.5.2); VFIO and `ioctl` are Linux UAPI (man 2 ioctl).
- **Row 4** (`std-bus-library.md`): The 16550 register file and LSR bit 5 (THRE) are the standard PC UART layout; `AF_CAN` = 29 and `CAN_RAW` = 1 are Linux UAPI values (`linux/can.h`); the I2C `I2C_RDWR` code 0x0707 is `linux/i2c-dev.h`.
- **Row 5** (`std-interrupts-library.md`): Interrupt gates, IST and the exception frame are Vol. 3A 6.14 (64-bit mode); x2APIC MSR 0x80B is the EOI register and `IA32_APIC_BASE` bits 10/11 are `EXTD`/`EN` (Vol. 3A 10.12); `STI` has a one-instruction interrupt shadow so `sti; hlt` cannot lose a wake-up (Vol. 2B `STI`).
- **Row 6** (`std-process-library.md`): `syscall` argument registers are `RDI, RSI, RDX, R10, R8, R9` and the kernel clobbers `RCX`/`R11` (man 2 syscall, arch doc 2.1.1); `clone3` takes `(struct clone_args *, size)` and sets the child stack pointer to `stack + stack_size`; `CPUID` leaf 0x1A reports the core type in `EAX[31:24]` (Vol. 2A).
- **Row 7** (`std-daemon-library.md`): `fork` 57, `setsid` 112, `flock` 73 and `close_range` 436 are the x86-64 numbers of `arch/x86/entry/syscalls/syscall_64.tbl`; the shell-compatible detach recipe is POSIX `daemon(3)` semantics plus systemd `sd_notify(3)`.
- **Row 8** (`std-simd-library.md`): Feature bits are Vol. 2A `CPUID` leaf 7; usable AVX/AVX-512 state also requires `XCR0` bits 1-2 and 5-7 read with `XGETBV` (Vol. 1 13.3, arch doc 5.1); gathers read a mask register that the instruction clears element by element (Vol. 2B `VPGATHERDD`), scatters are AVX-512F only; `VPCONFLICTD` is AVX-512CD (EVEX.512.66.0F38.W0 C4, verified by assembly).
- **Row 9** (`std-engine-library.md`): Intel SDM Vol. 3A 8.1.3 defines the cross-modifying-code protocol; `RDTSCP` is `CPUID.80000001H:EDX[27]` and invariant TSC `CPUID.80000007H:EDX[8]`; `PR_SET_TSC` makes `rdtsc` raise `SIGSEGV` when the process sets `PR_TSC_SIGSEGV` (man 2 prctl).
- **Row 10** (`std-net-library.md`): `socket` 41 .. `shutdown` 48, `accept4` 288, `sendmmsg` 307, `recvmmsg` 299 are native x86-64 calls (there is no `socketcall` multiplexer on x86-64, unlike i386); the 12-byte packed `epoll_event` is an x86-64 UAPI quirk (`__EPOLL_PACKED`); `MOVBE` is `CPUID.1:ECX[22]` (Vol. 2A).
- **Row 11** (`std-http-client-library.md`): The CRC-32C instruction `crc32` (SSE4.2, `CPUID.1:ECX[20]`) uses the Castagnoli polynomial (Vol. 2A `CRC32`), so gzip/zlib CRC-32 needs carry-less folding with `PCLMULQDQ` (`CPUID.1:ECX[1]`); `clock_gettime` is 228 and is served by the vDSO.
- **Row 12** (`std-net-automation-library.md`): `TCGETS` 0x5401 and `TCSETS` 0x5402 are the generic Linux terminal `ioctl` requests; `ppoll` is 271; the cryptographic building blocks are those of rows 20-23.
- **Row 13** (`std-browser-scraping-library.md`): `PR_SET_NO_NEW_PRIVS` is 38 and `seccomp` is 317 on x86-64; byte scanning with `VPCMPEQB` + `VPMOVMSKB` + `TZCNT` is Vol. 2B (AVX2 for 32 bytes, AVX-512BW with a `k` register for 64).
- **Row 14** (`std-dataframe-library.md`): `POPCNT` is `CPUID.1:ECX[23]`; `PEXT`/`PDEP` are BMI2 (`CPUID.7.0:EBX[8]`) and are slow microcoded on some AMD cores before Zen 3 (verify before choosing them for hot loops); `MADV_SEQUENTIAL` 2 and `MADV_WILLNEED` 3 are `madvise` 28 advice values.
- **Row 15** (`std-db-library.md`): `O_DIRECT` = 0x4000 and `O_DSYNC` = 0x1000 on x86-64 (`asm-generic/fcntl.h`, octal 040000 and 010000); `pwrite64` is 18, `fdatasync` 75, `fallocate` 285; `CLWB` is `66 0F AE /6` (`CPUID.7.0:EBX[24]`) and `CLFLUSHOPT` `66 0F AE /7` (EBX[23]), both weakly ordered and made ordered by `SFENCE` (Vol. 2A `CLWB`, Vol. 3A 8.2.5).
- **Row 16** (`std-db-nosql-library.md`): x86-64 is little-endian so BSON needs no swap; CRC-16/XMODEM is polynomial 0x1021 with initial value 0 and check value 0x31C3 for "123456789" (Redis Cluster specification); `IMUL` and `ROL` are the whole Murmur3 round (Vol. 2A).
- **Row 17** (`std-db-orm-library.md`): `REP MOVSB` is fast for short and long copies when `CPUID.7.0:EDX[4]` (FSRM) or ERMS (`EBX[9]`) is set (Vol. 1 7.3.9.3, Vol. 2B `MOVS`); `futex` is 202.
- **Row 18** (`std-db-sqlalchemy-library.md`): `rename` is 82 (atomic replace on one filesystem, POSIX) and `fdatasync` 75; no instruction family is added over row 17.
- **Row 19** (`std-crypto-library.md`): `CPUID` leaf 7 sub-leaf 0 EBX/ECX/EDX bits of the table in section 4 (Vol. 2A); `XGETBV` with `ECX = 0` reads `XCR0` and requires `CR4.OSXSAVE` (`CPUID.1:ECX[27]`, Vol. 2B); `ENDBR64` is `F3 0F 1E FA` (Vol. 2A, CET); `DIV`/`IDIV` latency depends on operand values on older cores (Vol. 2B, Intel optimisation manual), which is why secret divisors are forbidden.
- **Row 20** (`std-crypto-symmetric-library.md`): `AESENC` is `66 0F 38 DC /r`, `PCLMULQDQ` `66 0F 3A 44 /r ib` (imm8 bits 0 and 4 select the 64-bit halves, Vol. 2B); legacy-SSE 128-bit memory operands of `AESENC` and `PXOR` must be 16-byte aligned, which is why the blocks load with `movdqu` first; VAES and VPCLMULQDQ are `CPUID.7.0:ECX[9]`/`[10]`.
- **Row 21** (`std-crypto-hash-kdf-library.md`): `SHA256RNDS2` (`0F 38 CB /r`, implicit `XMM0`), `SHA256MSG1`, `SHA256MSG2` are Vol. 2B; SHA-256 is FIPS 180-4 (rounds, constants from cube roots of the first 64 primes); `ROR` masks its count to 5 bits for 32-bit operands (Vol. 2B `ROR`); Keccak-f[1600] uses `VPTERNLOGQ` (AVX-512F) for chi.
- **Row 22** (`std-crypto-math-rng-library.md`): `MULX` (BMI2) multiplies without touching flags, `ADCX`/`ADOX` (ADX, `CPUID.7.0:EBX[19]`) run two independent carry chains on `CF` and `OF` (Vol. 2A); `CMOVcc` has no data-dependent branch (Vol. 2A); `RDRAND` is `0F C7 /6`, `RDSEED` `0F C7 /7`, success is `CF = 1` (Vol. 2B, Intel DRNG guide recommends at most 10 retries for `RDRAND`).
- **Row 23** (`std-crypto-dh-ecc-library.md`): The same `MULX`/`ADX` facts as row 22; X25519 and Ed25519 are RFC 7748/8032, P-256 and P-384 follow Gueron-Krasnov style `ADX` Montgomery multiplication; mask-based swaps use `neg`, `and`, `xor` only.
- **Row 24** (`std-crypto-pq-protocols-library.md`): `VPMULDQ` (signed 32 x 32 -> 64) and `VPMULHW`/`VPMULLW` are AVX2 (Vol. 2C); FIPS 203/204/205 define ML-KEM, ML-DSA, SLH-DSA; MXCSR default 0x1F80 is Vol. 1 10.2.3.
- **Row 25** (`std-crypto-x509-pki-library.md`): `MOVBE` loads big-endian words (Vol. 2B); DER is X.690 and RFC 5280 defines path validation; no instruction family beyond rows 22-24 and 8.
- **Row 26** (`std-crypto-zk-mpc-fhe-library.md`): `VPMADD52LUQ`/`VPMADD52HUQ` are AVX-512 IFMA (`CPUID.7.0:EBX[21]`, Vol. 2C) and give 52-bit limb products; `AESENC` with a fixed key is the garbling hash; `VPUNPCK*` forms perform the bit-matrix transposes.
- **Row 27** (`std-ssl-tls-library.md`): `SOL_TLS` (282) and `TCP_ULP` (31) are Linux UAPI constants (verify against `linux/tls.h` and `linux/tcp.h`); the AEAD primitives are those of row 20; `LOCK CMPXCHG` is the RCU-style pointer swap (Vol. 2A).
- **Row 28** (`std-science-library.md`): `MOVSD` with a RIP-relative operand loads a 64-bit IEEE-754 constant (Vol. 2B); `ADDSD`/`MULSD`/`DIVSD`/`SQRTSD` are correctly rounded by IEEE-754 (Vol. 1 11.5); `MUL r/m32` yields 64-bit products for Philox.
- **Row 29** (`std-science-electrical-powersystems-library.md`): `VADDSUBPD` is AVX (Vol. 2C) and gives the subtract/add pair of a complex product; `VGATHERQPD` is AVX2 and consumes its mask like `VPGATHERDD`; `PREFETCHT0` is a hint with no architectural effect (Vol. 2B).
- **Row 30** (`std-science-electrodynamics-library.md`): `VMOVNTPD` is a non-temporal store that must be followed by `SFENCE` to order it (Vol. 2B, Vol. 3A 8.2.5); `MADV_HUGEPAGE` is 14 and `MAP_HUGETLB` 0x40000 (man 2 madvise, man 2 mmap).
- **Row 31** (`std-science-mechanics-kinematics-library.md`): `VSQRTPD`/`SQRTSD` are exact-rounded, `RCPPS`/`RSQRTPS` have a 12-bit-class approximation whose bits differ between Intel and AMD (Vol. 2B notes, Intel optimisation manual), hence forbidden here.
- **Row 32** (`std-science-optics-library.md`): `VADDSUBPD`/`VMOVDDUP`/`VPERMILPD` as in row 29; FFT twiddles are compile-time tables so no run-time `sin`/`cos` enters the result.
- **Row 33** (`std-science-quantum-library.md`): `VPERMPD` (AVX2) and `VPERMT2PD` (AVX-512F) provide the stride-2^k pairings (Vol. 2C); complex arithmetic as row 29.
- **Row 34** (`std-science-thermodynamics-library.md`): Horner order is fixed by emitting `MULSD`+`ADDSD` pairs (no `VFMADD*`); IAPWS-IF97 is the Revised Release of the International Association for the Properties of Water and Steam.
- **Row 35** (`std-backend-library.md`): `accept4` 288, `sendfile` 40, `splice` 275 are native x86-64 numbers; `TCP_NODELAY` = 1, `TCP_CORK` = 3, `TCP_DEFER_ACCEPT` = 9 at level `IPPROTO_TCP` (6); `LOCK XADD` is the atomic fetch-add (arch doc 6).
- **Row 36** (`std-backend-api-library.md`): `PCLMULQDQ` with an all-ones operand computes a prefix XOR over a 64-bit mask (the simdjson quote-region trick, Vol. 2B); `SHA1RNDS4` is part of SHA-NI (`CPUID.7.0:EBX[29]`); RFC 6455 section 1.3 fixes the handshake example.
- **Row 37** (`std-backend-fullstack-library.md`): `WRITEV` is 20; `VPCMPEQB` against five broadcast constants plus `VPMOVMSKB` yields an escape mask; chunked coding is RFC 9112 section 7.1.
- **Row 38** (`std-backend-orm-auth-library.md`): `MLOCK` 149, `MLOCK2` 325, `MAP_LOCKED` 0x2000; `IORING_OP_FSYNC` is opcode 3 and `IORING_FSYNC_DATASYNC` is 1 (`linux/io_uring.h`); the constant-time compare is block `ct_bytes_eq`.
- **Row 39** (`std-backend-desktop-library.md`): `FTRUNCATE` 77, `FLOCK` 73, `SENDMSG` 46 with `SCM_RIGHTS` (`cmsg_type` 1) are native numbers; TSO makes plain `MOV` stores release and loads acquire (Vol. 3A 8.2.2).
- **Row 40** (`std-backend-workers-library.md`): `LOCK CMPXCHG16B` commits a 16-byte slot atomically (Vol. 2A, arch doc 4 and 9.1); `timerfd_create` 283, `timerfd_settime` 286, `clock_nanosleep` 230 are native numbers.
- **Row 41** (`std-devtools-library.md`): `CRC32` (`F2 REX.W 0F 38 F1`) accumulates CRC-32C and its check value for "123456789" is 0xE3069283 (Vol. 2A, RFC 3720 appendix B.4); `inotify_init1` 294, `inotify_add_watch` 254.
- **Row 42** (`std-devtools-cli-library.md`): `TIOCGWINSZ` = 0x5413 (Linux `asm-generic/ioctls.h`); `ioctl` is syscall 16.
- **Row 43** (`std-devtools-firmware-library.md`): `rename` 82 is atomic within one filesystem and `fsync` 74 on the directory makes the new name durable (POSIX); `PROT_READ` = 1 and `MAP_PRIVATE` = 2 for the ELF mapping.
- **Row 44** (`std-devtools-gui-library.md`): `memfd_create` is 319; `SCM_RIGHTS` passes descriptors over `AF_UNIX` (man 7 unix); f64/f32 determinism rests on SSE2 scalar IEEE semantics (row 28).
- **Row 45** (`std-devtools-sysdev-library.md`): `perf_event_open` is 298; `ptrace` is 101 and debug registers `DR0-DR7` are reached through `PTRACE_POKEUSER` on `struct user` offsets (man 2 ptrace); `RDPMC` needs `CR4.PCE` or the perf mmap page.
- **Row 46** (`std-devtools-tui-library.md`): `SIGWINCH` is delivered through `rt_sigaction` 13 or read from `signalfd4` 289; `VPCMPEQB`/`VPMOVMSKB` as row 13.
- **Row 47** (`std-devtools-webui-library.md`): `BLAKE3` and VLQ are pure integer code (shifts, `PSHUFB`, `PRORD`); WCAG contrast uses relative luminance with the 0.2126/0.7152/0.0722 weights, so black on white is exactly 21:1.
- **Row 48** (`std-disp-library.md`): Non-temporal stores need `SFENCE`; invariant TSC is `CPUID.80000007H:EDX[8]` and `RDTSCP` serialises prior instructions only partially (Vol. 2B `RDTSCP`); DRM `ioctl` request numbers are in `drm.h`/`drm_mode.h` (verify).
- **Row 49** (`std-graphics-library.md`): `VMINPS`/`VMAXPS` return the second source operand when either input is NaN (Vol. 2C), so operand order is part of the contract; `VPERMPS` and `VGATHERDPS` are AVX2.
- **Row 50** (`std-graph-tree-library.md`): `TZCNT` is BMI1 (`CPUID.7.0:EBX[3]`), `BLSR` clears the lowest set bit (Vol. 2A), `POPCNT` `CPUID.1:ECX[23]`; `fdatasync` 75; a 4 KiB aligned `mmap` of a read-only file shares page-cache pages.
- **Row 51** (`std-graphs-algorithms-library.md`): `VPCONFLICTD` yields for each lane the bitmask of earlier lanes with an equal value (Vol. 2C); `LOCK CMPXCHG` is the compare-and-swap for relaxations and union-find (Vol. 2A).
- **Row 52** (`std-trees-containers-library.md`): `VPCMPGTQ` is SSE4.2/AVX2, `VPCMPUQ k` AVX-512F; `PDEP` + `TZCNT` implements select-in-word (BMI2, `CPUID.7.0:EBX[8]`); `PREFETCHT0` is a hint.

# 6. Seed snippets

Exact snippets for the group's key primitives. Every block was assembled with `as --64` after `.intel_syntax noprefix` (this is what `check_x86.py` re-runs) and was additionally linked and executed on an x86-64 Linux host (Intel Xeon with AES-NI, PCLMULQDQ, AVX-512F/CD, CLWB, CLFLUSHOPT, RDRAND, RDSEED, BMI2, ADX; no SHA-NI and no VAES, so no SHA-NI or VAES code is claimed as executed). Results of that run: `futex` mismatch returned `-11`, `clone3` thread wrote its value and the join by TID word completed, the JIT page returned 42, `epoll_wait` reported one ready descriptor, the listener bound and listened, the `io_uring` NOP returned user data `0x1234`, AES-128 gave `69c4e0d86a7b0430d8cdb78070b4c55a`, `ghash_mul` gave `5e2ec746917062882c85b0685353deb7` for the NIST GCM test-case-2 operands, `sha256_compress` of the padded block "abc" gave `ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad`, the conflict histogram, gather and popcount matched scalar references, `wal_commit` returned 0 on an `O_DIRECT` file, and the probe mask matched the CPU flags. Labels are local to each block and no block uses macros or symbols from another block.

## 6.1 `futex` park and wake (rows 1, 6, 39, 40)

Linux `futex` is syscall 202 with the argument order `RDI = uaddr, RSI = op, RDX = val, R10 = timeout, R8 = uaddr2, R9 = val3`. The private flag (128) is used for in-process parking; the shared form (op 0) matches the wake that the kernel performs for `CLONE_CHILD_CLEARTID`. A mismatching expected value returns `-11` (`-EAGAIN`) without sleeping.

```asm
# futex_wait_{private,shared}(rdi=uaddr, esi=expected, rdx=timespec* or 0) -> rax = 0 | -errno (-11 EAGAIN if *uaddr != expected)
futex_wait_private:
    mov ecx, 128                    # FUTEX_WAIT (0) | FUTEX_PRIVATE_FLAG (128)
    jmp .Lfutex_wait
futex_wait_shared:
    xor ecx, ecx                    # op 0 = FUTEX_WAIT, matches the wake the kernel does for CLONE_CHILD_CLEARTID
.Lfutex_wait:
    mov r10, rdx                    # 4th syscall argument lives in R10
    mov edx, esi                    # val
    mov esi, ecx                    # futex_op
    xor r8d, r8d                    # uaddr2 unused
    xor r9d, r9d                    # val3 unused
    mov eax, 202                    # futex
    syscall
    ret
# futex_wake_private(rdi=uaddr, esi=count) -> rax = number woken | -errno
futex_wake_private:
    mov edx, esi
    mov esi, 129                    # FUTEX_WAKE (1) | FUTEX_PRIVATE_FLAG (128)
    xor r10d, r10d
    xor r8d, r8d
    xor r9d, r9d
    mov eax, 202
    syscall
    ret
```

## 6.2 `clone3` worker thread (rows 6, 9, 40)

The thread flags are `CLONE_VM + CLONE_FS + CLONE_FILES + CLONE_SIGHAND` (0xF00), `CLONE_THREAD` (0x10000), `CLONE_SYSVSEM` (0x40000), `CLONE_PARENT_SETTID` (0x100000) and `CLONE_CHILD_CLEARTID` (0x200000) = 0x350F00; `CLONE_SETTLS` is added by the Stage-2 `$tc` runtime with a TLS pointer (arch doc 2.1.1 table). `clone3` (435) takes a `struct clone_args` (64 bytes for version 0) and the child starts with `RSP = stack + stack_size`, so the function pointer and argument are parked on the child stack before the call; the parent joins by `futex` wait on the cleared TID word (block 6.1), never by a blocking `wait`.

```asm
# thread_spawn(rdi=fn, rsi=arg, rdx=stack_base, rcx=stack_size, r8=tid_word*) -> rax = tid | -errno
# flags 0x350F00 = CLONE_VM|FS|FILES|SIGHAND (0xF00) | THREAD (0x10000) | SYSVSEM (0x40000)
#                  | PARENT_SETTID (0x100000) | CHILD_CLEARTID (0x200000): the kernel zeroes *tid_word and futex-wakes it at thread exit
thread_spawn:
    push rbx
    sub rsp, 64                     # struct clone_args, CLONE_ARGS_SIZE_VER0 = 64
    lea rbx, [rdx + rcx - 16]       # child sp: fn and arg are parked in the top 16 bytes
    mov [rbx], rdi
    mov [rbx + 8], rsi
    mov qword ptr [rsp + 0], 0x350F00   # flags
    mov qword ptr [rsp + 8], 0          # pidfd
    mov [rsp + 16], r8                  # child_tid
    mov [rsp + 24], r8                  # parent_tid
    mov qword ptr [rsp + 32], 0         # exit_signal: none for a thread
    mov [rsp + 40], rdx                 # stack (lowest address)
    lea rax, [rcx - 16]
    mov [rsp + 48], rax                 # stack_size: child RSP = stack + stack_size = rbx
    mov qword ptr [rsp + 56], 0         # tls (CLONE_SETTLS not requested)
    mov rdi, rsp
    mov esi, 64
    mov eax, 435                    # clone3
    syscall
    test rax, rax
    jnz .Lparent                    # tid (> 0) or -errno (< 0)
    pop rax                         # child: fn
    pop rdi                         # child: arg
    xor ebp, ebp
    call rax
    mov edi, eax
    mov eax, 60                     # exit: ends this thread only
    syscall
.Lparent:
    add rsp, 64
    pop rbx
    ret
```

## 6.3 `mmap`/`mprotect` W^X, `prctl`, `arch_prctl` (rows 1, 9, 19)

Memory is never mapped RWX: a code page is written as `PROT_READ + PROT_WRITE` (3), then `mprotect` (10) flips it to `PROT_READ + PROT_EXEC` (5), the same discipline as the seed arena (arch doc 2.1). `prctl` is 157 and `arch_prctl` 158; `ARCH_REQ_XCOMP_PERM` (0x1023) with `XFEATURE_XTILEDATA` (18) returns `-EOPNOTSUPP` (`-95`) on a CPU or kernel without AMX, which the gate treats as "feature absent" (arch doc 9.2 item 7).

```asm
# jit_page_demo() -> rax = 42 (or -errno): RW anonymous page, emit "mov eax,42; ret", flip RW -> RX with mprotect, call, unmap
jit_page_demo:
    push rbx
    xor edi, edi                    # addr = NULL
    mov esi, 4096
    mov edx, 3                      # PROT_READ|PROT_WRITE (never RWX)
    mov r10d, 0x22                  # MAP_PRIVATE|MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, 9                      # mmap
    syscall
    cmp rax, -4095
    jae .Lfail
    mov rbx, rax
    mov byte ptr [rbx], 0xB8        # B8 2A 00 00 00 = mov eax, 42
    mov dword ptr [rbx + 1], 42
    mov byte ptr [rbx + 5], 0xC3    # ret
    mov rdi, rbx
    mov esi, 4096
    mov edx, 5                      # PROT_READ|PROT_EXEC
    mov eax, 10                     # mprotect
    syscall
    test rax, rax
    jnz .Lfail
    call rbx
    mov r8, rax
    mov rdi, rbx
    mov esi, 4096
    mov eax, 11                     # munmap
    syscall
    mov rax, r8
.Lfail:
    pop rbx
    ret
# prctl_harden(rdi=name15*) -> rax = 0 | -errno : PR_SET_NO_NEW_PRIVS then PR_SET_NAME
prctl_harden:
    mov r9, rdi
    mov edi, 38                     # PR_SET_NO_NEW_PRIVS
    mov esi, 1
    xor edx, edx
    xor r10d, r10d
    xor r8d, r8d
    mov eax, 157                    # prctl
    syscall
    test rax, rax
    jnz .Lprctl_done
    mov edi, 15                     # PR_SET_NAME (first 15 bytes + NUL)
    mov rsi, r9
    mov eax, 157
    syscall
.Lprctl_done:
    ret
# amx_request_perm() -> rax = 0 | -errno : arch_prctl(ARCH_REQ_XCOMP_PERM = 0x1023, XFEATURE_XTILEDATA = 18)
amx_request_perm:
    mov edi, 0x1023
    mov esi, 18
    mov eax, 158                    # arch_prctl
    syscall
    ret
```

## 6.4 `epoll` reactor fallback (rows 10, 11, 13, 35, 46)

The fallback backend of `AsyncNetPoller` when `io_uring` is unavailable. `epoll_event` is 12 bytes packed on x86-64 (events at offset 0, data at offset 4), so the block stores the two fields separately instead of using a naturally aligned 16-byte struct.

```asm
# ep_create() -> rax = epfd | -errno   (epoll_create1(EPOLL_CLOEXEC))
ep_create:
    mov edi, 0x80000
    mov eax, 291
    syscall
    ret
# ep_add(edi=epfd, esi=fd, edx=events) -> rax = 0 | -errno ; epoll_event is packed on x86-64: u32 events @0, u64 data @4 (12 bytes)
ep_add:
    sub rsp, 16
    mov dword ptr [rsp], edx
    mov dword ptr [rsp + 4], esi    # data = fd
    mov dword ptr [rsp + 8], 0
    mov edx, esi                    # fd
    mov esi, 1                      # EPOLL_CTL_ADD
    mov r10, rsp
    mov eax, 233                    # epoll_ctl
    syscall
    add rsp, 16
    ret
# ep_wait(edi=epfd, rsi=events*, edx=maxevents, r10d=timeout_ms) -> rax = ready count | -errno
ep_wait:
    mov eax, 232                    # epoll_wait
    syscall
    ret
```

## 6.5 Non-blocking TCP listener with `SO_REUSEPORT` (rows 10, 35)

`socket(AF_INET = 2, SOCK_STREAM + SOCK_NONBLOCK + SOCK_CLOEXEC = 0x80801, 0)` is syscall 41; the `sockaddr_in` is family (2 bytes), port in network byte order (2 bytes), address (4 bytes, `7F 00 00 01` is the little-endian dword `0x0100007F`) and 8 zero bytes. The caller passes the port already byte-swapped (`rol di, 8` of a host-order port).

```asm
# tcp_listen_loopback(edi=port in network byte order) -> rax = listening fd | -errno
tcp_listen_loopback:
    push rbx
    push r12
    sub rsp, 32
    mov r12d, edi
    mov edi, 2                      # AF_INET
    mov esi, 0x80801                # SOCK_STREAM | SOCK_NONBLOCK (0x800) | SOCK_CLOEXEC (0x80000)
    xor edx, edx
    mov eax, 41                     # socket
    syscall
    test rax, rax
    js .Lout
    mov ebx, eax
    mov dword ptr [rsp + 16], 1
    mov edi, ebx
    mov esi, 1                      # SOL_SOCKET
    mov edx, 2                      # SO_REUSEADDR
    lea r10, [rsp + 16]
    mov r8d, 4
    mov eax, 54                     # setsockopt
    syscall
    mov edi, ebx
    mov esi, 1
    mov edx, 15                     # SO_REUSEPORT: one acceptor per core
    lea r10, [rsp + 16]
    mov r8d, 4
    mov eax, 54
    syscall
    mov word ptr [rsp], 2           # sockaddr_in: family
    mov word ptr [rsp + 2], r12w    # port (already big-endian)
    mov dword ptr [rsp + 4], 0x0100007F   # 127.0.0.1 (bytes 7F 00 00 01)
    mov qword ptr [rsp + 8], 0
    mov edi, ebx
    mov rsi, rsp
    mov edx, 16
    mov eax, 49                     # bind
    syscall
    test rax, rax
    js .Lclose
    mov edi, ebx
    mov esi, 128                    # backlog
    mov eax, 50                     # listen
    syscall
    test rax, rax
    js .Lclose
    mov eax, ebx
    jmp .Lout
.Lclose:
    mov r12, rax
    mov edi, ebx
    mov eax, 3                      # close
    syscall
    mov rax, r12
.Lout:
    add rsp, 32
    pop r12
    pop rbx
    ret
```

## 6.6 `io_uring` round trip with a NOP request (rows 10, 35, 40)

Seed form of the asynchronous completion ring (`ASYNC` class): `io_uring_setup` 425, one `mmap` of the shared SQ/CQ rings (`IORING_FEAT_SINGLE_MMAP`, Linux >= 5.4) at offset 0 and one of the SQE array at `IORING_OFF_SQES` (0x10000000), a 64-byte SQE with opcode 0 (`IORING_OP_NOP`), tail publish, `io_uring_enter` 426 with `IORING_ENTER_GETEVENTS` (1), and the 16-byte CQE read back. Offsets are those of `io_uring_params` (120 bytes: `sq_off` at 40, `cq_off` at 80). A kernel without the feature returns `-38` (`-ENOSYS`) and the caller falls back to block 6.4.

```asm
# uring_nop_roundtrip() -> rax = user_data (0x1234) of the completed NOP | -errno
# single-mmap layout (IORING_FEAT_SINGLE_MMAP, Linux >= 5.4); io_uring_params is 120 bytes: sq_off @40, cq_off @80
uring_nop_roundtrip:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 128
    lea rdi, [rsp]
    xor eax, eax
    mov ecx, 15
    mov rdx, rdi
.Lzero:
    mov [rdx], rax
    add rdx, 8
    dec ecx
    jnz .Lzero
    mov edi, 4                      # entries
    mov rsi, rsp                    # params
    mov eax, 425                    # io_uring_setup
    syscall
    test rax, rax
    js .Ldone
    mov ebx, eax                    # ring fd
    test dword ptr [rsp + 20], 1    # params.features & IORING_FEAT_SINGLE_MMAP
    jz .Lnomap
    mov eax, [rsp + 40 + 24]        # sq_off.array
    mov ecx, [rsp]                  # sq_entries
    lea rsi, [rax + rcx*4]
    mov eax, [rsp + 80 + 20]        # cq_off.cqes
    mov ecx, [rsp + 4]              # cq_entries
    shl rcx, 4
    add rcx, rax
    cmp rsi, rcx
    cmovb rsi, rcx                  # ring_sz = max(sq end, cq end)
    xor edi, edi
    mov edx, 3                      # PROT_READ|PROT_WRITE
    mov r10d, 0x8001                # MAP_SHARED | MAP_POPULATE
    mov r8d, ebx
    xor r9d, r9d                    # IORING_OFF_SQ_RING = 0
    mov eax, 9
    syscall
    cmp rax, -4095
    jae .Lerr
    mov r12, rax                    # ring base
    xor edi, edi
    mov esi, [rsp]
    shl rsi, 6                      # sq_entries * 64-byte SQE
    mov edx, 3
    mov r10d, 0x8001
    mov r8d, ebx
    mov r9d, 0x10000000             # IORING_OFF_SQES
    mov eax, 9
    syscall
    cmp rax, -4095
    jae .Lerr
    mov r13, rax                    # SQE array base
    mov eax, [rsp + 40 + 4]         # sq_off.tail
    mov ecx, [r12 + rax]            # tail
    mov eax, [rsp + 40 + 8]         # sq_off.ring_mask
    mov edx, [r12 + rax]
    and edx, ecx                    # slot = tail & mask
    mov eax, edx
    shl rax, 6
    lea rdi, [r13 + rax]
    xor eax, eax
    mov [rdi], rax                  # opcode 0 = IORING_OP_NOP, flags/ioprio/fd cleared
    mov [rdi + 8], rax
    mov [rdi + 16], rax
    mov [rdi + 24], rax
    mov qword ptr [rdi + 32], 0x1234    # user_data
    mov eax, [rsp + 40 + 24]        # sq_off.array
    lea r8, [r12 + rax]
    mov [r8 + rdx*4], edx           # array[slot] = slot
    mov eax, [rsp + 40 + 4]
    inc ecx
    mov [r12 + rax], ecx            # publish tail (plain store is a release on x86-TSO)
    mov edi, ebx
    mov esi, 1                      # to_submit
    mov edx, 1                      # min_complete
    mov r10d, 1                     # IORING_ENTER_GETEVENTS
    xor r8d, r8d
    xor r9d, r9d
    mov eax, 426                    # io_uring_enter
    syscall
    test rax, rax
    js .Lerr
    mov eax, [rsp + 80 + 0]         # cq_off.head
    mov ecx, [r12 + rax]
    mov eax, [rsp + 80 + 8]         # cq_off.ring_mask
    and ecx, [r12 + rax]
    shl rcx, 4
    mov eax, [rsp + 80 + 20]        # cq_off.cqes
    add rax, r12
    mov r14, [rax + rcx]            # cqe.user_data
    mov rax, r14
    jmp .Ldone
.Lnomap:
    mov rax, -38                    # -ENOSYS: caller falls back to epoll
    jmp .Ldone
.Lerr:
.Ldone:
    add rsp, 128
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
```

## 6.7 CPUID and XCR0 feature probe for group E (rows 8, 19 and every gated row)

Returns a 17-bit mask (bit meanings in the comment). A bit for AVX2, VAES, VPCLMULQDQ, GFNI, AVX-512F, CD and VL is set only if both the CPUID bit and the matching `XCR0` state bits are set (`XGETBV` is executed only when `OSXSAVE` is 1), as required by arch doc 5.1 and 9.2 item 1.

```asm
# x86_probe_e() -> rax = feature mask for the group-E gates (CPUID bit AND, where needed, XCR0 state bits)
#  bit 0 AES-NI   1 PCLMULQDQ   2 RDRAND   3 RDSEED   4 SHA-NI   5 AVX2   6 AVX512F   7 AVX512CD
#  bit 8 VAES     9 VPCLMULQDQ  10 GFNI    11 BMI2    12 ADX     13 CLFLUSHOPT  14 CLWB  15 POPCNT  16 AVX512VL
x86_probe_e:
    push rbx
    xor r8d, r8d                    # result mask
    xor r10d, r10d                  # leaf 7 EBX
    xor r11d, r11d                  # leaf 7 ECX
    xor esi, esi                    # XCR0 low half
    mov eax, 1
    xor ecx, ecx
    cpuid
    mov r9d, ecx                    # leaf 1 ECX
    xor eax, eax
    cpuid
    cmp eax, 7
    jb .Lno7
    mov eax, 7
    xor ecx, ecx
    cpuid
    mov r10d, ebx
    mov r11d, ecx
.Lno7:
    bt r9d, 27                      # OSXSAVE
    jnc .Lnoxcr
    xor ecx, ecx
    xgetbv
    mov esi, eax
.Lnoxcr:
    bt r9d, 25
    jnc 1f
    or r8d, 1 << 0
1:  bt r9d, 1
    jnc 1f
    or r8d, 1 << 1
1:  bt r9d, 30
    jnc 1f
    or r8d, 1 << 2
1:  bt r10d, 18
    jnc 1f
    or r8d, 1 << 3
1:  bt r10d, 29
    jnc 1f
    or r8d, 1 << 4
1:  mov eax, esi
    and eax, 6
    cmp eax, 6                      # XCR0.SSE and XCR0.AVX both enabled
    jne .Lnoavx
    bt r10d, 5
    jnc 1f
    or r8d, 1 << 5
1:  bt r11d, 9
    jnc 1f
    or r8d, 1 << 8
1:  bt r11d, 10
    jnc 1f
    or r8d, 1 << 9
1:  bt r11d, 8
    jnc 1f
    or r8d, 1 << 10
1:  mov eax, esi
    and eax, 0xE6
    cmp eax, 0xE6                   # plus opmask, ZMM_Hi256, Hi16_ZMM
    jne .Lnoavx
    bt r10d, 16
    jnc 1f
    or r8d, 1 << 6
1:  bt r10d, 28
    jnc 1f
    or r8d, 1 << 7
1:  bt r10d, 31
    jnc 1f
    or r8d, 1 << 16
1:
.Lnoavx:
    bt r10d, 8
    jnc 1f
    or r8d, 1 << 11
1:  bt r10d, 19
    jnc 1f
    or r8d, 1 << 12
1:  bt r10d, 23
    jnc 1f
    or r8d, 1 << 13
1:  bt r10d, 24
    jnc 1f
    or r8d, 1 << 14
1:  bt r9d, 23
    jnc 1f
    or r8d, 1 << 15
1:  mov eax, r8d
    pop rbx
    ret
```

## 6.8 AES-128 key schedule and block encryption with AES-NI (rows 19, 20, 38, 39)

The key schedule uses `aeskeygenassist` with round constants 01..80, 1B, 36; the block function is `pxor` with round key 0, nine `aesenc`, one `aesenclast`. There are no table lookups, so timing is independent of the key and data. Secrets are cleared from `XMM1..XMM3` before return.

```asm
# aes128_expand_key(rdi=key16*, rsi=out 176 bytes) : 11 round keys, AES-NI key schedule (FIPS 197 5.2)
aes128_expand_key:
    movdqu xmm1, [rdi]
    movdqu [rsi], xmm1
    aeskeygenassist xmm2, xmm1, 0x01
    call .Lkstep
    movdqu [rsi + 16], xmm1
    aeskeygenassist xmm2, xmm1, 0x02
    call .Lkstep
    movdqu [rsi + 32], xmm1
    aeskeygenassist xmm2, xmm1, 0x04
    call .Lkstep
    movdqu [rsi + 48], xmm1
    aeskeygenassist xmm2, xmm1, 0x08
    call .Lkstep
    movdqu [rsi + 64], xmm1
    aeskeygenassist xmm2, xmm1, 0x10
    call .Lkstep
    movdqu [rsi + 80], xmm1
    aeskeygenassist xmm2, xmm1, 0x20
    call .Lkstep
    movdqu [rsi + 96], xmm1
    aeskeygenassist xmm2, xmm1, 0x40
    call .Lkstep
    movdqu [rsi + 112], xmm1
    aeskeygenassist xmm2, xmm1, 0x80
    call .Lkstep
    movdqu [rsi + 128], xmm1
    aeskeygenassist xmm2, xmm1, 0x1B
    call .Lkstep
    movdqu [rsi + 144], xmm1
    aeskeygenassist xmm2, xmm1, 0x36
    call .Lkstep
    movdqu [rsi + 160], xmm1
    pxor xmm1, xmm1                 # no key material left in registers
    pxor xmm2, xmm2
    pxor xmm3, xmm3
    ret
.Lkstep:
    pshufd xmm2, xmm2, 0xFF
    movdqa xmm3, xmm1
    pslldq xmm3, 4
    pxor xmm1, xmm3
    pslldq xmm3, 4
    pxor xmm1, xmm3
    pslldq xmm3, 4
    pxor xmm1, xmm3
    pxor xmm1, xmm2
    ret
# aes128_encrypt_block(rdi=round keys*, rsi=in16*, rdx=out16*) : no table lookups, constant time by construction
aes128_encrypt_block:
    movdqu xmm0, [rsi]
    movdqu xmm1, [rdi]
    pxor xmm0, xmm1
    mov ecx, 16
.Lround:
    movdqu xmm1, [rdi + rcx]
    aesenc xmm0, xmm1
    add ecx, 16
    cmp ecx, 160
    jb .Lround
    movdqu xmm1, [rdi + 160]
    aesenclast xmm0, xmm1
    movdqu [rdx], xmm0
    pxor xmm0, xmm0
    pxor xmm1, xmm1
    ret
```

## 6.9 GHASH multiply with `pclmulqdq` (rows 20, 36)

The GCM field multiply (reflected representation) as in the Intel carry-less multiplication white paper: four `pclmulqdq` partial products (imm8 0x00, 0x10, 0x01, 0x11), a 256-bit shift left by one, then the reduction for `x^128 + x^7 + x^2 + x + 1`. Inputs and output use the GCM wire byte order; `pshufb` reverses bytes on entry and exit.

```asm
# ghash_mul(rdi=X16* in/out, rsi=H16*) : X = X * H in GF(2^128) mod x^128+x^7+x^2+x+1, GCM wire byte order
# Intel carry-less multiplication white paper (Gueron/Kounavis) Algorithm 5: 4 x PCLMULQDQ + shift reduction
ghash_mul:
    movdqu xmm10, [rip + .Lbswap]
    movdqu xmm0, [rdi]
    movdqu xmm1, [rsi]
    pshufb xmm0, xmm10
    pshufb xmm1, xmm10
    movdqa xmm2, xmm0
    pclmulqdq xmm2, xmm1, 0x00      # a0*b0
    movdqa xmm3, xmm0
    pclmulqdq xmm3, xmm1, 0x10      # a0*b1
    movdqa xmm4, xmm0
    pclmulqdq xmm4, xmm1, 0x01      # a1*b0
    movdqa xmm5, xmm0
    pclmulqdq xmm5, xmm1, 0x11      # a1*b1
    pxor xmm3, xmm4
    movdqa xmm4, xmm3
    pslldq xmm4, 8
    psrldq xmm3, 8
    pxor xmm2, xmm4
    pxor xmm5, xmm3                 # xmm5:xmm2 = 256-bit product
    movdqa xmm6, xmm2
    psrld xmm6, 31
    movdqa xmm7, xmm5
    psrld xmm7, 31
    pslld xmm2, 1
    pslld xmm5, 1
    movdqa xmm8, xmm6
    psrldq xmm8, 12
    pslldq xmm7, 4
    pslldq xmm6, 4
    por xmm2, xmm6
    por xmm5, xmm7
    por xmm5, xmm8                  # product shifted left by one bit (reflected representation)
    movdqa xmm6, xmm2
    pslld xmm6, 31
    movdqa xmm7, xmm2
    pslld xmm7, 30
    movdqa xmm8, xmm2
    pslld xmm8, 25
    pxor xmm6, xmm7
    pxor xmm6, xmm8
    movdqa xmm7, xmm6
    psrldq xmm7, 4
    pslldq xmm6, 12
    pxor xmm2, xmm6
    movdqa xmm9, xmm2
    psrld xmm9, 1
    movdqa xmm3, xmm2
    psrld xmm3, 2
    movdqa xmm4, xmm2
    psrld xmm4, 7
    pxor xmm9, xmm3
    pxor xmm9, xmm4
    pxor xmm9, xmm7
    pxor xmm2, xmm9
    pxor xmm5, xmm2
    pshufb xmm5, xmm10
    movdqu [rdi], xmm5
    ret
.Lbswap:
    .byte 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0
```

## 6.10 SHA-256 compression, scalar (rows 19, 21)

One FIPS 180-4 block: message schedule on the stack, 64 rounds with `ror` and `bswap`, no secret-dependent branch or index, no SHA-NI needed. This is the x86-64 form of the Stage-1 `$std::hash` SHA-256 that the Stage-2 == Stage-3 hash gate relies on; the SHA-NI path of Stage 2 must produce the same words. The constant table `K[t]` follows the code (fractional parts of the cube roots of the first 64 primes).

```asm
# sha256_compress(rdi=state[8] u32*, rsi=block64*) : one FIPS 180-4 compression, scalar, constant time, no SHA-NI needed
sha256_compress:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 256                    # W[0..63]
    xor ecx, ecx
.Lload:
    mov eax, [rsi + rcx*4]
    bswap eax
    mov [rsp + rcx*4], eax
    inc ecx
    cmp ecx, 16
    jb .Lload
.Lsched:
    mov eax, [rsp + rcx*4 - 8]      # W[t-2]
    mov edx, eax
    ror edx, 17
    mov r8d, eax
    ror r8d, 19
    xor edx, r8d
    shr eax, 10
    xor edx, eax                    # sigma1
    mov eax, [rsp + rcx*4 - 60]     # W[t-15]
    mov r8d, eax
    ror r8d, 7
    mov r9d, eax
    ror r9d, 18
    xor r8d, r9d
    shr eax, 3
    xor r8d, eax                    # sigma0
    add edx, r8d
    add edx, [rsp + rcx*4 - 28]     # W[t-7]
    add edx, [rsp + rcx*4 - 64]     # W[t-16]
    mov [rsp + rcx*4], edx
    inc ecx
    cmp ecx, 64
    jb .Lsched
    mov eax, [rdi]
    mov ebx, [rdi + 4]
    mov r8d, [rdi + 8]
    mov r9d, [rdi + 12]
    mov r10d, [rdi + 16]
    mov r11d, [rdi + 20]
    mov r12d, [rdi + 24]
    mov r13d, [rdi + 28]
    lea r15, [rip + .Lk256]
    xor r14d, r14d
.Lrnd:
    mov ecx, r10d
    ror ecx, 6
    mov edx, r10d
    ror edx, 11
    xor ecx, edx
    mov edx, r10d
    ror edx, 25
    xor ecx, edx                    # Sigma1(e)
    mov edx, r11d
    xor edx, r12d
    and edx, r10d
    xor edx, r12d                   # Ch(e,f,g)
    add ecx, edx
    add ecx, r13d
    add ecx, [r15 + r14*4]
    add ecx, [rsp + r14*4]          # T1
    mov edx, eax
    ror edx, 2
    mov ebp, eax
    ror ebp, 13
    xor edx, ebp
    mov ebp, eax
    ror ebp, 22
    xor edx, ebp                    # Sigma0(a)
    mov ebp, eax
    or ebp, ebx
    and ebp, r8d
    mov esi, eax
    and esi, ebx
    or ebp, esi                     # Maj(a,b,c)
    add edx, ebp                    # T2
    mov r13d, r12d
    mov r12d, r11d
    mov r11d, r10d
    mov r10d, r9d
    add r10d, ecx                   # e = d + T1
    mov r9d, r8d
    mov r8d, ebx
    mov ebx, eax
    mov eax, ecx
    add eax, edx                    # a = T1 + T2
    inc r14d
    cmp r14d, 64
    jb .Lrnd
    add [rdi], eax
    add [rdi + 4], ebx
    add [rdi + 8], r8d
    add [rdi + 12], r9d
    add [rdi + 16], r10d
    add [rdi + 20], r11d
    add [rdi + 24], r12d
    add [rdi + 28], r13d
    add rsp, 256
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.balign 4
.Lk256:
    .long 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .long 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .long 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .long 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .long 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .long 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .long 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .long 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
```

## 6.11 Constant-time select, compare and zeroization gate (rows 19-27, 38)

Rules enforced by these routines and by the `$lint_secret_eq` lint of the crypto spec: no branch or load address depends on a secret; the compare accumulates differences with `or` and converts the result with `sub`/`shr` (no `jz` on secret data); the loop length is the public length. `secure_zero` is the non-elidable zeroization gate: `rep stosb` followed by `mfence`.

```asm
# ct_select_u64(rdi=cond (0 or 1), rsi=a, rdx=b) -> rax = cond ? a : b ; no branch, no secret-dependent address
ct_select_u64:
    neg rdi                         # 0 -> 0, 1 -> 0xFFFF...FFFF
    mov rax, rsi
    xor rax, rdx
    and rax, rdi
    xor rax, rdx
    ret
# ct_bytes_eq(rdi=a*, rsi=b*, rdx=n) -> eax = 1 if equal else 0 ; runs n iterations whatever the data (n is public)
ct_bytes_eq:
    xor eax, eax                    # accumulated difference
    test rdx, rdx
    jz .Lempty
    xor ecx, ecx
.Lacc:
    movzx r8d, byte ptr [rdi + rcx]
    xor r8b, [rsi + rcx]
    or al, r8b
    inc rcx
    cmp rcx, rdx
    jb .Lacc
.Lempty:
    movzx eax, al
    sub eax, 1                      # 0 -> 0xFFFFFFFF, 1..255 -> 0..254
    shr eax, 31                     # 1 iff the accumulated difference was zero
    ret
# secure_zero(rdi=ptr, rsi=len) : the non-elidable zeroization gate; rep stosb then a full fence
secure_zero:
    mov rcx, rsi
    xor eax, eax
    rep stosb
    mfence
    ret
```

## 6.12 `rdrand`/`rdseed` with bounded retry (row 22)

`RDRAND` retries up to 10 times and `RDSEED` up to 64 times, each failed attempt followed by `pause`; failure is reported in `RDX` so the caller falls back to `getrandom` (318). Hardware output is mixed into the DRBG but is never the sole entropy source (SP 800-90C, crypto spec).

```asm
# rdrand64_retry() -> rax = value, rdx = 0 ok | 1 failed ; Intel DRNG guide: retry up to 10 times when CF = 0
rdrand64_retry:
    mov ecx, 10
.Lrd:
    rdrand rax
    jc .Lrd_ok
    pause
    dec ecx
    jnz .Lrd
    xor eax, eax
    mov edx, 1
    ret
.Lrd_ok:
    xor edx, edx
    ret
# rdseed64_retry() -> rax = value, rdx = 0 ok | 1 failed ; RDSEED underflows more easily, so the budget is 64 and only a seed (never output) is taken
rdseed64_retry:
    mov ecx, 64
.Lrs:
    rdseed rax
    jc .Lrs_ok
    pause
    dec ecx
    jnz .Lrs
    xor eax, eax
    mov edx, 1
    ret
.Lrs_ok:
    xor edx, edx
    ret
```

## 6.13 Durable log primitives: `O_DIRECT`, `fdatasync`, `clwb` + `sfence` (rows 15, 38, 40, 43, 50)

`wal_open_direct` opens with `O_WRONLY + O_CREAT + O_DSYNC + O_DIRECT` (0x5041) and mode 0600; `wal_commit` writes with `pwrite64` (18) and then `fdatasync` (75), treating a short write as `-EIO`. With `O_DIRECT` the buffer address, length and file offset must be multiples of the logical block size (4096 is safe). `persist_range` is the persistent-memory path: `clwb` (or `clflushopt`, or `clflush`) over each 64-byte line, then `sfence`, because `clwb` and `clflushopt` are weakly ordered with respect to each other. At Stage 2 the `fdatasync` is normally submitted as `IORING_OP_FSYNC` and only its completion is the O(1) gate.

```asm
# persist_range(rdi=ptr, rsi=len, edx=mode 0 clwb | 1 clflushopt | 2 clflush) : write cache lines back, then order them
persist_range:
    test rsi, rsi
    jz .Lpdone
    lea rcx, [rdi + rsi]            # end
    and rdi, -64                    # first line
    cmp edx, 1
    je .Lopt
    ja .Lflush
.Lclwb:
    clwb [rdi]
    add rdi, 64
    cmp rdi, rcx
    jb .Lclwb
    jmp .Lfence
.Lopt:
    clflushopt [rdi]
    add rdi, 64
    cmp rdi, rcx
    jb .Lopt
    jmp .Lfence
.Lflush:
    clflush [rdi]                   # ordered with older stores by itself
    add rdi, 64
    cmp rdi, rcx
    jb .Lflush
.Lfence:
    sfence                          # CLWB/CLFLUSHOPT are weakly ordered: SFENCE makes the write-backs durable-ordered
.Lpdone:
    ret
# wal_open_direct(rdi=path*) -> rax = fd | -errno : openat(AT_FDCWD, path, O_WRONLY|O_CREAT|O_DIRECT|O_DSYNC, 0600)
wal_open_direct:
    mov rsi, rdi
    mov edi, -100                   # AT_FDCWD
    mov edx, 0x5041                 # O_WRONLY 1 | O_CREAT 0x40 | O_DSYNC 0x1000 | O_DIRECT 0x4000
    mov r10d, 0x180                 # 0600
    mov eax, 257
    syscall
    ret
# wal_commit(edi=fd, rsi=buf, rdx=len, rcx=offset) -> rax = 0 | -errno ; buf, len and offset must be multiples of 4096 (O_DIRECT)
wal_commit:
    push rbx
    mov rbx, rdx                    # expected length
    mov r10, rcx                    # pwrite64 offset
    mov r9d, edi                    # keep fd
    mov eax, 18                     # pwrite64
    syscall
    test rax, rax
    js .Lwal_out
    cmp rax, rbx
    jne .Lwal_short
    mov edi, r9d
    mov eax, 75                     # fdatasync: data + the metadata needed to read it back
    syscall
    jmp .Lwal_out
.Lwal_short:
    mov rax, -5                     # -EIO: a short O_DIRECT write is a failed commit
.Lwal_out:
    pop rbx
    ret
```

## 6.14 AVX-512 conflict detection histogram and AVX2 gather (rows 8, 14, 50, 51)

`hist16_conflict` adds one to `counts[idx[i]]` for 16 lanes even when indices repeat: `vpconflictd` gives every lane the set of earlier lanes with the same index, `vptestnmd` selects the pending lanes with no pending earlier duplicate (pairwise distinct indices), those lanes are gathered, incremented and scattered, and the pass repeats on the rest (the first pending lane always qualifies, so each pass retires at least one lane). Integer result is identical to the scalar loop. `gather8_f32` is the AVX2 gather with an all-ones mask (the instruction clears the mask register).

```asm
# hist16_conflict(rdi=counts u32*, rsi=idx u32* [16]) : counts[idx[i]] += 1 for 16 lanes, duplicates handled with AVX-512CD
hist16_conflict:
    vmovdqu32 zmm0, [rsi]
    vpconflictd zmm1, zmm0          # lane i: bitmask of earlier lanes holding the same index
    mov eax, 0xFFFF                 # lanes still pending
    vpbroadcastd zmm4, [rip + .Lone]
.Lpass:
    kmovw k1, eax
    vpbroadcastd zmm3, eax
    vptestnmd k2{k1}, zmm1, zmm3    # pending lanes with no pending earlier duplicate: pairwise-distinct indices
    kmovw k3, k2
    kmovw k4, k2
    vpxord zmm2, zmm2, zmm2
    vpgatherdd zmm2{k3}, [rdi + zmm0*4]
    vpaddd zmm2, zmm2, zmm4
    vpscatterdd [rdi + zmm0*4]{k4}, zmm2
    kmovw ecx, k2
    not ecx
    and eax, ecx
    jnz .Lpass
    vzeroupper
    ret
.balign 4
.Lone:
    .long 1
# gather8_f32(rdi=base f32*, rsi=idx u32* [8], rdx=out f32* [8]) : AVX2 gather, mask all-ones, mask register is consumed by the instruction
gather8_f32:
    vmovdqu ymm1, [rsi]
    vpcmpeqd ymm2, ymm2, ymm2
    vxorps ymm0, ymm0, ymm0
    vgatherdps ymm0, [rdi + ymm1*4], ymm2
    vmovups [rdx], ymm0
    vzeroupper
    ret
```

## 6.15 Bit-matrix common neighbours and CPU pinning (rows 6, 50, 51)

`bitset_and_popcount` is the inner loop of `common_neighbors_popcnt` over `BitPackedAdjGraph` rows (`and` then `popcnt`, gated on `CPUID.1:ECX[23]`). `pin_self_cpu` builds a 1024-bit `cpu_set_t` (128 bytes) with `bts` and calls `sched_setaffinity` (203) for the calling thread.

```asm
# bitset_and_popcount(rdi=a u64*, rsi=b u64*, rdx=nwords) -> rax : |N(u) & N(v)| for BitPackedAdjGraph rows
bitset_and_popcount:
    xor eax, eax
    xor ecx, ecx
    test rdx, rdx
    jz .Lpc_done
.Lpc:
    mov r8, [rdi + rcx*8]
    and r8, [rsi + rcx*8]
    popcnt r8, r8
    add rax, r8
    inc rcx
    cmp rcx, rdx
    jb .Lpc
.Lpc_done:
    ret
# pin_self_cpu(edi=cpu < 1024) -> rax = 0 | -errno : sched_setaffinity(0, 128, mask)
pin_self_cpu:
    sub rsp, 128
    mov r8d, edi
    mov rdi, rsp
    xor eax, eax
    mov ecx, 16
    rep stosq
    bts qword ptr [rsp], r8
    xor edi, edi                    # pid 0 = calling thread
    mov esi, 128
    mov rdx, rsp
    mov eax, 203
    syscall
    add rsp, 128
    ret
```

## 6.16 `abort`: signal, handler reset and trap, plus the per-OS forms (rows 1, 6)

`abort(3)` is the C library's hard stop and the model for `c_abort` of [`std-clib-library.md`](../../std/core/std-clib-library.md) (section 1.2: "immediate abort, `UD2`/`UDF`"). The Linux sequence is: unblock `SIGABRT` in the thread mask (`rt_sigprocmask`, 14), raise it on this thread (`getpid` 39, `gettid` 186, `tgkill` 234 with signal 6; `tgkill` rather than `kill` so that the signal is directed to the calling thread), and, if a user handler returned (the call comes back), reset the disposition to `SIG_DFL` (`rt_sigaction`, 13, with a 32-byte `kernel_sigaction`: handler, flags, restorer, mask) and raise again; the final `ud2` is the unreachable backstop. The routine was executed three ways (default disposition, a handler that returns, `SIGABRT` blocked before the call): every run ended by `SIGABRT` (shell status 134), and the returning handler ran exactly once before the reset. The sequence matches what `strace` showed for glibc 2.43 `abort` (`gettid`, `getpid`, `tgkill`).

```asm
# vt_abort() -> never returns; the Linux sequence of abort(3): unblock SIGABRT, tgkill(getpid, gettid, SIGABRT), then restore SIG_DFL,
# raise again (a user handler that returned must not survive) and trap with ud2
# syscalls: rt_sigprocmask 14, getpid 39, gettid 186, tgkill 234, rt_sigaction 13
.text
vt_abort:
    sub   rsp, 56
    mov   qword ptr [rsp], 0x20
    mov   edi, 1
    mov   rsi, rsp
    xor   edx, edx
    mov   r10d, 8
    mov   eax, 14
    syscall
    mov   eax, 39
    syscall
    mov   r8d, eax
    mov   eax, 186
    syscall
    mov   r9d, eax
    mov   edi, r8d
    mov   esi, r9d
    mov   edx, 6
    mov   eax, 234
    syscall
    mov   qword ptr [rsp + 8], 0
    mov   qword ptr [rsp + 16], 0
    mov   qword ptr [rsp + 24], 0
    mov   qword ptr [rsp + 32], 0
    mov   edi, 6
    lea   rsi, [rsp + 8]
    xor   edx, edx
    mov   r10d, 8
    mov   eax, 13
    syscall
    mov   edi, r8d
    mov   esi, r9d
    mov   edx, 6
    mov   eax, 234
    syscall
    ud2
```

The signal mask argument is a 64-bit set (bit `signal - 1`: `0x20` is `SIGABRT`), `SIG_UNBLOCK` is 1, and the size argument of both signal calls is 8 (`_NSIG / 8`), not the 128-byte libc `sigset_t`. Equivalent forms (tables only, not run):

| OS | Abort path | Hardware backstop |
| :--- | :--- | :--- |
| Linux | `tgkill(pid, tid, SIGABRT)` after unblocking (above) | `hlt` in glibc, `ud2` here |
| FreeBSD | `thr_kill` 433 or `kill` with `SIGABRT` | `ud2` |
| macOS | `__pthread_kill` 328 | `brk #0xC471` on Apple arm64, `ud2` on x86-64 |
| Windows | `RtlFailFast`/`__fastfail(FAST_FAIL_FATAL_APP_EXIT)` then `NtTerminateProcess` | `int 0x29` (x64), `brk #0xF003` (ARM64) |

Cross-check of block 6.2 against the C library on the build host: glibc 2.43 `pthread_create` (and `thrd_create`, which is the same code) issued `clone3` with `CLONE_VM|CLONE_FS|CLONE_FILES|CLONE_SIGHAND|CLONE_THREAD|CLONE_SYSVSEM|CLONE_SETTLS|CLONE_PARENT_SETTID|CLONE_CHILD_CLEARTID` (`strace`), i.e. the 6.2 flag set `0x350F00` plus `CLONE_SETTLS` (`0x80000`), with `stack` the lowest address and `stack_size` the length; the kernel-side join by `futex` on the cleared TID word is the same protocol as 6.1. The Darwin/BSD/NT abort numbers are recalled, not verified on host (`PENDING CONVENTION (R5-LIBC-01)`).

## 6.17 Test-driver helper `put_kv` (rows 1, 6)

The drivers 6.18 to 6.20 print `name=value` lines with this routine so that no libc is needed; it is linked with each of them (`ld driver.o put_kv.o`, plus the blocks 6.1 and 6.2 for `thread_spawn` and `futex_wait_shared`). Every driver links the same way: assemble each fence to its own object, `ld -o driver driver.o <helpers>.o`.

```asm
# put_kv(rdi = name, esi = length, rdx = value): writes "name=value\n" to fd 1 (decimal, no libc). Test-driver helper shared by the blocks that follow.
.globl put_kv
.text
put_kv:
    push  rbx
    sub   rsp, 32
    mov   rbx, rdx
    mov   rdx, rsi
    mov   rsi, rdi
    mov   edi, 1
    mov   eax, 1
    syscall
    lea   r8, [rsp + 31]
    mov   byte ptr [r8], 10
    mov   rax, rbx
    mov   ecx, 10
.Ldigit:
    xor   edx, edx
    div   rcx
    add   dl, '0'
    dec   r8
    mov   byte ptr [r8], dl
    test  rax, rax
    jnz   .Ldigit
    lea   rdx, [rsp + 32]
    sub   rdx, r8
    mov   rsi, r8
    mov   edi, 1
    mov   eax, 1
    syscall
    add   rsp, 32
    pop   rbx
    ret
```

## 6.18 Multi-thread stress test of the lock-free bump allocator (rows 1, 6, 9, 40; allocator in 5.20 of the std/core file)

Four `clone3` threads (block 6.2) each make 60,000 requests of 1 to 256 bytes with alignments 1, 8, 16 and 64 from one 16 MiB `arena_cas_*` arena; the total demand (about 31 MB of chunks plus padding) is larger than the arena on purpose so the exhaustion path runs under contention. A successful chunk is filled with the owner's tag and logged. After the joins (futex wait on the cleared TID word, block 6.1) a single thread audits with a one-byte-per-byte shadow map: **overlap** (a byte claimed by two chunks), **corruption** (a byte that no longer holds its owner's tag), **misalignment**, and any byte written beyond the final cursor. The audit also checks that padding is at most 63 bytes per successful request.

```asm
# Stress driver for arena_cas_*: 4 clone3 threads x 60000 allocations (1..256 bytes, alignments 1/8/16/64) into a 16 MiB arena that is too small on purpose,
# then a single-threaded audit with a one-byte-per-byte shadow map: overlap, corruption, misalignment, writes past the cursor.
# Needs arena_cas_* (previous block), thread_spawn, futex_wait_shared (6.1, 6.2 of the x86-64 group-E file). Exit status 0 = all checks passed.
.globl _start
.set NT, 4
.set NA, 60000
.set CAP, 0x1000000
.text
_start:
    # edge cases first: bad alignment, oversize, absurd alignment
    lea   rdi, [rip + arena]
    mov   esi, 0x1000
    mov   edx, 64
    call  arena_cas_init
    lea   rdi, [rip + arena]
    mov   esi, 8
    mov   edx, 3
    call  arena_cas_alloc
    cmp   rax, -22
    jne   .Lfail
    lea   rdi, [rip + arena]
    mov   rsi, 100
    mov   edx, 1
    call  arena_cas_alloc            # size > capacity (64) -> -12
    cmp   rax, -12
    jne   .Lfail
    lea   rdi, [rip + arena]
    mov   esi, 8
    movabs rdx, 0x8000000000000000
    call  arena_cas_alloc            # alignment 2^63: aligned offset beyond the capacity -> -12
    cmp   rax, -12
    jne   .Lfail
    # arena and shadow map: two anonymous mappings
    xor   edi, edi
    mov   esi, CAP
    mov   edx, 3
    mov   r10d, 0x22
    mov   r8, -1
    xor   r9d, r9d
    mov   eax, 9
    syscall
    cmp   rax, -4095
    jae   .Lfail
    mov   r12, rax                   # r12 = arena base
    xor   edi, edi
    mov   esi, CAP
    mov   edx, 3
    mov   r10d, 0x22
    mov   r8, -1
    xor   r9d, r9d
    mov   eax, 9
    syscall
    cmp   rax, -4095
    jae   .Lfail
    mov   r13, rax                   # r13 = shadow map
    lea   rdi, [rip + arena]
    mov   rsi, r12
    mov   edx, CAP
    call  arena_cas_init
    xor   ebx, ebx                   # thread index
.Lspawn:
    mov   rax, rbx
    shl   rax, 16
    lea   rdx, [rip + stacks]
    add   rdx, rax                   # stack base of thread rbx
    lea   rdi, [rip + worker]
    mov   rsi, rbx                   # arg = thread index
    mov   ecx, 65536
    lea   r8, [rip + tidwords]
    lea   r8, [r8 + rbx*8]
    call  thread_spawn
    test  rax, rax
    js    .Lfail
    inc   ebx
    cmp   ebx, NT
    jb    .Lspawn
    xor   ebx, ebx
.Ljoin:
    lea   rdi, [rip + tidwords]
    lea   rdi, [rdi + rbx*8]
.Lwait:
    mov   esi, dword ptr [rdi]
    test  esi, esi
    jz    .Ljoined
    push  rdi
    xor   edx, edx
    call  futex_wait_shared          # EAGAIN when the thread already exited: just re-test
    pop   rdi
    jmp   .Lwait
.Ljoined:
    inc   ebx
    cmp   ebx, NT
    jb    .Ljoin
    # audit. r14 = ok allocations, r15 = chunk bytes, counters in .bss
    xor   r14d, r14d
    xor   r15d, r15d
    xor   ebx, ebx                   # thread index
.Laudit_t:
    lea   rax, [rip + counts]
    mov   ecx, dword ptr [rax + rbx*4]
    add   r14, rcx
    mov   rax, rbx
    imul  rax, rax, NA * 16
    lea   rsi, [rip + logs]
    add   rsi, rax                   # rsi = log of thread rbx
.Laudit_e:
    test  ecx, ecx
    jz    .Laudit_next
    mov   rdi, qword ptr [rsi]       # chunk pointer
    mov   edx, dword ptr [rsi + 8]   # size
    mov   r8d, dword ptr [rsi + 12]  # alignment
    lea   r9, [r8 - 1]
    test  rdi, r9
    jz    .Laligned
    inc   qword ptr [rip + misaligned]
.Laligned:
    add   r15, rdx
    mov   r10, rdi
    sub   r10, r12                   # offset in arena
    lea   r11d, [ebx + 1]            # owner tag
    xor   r8d, r8d
.Lbytes:
    cmp   r8, rdx
    jae   .Lchunk_done
    lea   rax, [r13 + r10]
    cmp   byte ptr [rax + r8], 0
    je    .Lfree
    inc   qword ptr [rip + overlap]
.Lfree:
    mov   byte ptr [rax + r8], r11b
    mov   rax, rdi
    cmp   byte ptr [rax + r8], r11b
    je    .Lintact
    inc   qword ptr [rip + corrupt]
.Lintact:
    inc   r8
    jmp   .Lbytes
.Lchunk_done:
    add   rsi, 16
    dec   ecx
    jmp   .Laudit_e
.Laudit_next:
    inc   ebx
    cmp   ebx, NT
    jb    .Laudit_t
    # cursor, padding and the untouched tail
    lea   rdi, [rip + arena]
    call  arena_cas_used
    mov   rbx, rax                   # rbx = cursor
    mov   rcx, CAP
    sub   rcx, rbx                   # tail length
    lea   rsi, [r12 + rbx]
    xor   edx, edx
.Ltail:
    test  rcx, rcx
    jz    .Ltail_done
    cmp   byte ptr [rsi], 0
    je    .Ltail_ok
    inc   qword ptr [rip + corrupt]  # a write past the cursor: a chunk escaped the arena
.Ltail_ok:
    inc   rsi
    dec   rcx
    jmp   .Ltail
.Ltail_done:
    # report: ok allocations, failed (ENOMEM) allocations, cursor, chunk bytes, padding, misaligned, overlap, corrupt
    lea   rdi, [rip + s_ok]
    mov   esi, offset s_ok_len
    mov   rdx, r14
    call  put_kv
    mov   rdx, NT * NA
    sub   rdx, r14
    lea   rdi, [rip + s_oom]
    mov   esi, offset s_oom_len
    call  put_kv
    lea   rdi, [rip + s_cur]
    mov   esi, offset s_cur_len
    mov   rdx, rbx
    call  put_kv
    lea   rdi, [rip + s_chunk]
    mov   esi, offset s_chunk_len
    mov   rdx, r15
    call  put_kv
    mov   rdx, rbx
    sub   rdx, r15
    lea   rdi, [rip + s_pad]
    mov   esi, offset s_pad_len
    call  put_kv
    lea   rdi, [rip + s_mis]
    mov   esi, offset s_mis_len
    mov   rdx, qword ptr [rip + misaligned]
    call  put_kv
    lea   rdi, [rip + s_ov]
    mov   esi, offset s_ov_len
    mov   rdx, qword ptr [rip + overlap]
    call  put_kv
    lea   rdi, [rip + s_cor]
    mov   esi, offset s_cor_len
    mov   rdx, qword ptr [rip + corrupt]
    call  put_kv
    # verdict: no overlap, no corruption, no misalignment, chunk bytes <= cursor, padding <= 63 per allocation
    mov   rax, qword ptr [rip + overlap]
    or    rax, qword ptr [rip + corrupt]
    or    rax, qword ptr [rip + misaligned]
    jnz   .Lfail
    cmp   r15, rbx
    ja    .Lfail
    mov   rax, rbx
    sub   rax, r15
    imul  rcx, r14, 63
    cmp   rax, rcx
    ja    .Lfail
    xor   edi, edi
    jmp   .Lexit
.Lfail:
    mov   edi, 1
.Lexit:
    mov   eax, 231
    syscall

# worker(rdi = thread index): NA allocations, each chunk filled with tag = index + 1 and logged as (ptr, size, align)
worker:
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   r12, rdi                   # thread index
    mov   rax, r12
    imul  rax, rax, NA * 16
    lea   r14, [rip + logs]
    add   r14, rax                   # log cursor
    xor   r15d, r15d                 # successful allocations
    xor   r13d, r13d                 # i
.Lwi:
    imul  eax, r13d, 37
    lea   ecx, [r12 + r12*4]         # 5*idx
    imul  ecx, ecx, 20               # 100*idx
    add   eax, ecx
    add   eax, r12d
    and   eax, 255
    inc   eax                        # size 1..256
    mov   rbx, rax
    lea   ecx, [r13 + r12]
    and   ecx, 3
    lea   rdx, [rip + aligns]
    mov   edx, dword ptr [rdx + rcx*4]
    lea   rdi, [rip + arena]
    mov   rsi, rbx
    mov   ecx, edx
    push  rcx                        # keep the alignment
    call  arena_cas_alloc
    pop   rcx
    test  rax, rax
    js    .Lw_next                   # ENOMEM: nothing was changed
    mov   qword ptr [r14], rax
    mov   dword ptr [r14 + 8], ebx
    mov   dword ptr [r14 + 12], ecx
    add   r14, 16
    inc   r15d
    mov   rdi, rax
    lea   eax, [r12 + 1]
    mov   rcx, rbx
    rep stosb                        # fill the whole chunk with the owner tag
.Lw_next:
    inc   r13d
    cmp   r13d, NA
    jb    .Lwi
    lea   rax, [rip + counts]
    mov   dword ptr [rax + r12*4], r15d
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    xor   edi, edi
    mov   eax, 60                    # exit: ends this thread only (clone3 child)
    syscall

# put_kv(rdi = name, esi = length, rdx = value): "name=value\n" on fd 1
put_kv:
    push  rbx
    sub   rsp, 32
    mov   rbx, rdx
    mov   rdx, rsi
    mov   rsi, rdi
    mov   edi, 1
    mov   eax, 1
    syscall
    lea   r8, [rsp + 31]
    mov   byte ptr [r8], 10
    mov   rax, rbx
    mov   ecx, 10
.Ldigit:
    xor   edx, edx
    div   rcx
    add   dl, '0'
    dec   r8
    mov   byte ptr [r8], dl
    test  rax, rax
    jnz   .Ldigit
    lea   rdx, [rsp + 32]
    sub   rdx, r8
    mov   rsi, r8
    mov   edi, 1
    mov   eax, 1
    syscall
    add   rsp, 32
    pop   rbx
    ret

.section .rodata
s_ok:    .ascii "ok_allocs="
.set s_ok_len, . - s_ok
s_oom:   .ascii "enomem_allocs="
.set s_oom_len, . - s_oom
s_cur:   .ascii "cursor="
.set s_cur_len, . - s_cur
s_chunk: .ascii "chunk_bytes="
.set s_chunk_len, . - s_chunk
s_pad:   .ascii "padding_bytes="
.set s_pad_len, . - s_pad
s_mis:   .ascii "misaligned="
.set s_mis_len, . - s_mis
s_ov:    .ascii "overlap_bytes="
.set s_ov_len, . - s_ov
s_cor:   .ascii "corrupt_bytes="
.set s_cor_len, . - s_cor
.balign 4
aligns:  .long 1, 8, 16, 64

.bss
.balign 64
arena:     .skip 128
tidwords:  .skip 32
counts:    .skip 16
misaligned: .skip 8
overlap:   .skip 8
corrupt:   .skip 8
.balign 4096
stacks:    .skip 4 * 65536
logs:      .skip NT * NA * 16
```

Result of three consecutive runs on the host (exit status 0 each time):

| Run | successful allocations | `-12` allocations | final cursor | chunk bytes | padding bytes | misaligned | overlap bytes | corrupt bytes |
| :-: | -: | -: | -: | -: | -: | -: | -: | -: |
| 1 | 120731 | 119269 | 16777216 | 15512417 | 1264799 | 0 | 0 | 0 |
| 2 | 120770 | 119230 | 16777216 | 15518099 | 1259117 | 0 | 0 | 0 |
| 3 | 120748 | 119252 | 16777216 | 15515549 | 1261667 | 0 | 0 | 0 |

Negative control: the same driver linked with the `lock` prefix of the `cmpxchg` removed (`cmpxchg` alone is atomic only against interrupts on one core, not against other cores) reports 4.4 to 6.0 million overlapping bytes and a similar number of corrupted bytes in each of three runs, so the audit does detect lost updates. The three edge cases at the top of the driver (alignment 3, size larger than the capacity, alignment `2^63`) return `-22`, `-12` and `-12` as specified in 5.20. The cursor ends exactly at the capacity in every run because small requests keep fitting until the last byte is consumed.

## 6.19 Memory-ordering litmus tests: message passing and store buffering on two threads (rows 31, 7; spec `std-sync-library.md` 2.8)

Two programs on two `clone3` threads, five million and two million rounds. **Message passing (MP):** the producer stores `d1`, `d2` and then `flag = i` with plain `mov` (the Release store on x86-64); the consumer waits for `flag == i` with plain `mov` loads (the Acquire load), then reads `d2` before `d1` (opposite to the store order, to expose any load-load reordering) and counts a violation when either differs from `i`; an `ack` word per round lets the producer start the next round. **Store buffering (SB):** after a `lock xadd` barrier per round, thread 0 does `X = 1; r0 = Y` and thread 1 does `Y = 1; r1 = X`; the outcome `r0 = r1 = 0` is counted. The store is a plain `mov`, an `xchg` or `mov` + `mfence`, selected per run: these are the Relaxed/Release store, and the two lowerings of a SeqCst store (5.7 of the compilation engine).

```asm
# Memory-ordering litmus tests on two clone3 threads (x86-64, TSO). Needs thread_spawn, futex_wait_shared and put_kv.
#  MP (message passing): producer: d1 = i; d2 = i; flag = i (plain mov stores); consumer: wait flag == i, then read d2 then d1 (plain mov loads); both must equal i.
#     TSO keeps store-store and load-load order, so Release = Acquire = plain mov and the violation count must be 0.
#  SB (store buffering): per round both threads run  X=1 ; r = Y  (and Y=1 ; r = X) after a lock xadd barrier. r0 = r1 = 0 is ALLOWED for plain mov stores (the store buffer
#     lets the load pass the older store to another address), and forbidden when the store is xchg or mov+mfence (the SeqCst lowerings).
.globl _start
.set NMP, 5000000
.set NSB, 2000000
.text
_start:
    lea   rdi, [rip + mp_prod]
    lea   rsi, [rip + mp_cons]
    call  run_pair
    lea   rdi, [rip + s_mp]
    mov   esi, offset s_mp_len
    mov   rdx, qword ptr [rip + mp_bad]
    call  put_kv
    xor   ebx, ebx                   # mode 0 plain mov, 1 xchg, 2 mov + mfence
.Lmode:
    mov   dword ptr [rip + sbmode], ebx
    lea   rdi, [rip + bar]
    mov   qword ptr [rdi], 0
    lea   rdi, [rip + sb_t]
    mov   rsi, rdi
    call  run_pair
    xor   r8d, r8d                   # outcomes r0 = r1 = 0
    xor   ecx, ecx
    lea   r9, [rip + r0s]
    lea   r10, [rip + r1s]
.Lscan:
    cmp   dword ptr [r9 + rcx*4], 0
    jne   .Lnext
    cmp   dword ptr [r10 + rcx*4], 0
    jne   .Lnext
    inc   r8
.Lnext:
    inc   ecx
    cmp   ecx, NSB
    jb    .Lscan
    mov   rdx, r8
    lea   rdi, [rip + s_sb0]
    cmp   ebx, 1
    jne   .Lnot1
    lea   rdi, [rip + s_sb1]
.Lnot1:
    cmp   ebx, 2
    jne   .Lnot2
    lea   rdi, [rip + s_sb2]
.Lnot2:
    mov   esi, 28                    # all three labels are 28 bytes long
    call  put_kv
    inc   ebx
    cmp   ebx, 3
    jb    .Lmode
    xor   edi, edi
    mov   eax, 231
    syscall

# run_pair(rdi = function for thread 0, rsi = function for thread 1): spawns both with arg = 0 / 1 and joins them
run_pair:
    push  rbx
    push  r12
    mov   rbx, rsi
    mov   r12, rdi
    mov   rdi, r12
    xor   esi, esi
    lea   rdx, [rip + stack0]
    mov   ecx, 65536
    lea   r8, [rip + tid0]
    call  thread_spawn
    mov   rdi, rbx
    mov   esi, 1
    lea   rdx, [rip + stack1]
    mov   ecx, 65536
    lea   r8, [rip + tid1]
    call  thread_spawn
    lea   rdi, [rip + tid0]
    call  join_word
    lea   rdi, [rip + tid1]
    call  join_word
    pop   r12
    pop   rbx
    ret

# join_word(rdi = tid word): sleeps on the word the kernel clears and wakes at thread exit
join_word:
    push  rdi
.Ljw:
    mov   esi, dword ptr [rdi]
    test  esi, esi
    jz    .Ljw_done
    xor   edx, edx
    call  futex_wait_shared
    mov   rdi, qword ptr [rsp]
    jmp   .Ljw
.Ljw_done:
    pop   rdi
    ret

mp_prod:                             # arg ignored
    mov   ecx, 1
.Lp:
    mov   rax, rcx
    dec   rax
.Lp_wait:
    cmp   qword ptr [rip + ack], rax # wait until the consumer finished round i - 1
    jne   .Lp_wait
    mov   qword ptr [rip + d1], rcx
    mov   qword ptr [rip + d2], rcx
    mov   qword ptr [rip + flag], rcx   # the "Release" store: plain mov on x86
    inc   rcx
    cmp   rcx, NMP
    jbe   .Lp
    xor   edi, edi
    mov   eax, 60
    syscall

mp_cons:
    mov   ecx, 1
    xor   r8d, r8d
.Lc:
.Lc_wait:
    cmp   qword ptr [rip + flag], rcx   # the "Acquire" load: plain mov on x86
    jne   .Lc_wait
    mov   rax, qword ptr [rip + d2]     # read in the opposite order of the stores
    mov   rdx, qword ptr [rip + d1]
    cmp   rax, rcx
    je    .Lc_ok2
    inc   r8
.Lc_ok2:
    cmp   rdx, rcx
    je    .Lc_ok1
    inc   r8
.Lc_ok1:
    mov   qword ptr [rip + ack], rcx
    inc   rcx
    cmp   rcx, NMP
    jbe   .Lc
    mov   qword ptr [rip + mp_bad], r8
    xor   edi, edi
    mov   eax, 60
    syscall

# sb_t(rdi = 0 | 1): thread 0 stores xs[i] and loads ys[i]; thread 1 stores ys[i] and loads xs[i]
sb_t:
    lea   r9, [rip + xs]
    lea   r10, [rip + ys]
    lea   r11, [rip + r0s]
    test  edi, edi
    jz    .Lroles
    xchg  r9, r10                    # thread 1: my cell array = ys, the other = xs
    lea   r11, [rip + r1s]
.Lroles:
    mov   r8d, dword ptr [rip + sbmode]
    xor   ecx, ecx                   # i
.Lsb:
    mov   eax, 1
    lock xadd qword ptr [rip + bar], rax   # arrive
    lea   rdx, [rcx*2 + 2]
.Lbar:
    cmp   qword ptr [rip + bar], rdx       # no pause here: it would spread the two threads apart
    jb    .Lbar
    mov   eax, 1
    test  r8d, r8d
    jnz   .Lnotplain
    mov   qword ptr [r9 + rcx*8], rax      # X = 1 (plain store)
    jmp   .Lload
.Lnotplain:
    cmp   r8d, 1
    jne   .Lmf
    xchg  qword ptr [r9 + rcx*8], rax      # X = 1 as xchg (SeqCst store)
    jmp   .Lload
.Lmf:
    mov   qword ptr [r9 + rcx*8], rax      # X = 1 then mfence
    mfence
.Lload:
    mov   rax, qword ptr [r10 + rcx*8]     # r = Y
    mov   dword ptr [r11 + rcx*4], eax
    inc   ecx
    cmp   ecx, NSB
    jb    .Lsb
    xor   edi, edi
    mov   eax, 60
    syscall

.section .rodata
s_mp:  .ascii "mp_violations="
.set s_mp_len, . - s_mp
s_sb0: .ascii "sb_plain_mov_both_zero_____="
s_sb1: .ascii "sb_xchg_both_zero__________="
s_sb2: .ascii "sb_mov_mfence_both_zero____="
.bss
.balign 4096
stack0: .skip 65536
stack1: .skip 65536
.balign 128
d1:    .skip 128
d2:    .skip 128
flag:  .skip 128
ack:   .skip 128
bar:   .skip 128
tid0:  .skip 8
tid1:  .skip 8
sbmode: .skip 4
mp_bad: .skip 8
.balign 64
xs:    .skip NSB * 8
ys:    .skip NSB * 8
r0s:   .skip NSB * 4
r1s:   .skip NSB * 4
```

Results of four runs of the driver (20,000,000 MP rounds and 8,000,000 SB rounds per store variant in total):

| Test | Outcome counted | Run 1 | Run 2 | Run 3 | Run 4 | Allowed by x86-TSO | Allowed by the Vetra model |
| :--- | :--- | -: | -: | -: | -: | :--- | :--- |
| MP, plain `mov` store / load | consumer sees `flag == i` but stale `d1` or `d2` | 0 | 0 | 0 | 0 | no (stores stay in order, loads stay in order) | no for Release/Acquire; **yes for Relaxed** (a compiler or an ARM core may reorder: this test cannot show it on x86-64) |
| SB, plain `mov` store | `r0 = r1 = 0` | 208 | 1017 | 472 | 2695 | **yes** (a load may pass an older store to a different address through the store buffer) | yes (Relaxed, Release/Acquire) |
| SB, `xchg` store | `r0 = r1 = 0` | 0 | 0 | 0 | 0 | no | no (SeqCst) |
| SB, `mov` + `mfence` | `r0 = r1 = 0` | 0 | 0 | 0 | 0 | no | no (SeqCst) |

What it shows, and what it does not: on this CPU the Acquire/Release message-passing pattern costs nothing and held for every round, **and** a plain-store SeqCst lowering is observably wrong (the store-buffering outcome appears in roughly one round per 750 to 9,600), which is why the compilers emit `xchg` for the SeqCst store and `mov` for the Release store (the C11 mapping table of the source text was correct on this point). The zero-violation MP result is a property of TSO, not a proof of the Vetra rule: weakly ordered targets need the same test on AArch64 or RISC-V hardware, which this host cannot provide (the AArch64 and RISC-V lowerings in the AArch64 document 3.6 are assembled only).

## 6.20 Futex mutex contention test and spin-lock comparison (rows 6, 39, 40; mutex in 5.15 of the std/core file)

Each phase runs `T` threads, each doing 1,000,000 times `lock; counter = counter + 1` (a plain read-modify-write that only the lock keeps exact); `T * 1,000,000` must come out. Phase 1: one thread, `vt_fmutex_lock`/`vt_fmutex_unlock` (5.15) uncontended. Phase 2: four threads on the same mutex. Phase 3: four threads on the test-and-test-and-set spin lock at the end of the block (`xchg` only after the word was seen free, `pause` while it is not; the unlock is a plain `mov`, which is a Release store under TSO). Phase 4: four threads, no lock (the control). The elapsed time is read with `clock_gettime(CLOCK_MONOTONIC)` (228); the driver prints the counter and the aggregate cost per lock+unlock pair (wall time divided by all pairs of all threads, in tenths of a nanosecond; this is throughput cost, not the latency one thread sees).

```asm
# Contention test for mutex_lock/mutex_unlock: T threads each do 1,000,000 x { lock; counter = counter + 1 (plain load, inc, store); unlock }.
# Phases: 1 thread / mutex (uncontended cost), 4 threads / mutex, 4 threads / spin lock, 4 threads / no lock (the control that must lose updates).
# The mutex is vt_fmutex_lock/vt_fmutex_unlock of 5.15 of the std/core file; the spin lock is at the end of this block. Needs thread_spawn and futex_wait_shared (6.1, 6.2) and put_kv (6.17).
# Exit status 0 when every locked phase counted exactly T * 1,000,000.
.globl _start
.set ITER, 1000000
.text
_start:
    xor   ebx, ebx                   # phase 0..3
.Lphase:
    lea   rax, [rip + modes]
    mov   rcx, rbx
    shl   rcx, 4
    mov   rdx, qword ptr [rax + rcx]        # lock function
    mov   qword ptr [rip + lockfn], rdx
    mov   rdx, qword ptr [rax + rcx + 8]    # unlock function
    mov   qword ptr [rip + unlockfn], rdx
    lea   rax, [rip + nthr]
    movzx r12d, byte ptr [rax + rbx]        # number of threads in this phase
    mov   qword ptr [rip + counter], 0
    mov   dword ptr [rip + mtx], 0
    mov   eax, 228                   # clock_gettime(CLOCK_MONOTONIC)
    mov   edi, 1
    lea   rsi, [rip + ts0]
    syscall
    xor   r13d, r13d
.Lsp:
    mov   rax, r13
    shl   rax, 16
    lea   rdx, [rip + stacks]
    add   rdx, rax
    lea   rdi, [rip + worker]
    xor   esi, esi
    mov   ecx, 65536
    lea   r8, [rip + tids]
    lea   r8, [r8 + r13*8]
    call  thread_spawn
    inc   r13d
    cmp   r13d, r12d
    jb    .Lsp
    xor   r13d, r13d
.Ljn:
    lea   rdi, [rip + tids]
    lea   rdi, [rdi + r13*8]
.Ljw:
    mov   esi, dword ptr [rdi]
    test  esi, esi
    jz    .Ljd
    push  rdi
    xor   edx, edx
    call  futex_wait_shared
    pop   rdi
    jmp   .Ljw
.Ljd:
    inc   r13d
    cmp   r13d, r12d
    jb    .Ljn
    mov   eax, 228
    mov   edi, 1
    lea   rsi, [rip + ts1]
    syscall
    mov   rax, qword ptr [rip + ts1]
    sub   rax, qword ptr [rip + ts0]
    imul  rax, rax, 1000000000
    add   rax, qword ptr [rip + ts1 + 8]
    sub   rax, qword ptr [rip + ts0 + 8]    # elapsed ns
    mov   r14, rax
    mov   rax, r12
    imul  r15, rax, ITER                     # expected count
    # ns per operation x 10
    mov   rax, r14
    imul  rax, rax, 10
    xor   edx, edx
    div   r15
    mov   rbp, rax
    lea   rdi, [rip + s_cnt]
    mov   esi, offset s_cnt_len
    mov   rdx, qword ptr [rip + counter]
    call  put_kv
    lea   rdi, [rip + s_ns]
    mov   esi, offset s_ns_len
    mov   rdx, rbp
    call  put_kv
    cmp   ebx, 3
    je    .Lnext                      # the control phase is expected to lose updates
    cmp   qword ptr [rip + counter], r15
    jne   .Lfail
.Lnext:
    inc   ebx
    cmp   ebx, 4
    jb    .Lphase
    xor   edi, edi
    jmp   .Lexit
.Lfail:
    mov   edi, 1
.Lexit:
    mov   eax, 231
    syscall

worker:
    push  rbx
    mov   ebx, ITER
.Lw:
    lea   rdi, [rip + mtx]
    call  qword ptr [rip + lockfn]
    mov   rax, qword ptr [rip + counter]     # plain read-modify-write: only the lock keeps it exact
    inc   rax
    mov   qword ptr [rip + counter], rax
    lea   rdi, [rip + mtx]
    call  qword ptr [rip + unlockfn]
    dec   ebx
    jnz   .Lw
    pop   rbx
    xor   edi, edi
    mov   eax, 60
    syscall

nolock:
    xor   eax, eax
    ret

.section .rodata
.balign 8
modes: .quad vt_fmutex_lock, vt_fmutex_unlock, vt_fmutex_lock, vt_fmutex_unlock, spin_lock, spin_unlock, nolock, nolock
nthr:  .byte 1, 4, 4, 4
s_cnt: .ascii "counter="
.set s_cnt_len, . - s_cnt
s_ns:  .ascii "ns_per_op_x10="
.set s_ns_len, . - s_ns
.bss
.balign 128
counter: .skip 128
mtx:     .skip 128
lockfn:  .skip 8
unlockfn: .skip 8
ts0:     .skip 16
ts1:     .skip 16
tids:    .skip 32
.balign 4096
stacks:  .skip 4 * 65536

.text
# Test-and-test-and-set spin lock for comparison: xchg only when the word was seen free, pause while it is not.
# rdi = u32* state
spin_lock:
.Ltry:
    mov   eax, 1
    xchg  dword ptr [rdi], eax
    test  eax, eax
    jz    .Lspun
.Lwatch:
    pause
    cmp   dword ptr [rdi], 0
    jne   .Lwatch
    jmp   .Ltry
.Lspun:
    xor   eax, eax
    ret

# rdi = u32* state: a plain mov is a Release store under TSO (a compiler barrier is the only other requirement)
spin_unlock:
    mov   dword ptr [rdi], 0
    xor   eax, eax
    ret
```

Four runs (the host has 6 vCPUs, so 4 threads do not oversubscribe it; run 1 is the block exactly as printed linked with 5.15, runs 2 to 4 the identical code with the spin lock assembled as a separate object):

| Phase | counter (expected) | aggregate ns per lock+unlock pair, runs 1 / 2 / 3 / 4 |
| :--- | :--- | :--- |
| 1 thread, futex mutex | 1000000 (1000000) | 17.8 / 18.3 / 19.4 / 20.1 |
| 4 threads, futex mutex | 4000000 (4000000) | 68.3 / 56.0 / 62.2 / 62.8 |
| 4 threads, spin lock | 4000000 (4000000) | 76.7 / 77.4 / 82.7 / 83.4 |
| 4 threads, no lock | 1114641 to 1270692 of 4000000 | 3.5 to 3.9 (it loses 68 to 72 percent of the increments) |

Counting syscalls with `strace -c -f -e trace=futex` (which slows the program and shifts the timing) gave 7,921 `futex` calls, 2,932 of them failing with `EAGAIN` (the word changed before the kernel looked at it, which the protocol handles), for the 4,000,000 mutex-protected increments of phase 2 plus the 13 join waits: about 0.2 percent of the lock operations entered the kernel, the rest were one or two locked instructions. An uncontended pair costs about 18 ns on this 2.1 GHz CPU, i.e. two locked read-modify-writes of about 18 cycles each; the "5 nanoseconds" and "under 15 ns" figures quoted for an uncontended acquire in other texts are the cost of the one `lock cmpxchg` or of a hot loop on a faster clock, not of a lock+unlock pair here. Spinning lost to sleeping at 4 threads on 4 of the 6 vCPUs (the virtual CPUs are descheduled and the holder is preempted): the crossover is workload and platform dependent, which is why the library spins for a bounded `2 us` and then parks (execution engine 12.3, park/unpark).

## 6.21 Wait-on-address primitives per OS (table only; only the Linux row is executed)

All five systems expose the same primitive: *sleep if the word still holds the expected value; wake some waiters of the word*. The comparison and the sleep are atomic in the kernel, so a store followed by a wake can never be lost; every API allows **spurious wakeups**, so the caller always re-checks the word (the `xchg` in 5.15 is that re-check).

| System | Wait / wake call | Word size | Timeout | Notes and common defects |
| :--- | :--- | :--- | :--- | :--- |
| Linux | `futex` syscall 202: `FUTEX_WAIT` 0 / `FUTEX_WAKE` 1 (`FUTEX_WAIT_BITSET` 9 / `FUTEX_WAKE_BITSET` 10), or'ed with `FUTEX_PRIVATE_FLAG` 128 for in-process words; newer: `futex_waitv` 449 (several words), `futex_wake` 454, `futex_wait` 455, `futex_requeue` 456 (sizes 8, 16, 32, 64 bits; from Linux 6.7) | 32 bit for the classic call, naturally aligned | relative for `FUTEX_WAIT`, absolute for `*_BITSET` (`CLOCK_MONOTONIC`, or `CLOCK_REALTIME` with flag 256) | numbers checked against `asm/unistd_64.h` and `linux/futex.h` on the host. Defects: a non-private word shared between processes needs the non-private operations (a private wait is never woken by another process); `EAGAIN` and `EINTR` are normal returns; calling wake on every unlock when there is no waiter costs a syscall (keep the "waiters" state, 5.15) |
| Windows 8 and later | `WaitOnAddress(address, compare_address, size, milliseconds)` / `WakeByAddressSingle` / `WakeByAddressAll` (`Synchronization.lib`) | 1, 2, 4 or 8 bytes; `compare_address` points to a *copy* of the expected value | relative milliseconds, `INFINITE` | process-local; the size argument must equal the real width of the word (a mismatch compares the wrong bytes); `GetLastError` after a `FALSE` return distinguishes timeout; not run on this host |
| macOS (XNU) | `__ulock_wait` (syscall 515) / `__ulock_wake` (516), `__ulock_wait2` (542, absolute deadline); public wrapper `os_sync_wait_on_address` / `os_sync_wake_by_address_*` from macOS 14.4 | 32 bit (`UL_COMPARE_AND_WAIT`), 64 bit variant exists | microseconds (`__ulock_wait`) or nanosecond deadline (`__ulock_wait2`) | the syscall numbers and `UL_*` operation codes are private and unstable (use `libsystem`/the public wrapper in shipped code); numbers recalled from the XNU syscall table, not run |
| FreeBSD | `_umtx_op(obj, UMTX_OP_WAIT_UINT_PRIVATE, expected, ..., timeout)` / `UMTX_OP_WAKE_PRIVATE` (shared variants `UMTX_OP_WAIT_UINT`, `UMTX_OP_WAKE`) | 32 bit (`u_int`), or `long` for `UMTX_OP_WAIT` | `struct _umtx_time` (relative or absolute) | operation codes not listed here because they must be read from the target's `sys/umtx.h`; not run |
| OpenBSD / NetBSD | `futex(2)` (`FUTEX_WAIT`, `FUTEX_WAKE`, private flag), Linux-shaped | 32 bit | relative `timespec` | not run |

Hosted lowering rule: `AtomicU32::wait`/`notify_*` and the `Parker` map to the row of the target; on a target without such a call (`$baremetal`) they degrade to `wfe`/`sev`, `hlt` + IPI or `wfi` loops as in `std-sync-library.md` 8.4. The per-OS row of that table and the one in the execution engine (park/unpark) are the normative statement; this table adds the word sizes, timeout kinds and the defects.

## 6.22 Ring-0 non-blocking synchronizers: commit gates, counters, bounded ring, seqlock, epoch advance, litmus (row 53; spec `std-ring0-synchronizers-library.md`)

All routines follow the System V AMD64 ABI, use no stack and no syscall, never wait for another CPU, and return a status for every failure (bounded retry, then the caller goes asynchronous). They were linked with a private C test harness and run natively on four pinned threads (results in the spec, Section 20: forbidden litmus outcomes never seen, 4,000,000 gate calls, 200,000 six-way joins, 1,000,000 ring items, 2,000,000 seqlock writes, 500,000 mailbox messages, all exact). `lock`, `xchg` and `cmpxchg16b` behave identically at CPL 0. The sixth block needs ring 0 and was **assembled only**.

```asm
# r0s_cas64(rdi = word*, rsi = expected, rdx = desired) -> rax = observed value (committed iff rax == rsi); ONE attempt, wait-free
r0s_cas64:
    mov rax, rsi
    lock cmpxchg [rdi], rdx
    ret
# r0s_cas128(rdi = 16-byte aligned word*, rsi = expected[2]*, rdx = desired[2]*) -> eax = 1 committed | 0 failed; expected[] receives the observed pair (CPUID.1:ECX[13])
r0s_cas128:
    push rbx
    mov r8, rdx
    mov rax, [rsi]
    mov rdx, [rsi + 8]
    mov rbx, [r8]
    mov rcx, [r8 + 8]
    lock cmpxchg16b [rdi]
    sete r9b
    mov [rsi], rax
    mov [rsi + 8], rdx
    movzx eax, r9b
    pop rbx
    ret
# r0s_cas_inc_bounded(rdi = word*, esi = max_tries) -> rax = old value, edx = 0 committed | 1 bound exceeded (lock-free with a bound: the caller then goes asynchronous)
r0s_cas_inc_bounded:
    mov rax, [rdi]
.Lci_retry:
    lea rcx, [rax + 1]
    lock cmpxchg [rdi], rcx
    jz .Lci_ok
    dec esi
    jnz .Lci_retry
    mov edx, 1
    ret
.Lci_ok:
    xor edx, edx
    ret
# r0s_counter_add(rdi = counter*, rsi = delta) -> rax = previous value ; wait-free
r0s_counter_add:
    mov rax, rsi
    lock xadd [rdi], rax
    ret
# r0s_dep_arrive(rdi = counter32*) -> eax = 1 last arriver | 0 more outstanding | 2 over-arrival ; wait-free (one lock xadd)
r0s_dep_arrive:
    mov eax, -1
    lock xadd [rdi], eax
    cmp eax, 1
    je .Lda_last
    jg .Lda_more
    mov eax, 2
    ret
.Lda_last:
    mov eax, 1
    ret
.Lda_more:
    xor eax, eax
    ret
# r0s_mailbox_post(rdi = slot*, rsi = message != 0) -> rax = 0 posted | the non-zero value found (slot full): one lock cmpxchg
r0s_mailbox_post:
    xor eax, eax
    lock cmpxchg [rdi], rsi
    ret
# r0s_mailbox_take(rdi = slot*) -> rax = message or 0: one xchg (implicitly locked); the receiver never waits for a sender
r0s_mailbox_take:
    xor eax, eax
    xchg [rdi], rax
    ret
```

The bounded multi-producer multi-consumer ring is the Vyukov sequence-stamped ring: positions on separate cache lines, claim by CAS, payload then release-store of the cell sequence (a plain `mov` under TSO). A producer that claimed a cell and was interrupted leaves it `slot not ready` for the consumers, who return instead of waiting.

```asm
# ring layout: enq_pos @0, deq_pos @64, mask @128, cells* @136 ; cell = { u64 seq @0, u64 data @8 } (16 bytes), cell[i].seq initialised to i
# r0s_ring_push(rdi = ring*, rsi = value, edx = max_tries) -> eax = 0 ok | 1 full | 2 bound exceeded
r0s_ring_push:
    mov r8, [rdi + 128]
    mov r9, [rdi + 136]
    mov rax, [rdi]
.Lpu_retry:
    mov rcx, rax
    and rcx, r8
    shl rcx, 4
    add rcx, r9
    mov r10, [rcx]
    sub r10, rax
    jz .Lpu_claim
    js .Lpu_full
    mov rax, [rdi]
    dec edx
    jnz .Lpu_retry
    mov eax, 2
    ret
.Lpu_claim:
    lea r10, [rax + 1]
    lock cmpxchg [rdi], r10
    jz .Lpu_commit
    dec edx
    jnz .Lpu_retry
    mov eax, 2
    ret
.Lpu_commit:
    mov [rcx + 8], rsi
    lea r10, [rax + 1]
    mov [rcx], r10
    xor eax, eax
    ret
.Lpu_full:
    mov eax, 1
    ret
# r0s_ring_pop(rdi = ring*, rsi = out u64*, edx = max_tries) -> eax = 0 ok | 1 empty (or slot not ready) | 2 bound exceeded
r0s_ring_pop:
    mov r8, [rdi + 128]
    mov r9, [rdi + 136]
    mov rax, [rdi + 64]
.Lpo_retry:
    mov rcx, rax
    and rcx, r8
    shl rcx, 4
    add rcx, r9
    mov r10, [rcx]
    lea r11, [rax + 1]
    sub r10, r11
    jz .Lpo_claim
    js .Lpo_empty
    mov rax, [rdi + 64]
    dec edx
    jnz .Lpo_retry
    mov eax, 2
    ret
.Lpo_claim:
    lock cmpxchg [rdi + 64], r11
    jz .Lpo_commit
    dec edx
    jnz .Lpo_retry
    mov eax, 2
    ret
.Lpo_commit:
    mov r10, [rcx + 8]
    mov [rsi], r10
    lea r10, [rax + r8 + 1]
    mov [rcx], r10
    xor eax, eax
    ret
.Lpo_empty:
    mov eax, 1
    ret
```

The seqlock keeps writers exclusive without a lock: the second writer fails at once (`r0s_seq_write_begin` returns 0) and the caller takes the asynchronous path. The reader loads the sequence, copies the payload and compares the sequence again; on x86-64 no fence instruction is needed (TSO keeps load-load and store-store order); on AArch64 and RISC-V the barriers of `vetra-bootstrap-arch-aarch64.md` 3.7 are required.

```asm
# r0s_seq_write_begin(rdi = seq*) -> eax = 1 odd value published | 0 another writer is inside (never waits)
r0s_seq_write_begin:
    mov rax, [rdi]
    test al, 1
    jnz .Lsw_busy
    lea rdx, [rax + 1]
    lock cmpxchg [rdi], rdx
    sete al
    movzx eax, al
    ret
.Lsw_busy:
    xor eax, eax
    ret
# r0s_seq_write_end(rdi = seq*): back to even; the caller stored the payload between begin and end (plain movs; store-store order is architectural under TSO)
r0s_seq_write_end:
    add qword ptr [rdi], 1
    ret
# r0s_seq_read2(rdi = seq*, rsi = data[2]*, rdx = out[2]*, ecx = max_tries) -> eax = 0 consistent copy | 1 bound exceeded (obstruction-free, bounded)
r0s_seq_read2:
.Lsr_retry:
    mov rax, [rdi]
    test al, 1
    jnz .Lsr_again
    mov r8, [rsi]
    mov r9, [rsi + 8]
    cmp rax, [rdi]
    jne .Lsr_again
    mov [rdx], r8
    mov [rdx + 8], r9
    xor eax, eax
    ret
.Lsr_again:
    pause
    dec ecx
    jnz .Lsr_retry
    mov eax, 1
    ret
```

Epoch advance for the asynchronous grace period: a slot holds `(epoch << 1) | active`; the global epoch advances (one CAS) only if every **active** slot already shows the current epoch; idle slots never block it. The scan is bounded by the CPU count.

```asm
# r0s_epoch_try_advance(rdi = global_epoch*, rsi = slots* (u64 per CPU: epoch << 1 | active), edx = ncpu) -> eax = 1 advanced | 0 some active CPU is behind (or the CAS lost)
r0s_epoch_try_advance:
    mov rax, [rdi]
    xor ecx, ecx
.Lep_scan:
    cmp ecx, edx
    jae .Lep_cas
    mov r8, [rsi + rcx * 8]
    test r8b, 1
    jz .Lep_next
    shr r8, 1
    cmp r8, rax
    jne .Lep_behind
.Lep_next:
    inc ecx
    jmp .Lep_scan
.Lep_cas:
    lea rcx, [rax + 1]
    lock cmpxchg [rdi], rcx
    sete al
    movzx eax, al
    ret
.Lep_behind:
    xor eax, eax
    ret
```

Litmus kernels used by the harness (each thread runs one of these per round after a shared start flag). SB with a plain store is the only outcome-visible case on x86-TSO; `mfence` and `xchg` forbid it; MP, LB and IRIW cannot fail on TSO.

```asm
# r0s_sb_plain(rdi = mine*, rsi = other*) -> eax : X = 1 ; r = Y   (store buffering, plain mov store)
r0s_sb_plain:
    mov dword ptr [rdi], 1
    mov eax, [rsi]
    ret
# r0s_sb_mfence: the same with mfence between the store and the load (forbids r1 = r2 = 0)
r0s_sb_mfence:
    mov dword ptr [rdi], 1
    mfence
    mov eax, [rsi]
    ret
# r0s_sb_xchg: the store is an xchg (implicitly locked, a full barrier): forbids r1 = r2 = 0
r0s_sb_xchg:
    mov eax, 1
    xchg [rdi], eax
    mov eax, [rsi]
    ret
# r0s_mp_write(rdi = data*, rsi = flag*): message passing, producer: data = 1 ; flag = 1
r0s_mp_write:
    mov dword ptr [rdi], 1
    mov dword ptr [rsi], 1
    ret
# r0s_mp_read(rdi = flag*, rsi = data*) -> eax = flag | (data << 1): consumer loads flag, then data; (flag = 1, data = 0) must never appear
r0s_mp_read:
    mov eax, [rdi]
    mov edx, [rsi]
    shl edx, 1
    or eax, edx
    ret
# r0s_lb_t(rdi = mine*, rsi = other*) -> eax : r = X ; Y = 1   (load buffering: both threads reading 1 is forbidden on TSO)
r0s_lb_t:
    mov eax, [rdi]
    mov dword ptr [rsi], 1
    ret
# r0s_load / r0s_store1: single plain load and store (IRIW: two writers, two readers loading in opposite orders)
r0s_load:
    mov eax, [rdi]
    ret
r0s_store1:
    mov dword ptr [rdi], 1
    ret
```

Privileged forms of the same protocols (ring 0 only; assembled with `as --64`, **not run**: they fault at CPL 3): bounded interrupt masking that restores the saved flag, local `invlpg`/`invpcid`, an x2APIC IPI and EOI by `wrmsr`, the idle `monitor`/`mwait` and `sti; hlt` pairs (idle loop only, never inside a gate), a protection-key write and the per-CPU base read.

```asm
# r0s_irq_save() -> rax = RFLAGS before cli (bounded masked section: the caller restores with r0s_irq_restore)
r0s_irq_save:
    pushfq
    pop rax
    cli
    ret
# r0s_irq_restore(rdi = saved RFLAGS): re-enable only if IF was set before (nesting-safe)
r0s_irq_restore:
    test edi, 0x200
    jz .Lirq_done
    sti
.Lirq_done:
    ret
# r0s_tlb_invlpg_local(rdi = linear address*) and r0s_pcid_invalidate(rdi = type 0..3, rsi = 16-byte descriptor*): CPUID.7.0:EBX[10] for invpcid
r0s_tlb_invlpg_local:
    invlpg [rdi]
    ret
r0s_pcid_invalidate:
    invpcid rdi, [rsi]
    ret
# r0s_apic_ipi_x2apic(edi = destination x2APIC id, esi = vector): ICR is MSR 0x830, destination in EDX, fixed delivery, physical mode; posted, nothing is waited for
r0s_apic_ipi_x2apic:
    mov ecx, 0x830
    mov eax, esi
    mov edx, edi
    wrmsr
    ret
# r0s_apic_eoi_x2apic(): EOI is MSR 0x80B
r0s_apic_eoi_x2apic:
    xor eax, eax
    xor edx, edx
    mov ecx, 0x80B
    wrmsr
    ret
# idle loop only, outside every gate: monitor a line then mwait (CPUID.05H), and the race-free sti; hlt
r0s_idle_monitor_wait:
    mov rax, rdi
    xor ecx, ecx
    xor edx, edx
    monitor rax, ecx, edx
    xor eax, eax
    xor ecx, ecx
    mwait eax, ecx
    ret
r0s_idle_sti_hlt:
    sti
    hlt
    ret
# r0s_pkru_write(edi = PKRU value): opens or closes a protection-key window in one bounded instruction (not a lock)
r0s_pkru_write:
    mov eax, edi
    xor ecx, ecx
    xor edx, edx
    wrpkru
    ret
# r0s_percpu_base() -> rax = self pointer stored at gs:[0] (per-CPU block; gs base set by the kernel, swapgs on ring change)
r0s_percpu_base:
    mov rax, gs:[0]
    ret
```

AMD `invlpgb` and `tlbsync` (broadcast TLB invalidation without IPIs, CPUID `Fn8000_0008.EBX[3]`) also assemble with the host `as` (checked as two bare mnemonics) and were not run. Verify cells: the `invlpgb` operand encoding in `rax`/`edx`/`ecx` (AMD APM Vol. 3) and the per-CPU base layout (OS-defined).

# 7. Gap list, verify cells and inconsistencies

**Cells flagged "verify against ..."** (rows 2, 3, 4, 5, 19, 21, 24, 27, 28, 45, 48): row 2 PE subsystem value 10 for UEFI applications (PE/COFF specification); row 3 DMA coherence on non-coherent root complexes; row 4 `ioctl` request numbers of GPIO v2 and SPI (kernel UAPI headers); row 5 the QEMU IRQ-replay harness (environment); row 19 the Intel DOITM enable/CPUID location (SDM Vol. 2/3 and Intel guidance); row 21 `CPUID.7.1:EAX` bits for SHA512, SM3, SM4 (SDM Vol. 2A); row 24 floating-point arithmetic requirements of FN-DSA (draft FIPS 206); row 27 kTLS socket option numbers (kernel UAPI); row 28 the Philox known-answer values (Random123 reference); row 45 availability of a QEMU harness on the build host (environment, not a manual fact); row 48 DRM `ioctl` request numbers (`drm.h`). Section 5 also marks row 14 (`PEXT`/`PDEP` speed on pre-Zen-3 AMD) and row 48 as verify items.

**Gaps (content the specs do not give, found while writing the rows).**
- The four `std-db*` specs define no durability or storage primitive of their own; `O_DIRECT`, `fdatasync` and `clwb` belong to the embedded stores re-exported from the file library (`std-file-sqlite-hdf5-binary-library.md`, group C) and to `database-engine.md` (group B). The rows here still give the primitives (block 6.13) because the dataframe writers, workers outbox, ORM/auth audit trail and `.vgr` writer name a strict durability fence.
- No spec states which x86-64 syscall flags the Stage-2 `$tc` workers use beyond the arch doc 2.1.1 list; block 6.2 omits `CLONE_SETTLS` and leaves the TLS pointer to the runtime.
- AVX-512 `vpscatterdd` is used in block 6.14; the simd spec lists scatter but gives no x86 instruction name; this file supplies it (Vol. 2C, AVX-512F).
- Intel AMX is referenced by the simd and arch docs but no group-E spec has an AMX kernel; only the permission request (block 6.3) is given.

**Threading, atomics and allocator additions (6.17 to 6.21).** Executed on the host: the stress, litmus and contention drivers (results in 6.18 to 6.20, all with the Linux `clone3` + `futex` pair of 6.1 and 6.2). Not executed: every non-Linux entry of the 6.21 table; the wake on `CLONE_CHILD_CLEARTID` is the shared (non-private) form, which is why the joins use `futex_wait_shared`. The litmus drivers show the store-buffering outcome on TSO but cannot show a message-passing violation; that control needs a weakly ordered CPU. The libc-visible behaviour of the same primitives (`pthread_mutex_lock`, `thrd_create`) is in the std/core file 5.15.

**Inconsistencies between spec documents and the x86-64 doc.**
1. Top-half latency: arch doc 9.5 says the ISR vector ack is `<50ns`; the interrupts spec (top-half budget) and the bus spec (section 1.1 table) say the whole top half is `< 1 us` / `<= 1 us`. They are compatible only if "ack" and "whole top half" are different quantities; the arch doc should say so.
2. The multi-arch table `vetra-bootstrap-tables-std-sys-net-db-sci.md` lists `std-kernel-library.md` as "Stage 0/1" because of raw `$sys_*` syscalls, but the kernel spec is a capability/page-table/IPC library that needs Stage 2; the seed's `$sys_*` are not `$std::kernel`. The same table gives `clone` as `56`/`220` in one cell (220 is AArch64); this file uses `56` and `435` only.
3. `vetra-bootstrap-tables-std-sys-net-db-sci.md` marks `std-process-library.md` Stage 1 with `$sys_exit` only; this file keeps that but separates the exit-only subset (Stage 1) from spawn/pipes/affinity (Stage 2).
4. The brief says NASM directives are not allowed in `asm` fences, while the arch doc 2.1 and 2.2.5 examples are written in NASM syntax; the blocks here are GNU `as` Intel syntax only.

# 8. Coverage check

Computed from `inventory.json` and from the rows of section 3 of this file: group E documents = 53 = systems 10 + net 4 + db 5 + crypto 9 + science 7 + backend 6 + devtools 7 + graphics-flow 2 + graphs 3; table rows in this file = 53; `asm` fences in this file = 26 (15 earlier + `vt_abort`, 6.16 + `put_kv`, the allocator stress driver, the litmus drivers and the mutex contention driver, 6.17 to 6.20 + the six ring-0 synchronizer blocks of 6.22); flagged "verify" rows = 11.
