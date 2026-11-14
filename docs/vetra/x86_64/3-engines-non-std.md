# VETRA x86-64 PHASE-0 CONVERSION TABLE: GROUP B (`engines` 16 + `non-std` 16)

- **NOTE**: x86-64-only companion of [`../vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](../vetra-bootstrap-tables-cli-conv-eng-nonstd.md) Sections 3, 4, 7.3, 7.4 (multi-arch). Each of the 32 specifications below gets one row that says how it is brought up on x86-64 starting from the phase-0 assembly seed (`vetra/bootstrap/primitive/primitive_x86_64.asm`, [`../vetra-asm-self-hosting-bootstrap.md`](../vetra-asm-self-hosting-bootstrap.md) Section 3, Section 15 `Vetra-0`, Section 16 syscall and binary formats; register roles, syscall wrappers, emitters and ELF layout in [`../vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) Sections 1-4). Index and language-construct byte table: [`0-index.md`](0-index.md), [`1-seed-contract.md`](1-seed-contract.md).
- **NOTE**: Stage meaning: Stage 0 = the assembly host compiler; Stage 1 = `bootstrap_compiler.vtra` in `Vetra-0` compiled by Stage 0; Stage 2 = the full compiler built by Stage 1; Stage 3 = Stage 2 rebuilt by itself (`sha256(stage2) == sha256(stage3)`, else `ERR_BOOT_012`). Stage 0 and Stage 1 are single-threaded and seed-synchronous (compilation-engine Section 15.10 "Bootstrap exception"); the non-blocking contract NB-01..NB-10 starts to apply at Stage 2.
- **NOTE**: no new error codes are introduced. Seed failures reuse `ERR_BOOT_001..016`; Stage-2+ failures name the existing enum of the spec (`ERR_COMP_*`, `ERR_INTERP_*`, `ERR_VMEM_*`, `ERR_DEBUG_*`, `ERR_DBE_*`, `ERR_NETE_*`, `ERR_DIST_*`, `ERR_PROC_*`, `ERR_RGX_*`/`ERR_RE_*`, `ERR_SECENG_*`, `ERR_TENSOR_*`, `ERR_TEST_*`, `ERR_TRN_*`, `ERR_WUBE_*`, and the `ERR_<LIB>_*` enum of each non-std library).
- **NOTE**: the dev host may be a KVM guest without `/dev/kvm`, without `CR4.PCE`/`rdpmc` grants and without bare-metal privileges. Rows whose x86-64 mechanism is CPL-0 only (VMX/SVM instructions, `wrmsr`, `cli/sti`, TSC-deadline MSR, `ENCLS`) say so and are tested under `$baremetal` or skipped when the capability probe fails; they never gate the seed.

# 1. SEED SUBSET (WHICH ROWS EXIST BEFORE STAGE 2, AND IN WHAT ORDER)

Only 8 of the 32 specifications have any presence before Stage 2, and none of the 16 `non-std` libraries has one. Lowering order is topological over the dependencies named in the specs ([`../../engines/execution-engine.md`](../../engines/execution-engine.md) Section 1.2, [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 11):

| Order | Row | Seed artifact (Stage 0/1) | Depends on |
| :-: | :-: | :--- | :--- |
| S1 | 7 `memory-safety.md` | 17 MiB `mmap` RW bump arena in `R15`/`R12`..`R14` regions; never RWX; no `munmap` | none (first syscall of `_start`) |
| S2 | 4 `execution-engine.md` | `_start` (`xor ebp,ebp`, argc/argv from `[rsp]`), `exit_group` 231 | S1 |
| S3 | 10 `process-and-hardware-control.md` | `$sys_open/read/write/close/exit` as `openat` 257 / `read` 0 / `write` 1 / `close` 3 / `exit_group` 231, `fchmod` 91 | S2 |
| S4 | 1 `compilation-engine.md` | `emit_*`, `patch_rel32`, `fnv1a64`, ELF64 writer (arch Sections 2.2, 3.1) | S1, S3 |
| S5 | 11 `regex-parser-engine.md` | none as an engine; Stage 1 lexer uses hand-written ASCII class loops (`cmp al, imm8` ranges) | S4 (Stage 1 is compiled by S4) |
| S6 | 12 `security-and-cryptography.md` | SHA-256 and FNV-1a in `Vetra-0` for the hash gate (shift/or rotates, `& 0xFFFFFFFF`) | S4, S5 |
| S7 | 14 `testing-and-benchmarking.md` | driver-level exit-status comparison (`0`, `1`, `7`) and the `fnv1a64` self-test; no `$test` runner | S3, S6 |
| S8 | 3 `debug-engine.md` | shared trap stub in every emitted program: `write(2, msg)` then `exit_group(1)`; `ud2` (`0F 0B`) for unreachable; no `int3`, no `ptrace` | S3, S4 |

Not in the seed on x86-64 although a spec says "seed": `interpreter-engine.md` Section 13 (metacircular seeding) exists for ISAs that have no assembly seed; x86-64 has `primitive_x86_64.asm`, so the interpreter is Stage 2 here (row 6) and `ERR_INTERP_SEED_TARGET_UNSUPPORTED` cannot occur for this target.

# 2. EXHAUSTIVE CONVERSION TABLE (32 SPECIFICATIONS)

## 2.1 `engines` rows 1-16

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 | Stage-2+ lowering on x86-64 | Execution class and gate bound | Determinism + verification check |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | [`compilation-engine.md`](../../engines/compilation-engine.md) `vetrac`, `$std::compiler::driver` | Stage 0 (the seed emitter is the engine's phase-0 form); full engine Stage 2 | `emit_byte/emit_dword/emit_qword/emit_fn_prologue/emit_fn_epilogue`, `patch_rel32` (±2 GiB check, `ERR_BOOT_004`), `fnv1a64`, ELF64 writer (`ET_EXEC`, base `0x400000`, entry `0x4000B0`, 2 `PT_LOAD`, no section headers); syscalls `openat` 257, `read` 0, `write` 1, `close` 3, `mmap` 9, `fchmod` 91, `exit_group` 231 | VIR to MIR to bytes (engine Section 5): REX/ModRM/SIB encoder, `rel32` calls, relocations `R_X86_64_64` 1, `PC32` 2, `PLT32` 4, `32S` 11, `GOTPCRELX` relaxed to `lea`, `TPOFF32` 23; output `ET_DYN` PIE plus `PT_GNU_STACK`; SysV ABI (`RDI,RSI,RDX,RCX,R8,R9`); PE32+ `0x8664` for Win64; AVX2 `CPUID.7.0:EBX[5]`, AVX-512F `EBX[16]` (+`XCR0[7:5]`), BMI2 `EBX[8]` | Seed: seed-synchronous. Stage 2: ASYNC per pass; 3 SYNC-GATEs (module-DAG verdict CAS, per-shard epoch CAS, final publish = one `renameat2` 316 or CAS), each `<= gate_ops_max` = 256 memory ops (PENDING R3-NB-01), non-normative p99 `<= 20 us` | `sha256(stage2) == sha256(stage3)` (`ERR_BOOT_012`); zero timestamps, no `.note.gnu.build-id`; layout by key `(section, align desc, input order)`; encodings cross-checked by two assemblers (arch Section 10); `ERR_COMP_RELOC_OVERFLOW` on `rel32` miss |
| 2 | [`database-engine.md`](../../engines/database-engine.md) `$std::dbengine` (`DbEngine`) | Stage 2: needs `$vmem`, `$async`, B+Tree/LSM; Stage 1 has no database | none (flat TSV through `$sys_*` only if a tool wants it) | WAL `pwrite64` 18 + `fdatasync` 75, `O_DIRECT` = `0x4000` (x86-64 value) with 4096-aligned buffers; page 4 KiB slotted; `mmap` `MAP_SHARED`; SSE4.2 `crc32` for page/WAL checksum (`CPUID.1:ECX[20]`); AVX2 `vpcmpgtd`+`vpmovmskb` B+Tree node search; MANIFEST swap `renameat2` 316; `io_uring` 425/426/427 | ASYNC; SYNC-GATEs only the strict durability fence (one `fdatasync`/FUA per group commit) and the atomic MANIFEST pointer swap (one rename); each O(1) amortized | WAL bytes and page images are pure functions of the transaction log and LSN order; crash-injection replay must reproduce identical page `sha256`; errors are `DbEngineError` (`ERR_DBE_*`) |
| 3 | [`debug-engine.md`](../../engines/debug-engine.md) `$std::debug` | Stage 1 for the trap stub; Stage 2 for the engine (needs `ptrace`, DWARF, `$handle`) | shared trap stub in emitted programs: `write` fd 2 then `exit_group(1)`; `ud2` for unreachable; Stage 0 itself has no trap handler (failure = exit status `1` with an `ERR_BOOT_*` tag) | `ptrace` 101 (`ATTACH` 16, `PEEKTEXT` 1, `POKETEXT` 4, `POKEUSER` 6, `CONT` 7, `SINGLESTEP` 9, `GETREGS` 12, `SETREGS` 13; `user_regs_struct` = 27 x 8 B); `int3` = `0xCC`, report `RIP-1`; `DR0-DR3` addresses, `DR6` status, `DR7` control (`L0..L3` bits 0,2,4,6; `RW` bits 16+4n; `LEN` bits 18+4n, `10b` = 8 B); `RFLAGS.TF` (bit 8) single step; `offsetof(struct user, u_debugreg)` = 848; `process_vm_writev` 311; CFI from `.eh_frame` | ASYNC; SYNC-GATEs: trap top half (ack + slot commit, `< 50 ns`), 1-byte breakpoint patch (+ one page flip if needed), DR arm (at most 4 address + 1 `DR7` `POKEUSER`), redaction zeroization | patch journal restores `.text` byte-exact (`sha256` of `.text` equal before/after a session); TTD replay yields identical register traces; hardware breakpoints limited to 4 (`ERR_DEBUG_HW_SLOTS_EXHAUSTED`) |
| 4 | [`execution-engine.md`](../../engines/execution-engine.md) `$std::runtime` (`$tc`, `$pu`, `$mem`) | Stage 0/1 only for the `_start` loader contract (Section 1.2 phases 1-2); runtime Stage 2 | `_start`: `xor ebp,ebp`, `rdi=[rsp]` argc, `rsi=rsp+8` argv, `call`, `mov edi,eax`, `exit_group` 231; no threads, no TLS, no `futex` | `clone3` 435 (`CLONE_VM,FS,FILES,SIGHAND,THREAD,SYSVSEM,SETTLS`); TLS `arch_prctl` 158 `ARCH_SET_FS` `0x1002`; `futex` 202 (`WAIT_PRIVATE` 128, `WAKE_PRIVATE` 129); `sched_setaffinity` 203; `mbind` 237; PB-FCFE `lock cmpxchg16b` (`CPUID.1:ECX[13]`); `clflushopt`/`clwb`/`movntdq`+`sfence`; `pause`; `xchg` for `$stmac` pointer swap | ASYNC runtime; closed SYNC-GATE list with bounds: ISR top half `< 50 ns`, slot commit = one 128-bit CAS `< 100 ns`, TLB/page commit per page, capability/ECC trap, zeroization, durability fence, superblock flip = one 8 B store | scheduler order never alters output (order by key, NB-06); seed `_start` exit-code equality; ring-0 slot commit test (arch Section 4); missing `CX16` = `ERR_BOOT_006` |
| 5 | [`flowchart-parser-engine.md`](../../engines/flowchart-parser-engine.md) `$std::flowchart` | Stage 2: needs `$stmac`, `$pl`, SIMD, Tarjan/Sugiyama | none (Vetra-0 has `$if/$else`, no flowchart) | structural indexer SSE2 `pcmpeqb`+`pmovmskb` (baseline), AVX2 `vpcmpeqb` (`CPUID.7.0:EBX[5]`, `XCR0[2:1]=11b`), AVX-512BW `vpcmpeqb k` (`EBX[30]`); `tzcnt`/`bsf` for positions; CSR `u32` arrays for Tarjan SCC and dominators; layout float code without FMA contraction | COMPUTE/ASYNC; only gate = one CAS commit of the `$rob` retire pointer (`__pipeline__` slot class), O(1) | SSE2, AVX2 and scalar scanners yield the identical token stream (differential test); layout floats identical across widths (no `vfmadd*` contraction, MXCSR `0x1F80`); `ERR_FPE_*` enum |
| 6 | [`interpreter-engine.md`](../../engines/interpreter-engine.md) `$std::interpreter` | Stage 2: needs full language, `$vmem`, JIT workers; x86-64 has an asm seed so Section 13 metacircular seeding is not used | none (AOT compilation by Stage 0/1 builds the compiler) | Tier-1 32-bit words, opcode `w >> 24`, direct-threaded `jmp qword ptr [table+rcx*8]` replicated per handler (Section 3.3); Tier-2 copy-and-patch stencils (rel32 and `48 B8` imm64 holes); JIT memory `mmap` prot 3 then `mprotect` 10 prot 5, never RWX; I-cache: hardware coherent, no flush; cross-modifying code `membarrier` 324 `SYNC_CORE` (32, register 64); entry-cell publish `xchg`; dual mapping via `memfd_create` 319 (IB-02) | dispatch COMPUTE (slice `1 ms`), compile ASYNC; SYNC-GATEs: seal per blob `<= seal_blob_max` 64 KiB (16 pages, one `mprotect`; no I-cache step on x86), entry publish (one 8 B store), OSR/deopt top half `O(max_frame_regs)`, zeroization `<= 4096` B (IB-04) | stencil bytes are fixed templates, holes patched in sorted order, blob `sha256` stable; Tier 0/1/2 differential equality; IEEE-754 binary64 via SSE2 only (no x87); `ERR_INTERP_WX_VIOLATION`, `ERR_INTERP_ICACHE_SYNC_FAILED` (x86: only `membarrier` failure) |
| 7 | [`memory-safety.md`](../../engines/memory-safety.md) `$std::vmem` | Stage 1 (bump arena); tiers, borrow checker, MPK Stage 2 | one `mmap(NULL,17 MiB,3,0x22,-1,0)` RW arena, error test `cmp rax,-4095; jae` (`ERR_BOOT_002`), never RWX, no `munmap` | six tiers over `mmap`/`madvise` 28/`mremap` 25/`mprotect` 10; guard pages `PROT_NONE`; MPK `wrpkru` `0F 01 EF`, `rdpkru` `0F 01 EE` (`CPUID.7.0:ECX[3]` PKU, `[4]` OSPKE), `pkey_alloc` 330, `pkey_mprotect` 329; hugepages `MAP_HUGETLB 0x40000`, `MADV_HUGEPAGE` 14; active-set flip `lock cmpxchg16b`; `compact_64` pointers = plain `mov` | ASYNC; SYNC-GATEs: mapping/page-table commit `<= gate_pin_pages_max` 512 pages, pin commit, secret zeroization `<= 4096` B, capability/ECC trap (`#PF`/`#MC` via signal on alt stack) | no raw address reaches output bytes (arena ASLR-independent); translation-table epoch order is deterministic; `ERR_VMEM_WX_VIOLATION`, `ERR_VMEM_ALLOCATED_SPACE_VIOLATION`; `Stage 2 == Stage 3` unaffected by placement |
| 8 | [`network-engine.md`](../../engines/network-engine.md) `NetEngine`, `$std::net` | Stage 2: needs `$async`, rings; seed is offline | none (offline local bootstrap) | `io_uring` 425/426/427 (SQE 64 B, CQE 16 B), `epoll_create1` 291, `epoll_ctl` 233, `epoll_pwait` 281; `socket` 41, `accept4` 288, `sendmmsg` 307, `recvmmsg` 299; `AF_XDP` family 44 + `bpf` 321; SwissTable probe `pcmpeqb`+`pmovmskb`+`tzcnt`; HTTP scanner AVX2 `vpcmpeqb`; hugepage rings; kTLS `setsockopt` `SOL_TLS` (verify against `linux/tls.h`) | ASYNC; SYNC-GATEs: NIC completion top half `< 50 ns` + slot commit, DMA slab page-table commit `<= 512` pages, key zeroization `<= 4096` B | parser output identical for scalar, SSE2, AVX2 paths; golden pcap replay; frame bytes canonical; `ERR_NETE_*` |
| 9 | [`networking-and-distributed.md`](../../engines/networking-and-distributed.md) `$std::net`, `$std::dist` | Stage 2: sockets, Raft/Paxos need async runtime | none (single-process bootstrap) | `socket` 41, `bind` 49, `listen` 50, `connect` 42, `sendmsg` 46; `recvmmsg` 299; `movbe` (`CPUID.1:ECX[22]`) / `bswap` for network order; QUIC AEAD via AES-NI + PCLMULQDQ; DPDK vector Rx; RDMA doorbell = store to mapped UAR after `sfence` (vendor rule, verify against the NIC manual) | ASYNC; SYNC-GATEs: persisted term/vote durability fence (one `fdatasync`), RDMA MR pin page-table commit `<= 512` pages | Raft log bytes and commit-index monotonicity; seeded deterministic simulation; codec round-trip goldens; `ERR_DIST_*` |
| 10 | [`process-and-hardware-control.md`](../../engines/process-and-hardware-control.md) `$std::process`, `$std::time`, `$std::interrupts` | Stage 0/1 (exit and file operations only); rest Stage 2 | `exit_group` 231, `openat` 257, `write` 1, `fchmod` 91; argv via `[rsp+8]`; no spawn, no counters | `clone3` 435 + `execveat` 322, `pidfd_open` 434, `kill` 62, `sched_setaffinity` 203, `perf_event_open` 298 + mmap page `rdpmc` (`CR4.PCE` granted by the kernel), `rdtsc/rdtscp`, TSC invariant `CPUID.80000007H:EDX[8]`, `timerfd_create` 283, `rt_sigprocmask` 14 for hosted `en/dis-en`; `cli/sti`, `wrmsr` TSC-deadline `0x6E0` only `$baremetal` | ASYNC; COMPUTE for counters; SYNC-GATE only for privileged MMIO/MSR timer arming and the checkpoint durability fence | exit-status table e2e; counter values never enter output bytes; `ERR_PROC_HOSTED_PRIVILEGE` when privileged form is used hosted |
| 11 | [`regex-parser-engine.md`](../../engines/regex-parser-engine.md) `$std::regex` | Stage 1 as hand-written loops; engine Stage 2 | Stage 1 lexer: `movzx eax, byte [rsi]` + `cmp al, 'a'`/`'z'` range tests, no automaton | DFA step `movzx` + `mov r, [tbl+state*256+byte]`; prefilter SSE2 `pcmpeqb`, AVX2, AVX-512 VBMI `vpermb` (`CPUID.7.0:ECX[1]`), `vpshufb` nibble LUT; `popcnt` (`CPUID.1:ECX[23]`), `tzcnt`; arbitration `lock cmpxchg` on `ArbitrationCell{u64 best}` | COMPUTE/ASYNC; one gate-class atomic: winner `cmpxchg` (O(1)) | winner = smallest packed `(p<<40)\|end`, independent of fork completion order; scalar, table and SIMD matchers differential on the regex corpus; `ERR_RGX_*`/`ERR_RE_*` |
| 12 | [`security-and-cryptography.md`](../../engines/security-and-cryptography.md) `$std::runtime::security`, `ct` | Stage 1 (SHA-256 for the hash gate); rest Stage 2 | SHA-256 and FNV-1a in `Vetra-0`: rotates as `(x>>n)\|(x<<(32-n))` masked to 32 bits (no rotate operator in the seed), constants of FIPS 180-4; `sha256sum` as the cross-check | AES-NI `aesenc` `66 0F 38 DC` (`CPUID.1:ECX[25]`), PCLMULQDQ `66 0F 3A 44` (`ECX[1]`), SHA-NI `sha256rnds2` `0F 38 CB` (`CPUID.7.0:EBX[29]`), `rdrand` `0F C7 /6` (retry 10), `rdseed` `/7`, `getrandom` 318; `$const_time` = `cmov`, no secret branch/index; `$hardened`: `lfence`, retpoline, `endbr64` `F3 0F 1E FA`, CET shadow stack; `mlock` 149, `madvise` `DONTDUMP` 16, `WIPEONFORK` 18 | COMPUTE kernels; ASYNC entropy wait and attestation; SYNC-GATE `secure_zero` only up to `max_secret_frame_bytes` 4096 (larger regions quarantined, wiped ASYNC) | SHA-256("abc") = `ba7816bf 8f01cfea 414140de 5dae2223 b00361a3 96177a9c b410ff61 f20015ad`; SHA-NI vs software bit-identical; constant-time verifier on emitted code (Section 2.5); `ERR_SECENG_*` |
| 13 | [`tensor-engine.md`](../../engines/tensor-engine.md) `$std::tensor`, `$std::linalg` | Stage 2: needs `$vmem`, fused lowering; deferred in seed | none | GEMM micro-kernels AVX2+FMA3 `vfmadd231ps` (`CPUID.1:ECX[12]`), AVX-512F, `vdpbf16ps` (`CPUID.7.1:EAX[5]`); AMX: `arch_prctl(0x1023,18)`, `ldtilecfg` (64 B config), `tdpbf16ps`, `tilezero`, `tileloadd`, `tilestored`, `tilerelease` (`CPUID.7.0:EDX[24]` TILE, `[22]` BF16, `[25]` INT8, `XCR0[18:17]`); `vzeroupper` before calls | COMPUTE host metadata; ASYNC kernels; SYNC-GATE: operand pin/descriptor commit at submission (`<= 512` pages) and TDR top half | reduction order fixed (Section 2.7) so results are bit-identical across thread counts; FMA vs mul+add pinned per target; AMX accumulates fp32; tolerance tests per dtype; `ERR_TENSOR_*` |
| 14 | [`testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) `$std::testing`, `$std::profiler` | Stage 1 (exit-status harness); `$test` runner Stage 2 | driver compares exit status (`0`, `1`, `7`) and runs the `fnv1a64` self-test (`""` = `0xCBF29CE484222325`, `"a"` = `0xAF63DC4C8601EC8C`) | `lfence; rdtsc` / `rdtscp` timers (invariant TSC probe), `perf_event_open` 298 + `rdpmc`, coverage counters `inc byte [rip+x]`, `mfence` for race tests | `$bench` COMPUTE on a pinned worker; SYNC-GATEs: timer read/PMU arm/sample commit (Section 8.7) and registry+seed commit, each `<= 256` ops | PRNG schedule seeds committed before concurrency; benchmark numbers never enter build hashes; golden vectors; `ERR_TEST_*` |
| 15 | [`translational-engine.md`](../../engines/translational-engine.md) `$std::translate` | Stage 2: needs toolchains and cache | none (pure assembly seed) | C-ABI thunks (SysV classification, Win64 shuffle with 32 B shadow space), `call [rip+disp32]` `FF 15` through GOT/IAT, lazy bind by one aligned 8 B store, `vzeroupper` + MXCSR/x87 CW restore at the boundary, `sigaltstack` 131 + `rt_sigaction` 13 for foreign faults | ASYNC; SYNC-GATEs: PinGuard pin commit, GIL transition, fault top half on alt stack, call-site pointer publish (one store) | cache key = `sha256(source+toolchain+flags)`, bridge bytes identical; native-transpile vs foreign result equivalence (`ERR_TRN_EQUIVALENCE_MISMATCH`) |
| 16 | [`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md) `WeightsUpdateEngine`, `$std::dl` | Stage 2: needs tensors and `$vmem`; deferred in seed | none | `vfmadd231ps` gradient accumulation, pairwise summation, `vcvtps2ph`/`vcvtph2ps` (F16C `CPUID.1:ECX[29]`), `vcvtneps2bf16` (AVX512-BF16), NaN/Inf screen by integer exponent mask or `vpclassps` (AVX512DQ), MXCSR untouched; epoch swap `lock cmpxchg16b` | COMPUTE/ASYNC; SYNC-GATEs: gradient-buffer pin commit, epoch commit (one CAS), divergence trap top half | accumulation order is a fixed index tree (never float atomics) so weights are bit-identical across thread counts; gradient check vs finite differences; `ERR_WUBE_*` |

## 2.2 `non-std` rows 17-32

None of these libraries is in the seed (earliest Stage 2: each needs `$async`, `$handle`, `$stmac`, `$vmem` and the std libraries it imports). Their "seed equivalent" is therefore "none" and the column states the first primitive their first use needs.

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 | Stage-2+ lowering on x86-64 | Execution class and gate bound | Determinism + verification check |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 17 | [`lib-net-edge-library.md`](../../non-std/net/lib-net-edge-library.md) `$lib::net::edge` | Stage 2: DNS/gateway need sockets and `$async` | none; first primitive: `socket` 41 | DNS over UDP `sendto` 44/`recvfrom` 45; Maglev lookup (`crc32`-seeded permutation); token bucket on vDSO `clock_gettime` (no syscall); nftables/WireGuard via `AF_NETLINK` (16) `sendmsg` 46; XDP via `bpf` 321 | no own gate; ASYNC network, COMPUTE `select_target`/`acquire`/`lookup_cached` | Maglev table byte-identical for the same backend set; rate limiter tested with a fixed clock; `ERR_EDGE_*` |
| 18 | [`lib-net-nat-library.md`](../../non-std/net/lib-net-nat-library.md) `$lib::net::nat` | Stage 2: slab tables and per-packet COMPUTE | none; first primitive: 16-bit one's-complement add (`add`/`adc`) | RFC 1624 incremental checksum (snippet 5.12), port byte swap `xchg al,ah`/`rol ax,8`, flow hash `crc32`, SwissTable probe `pcmpeqb`; kernel offload by netlink or `AF_XDP` 44; STUN cookie `0x2112A442` | COMPUTE per packet; only gate `nat-revoke` top half + slot commit (`< 50 ns`, `lock cmpxchg16b`) | incremental checksum equals full recompute (differential + fuzz); bindings ordered by key; `ERR_NAT_*` |
| 19 | [`lib-sys-cluster-library.md`](../../non-std/sys/lib-sys-cluster-library.md) `$lib::sys::cluster` | Stage 2: gossip/lease need async and time | none; first primitive: `clock_gettime` (vDSO, `rdtscp` inside) | gossip over UDP `sendto` 44; Ketama vnode points hashed then sorted; fencing-token `cmp` on `u64`; address bands in 128-bit `add/adc`; retired gossip key zeroized | no own gate; ASYNC remote ops, COMPUTE ring lookup `O(log NV)` | same membership gives the same ring and `RingDelta` on every node (sorted by `(hash, node id)`); `ERR_CLUSTER_*` |
| 20 | [`lib-sys-ipc-library.md`](../../non-std/sys/lib-sys-ipc-library.md) `$lib::sys::ipc` | Stage 2: lanes, tickets, rings | none; first primitive: `memfd_create` 319 | `socket` 41 `AF_UNIX`, `SOCK_SEQPACKET` 5, `sendmsg` 46 `SCM_RIGHTS`, `getsockopt` 55 `SO_PEERCRED`; shared-memory ring `mmap` `MAP_SHARED` with plain TSO loads/stores (release/acquire = compiler barrier only), MPSC `lock xadd`; doorbell `eventfd2` 290 / `futex` 202; CRC32C `crc32` (snippet 5.12); Ed25519 verify with `mulx`/`adx` | no gate; ASYNC waits, COMPUTE codec/CRC | little-endian canonical frames; `CRC32C("123456789") = 0xE3069283`; ticket canonical form; `ERR_SYS_IPC_*` |
| 21 | [`lib-sys-mq-streaming-library.md`](../../non-std/sys/lib-sys-mq-streaming-library.md) `$lib::sys::mq` | Stage 2: brokers, segments | none; first primitive: `fdatasync` 75 | group-commit `fdatasync` 75 by the flusher; `io_uring` linked SQEs (`IOSQE_IO_LINK` 4); batch CRC32C (`crc32`); LEB128 varints (`bsr`/`lzcnt`, `pdep` BMI2); murmur2 partitioner (`imul`) | ASYNC; one gate: strict durability fence (one `fdatasync` per group commit, run by the flusher) | partitioner and CRC32C vectors; segment bytes pure function of the record sequence; `ERR_MQ_*` |
| 22 | [`lib-sys-observability-security-library.md`](../../non-std/sys/lib-sys-observability-security-library.md) `$lib::sys::sec` | Stage 2: OTLP/audit need async and crypto | stderr write only (seed `write` 1) | hot path `lock xadd` counter / ring-slot claim (snippet 5.12), vDSO timestamps, audit hash chain with SHA-NI, `rep stosb` zeroization, `perf_event_open` 298 spans | COMPUTE hot path; ASYNC export; gates: audit durability fence (flusher) and zeroization | audit chain hash identical (SHA-256 vectors); metric sums integer-commutative; fixed histogram bounds; `ERR_SYS_SEC_*` |
| 23 | [`lib-sys-proc-sandbox-library.md`](../../non-std/sys/lib-sys-proc-sandbox-library.md) `$lib::sys::proc` | Stage 2: process table, pidfd reactor | none; first primitive: `clone3` 435 | `pidfd_open` 434, `prctl(PR_SET_NO_NEW_PRIVS=38)` 157, `seccomp` 317, `landlock_*` 444/445/446, `capset` 126, `mount` 165, `pivot_root` 155; filter rejects `nr & 0x40000000` (x32) | no own gate; capability trap and secret-mount zeroization are engine-owned | filter bytes deterministic; forbidden syscall must kill; arch check `AUDIT_ARCH_X86_64` `0xC000003E`; `ERR_SYS_PROC_*` |
| 24 | [`lib-sys-storage-distrib-library.md`](../../non-std/sys/lib-sys-storage-distrib-library.md) `$lib::sys::store` | Stage 2: object store, erasure | none; first primitive: byte table lookup (`movzx`) | GF(2^8) Reed-Solomon by `pshufb` nibble tables (SSSE3) or GFNI `vgf2p8affineqb` (`CPUID.7.0:ECX[8]`; `vgf2p8mulb` is fixed to polynomial `0x11B`, so a `0x11D` code needs affine matrices, verify against SDM Vol.2); `fdatasync` 75; AVX2 FMA distance kernels with fixed horizontal-add order | ASYNC; one gate reachable: durability fence (`WalMode::SyncEveryCommit`) | parity bytes fixed by the generator matrix; SIMD vs scalar identical; any `k` of `n` reconstructs; `ERR_SYS_STORE_*` |
| 25 | [`lib-virt-cgroup-library.md`](../../non-std/virt/lib-virt-cgroup-library.md) `$lib::virt::cgroup` | Stage 2: cgroupfs I/O | none; first primitive: `openat` 257 + `write` 1 (seed wrappers) | `mount` 165 `cgroup2`; writes of `cpu.max`, `memory.max`, `io.max`, `pids.max`, `cgroup.procs`, `cgroup.freeze` (snippet 5.14); `poll` 7 / `epoll_ctl` 233 on PSI and `*.events` | no gate; reads COMPUTE, waits ASYNC on the reactor | canonical decimal strings and literal `max`; write-then-read-back equals; `ERR_CGROUP_*` |
| 26 | [`lib-virt-container-library.md`](../../non-std/virt/lib-virt-container-library.md) `$lib::virt::container` | Stage 2: OCI engine needs async and capabilities | none; first primitive: `clone3` 435 | `clone3` flags `NEWPID 0x20000000`, `NEWNS 0x00020000`, `NEWNET 0x40000000`, `NEWUTS 0x04000000`, `NEWIPC 0x08000000`, `NEWCGROUP 0x02000000`, `NEWUSER 0x10000000` (snippet 5.14); `unshare` 272, `setns` 308, `pivot_root` 155, `sethostname` 170; netlink `RTM_NEWLINK` | no own gate; capability trap and mount-secret zeroization engine-owned | mount order from the OCI config is deterministic; namespace inode differs from the parent; `ERR_CONTAINER_*` |
| 27 | [`lib-virt-enclave-library.md`](../../non-std/virt/lib-virt-enclave-library.md) `$lib::virt::enclave` | Stage 2: attestation, sealing | none; first primitive: `cpuid` probe (snippet 5.11) | SGX user leaves `ENCLU` `0F 01 D7` (`EREPORT` 0, `EGETKEY` 1, `EENTER` 2, `ERESUME` 3, `EEXIT` 4; `ENCLS` is ring 0, via the kernel driver); SEV-SNP `PVALIDATE` `F2 0F 01 FF`, `VMGEXIT` `F3 0F A2`, `CPUID.8000001FH:EAX`; TDX `TDCALL` `66 0F 01 CC`, CPUID leaf `0x21` (verify against SDM/TDX spec) | ASYNC (quotes, collateral); gates engine-owned: capability/ECC trap, zeroization, page commit | measurement digests are SHA-256 logs (pure); attestation vectors verified offline; skip without the TEE; `ERR_ENCLAVE_*` |
| 28 | [`lib-virt-hypervisor-library.md`](../../non-std/virt/lib-virt-hypervisor-library.md) `$lib::virt::hypervisor` | Stage 2: VMM needs async, `$vmem`, device bus | none; first primitive: `openat("/dev/kvm")` | hosted: `ioctl` 16 on `/dev/kvm` (`KVM_GET_API_VERSION 0xAE00`, `KVM_CREATE_VM 0xAE01`, `KVM_CREATE_VCPU 0xAE41`, `KVM_RUN 0xAE80`); bare metal (CPL 0): `vmxon` `F3 0F C7 /6`, `vmclear` `66 0F C7 /6`, `vmptrld` `0F C7 /6`, `vmlaunch` `0F 01 C2`, `vmresume` `0F 01 C3`, `vmxoff` `0F 01 C4`, `vmread` `0F 78`, `vmwrite` `0F 79`, `invept` `66 0F 38 80`, `vmcall` `0F 01 C1`; AMD `vmrun` `0F 01 D8`, `vmmcall` `0F 01 D9`; gates `CPUID.1:ECX[5]` VMX, `CPUID.80000001H:ECX[2]` SVM | `Vcpu.run` ASYNC; SYNC-GATEs: `commit_mappings` (one `invept` + IPIs bounded by running vCPUs), ISR top half on external-interrupt exit, capability trap | VMCS/VMCB control words computed from the capability MSRs deterministically; 64 MiB guest runs to `HLT` (spec Section 6.2); SKIP when `/dev/kvm` is absent; `ERR_HYPERVISOR_*` |
| 29 | [`lib-virt-memory-library.md`](../../non-std/virt/lib-virt-memory-library.md) `$lib::virt::mmu` | Stage 2: EPT manager | none; first primitive: `mmap` 9 (seed arena) | EPT entry (SDM Vol.3C 28.3): `R` bit 0, `W` 1, `X` 2, memtype bits 5:3 (WB = 6), `IPAT` 6, `PS` 7, HPA bits 51:12, `MAXPHYADDR` = `CPUID.80000008H:EAX[7:0]`; 2 MiB / 1 GiB leaves gated by `IA32_VMX_EPT_VPID_CAP` bits 16/17; `invept` single-context (snippet 5.10); VT-d context entries; `userfaultfd` 323; balloon | one SYNC-GATE: leaf release-store + local `invept` (`< 1 us`); shootdown completion and DMA map are ASYNC | EPT entries are a pure function of `(gpa, hpa, perms, memtype)`; software 4-level walker matches golden walks; `ERR_VIRT_MEMORY_*` |
| 30 | [`lib-virt-sandbox-library.md`](../../non-std/virt/lib-virt-sandbox-library.md) `$lib::virt::sandbox` | Stage 2: policy compiler + microVM wrapper | none; first primitive: `prctl` 157 | classic-BPF seccomp (snippet 5.9): check `seccomp_data.arch` then `nr`; `landlock_*` 444/445/446; Firecracker `virtio-mmio` magic `0x74726976`; filter limit 4096 insns | no gate; enforcement syscalls COMPUTE and irreversible, spawn ASYNC | filter bytes deterministic; forbidden call kills; `ERR_VIRT_SANDBOX_FILTER_TOO_LARGE` on overflow |
| 31 | [`lib-virt-virtio-library.md`](../../non-std/virt/lib-virt-virtio-library.md) `$lib::virt::virtio` | Stage 2: virtqueue backends | none; first primitive: aligned 16-bit store | split ring: desc 16 B `{addr u64,len u32,flags u16,next u16}`, avail `{flags,idx,ring[]}`, used `{flags,idx,ring[]{id,len}}`; packed ring `AVAIL` bit 7 / `USED` bit 15; TSO means avail-ring store then `idx` store needs only a compiler barrier, and the notify path needs one full barrier (`lock or [rsp],0`) between the `idx` store and reading event suppression (snippet 5.10); `eventfd2` 290 doorbells | pop/push COMPUTE; waits ASYNC; gates engine-owned: irqfd ISR top half, `SET_MEM_TABLE` page commit | ring layout little-endian fixed; chain walk bounded by queue size (`ERR_VIRTIO_DESCRIPTOR_CHAIN_LOOP`); request/response golden transcripts |
| 32 | [`lib-virt-wasm-library.md`](../../non-std/virt/lib-virt-wasm-library.md) `$lib::virt::wasm` | Stage 2: validator, JIT, WASI | none; first primitive: `mmap` `PROT_NONE` | 8 GiB `PROT_NONE` reservation (4 GiB + guard) so a 32-bit index plus 32-bit offset needs no `cmp`; `memory.grow` = `mprotect` 10 of the delta (snippet 5.9); `SIGSEGV` on `sigaltstack` maps to a trap; portable `cmp`+`jae`; fuel `dec qword [fuel]; js`; epoch poll at back-edges; wasm min/max NaN rules need compare sequences, not `minss/maxss` (verify against SDM Vol.2) | ASYNC; SYNC-GATEs engine-owned: `memory.grow` page commit, zeroization on slot reuse; guest yields every `async_yield_interval` fuel | gas count and traps deterministic; canonical NaN `0x7FC00000`; WebAssembly spec testsuite; `ERR_VIRT_WASM_*` |

# 3. NON-BLOCKING GATE BOUNDS ON x86-64

Bounds come from compilation-engine Section 15.8 (NB-01..NB-10, `gate_ops_max` = 256 memory operations, COMPUTE slice 10,000 IR-node visits, both PENDING R3-NB-01) and interpreter-engine Section 18.8 (IB-01..IB-06) and Section 18.9.1. Every gate below is a staged-then-published commit (NB-02), does not nest (NB-07) and never waits on a `$handle` (NB-01).

| Gate | x86-64 primitive (exactly one) | Bound | Everything else is ASYNC |
| :--- | :--- | :--- | :--- |
| Module-DAG verdict publish (compiler) | `lock cmpxchg [m], r` (8 B) | O(1); CAS retry count bounded by contenders, not input size | incremental Tarjan SCC |
| Symbol-table shard epoch (compiler) | `lock cmpxchg [shard], r` | O(1) per shard; retry re-runs only the cheap merge | module analysis |
| Final link publish 11e (compiler) | `renameat2` 316 (or CAS of a cache entry) | O(1) | 11a-11d, streaming SHA-256 build-id |
| JIT seal (interpreter I9) | `mprotect` 10 (RW to RX) over `<= seal_blob_max` = 64 KiB (16 pages); I-cache step is empty on x86 | one syscall, 16 pages | emission, patching, relocation, verification |
| JIT entry publish (I10) | aligned 8 B store or `xchg` | O(1) | nothing |
| OSR/deopt commit (I11) | frame commit then top-half ack | `O(max_frame_regs)` | trap classification, recovery |
| `__pipeline__` slot commit | `lock cmpxchg16b` | one 128-bit CAS, `< 100 ns` | waitlist scheduling |
| ISR/trap top half | ack + SPSC append (`mov` stores) | `< 50 ns`, no allocation | bottom half |
| `$vmem` mapping/pin commit | translation-table release store + kernel TLB work (`mprotect`/`madvise`, or `invlpg`+IPI under `$baremetal`) | request `<= gate_pin_pages_max` = 512 pages | placement, zero fill |
| Secret zeroization | `rep stosb` (length is public) | `<= max_secret_frame_bytes` = 4096; larger regions quarantined at the gate, wiped ASYNC | wipe of larger regions |
| Strict durability fence | `fdatasync` 75 / FUA write | one device flush per group commit | batching, replication |
| Superblock/MANIFEST flip | 8 B store + flush, or `renameat2` | O(1) | everything before the flip |

# 4. x86-64 FACTS BEHIND THE COLUMNS

1. **compilation**: encodings follow SDM Vol. 2 (REX `0100WRXB`, ModRM, SIB); `rel32` is relative to the next instruction; relocation numbers are from the System V psABI (x86-64) Table 4.10 and the master doc Section 16.2; `ET_DYN` and `PT_GNU_STACK` follow the ELF gABI. `renameat2` is Linux 316.
2. **database**: `O_DIRECT` is `0x4000` on x86-64 (differs from AArch64, generic table 7.3 row 22); durability is the Linux `fdatasync` contract; `crc32` is SDM Vol. 2A `CRC32` (CRC-32C polynomial).
3. **debug**: breakpoint and debug register layout are SDM Vol. 3B Chapter 17 (`DR7` fields, `DR6` status, `RFLAGS.TF`); `INT3` is SDM Vol. 2A; `ptrace` request numbers and `offsetof(struct user, u_debugreg)` = 848 come from `sys/user.h` and `linux/ptrace.h`; `ud2` is `0F 0B`.
4. **execution**: `CMPXCHG16B` requires 16-byte alignment and `CPUID.1:ECX[13]` (SDM Vol. 2A); `ARCH_SET_FS` is `arch_prctl` code `0x1002`; `futex` private op codes 128/129; `clwb`/`clflushopt` are `66 0F AE /6` and `/7`.
5. **flowchart**: `pcmpeqb`/`pmovmskb` are SSE2 and part of the x86-64 baseline (SDM Vol. 2B); AVX2 use needs `XCR0[2:1]` set by `XGETBV` (SDM Vol. 1 Section 14.3).
6. **interpreter**: SDM Vol. 3A Section 8.1.3 defines cross-modifying code (a serializing instruction on the executing core); a same-thread write to freshly mapped RW pages followed by `mprotect` needs no explicit I-cache action on x86, unlike AArch64 (arch doc Section 6); `membarrier` is Linux 324 with `PRIVATE_EXPEDITED_SYNC_CORE` = 32 and its register command = 64.
7. **memory-safety**: MPK is SDM Vol. 3A Section 4.6.2 (`PKRU`, `WRPKRU` needs `ECX=EDX=0`); `pkey_alloc` 330, `pkey_mprotect` 329; `#MC` is SDM Vol. 3B Chapter 15, surfaced to user mode as `SIGBUS`.
8. **network-engine**: `io_uring` numbers 425/426/427; `epoll` 291/233/281; `AF_XDP` is address family 44; vector probing relies on SSE2/AVX2 byte compares.
9. **networking-and-distributed**: socket syscall numbers are the x86-64 table (`socket` 41 ... `sendmmsg` 307); `movbe` is `CPUID.1:ECX[22]`; durability of Raft state is one `fdatasync`.
10. **process-and-hardware**: `rdpmc` needs `CR4.PCE` (SDM Vol. 2B `RDPMC`), which Linux grants per event through the perf mmap page; `rdtscp` writes `IA32_TSC_AUX` to `ECX` (SDM Vol. 2B); TSC-deadline MSR `0x6E0` is SDM Vol. 3A Section 10.5.4.1 and CPL 0 only.
11. **regex**: `vpermb` needs AVX512_VBMI (`CPUID.7.0:ECX[1]`); `popcnt` `CPUID.1:ECX[23]`; table lookup is an ordinary `mov` with a scaled index (SDM Vol. 1 Section 3.7.5).
12. **security**: AES-NI, PCLMULQDQ and SHA extensions per SDM Vol. 2A/2B; `RDRAND` signals success in `CF` and Intel guidance is retry 10; CET `ENDBR64` is `F3 0F 1E FA` (SDM Vol. 1 Chapter 17); `mlock` 149.
13. **tensor**: AMX needs `XCR0[18:17]` plus the Linux `arch_prctl(ARCH_REQ_XCOMP_PERM=0x1023, XFEATURE_XTILEDATA=18)` request; the tile config is 64 bytes (palette 1 byte, `colsb[16]` words at 16, `rows[16]` bytes at 48); FMA3 is `CPUID.1:ECX[12]`.
14. **testing**: `lfence; rdtsc` orders the timer read; invariant TSC is `CPUID.80000007H:EDX[8]` (SDM Vol. 3B Section 17.17).
15. **translational**: SysV and Win64 calling conventions per arch doc Sections 1.2, 1.3; Win64 requires 32 bytes of shadow space and 16-byte alignment at the call.
16. **WUBE**: `vfmadd231ps` is FMA3 (single rounding), so FMA and non-FMA builds differ in the last bit by design; F16C is `CPUID.1:ECX[29]`.
17. **net-edge**: netlink is `AF_NETLINK` 16; `bpf` is syscall 321 on x86-64 (280 on AArch64).
18. **nat**: one's-complement arithmetic is byte-order independent when applied consistently (RFC 1071 Section 2B); RFC 1624 Eqn. 3 gives the incremental form `HC' = ~(~HC + ~m + m')`.
19. **cluster**: `clock_gettime` through the vDSO uses `rdtscp` and does not enter the kernel.
20. **ipc**: `SCM_RIGHTS` fd passing over `sendmsg`; TSO makes release/acquire plain `mov` on x86 (arch doc Section 6); `eventfd2` is 290.
21. **mq**: `IOSQE_IO_LINK` = 4; LEB128 uses `bsr`/`lzcnt` to count bytes; CRC-32C check value for `"123456789"` is `0xE3069283`.
22. **observability**: `lock xadd` is a full barrier and the cheapest shared counter; no syscall on the hot path.
23. **proc-sandbox**: x86-64 syscall numbers `prctl` 157, `seccomp` 317, `pidfd_open` 434, `clone3` 435, `capset` 126; the x32 ABI sets bit `0x40000000` in `nr` and must be refused.
24. **storage**: `pshufb` is `66 0F 38 00` (SSSE3); GFNI instructions use the AES field polynomial (SDM Vol. 2A `GF2P8MULB`).
25. **cgroup**: pure kernel file API; only the syscall numbers (`openat` 257, `write` 1, `mount` 165) are x86-64 specific.
26. **container**: `clone3` takes `struct clone_args` (size 88 for version 2) and flags are 64-bit; `unshare` 272, `setns` 308.
27. **enclave**: `ENCLU` is user mode, `ENCLS` is ring 0 (SDM Vol. 3D Chapter 36 and 40); SEV-SNP/TDX instruction encodings are flagged "verify" in the gap list.
28. **hypervisor**: VMX instructions and `CR4.VMXE` (bit 13) are SDM Vol. 3C Chapter 24-33 and are CPL 0 only; `IA32_VMX_BASIC` is MSR `0x480`; hosted VMMs use the KVM ioctl ABI instead.
29. **virt-memory**: EPT format is SDM Vol. 3C Section 28.3.2; `INVEPT` types 1 (single-context) and 2 (all-context) are SDM Vol. 3C Section 28.3.3.1.
30. **sandbox**: classic BPF opcodes `BPF_LD|BPF_W|BPF_ABS` = `0x20`, `BPF_JMP|BPF_JEQ|BPF_K` = `0x15`, `BPF_RET|BPF_K` = `0x06`; `seccomp_data` is `{nr u32, arch u32, ip u64, args[6]}`.
31. **virtio**: virtio 1.2 Section 2.7 (split ring) and 2.8 (packed ring); on x86 TSO a full barrier is needed only for store-then-load patterns (notification suppression).
32. **wasm**: x86-64 virtual address space is 47 bits for user space (48-bit paging), so an 8 GiB reservation per instance is cheap; `MAP_NORESERVE` = `0x4000`.

# 5. SEED SNIPPETS (INTEL SYNTAX, SELF-CONTAINED, CHECKED WITH `as --64`)

Every block assembles on its own after `.intel_syntax noprefix`, defines its own labels, uses no macros and no external symbols. They are the exact primitives the rows above name; Section 5.1-5.5 are seed-level (Stage 0/1), the rest are the first-use primitives of Stage 2+.

## 5.1 ELF64 header writer (row 1, Stage 0)

Fills the 176-byte header region (`Elf64_Ehdr` + 2 `Elf64_Phdr`) exactly as arch doc Section 3.1; segment 1 is the data page (offset `rdx`), `p_memsz = filesz + bss`.

```asm
# in: rdi = out buffer (>= 176 B), rsi = text_filesz (headers+code+rodata), rdx = data_off,
#     rcx = data_filesz, r8 = bss_size.   ET_EXEC, base 0x400000, entry 0x4000B0.
elf_emit_headers:
    mov dword ptr [rdi + 0], 0x464C457F      # 7F 'E' 'L' 'F'
    mov dword ptr [rdi + 4], 0x00010102      # class 64, little endian, version 1, osabi 0
    mov qword ptr [rdi + 8], 0
    mov dword ptr [rdi + 16], 0x003E0002     # e_type = ET_EXEC, e_machine = EM_X86_64
    mov dword ptr [rdi + 20], 1              # e_version
    mov qword ptr [rdi + 24], 0x4000B0       # e_entry = 0x400000 + 64 + 2*56
    mov qword ptr [rdi + 32], 64             # e_phoff
    mov qword ptr [rdi + 40], 0              # e_shoff
    mov dword ptr [rdi + 48], 0              # e_flags
    mov dword ptr [rdi + 52], 0x00380040     # e_ehsize = 64, e_phentsize = 56
    mov dword ptr [rdi + 56], 0x00400002     # e_phnum = 2, e_shentsize = 64
    mov dword ptr [rdi + 60], 0              # e_shnum = 0, e_shstrndx = 0
    mov rax, 0x0000000500000001              # PT_LOAD, PF_R|PF_X
    mov qword ptr [rdi + 64], rax
    mov qword ptr [rdi + 72], 0              # p_offset
    mov rax, 0x400000
    mov qword ptr [rdi + 80], rax            # p_vaddr
    mov qword ptr [rdi + 88], rax            # p_paddr
    mov qword ptr [rdi + 96], rsi            # p_filesz
    mov qword ptr [rdi + 104], rsi           # p_memsz
    mov qword ptr [rdi + 112], 0x1000        # p_align
    mov rax, 0x0000000600000001              # PT_LOAD, PF_R|PF_W
    mov qword ptr [rdi + 120], rax
    mov qword ptr [rdi + 128], rdx           # p_offset = data_off
    lea rax, [rdx + 0x400000]
    mov qword ptr [rdi + 136], rax           # p_vaddr (offset % 0x1000 == vaddr % 0x1000)
    mov qword ptr [rdi + 144], rax           # p_paddr
    mov qword ptr [rdi + 152], rcx           # p_filesz
    add rcx, r8
    mov qword ptr [rdi + 160], rcx           # p_memsz = filesz + bss
    mov qword ptr [rdi + 168], 0x1000        # p_align
    ret
```

## 5.2 Relocation application (row 1, Stage 2 linker; same shape as the seed `patch_rel32`)

`S + A` for `R_X86_64_64` (1), `S + A - P` for `PC32` (2) and `PLT32` (4), `S + A` for `32S` (11); returns `0`, `1` (unsupported type) or `4` (overflow; `ERR_BOOT_004` in the seed, `ERR_COMP_RELOC_OVERFLOW` in the linker).

```asm
# in: rdi = P (site address), rsi = S, rdx = A (addend), ecx = relocation type
reloc_apply:
    cmp ecx, 1
    je .L64
    cmp ecx, 2
    je .Lpc32
    cmp ecx, 4
    je .Lpc32
    cmp ecx, 11
    je .Ls32
    mov eax, 1
    ret
.L64:
    lea rax, [rsi + rdx]
    mov qword ptr [rdi], rax
    xor eax, eax
    ret
.Lpc32:
    lea rax, [rsi + rdx]
    sub rax, rdi                    # S + A - P
    movsxd r8, eax
    cmp r8, rax                     # sign-extension round trip must be exact
    jne .Lovf
    mov dword ptr [rdi], eax
    xor eax, eax
    ret
.Ls32:
    lea rax, [rsi + rdx]
    movsxd r8, eax
    cmp r8, rax
    jne .Lovf
    mov dword ptr [rdi], eax
    xor eax, eax
    ret
.Lovf:
    mov eax, 4
    ret
```

## 5.3 Seed entry, arena and I/O wrappers (rows 4, 7, 10)

`_start` contract (arch Section 2.1) and the `$sys_*` lowering with `-EINTR` retry for `write`.

```asm
.globl _start
_start:
    xor ebp, ebp
    mov rdi, qword ptr [rsp]          # argc
    lea rsi, [rsp + 8]                # argv
    call seed_main
    mov edi, eax
    mov eax, 231                      # exit_group
    syscall
seed_main:
    xor edi, edi                      # arena: mmap(NULL, 17 MiB, RW, PRIVATE|ANON, -1, 0)
    mov esi, 0x1100000
    mov edx, 3
    mov r10d, 0x22
    mov r8d, -1
    xor r9d, r9d
    mov eax, 9
    syscall
    cmp rax, -4095                    # -errno range
    jae .Lfail
    mov r15, rax
    xor eax, eax
    ret
.Lfail:
    mov eax, 1                        # ERR_BOOT_002 -> status 1
    ret
# in: edi = fd, rsi = buf, rdx = len  ->  rax = 0 or -errno; loops on short writes and EINTR
sys_write_all:
    test rdx, rdx
    jz .Lok
    mov eax, 1
    syscall
    cmp rax, -4                       # -EINTR: retry
    je sys_write_all
    cmp rax, -4095
    jae .Lerr
    add rsi, rax
    sub rdx, rax
    jmp sys_write_all
.Lok:
    xor eax, eax
.Lerr:
    ret
```

## 5.4 Hashing (rows 1, 12, 14: FNV-1a and the floor-division fix-up)

`fnv1a64` is the seed symbol hash; `floor_div` is the exact `//` lowering of arch Section 2.2.3 including the `INT64_MIN // -1` and zero-divisor guards (return `edx = 1` instead of raising `#DE`).

```asm
# in: rdi = ptr, rsi = len -> rax = FNV-1a 64 ("" = 0xCBF29CE484222325, "a" = 0xAF63DC4C8601EC8C)
fnv1a64:
    mov rax, 0xCBF29CE484222325
    mov r8, 0x100000001B3
.Lloop:
    test rsi, rsi
    jz .Ldone
    movzx edx, byte ptr [rdi]
    xor rax, rdx
    imul rax, r8
    inc rdi
    dec rsi
    jmp .Lloop
.Ldone:
    ret
# in: rax = a, rbx = b -> rax = floor(a/b), rdx = floored remainder, ecx = 1 on trap condition
floor_div:
    xor ecx, ecx
    test rbx, rbx
    jz .Ltrap
    cmp rbx, -1
    jne .Ldiv
    mov r8, 0x8000000000000000
    cmp rax, r8
    je .Ltrap
.Ldiv:
    cqo
    idiv rbx
    test rdx, rdx
    jz .Lfin
    mov r8, rdx
    xor r8, rbx
    jns .Lfin                         # remainder and divisor same sign
    dec rax
    add rdx, rbx
.Lfin:
    ret
.Ltrap:
    mov ecx, 1
    ret
```

## 5.5 Trap stub emitted into every program (row 3, Stage 0/1)

The Stage-0/1 shared failure path: message to fd 2, then `exit_group(1)` (no handler, no `int3`).

```asm
trap_stub:
    mov edi, 2
    lea rsi, [rip + .Lmsg]
    mov edx, .Lmsg_end - .Lmsg
    mov eax, 1                        # write
    syscall
    mov edi, 1
    mov eax, 231                      # exit_group
    syscall
    ud2                               # unreachable
.Lmsg:
    .ascii "[ERR_BOOT_001] trap\n"
.Lmsg_end:
```

## 5.6 JIT W^X allocate, seal, publish (row 6)

RW map, write, `mprotect` to RX, atomic entry publish; plus the `membarrier` pair for cross-modifying code and the `memfd` dual mapping of IB-02. No I-cache instruction exists or is needed on x86-64.

```asm
# in: rdi = len -> rax = RW page or -errno
jit_alloc_rw:
    mov rsi, rdi
    xor edi, edi
    mov edx, 3                        # PROT_READ|PROT_WRITE
    mov r10d, 0x22                    # MAP_PRIVATE|MAP_ANONYMOUS
    mov r8d, -1
    xor r9d, r9d
    mov eax, 9
    syscall
    ret
# in: rdi = page-aligned ptr, rsi = len (<= 64 KiB per gate) -> rax = 0 or -errno
jit_seal_rx:
    mov edx, 5                        # PROT_READ|PROT_EXEC (never RWX)
    mov eax, 10                       # mprotect
    syscall
    ret
# in: rdi = &entry_cell (8-byte aligned), rsi = new entry -> rax = old entry; implicit LOCK
jit_publish:
    mov rax, rsi
    xchg qword ptr [rdi], rax
    ret
# membarrier(MEMBARRIER_CMD_REGISTER_PRIVATE_EXPEDITED_SYNC_CORE = 64) once, then (= 32) after patching live code
jit_sync_core_register:
    mov edi, 64
    xor esi, esi
    xor edx, edx
    mov eax, 324
    syscall
    ret
jit_sync_core:
    mov edi, 32
    xor esi, esi
    xor edx, edx
    mov eax, 324
    syscall
    ret
# IB-02 dual mapping: in rdi = name ptr, rsi = len -> rax = RW view, rdx = RX view (or rax = -errno)
jit_dual_map:
    push rbx
    push r12
    push r13
    mov r12, rsi
    xor esi, esi
    mov eax, 319                      # memfd_create(name, 0)
    mov rdi, rdi
    syscall
    test rax, rax
    js .Lerr
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    mov eax, 77                       # ftruncate
    syscall
    xor edi, edi
    mov rsi, r12
    mov edx, 3
    mov r10d, 1                       # MAP_SHARED
    mov r8, rbx
    xor r9d, r9d
    mov eax, 9
    syscall
    test rax, rax
    js .Lerr
    mov r13, rax
    xor edi, edi
    mov rsi, r12
    mov edx, 5
    mov r10d, 1
    mov r8, rbx
    xor r9d, r9d
    mov eax, 9
    syscall
    test rax, rax
    js .Lerr
    mov rdx, rax
    mov rax, r13
.Lerr:
    pop r13
    pop r12
    pop rbx
    ret
```

## 5.7 Direct-threaded dispatch (row 6)

Tier-1 words: opcode `w >> 24`, `A` = bits 23:16, `B` = 15:8, `C` = 7:0 (interpreter Section 19.1); `0x01` `LOAD_IMM`, `0x10` `ADD_I64`, `0x34` `RET`, `0xFE` `ILLEGAL`. The dispatch tail is replicated into every handler (one indirect `jmp` per handler, better branch prediction than a shared switch).

```asm
# in: rdi = frame regs (u64 slots), rsi = code words, rdx = handler table (256 qwords) -> rax = result
vm_run:
    mov eax, dword ptr [rsi]
    add rsi, 4
    mov ecx, eax
    shr ecx, 24
    jmp qword ptr [rdx + rcx*8]
vm_h_load_imm:                        # vA <- sign_extend(imm16)
    movsx r8, ax
    mov r9d, eax
    shr r9d, 16
    movzx r9d, r9b
    mov qword ptr [rdi + r9*8], r8
    mov eax, dword ptr [rsi]
    add rsi, 4
    mov ecx, eax
    shr ecx, 24
    jmp qword ptr [rdx + rcx*8]
vm_h_add_i64:                         # vA <- vB + vC (wrapping)
    movzx r11d, al
    mov r10d, eax
    shr r10d, 8
    movzx r10d, r10b
    mov r9d, eax
    shr r9d, 16
    movzx r9d, r9b
    mov r8, qword ptr [rdi + r10*8]
    add r8, qword ptr [rdi + r11*8]
    mov qword ptr [rdi + r9*8], r8
    mov eax, dword ptr [rsi]
    add rsi, 4
    mov ecx, eax
    shr ecx, 24
    jmp qword ptr [rdx + rcx*8]
vm_h_ret:                             # return vA
    mov r9d, eax
    shr r9d, 16
    movzx r9d, r9b
    mov rax, qword ptr [rdi + r9*8]
    ret
vm_h_illegal:                         # unknown/ILLEGAL: trap value -1 (maps to the engine trap error)
    mov rax, -1
    ret
# in: rdi = table (256 qwords) ; fills every slot with ILLEGAL then installs the three handlers
vm_table_init:
    push rdi
    lea rax, [rip + vm_h_illegal]
    mov ecx, 256
    rep stosq
    pop rdi
    lea rax, [rip + vm_h_load_imm]
    mov qword ptr [rdi + 0x01*8], rax
    lea rax, [rip + vm_h_add_i64]
    mov qword ptr [rdi + 0x10*8], rax
    lea rax, [rip + vm_h_ret]
    mov qword ptr [rdi + 0x34*8], rax
    ret
```

## 5.8 Breakpoints and debug registers (row 3)

`0xCC` patch with original byte returned for the journal, `DR7` field encoder (`RW`: 0 exec, 1 write, 3 read/write; `LEN`: 0 = 1 B, 1 = 2 B, 3 = 4 B, 2 = 8 B), and the `PTRACE_POKEUSER` write of `DR`n (`u_debugreg` at byte 848 of `struct user`).

```asm
# in: rdi = addr -> eax = original byte (store it in the patch journal)
bp_insert:
    movzx eax, byte ptr [rdi]
    mov byte ptr [rdi], 0xCC
    ret
# in: rdi = addr, esi = original byte
bp_remove:
    mov byte ptr [rdi], sil
    ret
# in: rdi = current DR7, esi = slot 0..3, edx = rw (0/1/3), ecx = len code (0/1/3/2) -> rax = new DR7
dr7_arm:
    mov r9d, ecx
    mov ecx, esi
    add ecx, ecx                      # 2*slot
    mov r8d, 1
    shl r8, cl                        # local-enable bit L(slot)
    or rdi, r8
    mov ecx, esi
    shl ecx, 2                        # 4*slot
    mov eax, r9d
    shl eax, 2
    or eax, edx                       # 4-bit field: len<<2 | rw
    shl rax, cl
    shl rax, 16                       # field lives at bits 16+4*slot
    or rax, rdi
    or rax, 0x400                     # bit 10 reads as 1
    ret
# in: rdi = pid, esi = n (0..7), rdx = value -> rax = 0 or -errno   PTRACE_POKEUSER at 848 + 8*n
dbg_poke_dr:
    mov r10, rdx
    lea rdx, [rsi*8 + 848]
    mov rsi, rdi
    mov edi, 6                        # PTRACE_POKEUSER
    mov eax, 101
    syscall
    ret
```

## 5.9 Sandbox and guard reservation (rows 23, 30, 32)

Seccomp: arch check first, then allow-list of `exit_group` 231, `write` 1, `read` 0, otherwise kill (`SECCOMP_RET_KILL_PROCESS` `0x80000000`); `sock_filter` = `{u16 code; u8 jt; u8 jf; u32 k}`.

```asm
.section .rodata
.balign 8
.Lfilter:
    .word 0x20
    .byte 0, 0
    .long 4                           # ld [seccomp_data.arch]
    .word 0x15
    .byte 1, 0
    .long 0xC000003E                  # jeq AUDIT_ARCH_X86_64
    .word 0x06
    .byte 0, 0
    .long 0x80000000                  # kill
    .word 0x20
    .byte 0, 0
    .long 0                           # ld [seccomp_data.nr]
    .word 0x15
    .byte 3, 0
    .long 231                         # exit_group -> allow
    .word 0x15
    .byte 2, 0
    .long 1                           # write -> allow
    .word 0x15
    .byte 1, 0
    .long 0                           # read -> allow
    .word 0x06
    .byte 0, 0
    .long 0x80000000                  # kill
    .word 0x06
    .byte 0, 0
    .long 0x7FFF0000                  # allow
.Lprog:
    .word 9
    .zero 6
    .quad .Lfilter
.text
# -> rax = 0 or -errno
sandbox_install:
    mov edi, 38                       # PR_SET_NO_NEW_PRIVS
    mov esi, 1
    xor edx, edx
    xor r10d, r10d
    xor r8d, r8d
    mov eax, 157                      # prctl
    syscall
    test rax, rax
    js .Ldone
    mov edi, 1                        # SECCOMP_SET_MODE_FILTER
    xor esi, esi
    lea rdx, [rip + .Lprog]
    mov eax, 317                      # seccomp
    syscall
.Ldone:
    ret
# wasm: reserve 8 GiB PROT_NONE (4 GiB + 4 GiB guard), grow = mprotect RW of the delta
# -> rax = base
wasm_reserve:
    xor edi, edi
    mov rsi, 0x200000000
    xor edx, edx                      # PROT_NONE
    mov r10d, 0x4022                  # MAP_PRIVATE|MAP_ANONYMOUS|MAP_NORESERVE
    mov r8d, -1
    xor r9d, r9d
    mov eax, 9
    syscall
    ret
# in: rdi = base + old_size (page aligned), rsi = delta bytes -> rax = 0 or -errno
wasm_grow:
    mov edx, 3
    mov eax, 10
    syscall
    ret
# in: rdi = base, esi = index (u32), edx = static offset (u32) -> eax = 32-bit load, no bounds compare
wasm_load32:
    mov esi, esi
    mov edx, edx
    lea rax, [rdi + rsi]
    mov eax, dword ptr [rax + rdx]
    ret
```

## 5.10 Ring slot commit, virtqueue publish, EPT leaf and `invept` (rows 4, 29, 31)

```asm
# PB-FCFE slot claim: descriptor {head u64 @0, generation u64 @8}; rdi = descriptor (16-byte aligned)
# -> rax = claimed head index (before increment)
pipeline_commit_slot:
    push rbx
    mov rax, qword ptr [rdi]
    mov rdx, qword ptr [rdi + 8]
.Lretry:
    lea rbx, [rax + 1]
    lea rcx, [rdx + 1]
    lock cmpxchg16b xmmword ptr [rdi]
    jnz .Lretry                       # RDX:RAX reloaded by the failed CAS
    pop rbx
    ret
# virtio split ring: rdi = avail ring {flags u16, idx u16, ring[] u16}, esi = queue_size (power of 2), edx = head desc
vq_publish_avail:
    movzx eax, word ptr [rdi + 2]
    lea ecx, [rsi - 1]
    and ecx, eax
    mov word ptr [rdi + 4 + rcx*2], dx   # ring[idx & (size-1)] = head   (TSO: stores stay ordered)
    inc eax
    mov word ptr [rdi + 2], ax           # then publish idx
    lock or dword ptr [rsp], 0           # full barrier before reading event suppression
    ret
# EPT leaf: rdi = hpa, esi = perms (R=1,W=2,X=4), edx = memtype (6 = WB), ecx = 1 for a 2M/1G leaf (PS)
ept_make_leaf:
    mov rax, 0x000FFFFFFFFFF000
    and rax, rdi
    and esi, 7
    or rax, rsi
    shl edx, 3                        # memtype bits 5:3
    or rax, rdx
    test ecx, ecx
    jz .Lnops
    or rax, 0x80                      # PS, bit 7
.Lnops:
    ret
# single-context INVEPT (type 1); rdi = EPTP.  CPL 0 only: run under $baremetal or inside a hypervisor
ept_invept_single:
    sub rsp, 16
    mov qword ptr [rsp], rdi
    mov qword ptr [rsp + 8], 0
    mov eax, 1
    invept rax, xmmword ptr [rsp]
    add rsp, 16
    ret
```

## 5.11 CPUID capability probes (rows 4, 12, 13, 27, 28)

Seed-synchronous startup probe that Stage 2 uses to pick lowerings (arch doc Section 9.3 is the Vetra form). Returns a bitmask: bit 0 CX16, 1 AVX2 (CPU bit only; `XGETBV` check still required), 2 SHA-NI, 3 AES-NI, 4 VMX, 5 SVM, 6 SGX, 7 SEV, 8 GFNI, 9 PKU.

```asm
# -> eax = feature mask (see above). Clobbers rbx, rcx, rdx.
cpu_probe:
    push rbx
    push r12
    xor r12d, r12d
    mov eax, 1
    xor ecx, ecx
    cpuid
    bt ecx, 13
    jnc .L1
    or r12d, 1                        # CX16
.L1:
    bt ecx, 25
    jnc .L2
    or r12d, 8                        # AES-NI
.L2:
    bt ecx, 5
    jnc .L3
    or r12d, 0x10                     # VMX
.L3:
    mov eax, 7
    xor ecx, ecx
    cpuid
    bt ebx, 5
    jnc .L4
    or r12d, 2                        # AVX2
.L4:
    bt ebx, 29
    jnc .L5
    or r12d, 4                        # SHA
.L5:
    bt ebx, 2
    jnc .L6
    or r12d, 0x40                     # SGX
.L6:
    bt ecx, 8
    jnc .L7
    or r12d, 0x100                    # GFNI
.L7:
    bt ecx, 3
    jnc .L8
    or r12d, 0x200                    # PKU
.L8:
    mov eax, 0x80000000
    cpuid
    cmp eax, 0x8000001F
    jb .L9
    mov eax, 0x80000001
    cpuid
    bt ecx, 2
    jnc .La
    or r12d, 0x20                     # SVM
.La:
    mov eax, 0x8000001F
    xor ecx, ecx
    cpuid
    bt eax, 1
    jnc .L9
    or r12d, 0x80                     # SEV
.L9:
    mov eax, r12d
    pop r12
    pop rbx
    ret
```

## 5.12 Counters, checksums and rings (rows 10, 14, 18, 20, 21, 22)

`rdpmc` through the perf mmap page (seqlock, `cap_user_rdpmc` = capabilities bit 2, `pmc_width` at 48), `rdtscp` timer pair, RFC 1624 checksum update, CRC32C, and the lock-free trace-slot claim.

```asm
# in: rdi = struct perf_event_mmap_page* -> rax = counter, or -1 if user rdpmc is unavailable
pmc_read:
.Lretry:
    mov r8d, dword ptr [rdi + 8]      # lock (seqlock)
    test dword ptr [rdi + 40], 4      # capabilities.cap_user_rdpmc
    jz .Lnone
    mov eax, dword ptr [rdi + 12]     # index
    test eax, eax
    jz .Lnone
    mov r10, qword ptr [rdi + 16]     # offset
    movzx r9d, word ptr [rdi + 48]    # pmc_width
    lea ecx, [rax - 1]
    rdpmc
    shl rdx, 32
    or rax, rdx
    mov ecx, 64
    sub ecx, r9d
    shl rax, cl
    sar rax, cl                       # sign-extend from pmc_width
    add rax, r10
    cmp r8d, dword ptr [rdi + 8]
    jne .Lretry
    ret
.Lnone:
    mov rax, -1
    ret
# timer pair for $bench: rax = TSC (ordered start), rax = TSC after rdtscp (ordered end)
tsc_begin:
    lfence
    rdtsc
    shl rdx, 32
    or rax, rdx
    lfence
    ret
tsc_end:
    rdtscp
    shl rdx, 32
    or rax, rdx
    lfence
    ret
# RFC 1624 incremental checksum: edi = old checksum HC, esi = old 16-bit value m, edx = new value m' -> eax = HC'
cksum_adjust:
    movzx eax, di
    not eax
    movzx eax, ax                     # ~HC
    movzx ecx, si
    not ecx
    movzx ecx, cx                     # ~m
    add eax, ecx
    movzx edx, dx
    add eax, edx                      # + m'
    mov ecx, eax
    shr ecx, 16
    movzx eax, ax
    add eax, ecx
    mov ecx, eax
    shr ecx, 16
    movzx eax, ax
    add eax, ecx                      # fold carries twice
    not eax
    movzx eax, ax
    ret
# CRC-32C: edi = running crc (init 0xFFFFFFFF, caller XORs the final 0xFFFFFFFF), rsi = ptr, rdx = len -> eax
crc32c_update:
    mov eax, edi
.Lq:
    cmp rdx, 8
    jb .Lb
    crc32 rax, qword ptr [rsi]
    add rsi, 8
    sub rdx, 8
    jmp .Lq
.Lb:
    test rdx, rdx
    jz .Lend
    crc32 eax, byte ptr [rsi]
    inc rsi
    dec rdx
    jmp .Lb
.Lend:
    ret
# trace ring slot claim: rdi = &head (u64), esi = log2(capacity), rdx = ring base -> rax = slot address (64 B slots)
trace_claim_slot:
    mov eax, 1
    lock xadd qword ptr [rdi], rax    # rax = old head
    mov ecx, esi
    mov r8d, 1
    shl r8, cl
    dec r8
    and rax, r8
    shl rax, 6
    add rax, rdx
    ret
```

## 5.13 Crypto, zeroization and entropy (row 12)

```asm
# AES-256 block encrypt: rdi = 15 round keys (240 B, unaligned ok), rsi = in16, rdx = out16
aes256_encrypt_block:
    movdqu xmm0, xmmword ptr [rsi]
    movdqu xmm1, xmmword ptr [rdi]
    pxor xmm0, xmm1
    add rdi, 16
    mov ecx, 13
.Lround:
    movdqu xmm1, xmmword ptr [rdi]
    aesenc xmm0, xmm1
    add rdi, 16
    dec ecx
    jnz .Lround
    movdqu xmm1, xmmword ptr [rdi]
    aesenclast xmm0, xmm1
    movdqu xmmword ptr [rdx], xmm0
    ret
# rdrand with the 10-try retry rule: -> rax = value, edx = 1 on success, 0 on failure
rdrand64_retry:
    mov ecx, 10
.Ltry:
    rdrand rax
    jc .Lgot
    dec ecx
    jnz .Ltry
    xor eax, eax
    xor edx, edx
    ret
.Lgot:
    mov edx, 1
    ret
# constant-time zeroization of a secret frame (length is public): rdi = ptr, rsi = len
secure_zero:
    mov rcx, rsi
    xor eax, eax
    rep stosb
    mfence
    ret
```

## 5.14 Durability, io_uring and namespace syscalls (rows 2, 8, 21, 25, 26)

```asm
# WAL append + fence: edi = fd, rsi = buf, rdx = len, rcx = file offset -> rax = 0 or -errno
wal_append_sync:
    mov r10, rcx
    mov eax, 18                       # pwrite64
    syscall
    test rax, rax
    js .Lerr
    mov eax, 75                       # fdatasync (rdi = fd preserved by syscall)
    syscall
.Lerr:
    ret
# atomic MANIFEST swap: rdi = old path, rsi = new path (renameat2, flags 0)
manifest_swap:
    mov r10, rsi
    mov rsi, rdi
    mov edi, -100                     # AT_FDCWD
    mov edx, -100
    xor r8d, r8d
    mov eax, 316
    syscall
    ret
# io_uring_enter: edi = ring fd, esi = to_submit, edx = min_complete, ecx = flags (GETEVENTS = 1)
uring_enter:
    mov r10d, ecx
    xor r8d, r8d
    xor r9d, r9d
    mov eax, 426
    syscall
    ret
# SQ tail publish (release on TSO = plain store): rdi = &sq_tail, esi = new tail
uring_sq_publish:
    mov dword ptr [rdi], esi
    ret
# cgroup v2 / sysfs write: rdi = path, rsi = value ptr, rdx = value len -> rax = bytes written or -errno
cg_write:
    push rbx
    push r12
    push r13
    mov r12, rsi
    mov r13, rdx
    mov rsi, rdi
    mov edi, -100
    mov edx, 1                        # O_WRONLY
    xor r10d, r10d
    mov eax, 257                      # openat
    syscall
    test rax, rax
    js .Lend
    mov rbx, rax
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    mov eax, 1                        # write
    syscall
    mov r12, rax
    mov rdi, rbx
    mov eax, 3                        # close
    syscall
    mov rax, r12
.Lend:
    pop r13
    pop r12
    pop rbx
    ret
# container clone3: new PID, mount, net, UTS, IPC, cgroup namespaces; SIGCHLD exit signal
# -> rax = child pid (parent) or 0 (child) or -errno
container_clone3:
    sub rsp, 88
    mov rdi, rsp
    xor eax, eax
    mov ecx, 88
    rep stosb
    mov qword ptr [rsp], 0x6E020000   # NEWPID|NEWNS|NEWNET|NEWUTS|NEWIPC|NEWCGROUP
    mov qword ptr [rsp + 32], 17      # exit_signal = SIGCHLD
    mov rdi, rsp
    mov esi, 88
    mov eax, 435
    syscall
    add rsp, 88
    ret
```

## 5.15 SIMD, tensor and performance counters (rows 5, 11, 13, 16)

```asm
# first position of byte sil in [rdi, rdi+rdx) using SSE2 (baseline); -> rax = index or -1
find_byte16:
    movzx eax, sil
    movd xmm1, eax
    punpcklbw xmm1, xmm1
    punpcklwd xmm1, xmm1
    pshufd xmm1, xmm1, 0
    xor ecx, ecx
.Lblk:
    lea r8, [rcx + 16]
    cmp r8, rdx
    ja .Ltail
    movdqu xmm0, xmmword ptr [rdi + rcx]
    pcmpeqb xmm0, xmm1
    pmovmskb eax, xmm0
    test eax, eax
    jz .Lnext
    bsf eax, eax
    add rax, rcx
    ret
.Lnext:
    add rcx, 16
    jmp .Lblk
.Ltail:
    cmp rcx, rdx
    jae .Lmiss
    cmp byte ptr [rdi + rcx], sil
    je .Lhit
    inc rcx
    jmp .Ltail
.Lhit:
    mov rax, rcx
    ret
.Lmiss:
    mov rax, -1
    ret
# DFA table walk: rdi = table (u32 entries, 256 per state), rsi = ptr, rdx = len, ecx = state -> eax = state
dfa_run:
.Lstep:
    test rdx, rdx
    jz .Lout
    movzx eax, byte ptr [rsi]
    shl ecx, 8
    add ecx, eax
    mov ecx, dword ptr [rdi + rcx*4]
    inc rsi
    dec rdx
    jmp .Lstep
.Lout:
    mov eax, ecx
    ret
# dst[i] += alpha * src[i], FMA3, n multiple of 8, fixed left-to-right order: rdi = dst, rsi = src, rdx = n, xmm0 = alpha
grad_axpy_f32:
    vbroadcastss ymm1, xmm0
    xor ecx, ecx
.Lfma:
    cmp rcx, rdx
    jae .Lfdone
    vmovups ymm2, ymmword ptr [rdi + rcx*4]
    vfmadd231ps ymm2, ymm1, ymmword ptr [rsi + rcx*4]
    vmovups ymmword ptr [rdi + rcx*4], ymm2
    add rcx, 8
    jmp .Lfma
.Lfdone:
    vzeroupper
    ret
# AMX one-tile smoke: request XTILEDATA permission, configure tmm0 as 16 rows x 64 bytes, zero it, release
amx_smoke:
    sub rsp, 72
    mov edi, 0x1023                   # ARCH_REQ_XCOMP_PERM
    mov esi, 18                       # XFEATURE_XTILEDATA
    mov eax, 158                      # arch_prctl
    syscall
    test rax, rax
    js .Lnoamx
    mov rdi, rsp
    xor eax, eax
    mov ecx, 64
    rep stosb
    mov byte ptr [rsp], 1             # palette 1
    mov word ptr [rsp + 16], 64       # colsb[0]
    mov byte ptr [rsp + 48], 16       # rows[0]
    ldtilecfg [rsp]
    tilezero tmm0
    tilerelease
    xor eax, eax
.Lnoamx:
    add rsp, 72
    ret
# perf_event_open(cycles, self, any cpu): -> rax = fd or -errno ; mmap the fd and read it with pmc_read
pmc_open_cycles:
    sub rsp, 128
    mov rdi, rsp
    xor eax, eax
    mov ecx, 128
    rep stosb
    mov dword ptr [rsp], 0            # PERF_TYPE_HARDWARE
    mov dword ptr [rsp + 4], 128      # attr.size
    mov qword ptr [rsp + 8], 0        # PERF_COUNT_HW_CPU_CYCLES
    mov qword ptr [rsp + 40], 0x61    # disabled | exclude_kernel | exclude_hv
    mov rdi, rsp
    xor esi, esi                      # pid = 0 (self)
    mov edx, -1                       # cpu = any
    mov r10, -1                       # group_fd
    mov r8d, 8                        # PERF_FLAG_FD_CLOEXEC
    mov eax, 298
    syscall
    add rsp, 128
    ret
```

## 5.16 Foreign-call thunk and MPK (rows 7, 15)

```asm
# SysV caller -> Win64 callee: rdi,rsi,rdx,rcx = a0..a3, rax = target.  32 B shadow space, 16-byte aligned at the call
thunk_sysv_to_win64:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    mov r10, rax
    mov r9, rcx
    mov r8, rdx
    mov rdx, rsi
    mov rcx, rdi
    call r10
    leave
    ret
# MPK: pkey_alloc(0,0), pkey_mprotect(addr,len,prot,pkey), WRPKRU/RDPKRU
pkey_alloc_rw:
    xor edi, edi
    xor esi, esi
    mov eax, 330
    syscall
    ret
# in: rdi = addr, rsi = len, edx = prot, ecx = pkey
pkey_protect:
    mov r10d, ecx
    mov eax, 329
    syscall
    ret
pkru_set:                             # edi = new PKRU (2 bits per key: AD, WD)
    mov eax, edi
    xor ecx, ecx
    xor edx, edx
    wrpkru
    ret
pkru_get:
    xor ecx, ecx
    rdpkru
    ret
```

# 6. GAPS, "VERIFY AGAINST SDM", AND SPEC INCONSISTENCIES

## 6.1 Cells flagged "verify"

| Row | Cell | What to verify |
| :-: | :--- | :--- |
| 8 | lowering | kTLS `setsockopt` `SOL_TLS`/`TLS_TX` constants against `linux/tls.h` |
| 9 | lowering | RDMA doorbell ordering (`sfence` on write-combining UAR page) is vendor specific, check the NIC programming manual |
| 24 | lowering | GFNI field polynomial (`0x11B`) vs a Reed-Solomon `0x11D` code: affine-matrix construction against SDM Vol. 2 `VGF2P8AFFINEQB` |
| 27 | lowering | `TDCALL` (`66 0F 01 CC`) and CPUID leaf `0x21` against the Intel TDX module spec; `PVALIDATE` and `VMGEXIT` encodings against AMD APM Vol. 3 |
| 32 | lowering | wasm `min`/`max` NaN semantics versus `minss`/`maxss` (SDM Vol. 2 `MINSS`) |
| 3 | TTD note | replay of `rdtsc`/`cpuid` non-determinism uses `arch_prctl(ARCH_SET_CPUID)` and `prctl(PR_SET_TSC)`; retired-branch event encodings for replay: SDM Vol. 3B Chapter 19 |

Not flagged but outside the verified set of the seed: every `ioctl` number other than the four KVM ones in row 28 (take them from `linux/kvm.h` when implementing).

## 6.2 Inconsistencies found

1. **Seal gate on x86-64**: interpreter-engine Section 18.9.1 lists "instruction-cache coherence" as the gate primitive, and Section 6.2 says x86-64 needs none; on x86-64 the real gate content is one `mprotect` (and, only for patching live code, a serializing step by `membarrier`). The generic table 7.3 row 26 agrees with Section 6.2, the gate inventory wording should say "none on x86-64".
2. **NB-01 versus CAS retry**: compilation-engine Section 15.9.2 orders same-shard commits by "CAS retry", while NB-01 forbids loops whose trip count depends on input size; the retry count depends on contenders, not input. Bound it explicitly (for example `gate_ops_max` retries then park the fiber) under PENDING R3-NB-01.
3. **Interpreter as seed**: interpreter-engine Section 13 presents the interpreter as the universal Stage 0 seed, while the master doc Section 3 fixes the assembly seed on x86-64 and the generic table says "not needed"; this document follows the latter and treats Section 13 as the path for ISAs without an assembly seed.
4. **JIT seal bound versus syscall**: IB-01 bounds the seal by 64 KiB, but `mprotect` is a kernel call whose cost includes IPI-based TLB shootdown across threads that share the mapping; the "O(1)" label in some gate rows is therefore a page-count bound (16 pages), as listed in Section 3.
5. **Execution engine gate list versus testing**: execution-engine Section 17.1 puts durability and superblock flips in the closed gate list but not the PMU arm and timer read that testing Section 8.7 calls SYNC-GATE; the list should include them or testing should call them COMPUTE.
6. **Rotate in the seed**: `Vetra-0` has no rotate operator (arch Section 2.2.2), so the Stage-1 SHA-256 builds rotates from shifts; it is correct but about 3x the instruction count of `ror`, which matters only for the speed of the seed-time hash gate, not for output bytes.

# 7. VERIFICATION

- **Assemble check**: `python3 .dmp/.oth/round3/x86/tools/check_x86.py` assembles every `asm` block with `as --64` after `.intel_syntax noprefix`; the doc check is `python3 .dmp/.oth/round2/tools/validate.py --files vetra/x86_64/3-engines-non-std.md` run from `docs/`.
- **Seed determinism**: Stage 0 emits zero timestamps, no build-id note, and arena addresses never reach output; `Stage 2 == Stage 3` is compared per architecture (master doc Section 14.3).
- **Coverage check (computed)**: group B = 16 `docs/engines/*.md` + 16 `docs/non-std/**/*.md` = 32 specifications; rows 1-16 above are the engines, rows 17-32 the non-std libraries; recompute with `ls docs/engines | wc -l` (16) and `find docs/non-std -name '*.md' | wc -l` (16).

License: Apache-2.0.
