# VETRA x86-64 PHASE-0 CONVERSION TABLE: GROUP A (`conventions` 17 + `cli` 3)

- **NOTE**: This document is the **x86-64-only** phase-0 conversion table for the 20 specifications of [`../../conventions/`](../../conventions/language-keywords-and-state-machines-reference.md) (17) and [`../../cli/`](../../cli/vetra-cli-architecture-and-commands.md) (3). Every row says how the spec is brought up on x86-64 starting from the assembly seed (`primitive_x86_64`, Stage 0), which compiles `Vetra-0` (`bootstrap_compiler.vtra`, Stage 1), which compiles the full language (Stage 2) and rebuilds itself (Stage 3, `sha256(stage2_vetrac) == sha256(stage3_vetrac)`, `ERR_BOOT_012`). It is deeper than, and does not repeat, the multi-architecture table [`../vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](../vetra-bootstrap-tables-cli-conv-eng-nonstd.md).
- **NOTE**: Read first (cited by section, never restated): [`../vetra-asm-self-hosting-bootstrap.md`](../vetra-asm-self-hosting-bootstrap.md) (the master doc: Section 2 `Vetra-0`, Section 3 Stage 0, Section 7 `ERR_BOOT_001..016`, Section 15 formal `Vetra-0`, Section 16 syscall and binary formats) and [`../vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) (the arch doc: register roles, emitters, ELF/PE, Ring-0 `__pipeline__`, memory model, CPUID gating). Companions written by the controller: [`0-index.md`](0-index.md) and [`1-seed-contract.md`](1-seed-contract.md) (construct-to-bytes table for `Vetra-0`).
- **NOTE**: Convention docs mostly define syntax and semantics, not runtime behavior. For them the table names the **compiler pass or Stage-0 emitter routine that the convention drives on x86-64** (lexer class, EOL rule, `$fn`/`$var`/`$struct` lowering, error-code registry as a compile-time table, and so on); the hardware instruction families appear only where generated code needs them.
- **NOTE**: Execution classes follow the non-blocking contract of [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 15.8 (NB-01..NB-10, gate bound `gate_ops_max` = 256 memory operations, **PENDING R3-NB-01**) and [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 18.8: Stage 0 and Stage 1 are `seed-synchronous`; from Stage 2 only O(1) commits are `SYNC-GATE`; everything else is `ASYNC` or `COMPUTE`.
- **NOTE**: Pure Vetra only in `vetra` fences, assembly only in `asm` fences (GNU `as --64`, Intel syntax; each fence is self-contained and is assembled with a prepended `.intel_syntax noprefix`). `$xxx` syntax; Phase-0 `__xxx__` names appear in prose and backticks only. Apache-2.0.
- **NOTE**: Abbreviations: **S0** = `primitive_x86_64` (asm host compiler); **S1** = `bootstrap_compiler.vtra` compiled by S0; **S2/S3** = Stage 2/3 compilers; **gate** = `SYNC-GATE`; "snippet N" = the asm fence N of Section 4; "arch Section X" = the arch doc; "master Section X" = the master doc. "Earliest stage" is the first stage at which an x86-64 artifact implementing the construct exists (S0 asm routine, S1 code written in `Vetra-0` that implements it, or S2 output).

---

# 1. EXHAUSTIVE x86-64 CONVERSION TABLE (20 SPECIFICATIONS)

| # | Spec (link) and namespace | Earliest stage (0/1/2/3) and why | Phase-0/Vetra-0 seed equivalent on x86-64 (what exists before Stage 2) | Stage-2+ lowering on x86-64 (instruction families, ABI, registers, CPUID gate) | Execution class and gate bound | Determinism and verification check |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md) (`$std::collections`: `$list $tuple $linked_list $queue $hash_table $dict $set $btree_map $heap $deque[work_steal] $chan_ring`) | Stage 1 for the one container the compiler needs (open-addressed table, byte `Slice`); Stage 2 for the rest because they need an allocator, `$vmem` and generics | S0 has no container: only flat `$buf[uint8:N]` and a POD `Slice { ptr data; int64 len; }` (field offsets 8*i, snippet 5). S1 builds an open-addressed `int64` hash table over the `$sys_mmap` arena exactly as S0's own symbol table (64-byte records, linear probe, never deletes, `fnv1a64`, snippet 14; master Section 8 Containers row, Section 15.3) | `$list` growth: `mmap` (9) then copy with `rep movsb` (fast on ERMS, CPUID.7.0:EBX bit 9); `$hash_table` Robin Hood group probe with SSE2 `pcmpeqb`+`pmovmskb` over 16 control bytes (baseline), AVX2 32-byte groups behind CPUID.7.0:EBX bit 5 and XCR0[2:1]; `$queue` MPMC: `lock xadd` on enqueue/dequeue index plus a per-slot sequence stamp, SPSC variant plain `mov` (TSO, arch Section 6); `$deque[work_steal]` Chase-Lev: owner `take` needs a store-load barrier (`lock cmpxchg` or `mfence`) and thieves CAS `top` with `lock cmpxchg`; `$chan_ring` slot claim `lock xadd`; `$heap` sift with `cmp`+`cmov`; slabs and padded arrays `@align(64)` (cache line) | S0/S1 seed-synchronous. S2: in-memory operations COMPUTE (collections doc Section 2.2.1: `try_*`, `enqueue_many`), `*_async` handles ASYNC; the only gate is the slot publish, one `lock cmpxchg`/`lock xadd` (NB-01: <= 256 memory ops, no loop on input size) | Iteration order of every table that influences output is probe order under the fixed FNV hasher (no per-process seed, master Section 15.4 rule 2); `$bootstrap` must pin `H = fnv1a64` for any `$hash_table[K, V, H]` it uses. Check: dump of S1's symbol table identical stage 1 vs stage 2, final gate `sha256(stage2_vetrac) == sha256(stage3_vetrac)` |
| **2** | [`conditional,control-and-loops.md`](../../conventions/conditional,control-and-loops.md) (statements `$if $else $while $for $loop $match switch $break $continue goto label`, `cmp`/`j*`, `$cl`, `$par_for`, `$spawn`, `$select`) | Stage 0 for the six Vetra-0 forms (`$if`/`$else`/`$while`/`$break`/`$continue`/`$ret`); Stage 1 for the compiler pass that lowers the rest; Stage 2 for runtime forms | S0 emits a condition into `RAX` (`cmp rax, rbx; setcc al; movzx eax, al`, arch Section 2.2.2), then `test rax, rax` (`48 85 C0`) and `jz rel32` (`0F 84 <rel32>`) with a 16-byte fix-up record per forward branch, patched by `patch_rel32` (arch Section 2.2.4); `$while` = loop-top label plus backward `jmp rel32` (`E9`); `$break`/`$continue` are fix-ups on a loop stack inside the symbol-stack watermark (master Section 15.3). `&&`/`||` short-circuit by the same `jcc` chain. Snippet 3 gives the non-associative relational rule (`a < b < c` rejected with `ERR_BOOT_001`) | `cmp`+`jcc` (macro-fused on Intel/AMD cores); dense `$match` jump table (`cmp rax, N; ja default; jmp [tbl + rax*8]`) with branchless index clamp `cmova` under `spectre_v1` (conditional doc Section 15.4, snippet 9 `stmac_dispatch` is the same shape); range case `sub`+`cmp` unsigned trick; low-level `jz jnz jc jnc jp jn jpe jpo` map to `JZ JNZ JC JNC JNS+JNZ JS JPE JPO` (operations doc Section 3.6); `hlt` is privileged (`#GP` in ring 3) so only `$baremetal`; SIME lane masks use `k0..k7` (AVX512F: CPUID.7.0:EBX bit 16, XCR0 mask `0xE0`, arch Section 9.3); `$par_for`/`$spawn` onto Chase-Lev workers (row 1); `$try`/`$catch` zero-cost tables (row 9) | S0/S1 seed-synchronous; S2 COMPUTE; `$spawn`, `$select`, `$par_for` ASYNC (`$handle[T]`); no gate in this spec | Branch fix-up bytes are covered by the golden table of arch Section 10 (two assemblers must agree with S0's bytes); `$match` arm order and jump-table layout are a pure function of the source. Check: S0-compiled S1 and S2-compiled S1 emit identical code for the `$if`/`$while` corpus; final `sha256` gate |
| **3** | [`constants,notations-and-operators.md`](../../conventions/constants,notations-and-operators.md) (lexical rules, operators, comments, `$TOK_SEMI`, precedence table Section 14.1) | Stage 0 for the `Vetra-0` operator set, `#` and `/? ... ?/` comments and literals; Stage 1 for the EOL rule (Section 9.3) and full operator parse; Stage 2 for the rest | S0 `emit_binop` byte table (arch Section 2.2.2); comment skipping (`#` to newline, `/? ?/` non-nesting, unterminated is `ERR_BOOT_001` in S0 and `E0812` in S1+, master Section 15.1): snippet 1; precedence climbing table for the 18 `Vetra-0` binary operators: snippet 3; floored `//` and `%` with the zero-divisor and `INT64_MIN // -1` traps: snippet 12; shifts `<&s`/`>&s` = `shl`/`shr`/`sar rax, cl` (count masked to 6 bits by hardware). S0 REQUIRES `;`: the EOL rule (snippet 2) is S1 code. Operators outside `Vetra-0` (`/`, `**`, `>>`, `+++`) are `ERR_BOOT_001` | `**` square-and-multiply with `imul`; `checked_*` = `add`/`sub`/`imul` then `jo`; `widening_mul` = one-operand `mul` (`RDX:RAX`); `saturating_*` = op then `cmovc`/`cmovo`; rotates `rol`/`ror`, constant-time forms `shlx`/`shrx`/`rorx` (BMI2: CPUID.7.0:EBX bit 8); GCF (`/*`) binary GCD with `tzcnt` (BMI1: CPUID.7.0:EBX bit 3, else `bsf`); `+++` prefix scan with `paddq` log-steps (SSE2) or `vpaddq` (AVX2/AVX-512); three-way `<=>` = `cmp` + `seta`/`setb`; float `==` with tolerance uses `ucomisd` and a `vandpd` absolute value; multi-scale `>>`/`>>>` on floats compare after one `mulsd` (doc Section 3.3) | S0/S1 seed-synchronous; S2 COMPUTE (pure ALU); `~>` spawn ASYNC | Operator bytes: golden table with `nasm` and `as` (arch Section 10). Parse: the golden precedence tests of doc Section 14.1 (`vetra check --dump-ast=parens`) must produce the same fully parenthesised tree from S1 and S2. Integer folds are exact in 64 bits; `$bootstrap` must wrap on `+ - *` and mask shift counts exactly as `Vetra-0` (master Section 2.1) |
| **4** | [`containers-and-constants.md`](../../conventions/containers-and-constants.md) (`$const $static $enum $comptime $cmplreval`, `$reg`, `$buf` topologies, `$arr`, `$param*`, allocators, `$vmem` tier constants) | Stage 1 for flat `$buf[uint8:N]`, literal constants and the `$const` dependency DAG; Stage 2 for typed containers, topologies, `$comptime` tables | S0: `$buf[uint8:N]` adds N to the `.bss` size accumulator and binds the name to an absolute address in the ELF data segment (arch Section 3.1; sizes tracked as `u64`, master Section 15.3); constants are inline literals `mov rax, imm64` (`48 B8`) or `mov eax, imm32` (`B8`). S1: constant DAG in exact 64-bit arithmetic (`ERR_CONST_*` are symbolic names with no numeric slot yet, **PENDING R2-A2-13**) | `.rodata` tables (`CRC32_TABLE`) emitted by the `$comptime` evaluator; `$buf` FIFO/LIFO topologies as ring indices (`lock xadd` for MPMC, plain `mov` for SPSC); `$reg REG[N]` as a GPR (N <= 64) or `xmm`/`ymm`/`zmm`; `$padded_array` `@align(64)`; `$atomic` per arch Section 6 table; `$tier*` constants drive `mmap` (9), `madvise` (28), `mbind` (237) and `MAP_HUGETLB` (verify flag values against `<linux/mman.h>`); `$const_time` blocks use `cmov`-free masks (snippet 11 `bigint_ct_select`) | S0/S1 seed-synchronous; S2 COMPUTE (evaluation, layout); tier migrations ASYNC; `$reg` interrupt enable/disable is a gate only in `$baremetal` | A folded constant must equal the value computed at run time (doc Section 1.6 "Determinism"); floats fold in soft-float with round-to-nearest-even, no FMA contraction. Check: `.rodata` bytes of S2 output equal S3 output; `size_of`/`align_of` golden tests |
| **5** | [`containers-vector,matrix,tensor-and-polynomials.md`](../../conventions/containers-vector,matrix,tensor-and-polynomials.md) (`$vec $mat $tensor $poly`, operators `@ @* @@ *@ %*`, `$diagconv`, `$einsum`) | Stage 2: no tensors in S0/S1; first use needs the full compiler | None. The seed form is a flat `int64` array with manual stride arithmetic: element address `base + 8*(i*cols + j)` = `imul`, `lea`, `mov rax, [rax + rcx*8]` (`48 8B 04 C8`). Any `$vec`/`$mat` token in `Vetra-0` is `ERR_BOOT_001` | `@` matmul with FMA3 (`vfmadd231ps`/`pd`; CPUID.1:ECX bit 12 plus AVX2), AVX-512F `zmm` kernels (CPUID.7.0:EBX bit 16 plus XCR0 `0xE0`), AMX tile path `ldtilecfg`, `tileloadd`, `tdpbf16ps`, `tilestored`, `tilerelease` after `arch_prctl(ARCH_REQ_XCOMP_PERM = 0x1023, 18)` and the CPUID.7.0:EDX bits 24/22 plus XCR0[18:17] gate (arch Sections 5.2 and 9.3; encodings: verify against SDM Vol.2); strides are signed `imul`; `$diagconv` is a stride-0 view (no instruction); polynomial Cauchy product is a convolution loop over `vfmadd231pd`; `$einsum` plan chooses the same kernels | S2 COMPUTE leaf kernels; launch and completion ASYNC (`$handle[T]`, `$intr_cycle`); only gate is per-worker `ldtilecfg`/`tilerelease` ordering (arch Section 5.2) | The CPUID-selected ISA path is part of the determinism key: results are bit-identical only within one path (`MXCSR = 0x1F80`, FTZ/DAZ off, no re-association across `$fenv` boundaries). Check: golden tensors on `sde64` (Intel SDE) for AMX/AVX-512 paths (arch Section 10), `E9xxx` diagnostics from the registry band `E9000..E9199` |
| **6** | [`datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md) (scalar types `int4..int8k`, `fp8..fp16k`, `char8/16/32`, `str`, `$reg`, `$buf`, `$arr`, `$pu/$mem/$store`) | Stage 0 for `int64`, `uint64`, `uint8`, `bool`, `ptr`, `void`; Stage 2 for the other widths and descriptors | One value representation: a 64-bit word in `RAX` (master Section 2.2: no casts). `int64` local access `48 8B 45 dd`/`48 89 45 dd` (arch Section 2.2.1), `uint8` load `0F B6` (`movzx`), `bool` = `setcc` + `movzx` (0/1), `ptr` = 8 bytes, struct slot 8 bytes. S0 accepts no other type name | `int8..int64` via `movsx`/`movzx`/`movsxd`; `int128..int16k` as 64-bit little-endian limbs with `add`/`adc`/`sbb` chains (snippet 11) and `mulx`/`adcx`/`adox` (BMI2 CPUID.7.0:EBX bit 8, ADX bit 19) for multiply; `int4` nibble pack `and 0xF`/`shr 4`; `float32/64` SSE2 `addss`/`addsd` (baseline); `float16` via `vcvtph2ps` (F16C: CPUID.1:ECX bit 29); `bfloat16` conversion `vcvtneps2bf16` needs AVX512-BF16 (CPUID.7.1:EAX bit 5, **verify against SDM Vol.2**); `<&s`/`>&s`/`<&r`/`>&r` = `shl`/`shr`or`sar`/`rol`/`ror`; `char32` is `uint32`; scalar sizes and alignments per doc Section 1.6 (native little-endian) | S0/S1 seed-synchronous; S2 COMPUTE (descriptor reads are inline) | `size_of`/`align_of` for every type equals the table of doc Section 1.6 on S2 and S3 (struct doc Section 2.4 test style); `MXCSR` default `0x1F80` and x87 control word `0x037F` unchanged by emitted code. Check: carry-chain unit tests at limb boundaries (snippet 11), final `sha256` gate |
| **7** | [`directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) (`@cfg`, `@inline`, `@hot/@cold`, `@unroll`, profiles `dev release realtime size_opt $bootstrap $baremetal`, `$iffn` family, `$fenv`, `$fuzz`, `$kat`) | Stage 1 for the hard-coded `$bootstrap` configuration; Stage 2 for the directive evaluator and profile engine | None in S0 beyond assemble-time target choice (the arch doc selects ELF versus PE writer with `%ifdef WIN64`, arch Section 2.1; GNU `as` builds use two source variants). S1: build flags are literal `int64` constants or `#`-comment branches (master Section 8, Phase-0 and Directives row); the profile is fixed to `$bootstrap` (`codegen-units` = 1, deterministic, no LTO nondeterminism, directives doc Section 3.3) | `@cfg(target_arch = x86_64)` removes non-target AST branches before codegen; `--mcpu` baselines select the instruction set (psABI x86-64 levels v2 SSE4.2, v3 AVX2/BMI/FMA, v4 AVX-512; **verify level names against the psABI supplement**); `@hot/@cold` become block placement and `jcc` polarity; `$fenv` rounding uses `ldmxcsr`/`stmxcsr` (RC bits 14:13, FTZ bit 15, DAZ bit 6, SDM Vol.1 Chapter 10) as a compiler barrier; CET `endbr64` (`F3 0F 1E FA`) only in `$release` (arch Section 7.3); `$fuzz`/`$kat` harness is ordinary code | Directive evaluation COMPUTE (compile-time); per-unit work ASYNC; no gate | The `$bootstrap` profile must not read host state: byte layout independent of host CET policy and CPU (no `-march=native`), symbols sorted by name hash, `--remap-path-prefix` applied (directives doc Section 3.8). Check: `vetrac compile --deterministic` twice with different cwd/time/ASLR gives equal `sha256` (arch Section 10 determinism row) |
| **8** | [`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md) (Phase-0 `__xxx__` registry, `$_`/`_$` anti-dunder sigils, `E0801..E0810`, `ERR_MOD_501`, `__pipeline__`) | Stage 0 for the ban check; Stage 1 for the Phase-0 engine; Stage 2 for engine semantics | S0 identifier scanner treats any `__x__` as `ERR_BOOT_001` (master Section 15.1; snippet 7 `dunder_classify` returns the class, snippet 8 `s0_fail(1)` prints the tag and exits 1). S1 (in `Vetra-0`): closed registry as a hash set keyed by `fnv1a64` of the inner name, width limits 12/28/60 (`E0806`), legacy ban (`E0807`), the 9-step decision order of doc Section 9.2 (snippet 7 implements steps 2, 3, 5) | `__pipeline__` Ring-0 enqueue = `lock cmpxchg16b [desc]` on a 16-byte aligned descriptor (arch Section 4; CX16: CPUID.1:ECX bit 13), 64-byte record copy `vmovdqu64 zmm0` behind the AVX-512 gate with a 4x`movdqu` fallback; the 128/256/512-bit dunder classes correspond to `xmm`/`ymm`/`zmm` storage widths (16/32/64 B), copied with `movdqu`/`vmovdqu`/`vmovdqu64`; other engine dunders (`__vmem_tiers__`, `__comp_opt__`) are compile-time configuration of S2 passes, not instructions | Phase-0 evaluation COMPUTE at compile time; `__pipeline__` slot commit SYNC-GATE (one `lock cmpxchg16b`, NB-01); S0/S1 seed-synchronous | Golden diagnostics: classification order of doc Section 9.2 is normative, so snippet 7 must return the same code for the same spelling in S0, S1 and S2 (corpus of `E0805`/`E0806`/`E0807` spellings); `__pipeline__` unbound is `E0814` only in an engine image. Check: `cmpxchg16b` alignment fault (`#GP`) avoided by `@align(64)` descriptors (arch Section 9.2 edge case 3) |
| **9** | [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) (`Result[T, E]`, `?`, `$try/$catch/$recover/$panic`, diagnostics, two-phase unwinding, error-code registry Section 8, `@error_band`) | Stage 0 for tag plus exit status; Stage 1 for the registry table and the return-code convention; Stage 2 for `Result`/unwinding | S0: `ERR_BOOT_001/002/004/006` print `[ERR_BOOT_00n]` to stderr and `exit_group(1)` (231) (snippet 8; arch Section 9.2 edge case 6). S1: `int64` return `0` = ok, `< 0` = error (master Section 8 Control Flow row). The **error-code registry is a compile-time table**: sorted non-overlapping bands of doc Section 8.2, searched by binary search (snippet 6, `band_lookup`), generated into S1/S2 at build time; `[E8320]`-style formatting is `$sys_write` of the decimal code | `Result` layout (doc Section 1.7): up to 16 bytes in `RAX:RDX`, larger via hidden pointer in `RDI`; `?` = `cmp tag, 0` + `jne cold` (cold path `@cold`); zero-cost unwinding: `.eh_frame` CIE/FDE with DWARF register numbers of psABI Table 3.36 (arch Section 7.1), LSDA, personality `vetra_eh_personality`; Win64 `.pdata`/`.xdata`; `#DE` from `idiv` is avoided by explicit tests (snippet 12); SIGSEGV/SIGFPE capture via `rt_sigaction` (13) and `sigaltstack` (131); abort = `ud2` (`0F 0B`) | S0/S1 seed-synchronous; S2 COMPUTE on the happy path (a compare and branch), unwinding is cold COMPUTE; `$recover` boundaries create no gate; diagnostics ordering by deterministic key (NB-06) | Registry invariants checked at build time: bands never overlap (`band_endpoints_busy` plus the interval sweep, snippet 6), one meaning per code, no new `ERR_BOOT_*` numbers (reuse `ERR_BOOT_001..016`, master Section 7). Check: stderr text and exit status class 1 identical across runs; diagnostics sorted by (file, offset, code) so worker completion order never changes output |
| **10** | [`imports-and-exports.md`](../../conventions/imports-and-exports.md) (`$import`, `at $env:$path::$default get`, `$export`, `$lazy`, `$dynamic`, `@namespace`, `ERR_MOD_*`) | Stage 1 for flat concatenation and symbol keys; Stage 2 for resolution, DAG and linking | S0 compiles exactly one file (`argv[1]`, snippet 8). S1 concatenates sources in a fixed order with globally unique `$fn`/`$struct` names; `$export` is ignored; the interned symbol key of an exported name is `mangle2(module, name)` = FNV-1a over `module "::" name` (snippet 14) | Module resolution order local, workspace, installed, standard, foreign (doc Section 1.2); import DAG with Tarjan SCC (`ERR_MOD_003`); integrity check = SHA-256 (SHA-NI `sha256rnds2`/`sha256msg1`/`sha256msg2`, CPUID.7.0:EBX bit 29, scalar fallback); native import = `call rel32` (`E8`) with `R_X86_64_PLT32` (4), data `R_X86_64_PC32` (2), static-PIE `R_X86_64_RELATIVE` (8) (master Section 16.2); `$lazy`/`$dynamic` 8-byte trampoline `jmp [rip + slot]` (`FF 25 disp32`) with first-call resolver; `$export` of a dunder is `ERR_MOD_501` | Resolution COMPUTE/ASYNC per module (compile time); trampoline first-call resolution ASYNC; no gate | Resolution order, DAG order and symbol-table order are deterministic by key; relocations sorted by (section, offset); module hash independent of path (`--remap-path-prefix`). Check: import graph dump equal in S1 and S2; `Elf64_Rela` tables byte-equal in stage 2 and stage 3 outputs |
| **11** | [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) (104-keyword dictionary, 11 `$stmac` models, `$@` decorators, `MemoryOrder`, `Deadline`/`CancelToken`) | Stage 0 for the `Vetra-0` keyword subset and token classes; Stage 1 for the full dictionary; Stage 2 for runtime models | S0 `lexer_next_token` (master Section 3.2): byte class by snippet 1, identifier text hashed by `fnv1a64` and matched against the 10 keywords `$struct $fn $var $buf $if $else $while $break $continue $ret` plus `$sys_open/read/write/close/mmap/exit` (hash then name compare, collision-safe); token kinds `EOF=0 IDENT=1 INT=2 STR=3 KW_*=16.. OP_*=64..` (master Section 15.3). S1: the full keyword dictionary; dual spellings `$kw`/`kw` produce one token (doc Section 18 rule 1); `$ret`, `$yld`, `$yield` are sigil-only (`E0811` for bare `ret`) | Atomic and fence lowering of doc Section 15.1 per arch Section 6 table (`load` = `mov`, `store(SeqCst)` = `xchg`, `fetch_add` = `lock xadd`, CAS = `lock cmpxchg`, 128-bit CAS = `lock cmpxchg16b`, `fence(SeqCst)` = `mfence`, `Consume` = `Acquire`); `$yield` = routine stack swap; `$await` parks a fiber; models lower per row 15 | Lexing COMPUTE; keyword table is `.rodata`; gates only at the atomic commits named in arch Section 6; S0/S1 seed-synchronous | The keyword table is a constant sorted by hash. Check: the token stream S0 produces for `bootstrap_compiler.vtra` equals the stream S1's lexer produces for the same file (token dump diff); keyword-hash self-test `fnv1a64("$if")` table-driven |
| **12** | [`modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) (`registrar.pkg.yml`, `pkg.lock`, MVS, workspaces, `$std::*` layout, `ERR_PKG_*`) | Stage 2: S0/S1 use a single source file; the package manager needs the full compiler, file and network libraries | None (single `.vtra` file, fixed order driven by a shell script, master Section 4.2). Minimal first-use primitive: `SHA-256` for lock checksums (already required by the Step-6 gate, master Section 16.6) and `openat` (257) + `read` (0) | Manifest and lock parsing COMPUTE; MVS algorithm (doc Section 2.4) pure integer work; fetch over `socket` (41)/`connect` (42) or `io_uring` (425/426/427); atomic install and lock write via `renameat2` (316) after `fsync` (74)/`fdatasync` (75); `flock` (73) for the cache directory; `getdents64` (217) for directory walks; `mkdirat` (258); `pkg.lock` hash = SHA-256 | Resolver and fetch ASYNC; the `pkg.lock` publish is one `renameat2` of a staged file (SYNC-GATE named platform primitive, NB-02); parsing COMPUTE | `pkg.lock` is a pure function of manifest plus registry index (MVS is deterministic, doc Section 2.7); hermetic builds fail on any unrecorded fetch. Check: `vetra pkg sync --frozen-lockfile` twice yields byte-equal `pkg.lock`; `sha256` of each `$checksum` verified in constant time |
| **13** | [`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) (`$cls`, `$cslf`, `$trait`, `$impl`, `$enum`, `$build`, `$assign`, `$dec`/`$@`, `$typeid`) | Stage 2: the seed has no classes; Stage 1 only needs POD structs | POD `$struct` plus explicit first argument: `$fn:"name"(ptr obj, ...)` receives the object in `RDI` and reads fields with `48 8B 47 dd` style loads (snippet 5 generates the `RAX`-based form after `mov rax, rdi`); no vtable, no dispatch (master Section 8 Objects row) | `$cslf` = first integer argument (`RDI`); vtable in `.rodata`, 64-byte aligned, slots `[-1] TypeInfo*`, `[0] drop`, `[1] size`, `[2] align`, `[3..]` methods (doc Section 1.6); virtual call `mov rax, [rdi]` then `call qword ptr [rax + 8*(3+k)]` (`FF 50 dd`); `dyn Trait` fat pointer `(data, vtable)` in two argument registers; `$typeid` reads `[vtable - 8]`; generics monomorphised (no runtime cost); devirtualisation makes a direct `call rel32`; `endbr64` at indirect targets in `$release` only (arch Section 7.3); `$_`/`_$` privacy is compile-time (`E0809`/`E0810`) | Layout and dispatch COMPUTE; async `$method` bodies ASYNC; construction/`$drop` not gates | Vtable slot order is declaration order of the topmost declaring class and monomorphisation order is sorted by key, so S2 and S3 vtables are byte-equal. Check: layout test of doc Section 1.6 (`size_of`, `offset_of`) plus final `sha256` gate; `$cslf`-in-`RDI` agrees with the SysV order used by `Vetra-0` (arch Section 1.4) |
| **14** | [`operations.md`](../../conventions/operations.md) (assignment family `<- <-- <--- -> --> --->`, arithmetic, `++ ---`, comparisons `== === >> >>> >==`, `cmp`/`j*`, bitwise, in-buffer shift/rotate) | Stage 0/1 for scalar `<-`, arithmetic, comparison and bitwise; Stage 2 for the group and buffer forms | `x <- e;` = evaluate into `RAX`, `mov [rbp+disp], rax` (`48 89 45 dd`); arithmetic and comparison per arch Section 2.2.2; `!` = `test`+`sete`; no group assignment, no `==` tolerance, no `===`; the S0 ISA mapping of `cmp`/`jz...` is not used by `Vetra-0` source (only emitted) | `<--` group assignment = sequence of `mov`; swap = `xchg`; `===` on integers `cmp`, on floats compare the bit patterns after `movq rax, xmm0`; `==` on floats `ucomisd` plus tolerance rule; `++`/`--` `inc`/`dec` or `add`/`sub 1`; popcount `popcnt` (CPUID.1:ECX bit 23), `lzcnt` (CPUID.80000001H:ECX bit 5), `tzcnt` (BMI1); in-buffer element shift/rotate `<<&s`/`>>&r` with `vpalignr`/`valignq`/`vpermq` (**verify against SDM Vol.2**); atomic CAS `lock cmpxchg`; `jpe`/`jpo` map to x86 `JPE`/`JPO` directly | Pure ALU COMPUTE; atomic forms are gates only where the doc names a commit | The condition-code table of operations doc Section 3.6 equals the SDM `Jcc` condition table (verified by the arch Section 2.2.2 cc code row). Check: floor `//`/`%` identity `a == (a // b) * b + a % b` over a corpus including `INT64_MIN` and negative divisors (snippet 12) in S1 and S2 |
| **15** | [`state-machines.md`](../../conventions/state-machines.md) (`$stmac`, `$state_*` structs, 11 models, run-to-completion, `@stmac.add/chg/rm`, schedulers) | Stage 1 for the `state_id` form S1 itself is written in; Stage 2 for `$stmac` runtime and `E4001` | S1's own machines are `int64 state_id` + `$while` + `$if`/`$else` over POD state structs (master Section 8 State Machines row); dense dispatch `stmac_dispatch` (snippet 9: clamped index, `cmovae`, table load); S1 implements the `E4001` rule (every state is its own `$struct: $state_*`) for source it compiles | Active state is a pointer; transition commit = `lock cmpxchg qword [slot], new` (snippet 9 `stmac_commit`); state arena slots `@align(64)`; readers use a seqlock (two loads of the sequence word around the copy, TSO needs no fence on the reader); MPSC event enqueue with `lock cmpxchg`; jump table when guards are equality on one discriminant; Markov alias method; continuous models in SSE2/AVX FMA inside `$fenv: FE_TONEAREST` (no FMA re-association across the boundary, `MXCSR = 0x1F80`); MISE voting = three `cmp` plus majority | Step COMPUTE (`O(k)` guards or `O(1)` table); commit SYNC-GATE (one `lock cmpxchg`, NB-01); `clock`/`trigger` completion ASYNC; S1 seed-synchronous | Doc Section 1.7: same initial state, events and seed give a bit-identical trajectory on x86-64 and ARM64. Check: `$X86BootstrapFSM` (arch Section 8) transition trace golden; `E4001` corpus; `lock cmpxchg` loser path returns 0 and the caller re-reads |
| **16** | [`strings-and-encoding.md`](../../conventions/strings-and-encoding.md) (`str`, `char8/16/32`, escapes, literals, UTF-8 validation, formatting, normalization) | Stage 1 for ASCII byte slices and escape decoding; Stage 2 for `str`, SIMD and Unicode | S0 lexes `"..."` with escapes `\n \t \r \\ \" \0 \xHH` into `.rodata` and yields `(ptr, len)` (master Section 15.1); strings are never a type in `Vetra-0`; byte loops use `movzx eax, byte [rax+rcx]` (`0F B6 04 08`); source bytes `>= 0x80` pass unvalidated inside literals and comments. S1 adds a scalar UTF-8 validator for its own input (snippet 10) | `str` = `(data, len, cap)` three words; search and split with `pcmpeqb`+`pmovmskb` (SSE2), `vpcmpeqb`/`vpmovmskb` (AVX2), AVX-512BW compare into `k` masks (CPUID.7.0:EBX bit 30); UTF-8 validation with `pshufb` nibble lookups (SSSE3: CPUID.1:ECX bit 9); first match `tzcnt`; copies `rep movsb`; SSO threshold from doc Section 3.1; formatting and number parsing in COMPUTE | COMPUTE; streaming validation pipelines ASYNC (`$pl`); no gate | The SIMD validator must agree with the scalar one on every input (snippet 10 is the reference; exhaustive over all 1-, 2-, 3-byte prefixes and random 4-byte forms). Check: round-trip property tests; escape table golden; S1 lexer reproduces S0 string offsets in `.rodata` |
| **17** | [`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) (`$namespace`, `$struct`, `$fn`, `$cls`, `@repr`, `@align`, calling convention Section 3.6) | Stage 0 for POD `$struct` and static `$fn`; Stage 1 for namespaces, `@repr`, defaults; Stage 2 for classes, closures, generics | S0 `$fn` lowering: `fn_open` emits `55 48 89 E5 48 81 EC <imm32>` with a placeholder patched at the closing brace by `fn_close` (frame = round_up(8*slots, 16)), parameters spilled with `48 89 BD`-family stores (snippet 4); call = arguments right-to-left, popped into `RDI RSI RDX RCX R8 R9`, `E8 rel32`, result in `RAX`; `$struct` field offset `8*i`, `mov rax, [rax + off]` (snippet 5); structs by pointer only; arch Section 1.4 | SysV classification per eightbyte (<= 16 B in registers, larger MEMORY with hidden pointer in `RDI`, return `RAX:RDX`; snippet 5 `sysv_class`); Win64 shadow space 32 B, aggregates of 1/2/4/8 bytes by value, `vetra_chkstk` for frames `>= 4096`; Vetra-internal convention reference design pins a routine-context register `R15` and uses a stack-check prologue for segmented `$routine` frames (**PENDING R2-A5-07**); red zone unused; self tail calls become `jmp`; `@repr(C)` follows psABI padding; `@repr(packed)` by-value access is plain `mov`; `@align(64)` for cache-line isolation | COMPUTE (layout, frame, call lowering); `$async $fn` ASYNC; no gate | Default `@repr(auto)` field reordering (descending alignment) must be a stable function of declaration order or S2 and S3 would differ; struct doc Section 2.4 states the layout is not a stable ABI. Check: `size_of`/`align_of`/`offset_of` test of struct doc Section 2.4; encodings of `fn_open`/`spill_param` equal `as` output (arch Section 10) |
| **18** | [`vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) (`vetra`, `vetrac`, global flags, exit codes Section 1.2, `vetra bootstrap`, `$CliDispatchFSM`, `CliToolError`) | Stage 0 for `stage0_host <src> -o <out>`; Stage 2 for the dispatcher | S0 entry `_start` reads `argc`/`argv` from the initial stack (`[rsp]`, `rsp+8`, arch Section 3.1), snippet 8 `s0_parse_args` accepts exactly `<src> -o <out>` (only `argv[1]` and `argv[3]` are read, master Section 15.4 rule 3); any `ERR_BOOT_001..006` is exit status 1 (snippet 8 `s0_fail`); S1 is run by a shell script. The `vetra bootstrap --verify-sha256` driver (Stage 2) maps `ERR_BOOT_012` to status 7 | `$main` entry, flag resolution order, `--json`/`--sarif` to stdout via `write` (1); child tasks via `vfork` (58) plus `execve` (59) or `clone` (56), status from `wait4` (61), signal exits `128 + signo`; interactive detection `ioctl` (16) with `TCGETS` (**verify request number**); `CliToolError` numeric band `E9230..E9269`; exit status is the numerically smallest applicable class except signals and classes 5/6 (doc Section 1.2) | S0 seed-synchronous; S2 dispatcher ASYNC (`$handle[ExitStatus]` per child, signals as `$intr`); the only gate is the final exit-status write | Exit class table is a compile-time constant; flag precedence is fixed. Check: S0 output for one source is byte-identical across runs and working directories; `vetra bootstrap --stage=N` re-runs reproduce digests; `--cross-arch` digest agreement is `ERR_BOOT_014` (outside this x86-64 table) |
| **19** | [`vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) (`vetra run/exec/debug/profile`, `load_from checkpoint`, `vetra checkpoint`, `CkptHeader`, `.vckpt`) | Stage 2: needs the full compiler, the runtime, crypto and file libraries | None. Stage 0/1 failure output is the stderr tag plus exit status 1 (snippet 8); there is no run, debug or checkpoint path before S2. Minimal first-use primitives: `ptrace` (101), `wait4` (61), `rdtsc` (`0F 31`) for profile timestamps | `vetra debug`: breakpoints are `int3` (`CC`), single-step uses `PTRACE_SINGLESTEP` (`RFLAGS.TF`), hardware watchpoints program `DR0..DR7` through `ptrace(PTRACE_POKEUSER)` at the `u_debugreg` offset of `struct user` (**verify offset**; DRs are ring-0 only), PMU/Intel PT backends via `perf_event_open` (298, **verify attr layout**); checkpoint slot-pair commit = one aligned 8-byte store of the root (atomic on x86, SDM Vol.3A Section 8.1.1) after `O_DIRECT` write and `fdatasync` (75); AEAD with AES-NI `aesenc` + `pclmulqdq` (CPUID.1:ECX bits 25 and 1) or XChaCha20 on SSE2/AVX2; block CRC32C with `crc32` (snippet 13, CPUID.1:ECX bit 20); restore maps with `mmap` (9)/`mprotect` (10) | ASYNC (the debugger never stops the supervisor, doc Section 2.1); gates: the 8-byte slot-root commit (named platform primitive: atomic store plus durability fence) and `DR0-DR7` arm (arch Section 9.5) | Four-stage compression is bit-exact lossless; `vetra checkpoint verify` re-runs stages 4 to 1 and compares CRC32C per block; hardware `crc32` and the portable CRC (snippet 13) must agree. Check: TTD replay trace reproduces the recorded run; header `magic = 0x56455452_41434B50` and `src_arch = 1` (x86-64) validated on restore |
| **20** | [`vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) (`.vtramk`, Phase-0 `__mk_*__`, `$mk_*` DSL, `vetra make`, `vetrac compile/check/link/emit-*`, `ERR_MK_*`) | Stage 1 as a fixed shell order; Stage 2 for the `.vtramk` DAG and cache | None in S0. The seed build is the hard-coded sequence `./stage0_host bootstrap_compiler.vtra -o build/stage1_vetrac` (master Section 4.2) driven by a shell script; hashing for the later gate is `sha256sum` / the seed SHA-256 | `.vtramk` Phase-0 loader (14 `__mk_*__` names inside the 12/28/60 width law, `ERR_MK_001/002` for misplacement); DAG load with cycle detection; rule cache key `H(rule_text_hash, sorted input hashes, toolchain id, phase0 digest, env digest, pool version)` with `H` = SHA-256 (SHA-NI gate as row 10) and ECC `secded+crc32c` per CAS blob (snippet 13); scheduling on `clone` threads parked with `futex` (202); spawn `vfork`/`execve`; outputs published by `renameat2` (316); hard links `linkat` (265) or reflink (**verify ioctl**); sandbox via `unshare` (272) and seccomp (`seccomp` 317, **verify numbers**) | Rule scheduler ASYNC (`$handle[RuleOutcome]` per rule); gates: journal page commit and atomic output rename (named platform primitives, one per gate; CLI docs include a durability write that NB-01 would otherwise exclude, see Section 5) | mtime is never a cache-key input; globs sorted; no timestamps (`SOURCE_DATE_EPOCH`); worker completion order never influences bytes; `--verify-determinism=<pct>` re-runs a sample and compares hashes (`ERR_MK_027`). Check: two builds in different directories with different clocks give equal `sha256` for every artifact; `$bootstrap` profile selected by `__mk_prof__` |

---

# 2. SEED SUBSET: WHICH ROWS STAGE 0 AND STAGE 1 NEED, AND IN WHAT ORDER

Only rows 2, 3, 6, 8, 9, 11, 17 and 18 have **Stage 0** presence, and for each only the `Vetra-0` subset of master Section 2.1 and the grammar of master Section 15.2. Rows 1, 4, 7, 10, 14, 15, 16 and 20 reach **Stage 1** (code in `bootstrap_compiler.vtra`, written in `Vetra-0`). Rows 5, 12, 13 and 19 are **Stage 2 and later** and have no seed code.

The topological lowering order (a spec appears after the specs it depends on):

1. **Row 8** (dunder ban and identifier classes) and **row 11** (keyword subset, token kinds): the lexer cannot classify a word without them (`lex_classify`, snippet 1, then keyword hash match).
2. **Row 3** (comments, literals, operator set, floor division) depends on 1: comments and literals are lexer work, operators feed the expression parser. The precedence table of snippet 3 comes from the grammar of master Section 15.2 and the golden tests of the conventions' Section 14.1.
3. **Row 6** (scalar types) before **row 17** (`$struct`/`$fn`): a field or parameter needs a type word, and the frame layout needs the one-word representation.
4. **Row 17** then **row 2** (control flow): `$if`/`$while` fix-ups live inside function frames and use the patch table of arch Section 2.2.4.
5. **Row 9** (error tags and exit status) depends on 1 to 4 only for source positions; `s0_fail` has no further dependency and is needed as early as the arena allocation (`ERR_BOOT_002`).
6. **Row 18** (`stage0_host <src> -o <out>`) depends on 5 for failure reporting and on the ELF writer of arch Section 3.1.
7. **Stage 1 additions**, each depending on the Stage 0 rows above: **row 16** (byte `Slice`, escape decoding, snippet 10), **row 1** (open-addressed table, snippet 14 hashing), **row 4** (`$buf[uint8:N]` and the constant DAG), **row 15** (`state_id` machines; needs rows 2 and 17), **row 14** (assignment and arithmetic subset), **row 10** (flat concatenation; needs row 1 for the symbol key), **row 7** (the fixed `$bootstrap` profile; needs rows 4 and 10), **row 20** (the shell-driven build order; needs row 18).

Dependencies between specs that matter for the order: the dunder doc (8) is cited by the keyword reference (11) and by the error registry (9, bands `E0801..E0815`); the operator doc (3) defines `$TOK_SEMI` that the lexer of row 11 emits; the registry (9) is referenced by the CLI exit codes (18) and by the bootstrap tags of master Section 7; state machines (15) rely on struct/`$fn` lowering (17) and on the atomic table of arch Section 6 only from Stage 2.

---

# 3. x86-64 FACTS BEHIND THE COLUMNS

1. **Collections.** `lock xadd` and `lock cmpxchg` are full barriers under x86-TSO (SDM Vol.3A Chapter 8, Sections 8.1 and 8.2); a Chase-Lev `take` needs a store-load barrier because TSO lets a load pass an older store to a different address; `rep movsb` fast-string behaviour is advertised by CPUID.7.0:EBX bit 9 (ERMS, SDM Vol.2 `MOVS`); `pcmpeqb`/`pmovmskb` are baseline SSE2 (SDM Vol.2).
2. **Conditional.** `Jcc` condition codes and fusion with `cmp`/`test` are in SDM Vol.2 `Jcc` and Vol.1 Chapter 3 (EFLAGS); `jmp [mem]` through a table is SDM Vol.2 `JMP` (FF /4); `cmov` leaves flags unchanged (SDM Vol.2 `CMOVcc`), which is what makes the branchless clamp of snippet 9 correct; `hlt` raises `#GP(0)` at CPL 3 (SDM Vol.2 `HLT`).
3. **Operators.** Shift counts are masked to 6 bits for 64-bit operands (SDM Vol.2 `SAL/SAR/SHL/SHR`); `idiv` raises `#DE` on a zero divisor and on `INT64_MIN / -1` (SDM Vol.2 `IDIV`), hence the explicit tests; `cqo` (`48 99`) sign-extends `RAX` into `RDX`; `mul` produces `RDX:RAX`; `bt r, r` copies the selected bit into CF (SDM Vol.2 `BT`), used by snippet 2.
4. **Containers and constants.** Constants are `mov r64, imm64` (`REX.W B8+rd`) or `mov r/m64, simm32` (`REX.W C7 /0`); the ELF data segment layout and `.bss` as `p_memsz > p_filesz` are in arch Section 3.1; `mmap`, `madvise`, `mbind` numbers 9, 28, 237 are from the Linux x86-64 syscall table (man 2 syscall).
5. **Vector, matrix, tensor.** FMA3 is CPUID.1:ECX bit 12, AVX2 is CPUID.7.0:EBX bit 5, AVX512F bit 16, AMX-TILE and AMX-BF16 are CPUID.7.0:EDX bits 24 and 22, and usability also needs `XGETBV(0)` (SDM Vol.1 Chapters 14 to 15, Vol.2 `XGETBV`); the AMX permission request is `arch_prctl` (158) with `ARCH_REQ_XCOMP_PERM = 0x1023` (arch Section 5.2).
6. **Datatypes.** `adc`/`sbb` consume and produce CF (SDM Vol.2 `ADC`, `SBB`); `lea`, `inc` and `dec` do not change CF (the latter two change the other arithmetic flags, SDM Vol.2 `INC`, `DEC`, `LEA`), which is why snippet 11 can chain limbs in a counted loop; `movzx`/`movsx`/`movsxd` are SDM Vol.2; F16C `vcvtph2ps` is CPUID.1:ECX bit 29.
7. **Directives.** `MXCSR` default `0x1F80` with RC in bits 14:13, FZ bit 15, DAZ bit 6 (SDM Vol.1 Section 10.2.3); `endbr64` is `F3 0F 1E FA` (SDM Vol.2 `ENDBR64`); psABI microarchitecture levels are a psABI supplement, so the names are flagged for verification.
8. **Dunders.** `lock cmpxchg16b` compares `RDX:RAX` with the 16-byte memory operand and needs 16-byte alignment, else `#GP(0)` (SDM Vol.2 `CMPXCHG16B`; CPUID.1:ECX bit 13); `vmovdqu64 zmm` is AVX-512F (SDM Vol.2); register widths 16/32/64 bytes are `xmm`/`ymm`/`zmm` (SDM Vol.1 Chapters 10 and 14).
9. **Errors.** `.eh_frame` CFI and DWARF numbers follow psABI Table 3.36 (arch Section 7.1); `ud2` is `0F 0B` and always raises `#UD` (SDM Vol.2 `UD`); `rt_sigaction` is 13 and `sigaltstack` 131 (Linux table); the `syscall` instruction clobbers `RCX` and `R11` (SDM Vol.2 `SYSCALL`).
10. **Imports.** `E8 rel32` calls and `R_X86_64_PLT32 = 4`, `PC32 = 2`, `RELATIVE = 8` are in master Section 16.2; `FF 25 disp32` is the RIP-relative indirect `jmp` (SDM Vol.2 `JMP`); SHA-NI (`sha256rnds2`, `sha256msg1`, `sha256msg2`) is CPUID.7.0:EBX bit 29.
11. **Keywords.** The atomic lowering table is arch Section 6: `xchg` with memory is implicitly locked (SDM Vol.2 `XCHG`), `mfence` orders all loads and stores (SDM Vol.2 `MFENCE`); token kinds are plain `u32` fields in the 16-byte token of master Section 15.3.
12. **Modules.** `renameat2` 316, `fsync` 74, `fdatasync` 75, `flock` 73, `getdents64` 217, `mkdirat` 258, `socket` 41, `connect` 42 are from the Linux x86-64 table; `io_uring_setup/enter/register` 425/426/427 are the unified numbers (master Section 16.1).
13. **OOP.** An indirect call through memory is `FF /2` (SDM Vol.2 `CALL`), `call qword ptr [rax + disp8]` encodes as `FF 50 dd`; the vtable load is one `mov rax, [rdi]`; CET indirect-branch tracking requires `endbr64` at the target (arch Section 7.3).
14. **Operations.** `popcnt` CPUID.1:ECX bit 23, `lzcnt` CPUID.80000001H:ECX bit 5, `tzcnt` is BMI1 CPUID.7.0:EBX bit 3 (SDM Vol.2); `xchg` and `lock cmpxchg` as in row 1; `ucomisd` sets ZF/PF/CF with PF=1 for unordered (SDM Vol.2 `UCOMISD`), which is what the NaN rule of the constants doc needs.
15. **State machines.** One `lock cmpxchg` on an 8-byte aligned slot is a single atomic commit (SDM Vol.2 `CMPXCHG`, Vol.3A Section 8.1.2 bus locking); a seqlock reader needs no fence on x86 because loads are not reordered with older loads (SDM Vol.3A Section 8.2.2).
16. **Strings.** `pshufb` is SSSE3 (CPUID.1:ECX bit 9), AVX-512BW is CPUID.7.0:EBX bit 30 (SDM Vol.2); UTF-8 well-formedness is Unicode Table 3-7 (second-byte ranges `E0: A0..BF`, `ED: 80..9F`, `F0: 90..BF`, `F4: 80..8F`).
17. **Structs and functions.** psABI Section 3.2 gives classification (INTEGER/SSE/MEMORY per eightbyte) and the 16-byte stack alignment at `call`; Win64 shadow space is 32 bytes (arch Section 1.3); `48 89 /r` with `ModRM.mod = 10`, `rm = 101 (RBP)` is `mov [rbp+disp32], r64`.
18. **CLI architecture.** Initial stack layout (`argc`, `argv[]`, `envp[]`, `auxv`) is psABI Section 3.4.1; `exit_group` is 231; `vfork` 58, `execve` 59, `clone` 56, `wait4` 61 are from the Linux table.
19. **Debug and checkpoint.** `int3` is `CC` (SDM Vol.2 `INT3`); aligned quadword stores are atomic (SDM Vol.3A Section 8.1.1); `crc32` is SSE4.2 CPUID.1:ECX bit 20 (SDM Vol.2 `CRC32`, Castagnoli polynomial `0x1EDC6F41`, reflected `0x82F63B78`); `rdtsc` is `0F 31`; debug registers `DR0..DR7` are only reachable at CPL 0 (SDM Vol.3B, debug chapter), so user-mode tools use the kernel interface.
20. **Makefile.** `clone` flags and `futex` 202 are in arch Section 2.1.1; `linkat` is 265 and `unshare` is 272 in the Linux table (flagged below for confirmation together with `seccomp` 317); SHA-NI as row 10; CRC32C as row 19.

---

# 4. SEED SNIPPETS (`asm`, Intel syntax)

Every fence assembles on its own with `as --64` after a prepended `.intel_syntax noprefix`. Register roles follow arch Section 1.1 (`R15` = codegen write pointer for emitters, `R12` source cursor, `R13` symbol table, `R14` patch table). The emitters (snippets 4, 5) were compared byte for byte with `as` output, and the validators and arithmetic routines (snippets 1 to 3, 6 to 14) were run in scratch harnesses against known vectors or randomized references.

## 4.1 Snippet 1: lexer byte classes and the two comment skippers (rows 3, 11)

`lex_classify` is the class byte of `lexer_next_token` (master Section 3.2); the skippers implement the lexical rules of the operators doc Section 9.1 (comments are whitespace, `/?` always opens a block comment, `?/` closes at the first occurrence, no nesting; unterminated returns 0 so S0 reports `ERR_BOOT_001` and S1+ reports `E0812`).

```asm
# class codes: 0 other, 1 blank, 2 newline, 3 digit, 4 ident-start, 5 dollar, 6 hash, 7 dquote, 8 punct
lex_classify:
    movzx   eax, dil
    cmp     eax, 0x0A
    je      .nl
    cmp     eax, 0x20
    je      .blank
    cmp     eax, 0x09
    je      .blank
    cmp     eax, 0x0D
    je      .blank
    lea     ecx, [rax - 0x30]
    cmp     ecx, 9
    jbe     .digit
    cmp     eax, 0x5F
    je      .alpha
    mov     ecx, eax
    or      ecx, 0x20
    sub     ecx, 0x61
    cmp     ecx, 25
    jbe     .alpha
    cmp     eax, 0x24
    je      .dollar
    cmp     eax, 0x23
    je      .hash
    cmp     eax, 0x22
    je      .dq
    cmp     eax, 0x21
    jb      .other
    cmp     eax, 0x7E
    ja      .other
    mov     eax, 8
    ret
.nl:     mov eax, 2
    ret
.blank:  mov eax, 1
    ret
.digit:  mov eax, 3
    ret
.alpha:  mov eax, 4
    ret
.dollar: mov eax, 5
    ret
.hash:   mov eax, 6
    ret
.dq:     mov eax, 7
    ret
.other:  xor eax, eax
    ret

# rdi = cursor at '#', rsi = end.  Returns rax = cursor at '\n' (or end).  Comment is whitespace.
lex_skip_line_comment:
.l:
    cmp     rdi, rsi
    jae     .done
    cmp     byte ptr [rdi], 0x0A
    je      .done
    inc     rdi
    jmp     .l
.done:
    mov     rax, rdi
    ret

# rdi = cursor at '/', rsi = end.  Requires "/?"; returns rax = cursor after first "?/"; rax = 0 if unterminated
# (Stage 0: ERR_BOOT_001; Stage 1+: E0812).  *rdx receives the number of '\n' bytes crossed.
lex_skip_block_comment:
    xor     ecx, ecx
    add     rdi, 2
.s:
    lea     rax, [rdi + 1]
    cmp     rax, rsi
    jae     .unterminated
    movzx   eax, byte ptr [rdi]
    cmp     eax, 0x0A
    jne     .nonl
    inc     ecx
.nonl:
    cmp     eax, 0x3F
    jne     .adv
    cmp     byte ptr [rdi + 1], 0x2F
    je      .closed
.adv:
    inc     rdi
    jmp     .s
.closed:
    lea     rax, [rdi + 2]
    mov     [rdx], rcx
    ret
.unterminated:
    xor     eax, eax
    ret
```

## 4.2 Snippet 2: EOL segmentation, the virtual `$TOK_SEMI` (row 3)

The deterministic rule of the operators doc Section 9.3: at a line end, with all delimiters balanced and the last non-comment token not a continuation operator, the lexer emits a virtual terminator. S0 needs no such routine (it requires `;`); the S1 lexer is written in `Vetra-0` and compiled by S0, and this routine is the reference its generated code must match.

```asm
# eol_decide: has the physical line ended a statement?  (constants doc 9.3 rule 1; Stage-1 lexer, Stage 0 requires ';')
# edi = paren/bracket/brace depth (signed), esi = kind of the last non-comment token on the line.
# Kinds OP_* = 64.. (master doc 15.3).  Local operator enumeration of this document (index i, kind 64+i):
#   0 ||   1 &&   2 |   3 ^   4 &   5 ==   6 !=   7 <   8 <=   9 >   10 >=   11 <&s   12 >&s   13 +   14 -   15 *
#   16 //  17 %    18 <-  19 ->  20 ,    21 .    22 ::  23 \    24 /   25 |>   26 ||>  27 <--  28 -->  29 !   30 ~
# Continuation set of the doc (+ - * / <- -> <-- --> |> ||> && || . :: , \) = bits 0,1,13-15,18-28 = 0x1FFCE003.
# Returns eax = 1: emit the virtual $TOK_SEMI; 0: the statement continues on the next line.
eol_decide:
    test    edi, edi
    jnz     .e_cont                         # inside ( ) [ ] { }: never terminate
    sub     esi, 64
    cmp     esi, 63
    ja      .e_term                         # not an operator kind (identifier, literal, ')' ...)
    mov     eax, 0x1FFCE003
    bt      eax, esi
    jc      .e_cont
.e_term:
    mov     eax, 1
    ret
.e_cont:
    xor     eax, eax
    ret

# eol_emit_semi: rdi = token ring write pointer (16-byte records, master doc 15.3: u32 kind, u32 line, u64 value),
# esi = line.  Writes the TOK_SEMI record (kind 127 in the local numbering) and returns rax = rdi + 16.
eol_emit_semi:
    mov     dword ptr [rdi], 127
    mov     dword ptr [rdi + 4], esi
    mov     qword ptr [rdi + 8], 0
    lea     rax, [rdi + 16]
    ret
```

The same decision as Stage-1 source, which S0 compiles with the lowering of snippets 4 and 5 (every form is `Vetra-0`: `$fn`, `$var`, `$if`, `$ret`, `>&s`, `&`; no dunders):

```vetra
# kind: token kind of the last non-comment token on the line; depth: open ( [ { count.
# Returns 1 when the lexer must emit the virtual statement terminator.
$fn:"eol_decide_v0"(int64 depth, int64 kind) -> int64 {
    $if (depth != 0) { $ret 0; }
    $var: int64 idx <- kind - 64;
    $if (idx < 0 || idx > 63) { $ret 1; }
    $var: int64 mask <- 0x1FFCE003;
    $if (((mask >&s idx) & 1) == 1) { $ret 0; }
    $ret 1;
}
```

## 4.3 Snippet 3: `Vetra-0` operator precedence table (row 3, row 2)

The 10 binary levels of the `Vetra-0` grammar (master Section 15.2: `||` lowest, then `&&`, `|`, `^`, `&`, equality, relational, shifts, additive, multiplicative). Relational operators are non-associative in `Vetra-0` (a chain is `ERR_BOOT_001`); the conventions parse them left-associatively and reject the chain at type check, a difference logged in Section 5.

```asm
# Vetra-0 binary-operator precedence (master doc 15.2, lowest = 1).  Operator kind = 64 + i, i from the
# local enumeration of eol_decide above (0..17 are the Vetra-0 binary operators).
# rdi = token kind.  Returns eax = precedence (0 = not a binary operator -> stop climbing).
binprec_of:
    sub     edi, 64
    cmp     edi, 17
    ja      .none
    lea     rcx, [rip + .tbl]
    movzx   eax, byte ptr [rcx + rdi]
    ret
.none:
    xor     eax, eax
    ret
.tbl:
    .byte 1, 2, 3, 4, 5, 6, 6, 7, 7, 7, 7, 8, 8, 9, 9, 10, 10, 10

# Non-associative relational level (a < b < c rejected): rdi = prec of the operator just consumed,
# rsi = prec of the next operator.  Returns eax = 1 if the chain must be rejected (ERR_BOOT_001).
rel_chain_rejected:
    xor     eax, eax
    cmp     edi, 7
    jne     .ok
    cmp     esi, 7
    jne     .ok
    mov     eax, 1
.ok:
    ret
```

## 4.4 Snippet 4: `$fn` lowering, frame patch and parameter spill (row 17)

One fix-up per function (master Section 3.4): the `sub rsp, imm32` placeholder is patched when the closing brace is reached. The bytes equal what `as` produces for the same instructions (checked), and `spill_param` emits `mov [rbp+disp32], reg` for the six SysV argument registers.

```asm
# $fn lowering.  r15 = codegen write pointer (stage0 register role, arch doc 1.1).
# fn_open: emit  push rbp ; mov rbp,rsp ; sub rsp, imm32(placeholder 0)
# returns rax = address of the imm32 field (the one fix-up per function, master doc 3.4)
fn_open:
    mov     byte ptr [r15], 0x55
    mov     byte ptr [r15 + 1], 0x48
    mov     byte ptr [r15 + 2], 0x89
    mov     byte ptr [r15 + 3], 0xE5
    mov     byte ptr [r15 + 4], 0x48
    mov     byte ptr [r15 + 5], 0x81
    mov     byte ptr [r15 + 6], 0xEC
    mov     dword ptr [r15 + 7], 0
    lea     rax, [r15 + 7]
    add     r15, 11
    ret

# fn_close: rdi = imm32 field returned by fn_open, esi = number of 8-byte slots used (params + locals)
# Patches the frame size = round_up(8*slots, 16) and emits  mov rsp,rbp ; pop rbp ; ret
fn_close:
    lea     eax, [rsi*8 + 15]
    and     eax, -16
    mov     dword ptr [rdi], eax
    mov     byte ptr [r15], 0x48
    mov     byte ptr [r15 + 1], 0x89
    mov     byte ptr [r15 + 2], 0xEC
    mov     byte ptr [r15 + 3], 0x5D
    mov     byte ptr [r15 + 4], 0xC3
    add     r15, 5
    ret

# local_disp: slot index edi (0-based) -> eax = -8*(1+slot), the [rbp+disp] of master doc 15.3
local_disp:
    lea     eax, [rdi + 1]
    shl     eax, 3
    neg     eax
    ret

# spill_param: emit  mov [rbp+disp32], <SysV arg reg>  for parameter number edi (0..5), slot esi.
# Opcodes: 48 89 /r with ModRM mod=10 rm=101(rbp); reg field = rdi,rsi,rdx,rcx,r8,r9 -> 7,6,2,1,0(+REX.R),1(+REX.R)
spill_param:
    lea     rcx, [rip + .rex]
    movzx   eax, byte ptr [rcx + rdi]
    mov     byte ptr [r15], al
    mov     byte ptr [r15 + 1], 0x89
    lea     rcx, [rip + .reg]
    movzx   eax, byte ptr [rcx + rdi]
    shl     eax, 3
    or      eax, 0x85
    mov     byte ptr [r15 + 2], al
    lea     eax, [rsi + 1]
    shl     eax, 3
    neg     eax
    mov     dword ptr [r15 + 3], eax
    add     r15, 7
    ret
.rex: .byte 0x48, 0x48, 0x48, 0x48, 0x4C, 0x4C
.reg: .byte 7, 6, 2, 1, 0, 1
```

## 4.5 Snippet 5: `$struct` lowering (row 17, row 13)

Field offset is `8 * index` in `Vetra-0` (master Section 2.1); the field accessors emit the `RAX`-based forms used by the accumulator discipline. `sysv_class` is the Stage-2 rule for structs that cross an `$extern "C"` boundary (psABI Section 3.2.3).

```asm
# $struct lowering (Vetra-0: every field is one 8-byte slot, offset = 8 * field index).
# field_offset: edi = field index -> eax = byte offset
field_offset:
    lea     eax, [rdi*8]
    ret

# struct_size: edi = field count -> eax = 8 * count (a zero-field struct has size 0; arrays of such are not Vetra-0)
struct_size:
    lea     eax, [rdi*8]
    ret

# emit_load_field: r15 = codegen pointer, edi = byte offset.  Emits  mov rax, [rax + off]
#   off <= 127: 48 8B 40 dd        otherwise: 48 8B 80 dd dd dd dd
emit_load_field:
    mov     byte ptr [r15], 0x48
    mov     byte ptr [r15 + 1], 0x8B
    cmp     edi, 127
    ja      .ld32
    mov     byte ptr [r15 + 2], 0x40
    mov     byte ptr [r15 + 3], dil
    add     r15, 4
    ret
.ld32:
    mov     byte ptr [r15 + 2], 0x80
    mov     dword ptr [r15 + 3], edi
    add     r15, 7
    ret

# emit_store_field: edi = byte offset.  Emits  mov [rax + off], rcx   (struct pointer in rax, value in rcx)
#   off <= 127: 48 89 48 dd        otherwise: 48 89 88 dd dd dd dd
emit_store_field:
    mov     byte ptr [r15], 0x48
    mov     byte ptr [r15 + 1], 0x89
    cmp     edi, 127
    ja      .st32
    mov     byte ptr [r15 + 2], 0x48
    mov     byte ptr [r15 + 3], dil
    add     r15, 4
    ret
.st32:
    mov     byte ptr [r15 + 2], 0x88
    mov     dword ptr [r15 + 3], edi
    add     r15, 7
    ret

# sysv_class: rdi = struct size in bytes -> eax = 0 MEMORY (pass/return via stack or hidden pointer),
# else the number of INTEGER eightbytes (1 or 2).  Foreign ($extern "C") boundary only; Vetra-0 passes structs by pointer.
sysv_class:
    xor     eax, eax
    cmp     rdi, 16
    ja      .mem
    lea     rax, [rdi + 7]
    shr     rax, 3
.mem:
    ret
```

## 4.6 Snippet 6: the error-code registry as a compile-time table (row 9)

The band table of the error doc Section 8.2 is data, sorted by `lo`, searched with a binary search. This excerpt carries 11 bands (the generator emits all of namespace 0); `band_endpoints_busy` is the first check an `@error_band` request goes through, and the interval sweep of Stage 1 completes it.

```asm
# Compile-time error-code registry: sorted, non-overlapping bands of error doc 8.2 (namespace 0 excerpt).
# Row = { u32 lo, u32 hi, u32 domain }.  The full table is generated from the registry at build time of vetrac.
# band_lookup: edi = code (classic spelling number, e.g. 8320 for E8320) -> eax = domain id, 0 = outside every band
band_lookup:
    lea     r8, [rip + .bands]
    xor     ecx, ecx
    mov     edx, 11                         # row count
.probe:
    cmp     ecx, edx
    jae     .miss
    lea     eax, [rcx + rdx]
    shr     eax, 1                          # mid
    lea     r9, [rax + rax*2]
    lea     r9, [r8 + r9*4]                 # &row[mid] (12-byte rows)
    cmp     edi, dword ptr [r9]
    jb      .left
    cmp     edi, dword ptr [r9 + 4]
    jbe     .hit
    lea     ecx, [rax + 1]
    jmp     .probe
.left:
    mov     edx, eax
    jmp     .probe
.hit:
    mov     eax, dword ptr [r9 + 8]
    ret
.miss:
    xor     eax, eax
    ret
.bands:
    .long 1,    299,   1                    # lexical
    .long 300,  599,   2                    # memory-safety parity
    .long 600,  800,   3                    # syntax / declaration
    .long 801,  810,   4                    # dunder rules (E0801..E0810)
    .long 811,  815,   5                    # lexical/bootstrap (E0811..E0815)
    .long 1000, 1999,  6                    # type system
    .long 4000, 4999,  7                    # $stmac (E4001)
    .long 8300, 8399,  8                    # $vmem safety
    .long 9230, 9269,  9                    # CliToolError
    .long 9300, 9399,  10                   # bootstrap targets
    .long 20000, 59999, 11                  # package bands (registrar)

# band_endpoints_busy: first-pass check of an @error_band request [lo, hi] (edi, esi): endpoints only; Stage 1 adds the interval sweep.
# eax = 1 if either endpoint already lies inside a registered band (E1100-range diagnostic)
band_endpoints_busy:
    push    rbx
    mov     ebx, esi
    call    band_lookup
    test    eax, eax
    jnz     .busy
    mov     edi, ebx
    call    band_lookup
    test    eax, eax
    jnz     .busy
    xor     eax, eax
    pop     rbx
    ret
.busy:
    mov     eax, 1
    pop     rbx
    ret
```

## 4.7 Snippet 7: dunder classification (row 8)

Steps 2, 3 and 5 of the classification order of the dunder doc Section 9.2 (shape, inner character class, width limit by mode). S0 maps every non-zero result to `ERR_BOOT_001`; S1 continues with the legacy-name and registry steps.

```asm
# Identifier classification for the dunder form (dunder doc 9.2 steps 2, 3, 5).
# rdi = ptr, rsi = len, edx = width mode (0: 128-bit limit 12, 1: 256-bit limit 28, 2: 512-bit limit 60)
# Returns eax = 0 not a dunder (Tier 1..5), 1 well-formed dunder inside its limit,
#         806 E0806 length exceeded, 805 E0805 bad inner character class.
# Stage 0 (Vetra-0 seed) treats any return other than 0 as ERR_BOOT_001 ("no dunders in the seed").
dunder_classify:
    cmp     rsi, 5
    jb      .no                             # "__x__" is the shortest form
    cmp     word ptr [rdi], 0x5F5F          # "__"
    jne     .no
    cmp     word ptr [rdi + rsi - 2], 0x5F5F
    jne     .no
    cmp     byte ptr [rdi + 2], 0x5F        # "___" => lexer error E0001-range, not a dunder
    je      .no
    lea     r8, [rsi - 4]                   # inner length
    lea     r9, [rdi + 2]                   # inner cursor
    xor     ecx, ecx
.chk:
    cmp     rcx, r8
    jae     .len
    movzx   eax, byte ptr [r9 + rcx]
    inc     rcx
    cmp     eax, 0x5F
    je      .chk
    lea     r10d, [rax - 0x30]
    cmp     r10d, 9
    jbe     .digit
    lea     r10d, [rax - 0x61]
    cmp     r10d, 25
    jbe     .chk
    jmp     .bad                            # upper case, hyphen, non-ASCII => E0805
.digit:
    cmp     rcx, 1                          # first inner char must be [a-z]
    je      .bad
    jmp     .chk
.len:
    cmp     r8, 60
    ja      .e806
    cmp     edx, 1
    jb      .m128
    je      .m256
    jmp     .ok
.m128:
    cmp     r8, 12
    ja      .e806
    jmp     .ok
.m256:
    cmp     r8, 28
    ja      .e806
.ok:
    mov     eax, 1
    ret
.e806:
    mov     eax, 806
    ret
.bad:
    mov     eax, 805
    ret
.no:
    xor     eax, eax
    ret
```

## 4.8 Snippet 8: Stage-0 argument parsing, failure tag and exit status (rows 9, 18)

`s0_fail` accepts any single digit; only 1, 2, 4 and 6 are valid callers because the other `ERR_BOOT_nnn` numbers are reserved and never reused (master Section 7).

```asm
# Stage-0 command line: stage0_host <src> -o <out>   (master doc 4.2; determinism rule 3: only argv[1], argv[3] are read)
# rdi = argc, rsi = argv.  Returns rax = argv[1] (source path), rdx = argv[3] (output path); rax = 0 on usage error.
s0_parse_args:
    cmp     rdi, 4
    jne     .usage
    mov     rcx, [rsi + 16]                 # argv[2] must be "-o"
    cmp     word ptr [rcx], 0x6F2D          # '-' 'o'
    jne     .usage
    cmp     byte ptr [rcx + 2], 0
    jne     .usage
    mov     rax, [rsi + 8]
    mov     rdx, [rsi + 24]
    ret
.usage:
    xor     eax, eax
    ret

# s0_fail: edi = ERR_BOOT number (1, 2, 4 or 6).  Prints "[ERR_BOOT_00n]\n" to stderr then exit_group(1)
# (Stage 0 exits with status 1 on every ERR_BOOT_001..006; CLI doc 1.2 class 1).
s0_fail:
    sub     rsp, 24
    mov     dword ptr [rsp], 0x5252455B     # "[ERR"
    mov     dword ptr [rsp + 4], 0x4F4F425F # "_BOO"
    mov     dword ptr [rsp + 8], 0x30305F54 # "T_00"
    lea     eax, [rdi + 0x30]
    mov     byte ptr [rsp + 12], al         # units digit n
    mov     byte ptr [rsp + 13], 0x5D       # ']'
    mov     byte ptr [rsp + 14], 0x0A
    mov     edi, 2
    mov     rsi, rsp
    mov     edx, 15
    mov     eax, 1                          # write
    syscall
    mov     edi, 1
    mov     eax, 231                        # exit_group
    syscall
```

## 4.9 Snippet 9: `$stmac` seed dispatch and the Stage-2 commit gate (rows 15, 2)

```asm
# Seed form of a $stmac: int64 state_id + dense dispatch (master doc 8, "State Machines" row).
# rdi = state_id (unsigned).  Returns rax = handler address; any state_id >= 4 selects the fault handler.
# The index is clamped with cmovae before the table load (no out-of-table read, no indirect-branch index leak).
stmac_dispatch:
    lea     rcx, [rip + .handlers]
    lea     rdx, [rip + .fault]
    xor     r8d, r8d
    cmp     rdi, 4
    cmovae  rdi, r8                         # cmov leaves the flags of the cmp intact
    mov     rax, qword ptr [rcx + rdi*8]
    cmovae  rax, rdx
    ret
.h0: mov eax, 1
    ret
.h1: mov eax, 2
    ret
.h2: mov eax, 3
    ret
.h3: mov eax, 4
    ret
.fault:
    mov     eax, -1
    ret
.handlers:
    .quad .h0, .h1, .h2, .h3

# Stage 2+ $stmac commit: atomic swap of the ActiveStatePointer (state-machines doc 1.7 step 4).
# rdi = &active_state_slot (8-byte aligned), rsi = expected current &$state_*, rdx = new &$state_*
# Returns eax = 1 on commit, 0 if another routine moved the machine (caller re-reads and retries as ASYNC work).
# One locked RMW, no loop: a SYNC-GATE under NB-01.
stmac_commit:
    mov     rax, rsi
    lock cmpxchg qword ptr [rdi], rdx
    sete    al
    movzx   eax, al
    ret
```

## 4.10 Snippet 10: scalar UTF-8 validator (row 16)

Reference for the SIMD validators of Stage 2 (Unicode Table 3-7).

```asm
# Scalar UTF-8 validator (Unicode Table 3-7: no overlongs, no surrogates, max U+10FFFF).
# rdi = ptr, rsi = len.  Returns eax = 1 valid, 0 invalid.  Seed form of strings doc 5.2; the SIMD path is a Stage-2 optimisation
# and must agree with this routine byte for byte.
utf8_validate:
.u_next:
    test    rsi, rsi
    jz      .u_ok
    movzx   eax, byte ptr [rdi]
    cmp     eax, 0x80
    jb      .u_one
    cmp     eax, 0xC2
    jb      .u_bad                          # 80..C1: continuation or overlong lead
    cmp     eax, 0xE0
    jb      .u_two
    cmp     eax, 0xF0
    jb      .u_three
    cmp     eax, 0xF4
    ja      .u_bad
    cmp     rsi, 4
    jb      .u_bad
    mov     r8d, 0x80                       # second-byte range [r8, r9]
    mov     r9d, 0xBF
    cmp     eax, 0xF0
    jne     .u_f4
    mov     r8d, 0x90
.u_f4:
    cmp     eax, 0xF4
    jne     .u_four_chk
    mov     r9d, 0x8F
.u_four_chk:
    movzx   ecx, byte ptr [rdi + 1]
    cmp     ecx, r8d
    jb      .u_bad
    cmp     ecx, r9d
    ja      .u_bad
    movzx   ecx, byte ptr [rdi + 2]
    and     ecx, 0xC0
    cmp     ecx, 0x80
    jne     .u_bad
    movzx   ecx, byte ptr [rdi + 3]
    and     ecx, 0xC0
    cmp     ecx, 0x80
    jne     .u_bad
    add     rdi, 4
    sub     rsi, 4
    jmp     .u_next
.u_three:
    cmp     rsi, 3
    jb      .u_bad
    mov     r8d, 0x80
    mov     r9d, 0xBF
    cmp     eax, 0xE0
    jne     .u_ed
    mov     r8d, 0xA0
.u_ed:
    cmp     eax, 0xED
    jne     .u_three_chk
    mov     r9d, 0x9F                       # excludes the surrogate range D800..DFFF
.u_three_chk:
    movzx   ecx, byte ptr [rdi + 1]
    cmp     ecx, r8d
    jb      .u_bad
    cmp     ecx, r9d
    ja      .u_bad
    movzx   ecx, byte ptr [rdi + 2]
    and     ecx, 0xC0
    cmp     ecx, 0x80
    jne     .u_bad
    add     rdi, 3
    sub     rsi, 3
    jmp     .u_next
.u_two:
    cmp     rsi, 2
    jb      .u_bad
    movzx   ecx, byte ptr [rdi + 1]
    and     ecx, 0xC0
    cmp     ecx, 0x80
    jne     .u_bad
    add     rdi, 2
    sub     rsi, 2
    jmp     .u_next
.u_one:
    inc     rdi
    dec     rsi
    jmp     .u_next
.u_ok:
    mov     eax, 1
    ret
.u_bad:
    xor     eax, eax
    ret
```

## 4.11 Snippet 11: multi-limb arithmetic and constant-time select (rows 6, 4)

```asm
# Multi-limb add for int128..int16k / uint128..uint16k (datatypes doc 1.6: little-endian limb order, 64-bit limbs).
# rdi = dst, rsi = a, rdx = b, rcx = limb count (>= 1).  Returns rax = carry out (0/1).
# lea and dec do not touch CF, so the adc chain is carried across iterations (SDM Vol.2 ADC, INC, DEC, LEA).
bigint_add:
    xor     r8d, r8d                        # index; also clears CF
    clc
.b_add:
    mov     rax, qword ptr [rsi + r8*8]
    adc     rax, qword ptr [rdx + r8*8]
    mov     qword ptr [rdi + r8*8], rax
    lea     r8, [r8 + 1]
    dec     rcx
    jnz     .b_add
    setc    al
    movzx   eax, al
    ret

# Multi-limb subtract with borrow, same contract: dst = a - b, rax = borrow out.
bigint_sub:
    xor     r8d, r8d
    clc
.b_sub:
    mov     rax, qword ptr [rsi + r8*8]
    sbb     rax, qword ptr [rdx + r8*8]
    mov     qword ptr [rdi + r8*8], rax
    lea     r8, [r8 + 1]
    dec     rcx
    jnz     .b_sub
    setc    al
    movzx   eax, al
    ret

# Constant-time select over limbs for $const_time operands: dst = (rcx != 0) ? a : b, no branch on rcx.
# rdi = dst, rsi = a, rdx = b, r8 = limb count, rcx = condition (0 or 1)
bigint_ct_select:
    neg     rcx                             # 0 -> 0, 1 -> all ones
    xor     r9d, r9d
.b_sel:
    mov     rax, qword ptr [rsi + r9*8]
    mov     r10, qword ptr [rdx + r9*8]
    xor     rax, r10
    and     rax, rcx
    xor     rax, r10
    mov     qword ptr [rdi + r9*8], rax
    inc     r9
    cmp     r9, r8
    jb      .b_sel
    ret
```

## 4.12 Snippet 12: floored division and remainder with the `Vetra-0` traps (rows 3, 14)

The sequence of arch Section 2.2.3 as a complete routine (identity `a == (a // b) * b + a % b`, remainder takes the sign of the divisor).

```asm
# Floored // and % for Vetra-0 int64 (arch doc 2.2.3 + master doc 2.1: trap on zero divisor and INT64_MIN // -1).
# rdi = a, rsi = b.  Returns rax = a // b (floor), rdx = a % b (sign of the divisor).
# Trap path: reduced here to exit_group(1); the emitted program's shared trap stub also prints its stderr message first.
floor_divmod:
    test    rsi, rsi
    jz      .trap
    cmp     rsi, -1
    jne     .go
    mov     rax, 0x8000000000000000
    cmp     rdi, rax
    je      .trap
.go:
    mov     rax, rdi
    mov     rcx, rsi
    cqo
    idiv    rcx                             # rax = trunc quotient, rdx = remainder (sign of a)
    test    rdx, rdx
    jz      .fl_done
    mov     r8, rdx
    xor     r8, rcx                         # remainder and divisor of opposite sign?
    jns     .fl_done
    dec     rax                             # floor the quotient
    add     rdx, rcx                        # remainder takes the divisor's sign
.fl_done:
    ret
.trap:
    mov     edi, 1
    mov     eax, 231
    syscall
```

## 4.13 Snippet 13: CRC32C with CPUID gate and portable fallback (rows 19, 20)

```asm
# CPUID gate for SSE4.2 CRC32 (CPUID.01H:ECX bit 20).  Returns eax = 1 if usable.  rbx is callee-saved, so it is preserved.
has_crc32c:
    push    rbx
    mov     eax, 1
    xor     ecx, ecx
    cpuid
    bt      ecx, 20
    setc    al
    movzx   eax, al
    pop     rbx
    ret

# CRC-32C (Castagnoli) over 8-byte words, used for checkpoint blocks and build-cache pages (cli docs: CRC32C per 4 KiB page).
# rdi = ptr (8-byte multiple length), rsi = length in bytes (multiple of 8), edx = running crc (initial 0xFFFFFFFF).
# Returns eax = updated crc (caller applies the final xor 0xFFFFFFFF).  Needs has_crc32c() == 1.
crc32c_words:
    mov     eax, edx
    shr     rsi, 3
    jz      .c_end
.c_lp:
    crc32   rax, qword ptr [rdi]
    add     rdi, 8
    dec     rsi
    jnz     .c_lp
.c_end:
    ret

# Portable bitwise CRC-32C (reflected polynomial 0x82F63B78) for hosts without SSE4.2: same inputs/outputs, one byte at a time.
# rdi = ptr, rsi = length in bytes, edx = running crc.  Returns eax = updated crc.
crc32c_soft:
    mov     eax, edx
.s_byte:
    test    rsi, rsi
    jz      .s_end
    movzx   ecx, byte ptr [rdi]
    xor     eax, ecx
    mov     r8d, 8
.s_bit:
    mov     ecx, eax
    shr     eax, 1
    and     ecx, 1
    neg     ecx
    and     ecx, 0x82F63B78
    xor     eax, ecx
    dec     r8d
    jnz     .s_bit
    inc     rdi
    dec     rsi
    jmp     .s_byte
.s_end:
    ret
```

## 4.14 Snippet 14: resumable FNV-1a and symbol-key mangling (rows 1, 10)

Same function as arch Section 2.2.5 made resumable, so `module::name` hashes as one stream; the self-test values are `fnv1a64("") = 0xCBF29CE484222325` and `fnv1a64("a") = 0xAF63DC4C8601EC8C`.

```asm
# Resumable FNV-1a 64 (arch doc 2.2.5) so a path "pkg::mod::name" hashes as one stream without copying:
# rdi = ptr, rsi = len, rdx = running hash (start 0xCBF29CE484222325).  Returns rax = updated hash.
fnv1a64_continue:
    mov     rax, rdx
    mov     r8, 0x100000001B3
.f_lp:
    test    rsi, rsi
    jz      .f_end
    movzx   edx, byte ptr [rdi]
    xor     rax, rdx
    imul    rax, r8
    inc     rdi
    dec     rsi
    jmp     .f_lp
.f_end:
    ret

# mangle2: hash of  <module> "::" <name>  = the interned id of an exported symbol (imports doc 1.4 step 6; Stage-1 symbol key).
# rdi = module ptr, rsi = module len, rdx = name ptr, rcx = name len.  Returns rax = 64-bit key.
mangle2:
    push    rbx
    push    r12
    sub     rsp, 16                         # scratch for the two separator bytes (no red-zone use across calls)
    mov     rbx, rdx
    mov     r12, rcx
    mov     rdx, 0xCBF29CE484222325
    call    fnv1a64_continue
    mov     rdx, rax
    mov     word ptr [rsp], 0x3A3A          # "::"
    mov     rdi, rsp
    mov     esi, 2
    call    fnv1a64_continue
    mov     rdx, rax
    mov     rdi, rbx
    mov     rsi, r12
    call    fnv1a64_continue
    add     rsp, 16
    pop     r12
    pop     rbx
    ret
```

---

# 5. GAPS, FLAGGED CELLS AND INCONSISTENCIES

**Cells flagged "verify against SDM Vol.2" or the OS headers** (not guessed): row 6 `vcvtneps2bf16` and CPUID.7.1:EAX bit 5; row 7 psABI x86-64 level names (v2/v3/v4); row 14 in-buffer shift/rotate encodings (`vpalignr`, `valignq`, `vpermq`); row 5 AMX encodings (arch Section 5.2 is the cited source); row 4 `MAP_HUGETLB` flag value; row 18 `TCGETS` request number; row 19 `struct user` `u_debugreg` offset and `perf_event_open` attribute layout; row 20 reflink ioctl, `linkat` 265, `unshare` 272, `seccomp` 317.

**Inconsistencies between the specs and the x86-64 doc (or among specs):**

1. **Entry point**: master Section 2 defines `$fn:"main"` for `Vetra-0`, while the CLI doc Section 4.2 states `$main` is the single entry point and never `$fn:"main"`. S0 must accept `$fn:"main"`; whether S1/S2 accept both is undefined.
2. **`$var` spellings**: `Vetra-0` (master Section 15.2) is `$var: T name <- e;` with fields `T name;`, but the FSM blocks of the master doc, the arch doc Section 8 and the CLI doc write `$var: name: T;` inside `$struct`. Those blocks are illustrative; S0 cannot compile them.
3. **Dunders in `Vetra-0`**: the dunder doc Section 10.4 (proposed, **PENDING R2-A5-06**) says Vetra-0 accepts four dunders and ignores them with `W_PHASE0_IGNORED_PRIMITIVE`; master Section 2.2 and 15.1 make any `__xxx__` `ERR_BOOT_001`. This table follows the master doc.
4. **EOL continuation list** (operators doc Section 9.3 rule 1) names `+ - * / <- -> <-- --> |> ||> && || . :: , \` only: `//`, `%`, `==`, `!=`, `<`, `|`, `&`, `^`, `<&s` at a line end terminate the statement. Probably an omission; snippet 2 follows the list exactly (mask `0x1FFCE003`).
5. **Relational chains**: `Vetra-0` rejects `a < b < c` in the grammar (non-associative, `ERR_BOOT_001`); the conventions parse left-associatively and reject at type check (`E1000`-range). Behaviour agrees (rejected); diagnostics differ.
6. **Overflow and shifts**: `Vetra-0` always wraps and masks shift counts to 6 bits; the conventions trap in `dev`/`test` (`$overflow_checks: true`) and the `$bootstrap` profile row (directives doc Section 3.4) does not state its overflow policy. `$bootstrap` must be pinned to wrap-and-mask for S1's own arithmetic to match.
7. **`>>` as a shift in an example**: `containers-and-constants.md` Section 1.6 (`crc32_table_entry`) writes `c >> 1` although `>>` is a magnitude comparison and shifts are `>&s`.
8. **Gate bound versus I/O**: NB-01 says a gate performs no I/O, but the CLI docs name gates that include a durability write (checkpoint slot-root flip with `O_DIRECT` + `FUA`, `.vtramk` journal page commit). Rows 19 and 20 treat the named platform primitive as the gate and the rest as staged work.
9. **Numeric codes**: master Section 7 calls `ERR_BOOT_nnn` tool-level strings with no registry band and says `E9230..E9269` is a CLI-doc proposal, while error doc Section 8.2 and CLI doc Section 6.4 treat `CliToolError E9230..E9269` as decided (R3); `ERR_BOOT_*` still have no numeric slot (only `E9301`/`E9302` exist in `E9300..E9399`).
10. **Assembler dialect**: the arch doc uses NASM syntax (`%ifdef WIN64`, `db`/`times`); this folder is GNU `as` Intel syntax, where the `WIN64` selection is a separate source variant or `.ifdef`, and byte tables use `.byte`/`.long`/`.quad`.
11. **Pinned register**: struct doc Section 3.6 pins `R15` as the routine-context register for Vetra-internal Stage-2 output (**PENDING R2-A5-07**); S0 uses `R15` for its own write pointer inside the host binary. Different programs, but the Stage-2 calling convention must not be assumed by `Vetra-0` output (arch Section 1.4 keeps pure SysV).

---

# 6. COVERAGE CHECK

Computed count of documents in this group: **20** = `conventions` 17 (rows 1 to 17) + `cli` 3 (rows 18 to 20); 14 `asm` fences; 1 `vetra` fence. Cross-check: `python3 /root/projects/Vetra/.dmp/.oth/round3/x86/tools/inventory.py` lists group A as `{'conventions': 17, 'cli': 3} 20`.
