# END-TO-END COMPILATION ENGINE SPECIFICATION (CISC & RISC ARCHITECTURES)

- **NOTE**: This specification defines the complete end-to-end compilation pipeline of Vetra, encompassing lexical analysis, AST parsing, target-independent SSA intermediate representation, domain-specific optimization passes, and native machine code generation across both CISC (x86-64 / AMD64) and RISC (ARM64 / AArch64 / Apple Silicon / Neoverse) hardware architectures. For the **6-step x86-64 & ARM64 assembly-rooted self-hosting bootstrap specification** (`Vetra-0` -> Stage-0 ASM -> Stage-1 -> Stage-2 == Stage-3 SHA-256), see [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Phase-0 engine-only `__xxx__` controls (`12`/`28`/`60` inner char limit, closed registry, zero function/class exceptions) and class anti-dunder visibility markers (`$_` prefix / `_$` suffix) are specified in [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. COMPILATION ENGINE ARCHITECTURAL OVERVIEW

## 1. Front-End, Mid-End, and Target Back-End Separation
The compilation engine is engineered as a three-tier modular pipeline:
1. **Front-End**: Ingests UTF-8 source code files (`.vtra`, plus `.mmd` / `$flowchart` blocks parsed via [flowchart-parser-engine.md](flowchart-parser-engine.md)), performs lexical scanning, constructs the Abstract Syntax Tree (AST), conducts semantic analysis, resolves namespaces, and validates type safety.
2. **Mid-End (Optimizer)**: Translates the AST into a target-independent Single Static Assignment (SSA) Intermediate Representation (IR). Executes machine-independent optimizations, auto-vectorization, cache-line scheduling, Phase-0 `__nete_*__` / `__dbe_*__` JIT table lowering ([network-engine.md](network-engine.md), [database-engine.md](database-engine.md)), and domain-specific graph transformations (e.g. state machine reductions and traffic controller arbitration optimization).
3. **Back-End (Code Generator & Emitter)**: Lowers the optimized SSA IR into target-specific machine instructions, performs register allocation, stack frame synthesis, and emits binary object files or machine code for CISC (x86-64), RISC (ARM64), or accelerator targets (GPU PTX / AMDGPU).

## 2. Compilation Modes
The engine operates across three primary execution modes:
- **Ahead-Of-Time (AOT) Static Compilation**: Compiles native source files directly into standalone native executables or shared dynamic libraries (`.so`, `.dll`, `.dylib`) formatted in standard binary object containers (ELF, PE/COFF, Mach-O).
- **Just-In-Time (JIT) Dynamic Compilation**: Compiles performance-critical functions, streaming pipelines (`$pl`), or foreign translational blocks (`$translate: true`) into machine code in memory at runtime with link-time optimization (LTO).
- **Interactive REPL & Evaluation Engine**: Evaluates expressions interactively by compiling individual statements into JIT execution blocks.

## 3. Intermediate Representation (SSA IR) Design Principles
- Every variable is assigned exactly once.
- First-class representation of native hardware primitives: streaming pipelines, execution handles (`"h0"`, `"h1"`), buffer shift/rotate operators, hardware registers, traffic controllers, and explicit memory fences.

---

# 2. FRONT-END: LEXING, PARSING & TYPE CHECKING

## 1. Token Stream & Sigil Lexical Rules
The lexer scans source streams into strongly typed tokens governed by sigil semantics and optional-semicolon EOL segmentation:
- **Optional Semicolon & EOL Segmentation (Best-Practice `;`)**: Semicolons (`;`) are optional at line endings—when `\n`/`\r\n` is encountered at balanced `( ) / [ ] / { }` depth without a trailing binary/continuation operator (`+`, `-`, `<-`, `->`, `|>`, `||>`, `&&`, `||`, `.`, `::`, `,`, `\`), the lexer emits a virtual `$TOK_SEMI` and begins the next statement cleanly (while explicit `;` remains required for multi-statement single-line packing and is **strongly recommended as Vetra Best Practice**; see [`constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md)).
- **Conditional Symbol-Existence Directives (`$iffn`, `$ifcls`, `$ifstruct`, ... `$endif`)**: Pre-AST lexer/parser directive evaluator strips disabled branches after matching kind-aware symbols against Worker 1's `ConcurrentFwdSymTable` (see [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md)).
- **Declaration Sigil (`$`)**: Tokens prefixed with `$` identify first-time definitions, module metadata, and architectural declarations (`$struct`, `$cls`, `$fn`, `$var`, `$arr`, `$buf`, `$reg`, `$pl`, `$cl`, `$stmac`, `$tc`, `$cache`, `$pu`, `$mem`, `$store`, `$main`, `$name`, `$file`, `$init`, `$repr`, `$drop`).
- **Anti-Dunder Class Visibility Sigils (`$_` Prefix & `_$` Suffix)**: In `$cls` members, leading **`$_`** (`$_member`) replaces legacy `__` to mark strictly non-inheritable members, while trailing **`_$`** (`member_$`) replaces trailing `__` to mark internal non-object-callable/non-copyable members; combining both produces **`$_member_$`** rather than `__member__` (see [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) and [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md#L319-L321)).
- **Phase-0 Engine-Only Dunder Token (`__xxx__`)**: Executed **first** by `vetrac` in Phase-0 prior to AST lowering, closed-registry validated, SIMD width-bounded (`<=12` chars for 128-bit, `<=28` chars for 256-bit, `<=60` chars for 512-bit), 1-to-1 unique, and **100% forbidden inside `$fn`, `$routine*`, `$cls`, `$struct`, `$trait`, or `$export`** (`E0801`–`E0808`).
- **Modification Sigil (`@`)**: Tokens prefixed with `@` identify in-place modifications, structural mutations, overload versions, or namespace scopes (`@stmac.add`, `@cl.chg`, `@buf.rm`, `@namespace`, `@traffic_controller`).
- **Scope Resolution (`::`)**: Used for explicit namespace traversal (`"{Namespace}"::"{Symbol}"`).
- **Directional Assignment Tokens**: `<-`, `->`, `<--`, `-->`, `<---`, `--->`.
- **Memory Pointer Tokens**: `<-=>`, `<=->`, `<==>`, `<&->`, `<-&>`.

## 2. Abstract Syntax Tree (AST) Generation
The parser generates strongly typed AST nodes preserving semantic hierarchy:
- StructNode: Encapsulates ordered member types, explicit field offsets, and bit-packing directives.
- FunctionNode / RoutineNode: Encapsulates parameter signatures, return types, and execution blocks.
- PipelineNode (`$pl` / `$pipeline`): Encapsulates threading models (`SISE`, `SIME`, `MISE`, `MIME`), stage sequences, `$std::flowchart` executable graph lowering (inbuilt `$if`/`$for`/`$switch`/`$jump`/`$try` + passed-in constructs), resource bindings (`$pu`, `$tc`), and asynchronous acknowledgements (`ack`).
- ParamPipelineNode (`$ppl` / `$parampipeline`): Differentiable model pipeline node (`$deps <- [$std::dl, $std::flowchart, weights-update-and-backpropagation-engine.md]`) for LLMs, Transformers, MoE, and Hybrid ML+DL MoE topologies. The compiler runs `verify_ppl_static_coercion` (forcing all captured or local non-parametric containers `$var`, `$buf`, `$reg`, `$arr`, `$list`, `$dict`, `$queue`, `$set` to immutable `$static`, emitting `E6002` `ERR_PPL_NON_STATIC_CONTAINER` on mutation), `verify_ppl_gradient_continuity` (proving every edge between parametric `$param`/`$pbuf`/`$preg`/`$plist`/`$pdict`/`$pshard`/`$pslice`/`$parray` nodes maintains unbroken VJP backward tape flow, emitting `E6003` `GradientPathCutError` otherwise), and `verify_ppl_ml_dl_disjointness` (partitioning `ml::*` frozen `$static` `$std::ml` lanes from `dl::*` differentiable `$param` lanes and `bridge::*` surrogate-gradient boundaries so step names, expert slots, `$pdict` keys, and `$pl` vs `$ppl` schedulers never collide, emitting `E6004` `ERR_PPL_ML_DL_LANE_COLLISION` on overlap or `E6005` `ERR_PPL_UNFROZEN_ML_ESTIMATOR` on unfitted/mutable ML state), and lowers Phase-0 `__wube_*__` toggles (`weights-update-and-backpropagation-engine.md`) into reverse/forward AD tapes, `SelectiveCheckpointPlan` rematerialization subgraphs, or unlocked `DNI`/`FF` local update kernels.
- StateMachineNode (`$stmac`): Encapsulates model typology (all 11 models), transition lists, and explicit state `$struct` registrations.

## 3. Semantic Analysis & Namespace Scoping (@namespace)
- Validates variable initialization, mutability guarantees, pointer lifetimes, and memory bounds.
- Resolves symbol visibility:
  - Top-level namespace applies implicitly to file definitions.
  - `@namespace: "{Name}"` scopes specific blocks.
  - Cross-namespace symbol resolution verifies that external targets are explicitly declared in `$export`.

## 4. Static Type Inference for Arbitrary Widths
- The type checker validates operations across the scalar bit-width hierarchy:
  - Signed integers: `int4` through `int8k`.
  - Unsigned integers: `uint4` through `uint16k`.
  - Custom micro-floats: `float4-2e1m`, `float8-3e4m`, `float8-4e3m` (validating exponent bias and mantissa bounds).
  - Extended floats: `float16` through `float16k`.
  - Complex numbers: `cmplx-int8` through `cmplx-float128` (validating real and imaginary parity).
  - Hardware descriptors: `$pu`, `$mem`, `$store`.

---

# 3. HIGH-LEVEL & MID-LEVEL INTERMEDIATE REPRESENTATION (IR)

## 1. Target-Independent SSA IR Representation
The compiler lowers AST structures into an explicit SSA instruction format:
- Instructions operate on infinite virtual registers (`%0`, `%1`, `%2`, ...).
- Control flow is represented via basic blocks terminating with explicit conditional branches or jumps.

```vetra
# Example SSA IR lowering for scalar comparison and conditional branch:
# Source: if (reading > threshold) { trigger alarm; } else { count++; }

bb0:
  %0 = load float32, float32* %reading_ptr
  %1 = load float32, float32* %threshold_ptr
  %2 = fcmp ogt float32 %0, %1
  br i1 %2, label %bb_true, label %bb_false

bb_true:
  call void @trigger_event(i32 101)
  br label %bb_join

bb_false:
  %3 = load int32, int32* %count_ptr
  %4 = add int32 %3, 1
  store int32 %4, int32* %count_ptr
  br label %bb_join

bb_join:
  $ret void
```

## 2. First-Class Domain Representations in IR
The IR explicitly retains domain constructs:
- Buffer Shifts: `buf.shift.left %buf, %elements` or `buf.rot.right %buf, %elements`.
- Traffic Controller Queuing: `tc.route %tc_handle, %packet, priority 0`.
- Memory Barriers: `fence.load`, `fence.store`, `fence.full`.
- Cache Operations: `cache.prefetch %ptr, level 1, intent read`, `cache.clwb %ptr`, `cache.stream_store %ptr, %val`.

## 3. State Machine Lowering (The State Struct Invariant)
- Every state machine model lowers each state directly as a memory block typed by its individual `$struct`.
- State transitions compile to atomic pointer/struct replacements of the active state pointer, ensuring zero allocation overhead during runtime state advancement.

---

# 4. TARGET-INDEPENDENT OPTIMIZATION PASSES

The mid-end optimizer executes sequential optimization passes:

## 1. Classical Reductions
- **Dead Code Elimination (DCE)**: Prunes unreachable blocks and unused instruction values.
- **Common Subexpression Elimination (CSE)**: Merges duplicate evaluations into shared SSA nodes.
- **Loop-Invariant Code Motion (LICM)**: Hoists static calculations outside loop headers.
- **Constant Folding & Propagation**: Evaluates compile-time expressions (e.g. bit-shifts, constants `pi`, `tau`, `e`).

## 2. Auto-Vectorization & SIMD Broadening (SIME Optimization)
- Scans `for` loops and SIME bulk blocks.
- Identifies independent contiguous array operations and widens scalar instructions into SIMD vector operations:
  - 128-bit vectors on basic architectures.
  - 256-bit vectors on AVX2 / NEON.
  - 512-bit vectors on AVX-512 / ARM SVE2.

## 3. Cache-Topology Aware Optimization
- Uses `$cache` topology metadata defined in the program to optimize memory access:
  - Injects `prefetch` instructions ahead of compute loops at a distance matching memory bus latency ($distance = \text{latency} \times \text{bandwidth}$).
  - Aligns critical `$struct` declarations to 64-byte or 128-byte cache line boundaries to prevent false sharing across concurrent threads.

## 4. Non-Temporal Streaming Store Insertion
- Detects large contiguous buffer writes that exceed L2/L3 cache capacities.
- Converts standard stores into non-temporal streaming stores (`stream_store`), writing directly to RAM via Write-Combining (WC) buffers and preserving hot L1/L2 cache data.

## 5. Traffic Controller Arbitration & Barrier Elision
- Analyzes pipeline flow graphs. If two pipeline stages execute on the same thread without concurrent writers, intermediate memory barriers (`mfence` / `dmb`) are safely elided.

## 6. Unified Virtual Memory ($vmem) Tier Placement & Borrow Optimization
- **Static Tier Assignment**: The mid-end compiler analyzes variable access frequency, tensor dimensions, and compute kernel requirements, assigning allocations to optimal `$vmem` hardware tiers:
  - Latency-critical matrix buffers are tagged for Tier 1 (GPU HBM3 VRAM).
  - General streaming collections are tagged for Tier 2 (Host DDR5 DRAM).
  - Cold archival data is tagged for Tier 4 (ZRAM Compressed Pool) or Tier 5 (Direct NVMe).
- **Borrow-Check Elision**: Because the compile-time borrow-checker enforces exclusive ownership (`$own`) and single mutable borrows (`$mut_ref`), the optimizer safely eliminates mutex locks, atomic synchronization overhead, and redundant pointer defensive copies across threads.
- **Cache-Bypass Non-Temporal Stores**: Emits streaming store instructions (`$stream_store`) directly targeting main memory or storage when writing large buffers, preserving Tier 0 CPU/GPU cache lines for hot code.

---

# 5. CISC ARCHITECTURE BACK-END CODE GENERATION (x86-64 / AMD64)

- **Target Architecture**: Complex Instruction Set Computer (CISC).
- **Key Characteristics**: Variable-length instruction encodings (1 to 15 bytes), register-to-memory and memory-to-register arithmetic, rich addressing modes (`[base + index * scale + displacement]`).

## 1. Register Allocation Strategy
The x86-64 backend allocates virtual registers across hardware registers using graph-coloring allocation:
- **General-Purpose Registers (64-bit)**:
  - `RAX`: Accumulator, arithmetic results, primary return register.
  - `RBX`: Callee-saved base register.
  - `RCX`: Counter for loops and shifts, 4th argument (System V) / 1st argument (Windows).
  - `RDX`: Data register for mul/div, 3rd argument (System V) / 2nd argument (Windows).
  - `RSI`: Source index, string/memory operations, 2nd argument (System V).
  - `RDI`: Destination index, string/memory operations, 1st argument (System V).
  - `RBP`: Stack frame base pointer (callee-saved).
  - `RSP`: Stack pointer (strictly 16-byte aligned before function calls).
  - `R8 - R15`: Extended general-purpose registers.
- **Vector & Floating-Point Registers**:
  - `XMM0 - XMM15`: 128-bit SSE/AVX registers (single/double float scalars and vectors).
  - `YMM0 - YMM15`: 256-bit AVX2 vector registers.
  - `ZMM0 - ZMM31`: 512-bit AVX-512 vector registers with opmask registers `K0 - K7`.

## 2. Arithmetic & Memory Instruction Lowering
CISC addressing modes allow complex memory dereferences in a single machine instruction:

```vetra
# Vetra:
# dest_val = array_base[index * 4 + 32] + offset;

# x86-64 Assembly Lowering:
# Assuming RDI = array_base, RSI = index, EDX = offset
mov eax, dword ptr [rdi + rsi*4 + 32]  # Memory-to-register load with scaled-index disp
add eax, edx                          # Register-to-register addition
```

## 3. Comparison & Branch Lowering
Vetra's comparison and jump keywords lower directly to x86 status flags (ZF, CF, SF, OF, PF):

| Language Keyword | x86 Instruction | Condition Flag Checked | Operational Semantics |
| :--- | :--- | :--- | :--- |
| `cmp a, b` | `cmp rax, rbx` | Sets ZF, CF, SF, OF, PF | Evaluates `rax - rbx` |
| `jz <label>` | `je .L_target` | `ZF == 1` | Jump if Equal / Zero |
| `jnz <label>` | `jne .L_target` | `ZF == 0` | Jump if Not Equal / Not Zero |
| `jc <label>` | `jb .L_target` | `CF == 1` | Jump if Below / Carry (unsigned) |
| `jnc <label>` | `jae .L_target` | `CF == 0` | Jump if Above or Equal / Not Carry |
| `jp <label>` | `jns .L_target` | `SF == 0` | Jump if Positive (Sign flag clear) |
| `jn <label>` | `js .L_target` | `SF == 1` | Jump if Negative (Sign flag set) |
| `jpe <label>` | `jp .L_target` | `PF == 1` | Jump if Parity Even |
| `jpo <label>` | `jnp .L_target` | `PF == 0` | Jump if Parity Odd |
| `jmp <label>` | `jmp .L_target` | None | Unconditional Jump |
| `call <subroutine>` | `call target` | Pushes RIP onto stack | Transfers control to routine |
| `ret` | `ret` | Pops RIP from stack | Returns to caller |
| `hlt` | `hlt` | Privileged / Core Halt | Halts processor core |

## 4. Shift & Rotate Micro-Operations Lowering
| Language Operator | x86-64 Machine Instruction | Operational Mechanism |
| :--- | :--- | :--- |
| `LS reg, count` / `<&s` | `shl rax, cl` | Shift Left (zero-fill LSB) |
| `RS reg, count` / `>&s` | `shr rax, cl` (or `sar` signed) | Shift Right (zero-fill / sign-extend MSB) |
| `LR reg, count` / `<&r` | `rol rax, cl` | Rotate Left through circular bit cycle |
| `RR reg, count` / `>&r` | `ror rax, cl` | Rotate Right through circular bit cycle |
| Double Shift | `shld rax, rbx, cl` | 64-bit double register shift left |

## 5. Memory Ordering, Fences & Cache Controls Lowering
| Language Instruction | x86-64 Machine Instruction | Hardware Operational Mechanism |
| :--- | :--- | :--- |
| `lfence` | `lfence` | Serializes load pipeline; drains speculative reads |
| `sfence` | `sfence` | Flushes store buffers and Write-Combining (WC) buffers |
| `mfence` | `mfence` | Full memory barrier ordering both loads and stores |
| `clflush(&ptr)` | `clflush byte ptr [rax]` | Evicts cache line from all cache levels back to RAM |
| `clwb(&ptr)` | `clwb byte ptr [rax]` | Writes back dirty line to RAM while retaining it clean |
| `stream_store` | `movntdq [rdi], zmm0` | Non-temporal streaming store bypassing L1/L2 caches |
| `prefetch` | `prefetcht0 [rax]` | Prefetches cache line into L1 data cache |
| `prefetch ($locality: $nta)`| `prefetchnta [rax]` | Prefetches into non-temporal buffer avoiding L1/L2 pollution |

## 6. Calling Conventions & Stack Frame Synthesis
- **System V AMD64 ABI (Linux, macOS, BSD)**:
  - Integer arguments: `RDI`, `RSI`, `RDX`, `RCX`, `R8`, `R9`.
  - Floating-point arguments: `XMM0` through `XMM7`.
  - Return values: `RAX` (integer), `XMM0` (float).
  - Callee-saved: `RBX`, `RSP`, `RBP`, `R12`, `R13`, `R14`, `R15`.
- **Stack Alignment**: The stack pointer `RSP` MUST be 16-byte aligned immediately before any `CALL` instruction.

---

# 6. RISC ARCHITECTURE BACK-END CODE GENERATION (ARM64 / AARCH64)

- **Target Architecture**: Reduced Instruction Set Computer (RISC).
- **Key Characteristics**: Fixed 32-bit instruction word length, strict **Load-Store architecture** (all data processing instructions operate exclusively on registers; memory access occurs solely via explicit `LDR` and `STR` instructions).

## 1. Register Allocation Strategy
The ARM64 backend allocates virtual registers across hardware registers:
- **General-Purpose Registers (64-bit `X` / 32-bit `W`)**:
  - `X0 - X7`: Parameter passing and return values (`X0 - X1`).
  - `X8`: Indirect result location pointer (struct return).
  - `X9 - X15`: Temporary caller-saved scratch registers.
  - `X16 - X17`: Intra-procedure-call scratch registers (IP0, IP1).
  - `X18`: Platform register (reserved on Apple platforms / TLS pointer).
  - `X19 - X28`: Callee-saved registers.
  - `X29 (FP)`: Frame Pointer.
  - `X30 (LR)`: Link Register (stores return address for subroutine calls).
  - `SP`: Stack Pointer (must be 16-byte aligned for all loads/stores).
  - `XZR / WZR`: Zero Register (hardwired zero value).
- **SIMD & Floating-Point Registers**:
  - `V0 - V31`: 128-bit vector registers accessible as scalar floats (`S0 - S31` 32-bit, `D0 - D31` 64-bit, `Q0 - Q31` 128-bit quad-word).
  - `P0 - P15`: Predicate mask registers for ARM Scalable Vector Extension (SVE / SVE2).

## 2. Arithmetic & Load-Store Lowering
Unlike CISC, arithmetic cannot dereference memory directly. Complex memory addressing is broken into explicit address calculation, load, arithmetic, and store:

```vetra
# Vetra:
# dest_val = array_base[index * 4 + 32] + offset;

# ARM64 Assembly Lowering:
# Assuming X0 = array_base, X1 = index, W2 = offset
add x3, x0, x1, lsl #2               # X3 = array_base + (index << 2)
ldr w4, [x3, #32]                    # Load 32-bit word from calculated address + 32
add w0, w4, w2                       # Register-to-register addition
```

## 3. Comparison & Branch Lowering
ARM64 evaluates conditions via Condition Flags (N = Negative, Z = Zero, C = Carry, V = Overflow) and branches via conditional branch instructions (`B.<cond>`):

| Language Keyword | ARM64 Instruction | Condition Flag Checked | Operational Semantics |
| :--- | :--- | :--- | :--- |
| `cmp a, b` | `cmp x0, x1` | Sets N, Z, C, V | Evaluates `x0 - x1` |
| `jz <label>` | `b.eq .L_target` | `Z == 1` | Branch if Equal / Zero |
| `jnz <label>` | `b.ne .L_target` | `Z == 0` | Branch if Not Equal / Not Zero |
| `jc <label>` | `b.cs .L_target` (or `b.lo`) | `C == 1` (or `C == 0`) | Branch if Carry Set / Unsigned Lower |
| `jnc <label>` | `b.cc .L_target` (or `b.hs`) | `C == 0` (or `C == 1`) | Branch if Carry Clear / Higher or Same |
| `jp <label>` | `b.pl .L_target` | `N == 0` | Branch if Plus / Positive |
| `jn <label>` | `b.mi .L_target` | `N == 1` | Branch if Minus / Negative |
| `jmp <label>` | `b .L_target` | None | Unconditional Branch |
| `call <subroutine>` | `bl target` | Stores return address in `LR` (`X30`) | Branch with Link |
| `ret` | `ret` | Branches to address in `LR` (`X30`) | Return |
| `hlt` | `wfi` (or `hlt #0`) | Wait For Interrupt / Core Halt | Halts core until interrupt |

## 4. Shift & Rotate Micro-Operations Lowering
| Language Operator | ARM64 Machine Instruction | Operational Mechanism |
| :--- | :--- | :--- |
| `LS reg, count` / `<&s` | `lsl x0, x0, #count` | Logical Shift Left |
| `RS reg, count` / `>&s` | `lsr x0, x0, #count` (or `asr` signed) | Logical / Arithmetic Shift Right |
| `LR reg, count` / `<&r` | `ror x0, x0, #(64 - count)` | Rotate Left (synthesized via right rotate) |
| `RR reg, count` / `>&r` | `ror x0, x0, #count` | Rotate Right |
| Bit Extraction | `ubfm` / `sbfm` / `extr` | Bitfield extraction and double register concatenation |

## 5. Memory Barriers & Cache Maintenance Emission
ARM utilizes a weakly ordered memory model requiring explicit barrier domains:

| Language Instruction | ARM64 Machine Instruction | Hardware Operational Mechanism |
| :--- | :--- | :--- |
| `lfence` | `dmb ishld` | Data Memory Barrier (Inner Shareable Load-Load/Load-Store) |
| `sfence` | `dmb ishst` | Data Memory Barrier (Inner Shareable Store-Store) |
| `mfence` | `dmb ish` | Full Data Memory Barrier (Inner Shareable any-any) |
| Pipeline Sync | `isb` | Instruction Synchronization Barrier (flushes pipeline) |
| `clflush(&ptr)` | `dc civac, x0` | Data Cache Clean and Invalidate by VA to Point of Coherency |
| `clwb(&ptr)` | `dc cvac, x0` | Data Cache Clean by VA to Point of Coherency |
| `stream_store` | `stnp q0, q1, [x0]` | Store Pair Non-Temporal (hints cache bypass) |
| Zero Cache Line | `dc zva, x0` | Clears entire 64-byte cache line to zero without memory fetch |
| `prefetch` | `prfm pldl1keep, [x0]` | Prefetch memory into L1 data cache with temporal retention |
| `prefetch ($locality: $nta)`| `prfm pldl1strm, [x0]` | Prefetch streaming data into L1 without polluting cache |

## 6. Scalable Vector Extension (SVE / SVE2) for SIME Vectorization
- On ARMv9 / Neoverse / Graviton processors, SIME vector loops are lowered to SVE2:
  - Vector Length Agnostic (VLA): Code executes identically across 128-bit, 256-bit, 512-bit, or 2048-bit hardware vector registers without recompilation.
  - Predicate Registers (`P0 - P7`): Direct hardware predication matching SIME lane masking.

```vetra
# SVE2 Vectorized Loop Lowering for SIME Array Addition:
# while_lo calculates active lanes per hardware vector register
.L_loop:
  whilelo p0.s, x1, x2               # P0 = predicate mask for elements [index .. count]
  ld1w    z0.s, p0/z, [x0, x1, lsl #2] # Vector load predicated on active lanes
  ld1w    z1.s, p0/z, [x3, x1, lsl #2]
  add     z0.s, p0/m, z0.s, z1.s     # Vector add active lanes
  st1w    z0.s, p0, [x4, x1, lsl #2]   # Vector store predicated on active lanes
  incw    x1                         # Increment index by vector element count
  b.mi    .L_loop
```

## 7. Calling Convention & Frame Management (AAPCS64)
- Arguments: `X0 - X7` (integers/pointers), `V0 - V7` (floats).
- Return values: `X0` / `V0`.
- Return Address: Stored in Link Register `X30`. Leaf functions do not need to push `X30` to the stack, eliminating stack push/pop overhead.

---

# 7. CROSS-ARCHITECTURAL COMPARATIVE INSTRUCTION MAPPING TABLE

The following table provides the definitive side-by-side lowering from Vetra constructs through SSA IR down to x86-64 CISC and ARM64 RISC machine code:

| Vetra Construct | Intermediate SSA IR | x86-64 CISC Lowering | ARM64 RISC Lowering |
| :--- | :--- | :--- | :--- |
| Single Assignment (`x <- y`) | `store %y, %x_ptr` | `mov [rbp-8], rax` | `str x0, [x29, #8]` |
| Group Unpack (`(a,b) <-- (x,y)`) | `store %x, %a; store %y, %b`| `mov [rdi], rax`<br>`mov [rdi+8], rbx` | `stp x0, x1, [x2]` |
| Comparison (`cmp a, b`) | `%f = cmp %a, %b` | `cmp rax, rbx` | `cmp x0, x1` |
| Branch if Equal (`jz target`) | `br %f.eq, label` | `je .L_target` | `b.eq .L_target` |
| Branch if Not Equal (`jnz target`) | `br %f.ne, label` | `jne .L_target` | `b.ne .L_target` |
| Branch if Carry (`jc target`) | `br %f.c, label` | `jb .L_target` | `b.cs .L_target` |
| Branch if Positive (`jp target`)| `br %f.pos, label` | `jns .L_target` | `b.pl .L_target` |
| Subroutine Call (`call fn`) | `call @fn` | `call fn` (pushes RIP) | `bl fn` (stores to LR / X30) |
| Subroutine Return (`ret`) | `ret %val` | `ret` (pops RIP) | `ret` (branches to LR) |
| Left Shift (`LS r, 4`) | `shl %r, 4` | `shl eax, 4` | `lsl w0, w0, #4` |
| Right Shift (`RS r, 2`) | `shr %r, 2` | `shr eax, 2` | `lsr w0, w0, #2` |
| Left Rotate (`LR r, 8`) | `rotl %r, 8` | `rol eax, 8` | `ror w0, w0, #24` |
| Load Barrier (`lfence`) | `fence.load` | `lfence` | `dmb ishld` |
| Store Barrier (`sfence`) | `fence.store` | `sfence` | `dmb ishst` |
| Full Barrier (`mfence`) | `fence.full` | `mfence` | `dmb ish` |
| Cache Flush (`clflush`) | `cache.flush %ptr` | `clflush [rax]` | `dc civac, x0` |
| Cache Writeback (`clwb`) | `cache.wb %ptr` | `clwb [rax]` | `dc cvac, x0` |
| Streaming Store (`stream_store`)| `store.nt %vec, %ptr` | `movntdq [rdi], zmm0` | `stnp q0, q1, [x0]` |
| Prefetch (`prefetch`) | `prefetch %ptr, L1` | `prefetcht0 [rax]` | `prfm pldl1keep, [x0]` |
| Non-Temporal Prefetch | `prefetch %ptr, NTA` | `prefetchnta [rax]` | `prfm pldl1strm, [x0]` |
| Atomic Swap (`x <==> y`) | `atomic.xchg %x, %y`| `xchg rax, [rdi]` | `swp x0, x1, [x2]` |

---

# 8. ACCELERATOR & GPU CODE GENERATION

## 1. Lowering SIME Pipelines to GPU PTX / AMDGPU
When a pipeline specifies `$pu: {$type: "gpu"}` and `$threading <- SIME`, the backend switches from CPU code emission to GPU intermediate code generation:
- **NVIDIA GPU Targets**: Generates Parallel Thread Execution (PTX) virtual ISA.
- **AMD GPU Targets**: Generates AMDGPU LLVM IR targeting CDNA / RDNA architectures.

## 2. GPU Shared Memory ($l1_shared) Allocation
- Local scratchpads map to `.shared` memory space in PTX.
- The compiler lays out variables across 32 banks with 4-byte padding to guarantee zero-bank-conflict warp access.

## 3. Multi-Level GPU Barrier Lowering
- `barrier($scope <- $warp)`: Lowers to `bar.warp.sync 0xFFFFFFFF`.
- `barrier($scope <- $block)`: Lowers to `bar.sync 0`.
- `barrier($scope <- $cluster)`: Lowers to cooperative cluster barrier `barrier.cluster.sync`.
- `barrier($scope <- $global)`: Lowers to device-wide memory fence `membar.gl`.

---

# 9. RUNTIME SYSTEM, LINKER & BINARY EMISSION

## 1. Binary Object File Emission
The back-end packages compiled machine code into target-native object containers:
- **ELF (Executable and Linkable Format)**: Emitted for Linux, Android, and BSD. Generates `.text`, `.rodata`, `.data`, `.bss`, and `.symtab` sections.
- **PE/COFF (Portable Executable / Common Object File Format)**: Emitted for Windows x86-64. Synthesizes structured exception handling tables (`.pdata`, `.xdata`) and export directories.
- **Mach-O**: Emitted for macOS and iOS (Apple Silicon ARM64 and Intel x86-64).

## 2. Memory System Integration (page, vpage, gc, dfrag)
- **`page` & `vpage`**: Compiled directly to MMU translation tables and POSIX `mmap` / Windows `VirtualAlloc` calls with hugepage alignment flags (`MAP_HUGETLB`, `MEM_LARGE_PAGES`).
- **`gc`**: Generates stack maps recording root pointer locations at every safe point.
- **`dfrag`**: Emits compacting garbage collection routines for heap arenas.

## 3. Run-Time Type Information (`.rodata.rtti`) Emission & DSO Folding
- Unlike C compilation—which discards all source type names and hierarchy links during code generation—the compiler emits immutable `TypeInfo` and `BaseClassDesc` RTTI tables into `.rodata.rtti` whenever a polymorphic `$cls`, `dyn Trait` vtable (`vtable[-1]`), `$typeid`, or `Any` is referenced (unless `$rtti: false` / `--fno-rtti` is active).
- Cross-DSO shared library boundaries (`.so` / `.dll` / `.dylib`) emit `TypeInfo` records in deduplicated `COMDAT` groups and compare canonical 64-bit `hash_id` signatures (`$typeid(A) == $typeid(B)`) so runtime type inspection remains exact across dynamically loaded modules.

---

# 10. CLI COMPILER DRIVER & TOOLCHAIN USAGE

## 1. CLI Driver Command-Line Interface
The compiler driver provides complete command-line control over target architectures, optimization levels, and emission formats:

```vetra
# 1. Compile native executable for host architecture with full optimization
# $ vetrac build main.vtra -O3 -o my_app

# 2. Cross-compile for ARM64 Linux (AArch64) from x86-64 host
# $ vetrac build main.vtra --target=aarch64-unknown-linux-gnu -O3 -o my_app_arm64

# 3. Cross-compile for Apple Silicon (macOS AArch64)
# $ vetrac build main.vtra --target=aarch64-apple-darwin -O3 -o my_app_mac

# 4. Emit intermediate representations for inspection
# $ vetrac emit-ir main.vtra -o main.ll       # Target-independent SSA IR
# $ vetrac emit-asm main.vtra --target=x86_64 # Emit x86-64 assembly (.s)
# $ vetrac emit-asm main.vtra --target=aarch64# Emit ARM64 assembly (.s)
```

## 2. Target Tuning Flags (--mcpu, --mattr)
- `--mcpu=znver4`: Optimizes for AMD Zen 4 architecture (enables AVX-512, BMI2).
- `--mcpu=neoverse-v2`: Optimizes for AWS Graviton 4 / ARM Neoverse V2 (enables SVE2).
- `--mcpu=apple-m3`: Optimizes for Apple Silicon M3/M4 cores.

## 3. Disassembly & Profiling Inspection
- `--dump-pipeline-graph`: Visualizes `$pl` / `$pipeline` stages, lowered `$std::flowchart` topologies (Mermaid/DOT/SVG/ASCII), and traffic controller routing matrices.
- `--dump-state-machine`: Outputs graphical dot diagrams of state machine `$struct` transitions.---

# 11. MULTI-STAGE SELF-HOSTING COMPILER BOOTSTRAPPING PIPELINE

## 1. Multi-Stage Self-Hosting Pipeline Architecture (Stages 0–3)
The Vetra compiler (`vetrac`) is self-hosting: the compiler front-end, mid-end SSA optimizer, and back-end code generators are written entirely in Vetra itself. To establish a self-contained compiler toolchain from scratch on any host, the compilation engine implements a four-stage bootstrapping pipeline:

```
[Stage 0: Seed Host Compiler / Interpreter]
                  |
        Compiles Compiler Source (.vtra)
                  v
[Stage 1: Minimal Native Bootstrap Compiler]
                  |
        Compiles Compiler Source (.vtra) (with full optimizations)
                  v
[Stage 2: Optimizing Self-Hosted Compiler Binary]
                  |
        Compiles Compiler Source (.vtra) (second pass)
                  v
[Stage 3: Validation Compiler Binary]
                  |
         SHA-256 Hash Comparison:
    hash(Stage 2 Binary) == hash(Stage 3 Binary)
                  |
           [Bit-for-Bit Verified]
```

- **Stage 0 (Seed Host Compiler / Interpreter)**: A minimal portable interpreter (see `$std::interpreter`) or legacy C-based seed compiler that ingests the core compiler source code and emits an unoptimized native binary.
- **Stage 1 (Minimal Self-Hosting Compiler)**: The first native binary executing natively on the host architecture. It compiles Vetra's full compiler codebase, generating the Stage 2 binary.
- **Stage 2 (Optimizing Self-Hosted Compiler)**: The production compiler binary. Built by Stage 1, Stage 2 incorporates all target-specific vectorizers, cache-line allocators, and dead-code eliminators.
- **Stage 3 (Bit-for-Bit Reproducible Validation)**: Stage 2 compiles the identical source code to produce Stage 3. Stage 2 and Stage 3 binaries are cryptographically compared. If `SHA-256(Stage 2) == SHA-256(Stage 3)`, the compiler is proven to be bit-for-bit deterministic and self-hosting is sound.

## 2. Tombstone Diagrams (T-Diagrams) for Bootstrapping Formalisms
Bootstrapping transformations are formally verified using Tombstone Diagrams (T-Diagrams), mapping input language ($I$), implementation language ($M$), and output language ($O$):

```
       Stage 0 Seed Pass:                   Stage 1 Bootstrap Pass:
   +-----------+   +-----------+        +-----------+   +-----------+
   |   .vtra   |   |   .vtra   |        |   .vtra   |   |   .vtra   |
   |  Source   |   |  Source   |        |  Source   |   |  Source   |
   +-----+-----+---+-----+-----+        +-----+-----+---+-----+-----+
         |   Stage 0     |                    |   Stage 1     |
         | Interpreter   |                    | Native Binary |
         +-------+-------+                    +-------+-------+
                 |                                    |
                 v                                    v
          Stage 1 Binary                       Stage 2 Binary
          (Native Executable)                  (Optimized Executable)
```

## 3. Bootstrap Language Dialect (Circular Dependency Elimination)
To prevent circular dependency locks during early bootstrapping, the compiler defines a strict **Bootstrap Dialect**:
- Excludes complex runtime dependencies: No JIT dynamic linking, no distributed traffic controller schedulers, and no runtime garbage collection.
- Enforces strict linear memory allocations via pre-sized arena buffers (`$buf`) and deterministic stack allocation.
- Uses basic scalar types (`int32`, `int64`, `uint8`, `float64`) and plain structs (`$struct`).
- The lexer, parser, AST builder, and SSA code generator are written strictly within this dialect, guaranteeing they can be compiled by any basic Stage 0 seed.

## 4. Diverse Double-Compiling (DDC) & Trust Verification
To eliminate the classic "Trusting Trust" (Ken Thompson) compiler backdoor attack, the engine supports Diverse Double-Compiling (DDC):
1. Compiler source $S$ is compiled with trusted foreign compiler $A$ (e.g., C seed) to produce binary $B_A$.
2. Source $S$ is compiled with self-hosted compiler $T$ to produce binary $B_T$.
3. Source $S$ is compiled again using $B_A$ to produce $B_{AA}$, and with $B_T$ to produce $B_{TA}$.
4. Bitwise comparison of $B_{AA}$ and $B_{TA}$ mathematically proves that compiler $T$ contains no stealth self-propagating backdoors.

## 5. Compiler Bootstrap State Machine

Every state in the compiler bootstrap pipeline is defined strictly as an individual `$struct`.

````vetra
$package: $std::compiler::bootstrap;

$struct: $state_bootstrap_stage0_seeding {
    $field: seed_version: $str;
    $field: source_manifest_hash: $bin;
    $field: start_timestamp: $u64;
}

$struct: $state_bootstrap_stage1_building {
    $field: stage0_compiler_id: $str;
    $field: target_arch: $str;
    $field: emitted_stage1_bytes: $u64;
}

$struct: $state_bootstrap_stage2_optimizing {
    $field: stage1_compiler_id: $str;
    $field: optimization_passes_enabled: $u32;
    $field: emitted_stage2_bytes: $u64;
}

$struct: $state_bootstrap_stage3_verifying {
    $field: stage2_binary_hash: [$u8; 32];
    $field: stage3_emitted_bytes: $u64;
    $field: verification_pass: $u32;
}

$struct: $state_bootstrap_verified_reproducible {
    $field: stage2_sha256: [$u8; 32];
    $field: stage3_sha256: [$u8; 32];
    $field: is_bit_identical: $bool;
    $field: verification_timestamp: $u64;
}

$struct: $state_bootstrap_hash_mismatch_failed {
    $field: stage2_sha256: [$u8; 32];
    $field: stage3_sha256: [$u8; 32];
    $field: first_differing_byte_offset: $u64;
    $field: failure_reason: $str;
}

$stmac: compiler_bootstrap_stage_fsm {
    $initial: $state_bootstrap_stage0_seeding;

    $transition: $state_bootstrap_stage0_seeding -> $state_bootstrap_stage1_building;
    $transition: $state_bootstrap_stage1_building -> $state_bootstrap_stage2_optimizing;
    $transition: $state_bootstrap_stage2_optimizing -> $state_bootstrap_stage3_verifying;
    $transition: $state_bootstrap_stage3_verifying -> $state_bootstrap_verified_reproducible;
    $transition: $state_bootstrap_stage3_verifying -> $state_bootstrap_hash_mismatch_failed;
    $transition: $state_bootstrap_hash_mismatch_failed -> $state_bootstrap_stage1_building;
}
````

## 6. Bootstrap Architecture Classes & Implementations

````vetra
$package: $std::compiler::bootstrap;

$struct: StageDescriptor {
    $field: stage_number: $u8;       // 0, 1, 2, or 3
    $field: compiler_executable: $str;
    $field: output_binary: $str;
    $field: binary_sha256: [$u8; 32];
    $field: build_duration_ms: $u64;
}

$class: CompilerBootstrapper {
    $field: workspace_root: $str;
    $field: current_stage: $u8;
    $field: stages: [StageDescriptor; 4];
    $field: is_verified: $bool;

    $fn: new(root: $str) -> CompilerBootstrapper {
        $return CompilerBootstrapper {
            workspace_root: root,
            current_stage: 0,
            stages: [StageDescriptor { stage_number: 0, compiler_executable: "", output_binary: "", binary_sha256: [0; 32], build_duration_ms: 0 }; 4],
            is_verified: $false
        };
    }

    $fn: run_full_bootstrap_cycle(&mut self) -> $bool {
        // Step 1: Stage 0 compiles Stage 1
        self.compile_stage(0, 1);
        // Step 2: Stage 1 compiles Stage 2 (optimizing)
        self.compile_stage(1, 2);
        // Step 3: Stage 2 compiles Stage 3 (validation)
        self.compile_stage(2, 3);
        // Step 4: Compare hashes of Stage 2 and Stage 3
        $return self.verify_reproducibility();
    }

    $fn: compile_stage(&mut self, source_stage: $u8, target_stage: $u8) -> $bool {
        self.current_stage = target_stage;
        // Invocations: stage[N-1] compiler build --source=src/ -O3 -o bin/stageN
        $return $true;
    }

    $fn: verify_reproducibility(&mut self) -> $bool {
        $let hash2 = self.stages[2].binary_sha256;
        $let hash3 = self.stages[3].binary_sha256;
        $let mut match_ok = $true;
        $for i in 0..32 {
            $if hash2[i as $usize] != hash3[i as $usize] {
                match_ok = $false;
                $break;
            }
        }
        self.is_verified = match_ok;
        $return match_ok;
    }
}
````

---

# 12. MULTI-SCALE ROUTINE LOWERING & SOFTWARE MODULO PIPELINING

The compiler lowers all four software/hardware routine scales (`$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`) and microprocessor pipelines (`none`, `serial`, `parallel`) during SSA IR lowering and register allocation:

## 1. Tiered Routine Frame Lowering
- **Tier 3 `$routine` (Split / Growable Stack)**: Emits compact stack-overflow prologue checks (`CMP RSP, [TLS:g_stackguard]; JB $runtime_morestack` -> `$tc_morestack`) allowing thousands of routines to start at `2 KB` and expand seamlessly.
- **Tier 2 `$micro_routine` (`$mrtn`) Stackless Coroutine Transform**: Performs SSA live-variable analysis across every `$await` / `$select` suspension point, rewriting local control flow into an explicit state-transition `$struct` (`$micro_frame`) addressed by 16-bit `$tny-ptr` indices.
- **Tier 1 `$nano_routine` (`$nrtn`) Zero-Stack Reg-Window Inlining**: Prohibits heap/stack frames; lowers directly into inline ALU/SIMD instruction sequences or `$tc` ring-dispatched micro-ops using caller-saved GPRs (`RAX..R11` / `X0..X15`).
- **Tier 0 `$pico_routine` (`$warp_routine`) Predicated Lane Vectorization**: Lowers element bodies directly into masked `AVX-512` (`k0-k7`), `ARM SVE2` (`P0-P15`), or `PTX` warp lanes.

## 2. DAG Stage Scheduling & Software Modulo Pipelining
- When `@pipeline(mode = serial | parallel)` is active:
  1. Inserts `$latch` structural boundaries separating producer/consumer SSA clusters (`IF/ID/EX/MEM/WB`).
  2. Performs **Software Modulo Pipelining** on loop nests to overlap iteration `i`'s `WB` with iteration `i+1`'s `MEM`, `i+2`'s `EX`, and `i+3`'s `IF`.
  3. Synthesizes `$forward` bypass edges when loop-carried RAW distance is 1 cycle, or emits `$stall` / `$rob` sequence tags when out-of-order speculation (`width = W`) requires in-order retirement.
  4. Inserts asynchronous preemption safepoint checks at loop backedges and function prologues so `$tc` can preempt long-running CPU loops within `< 50 us`.

---

# 13. PYTHON-STYLE `$@` DECORATOR DESUGARING & MONOMORPHIZATION PASS

1. **Bottom-Up AST Desugaring**: Stacked `$@ D_outer` / `$@ D_inner(args)` decorators desugar identically to Python (`target = D_outer.$wrap(D_inner(args).$wrap(target))`), resolving unqualified symbols against `$std::routines` (`$default`) automatically.
2. **Release/Realtime Monomorphization**: Constant-parameter `$@` decorator chains are folded and inlined directly into SSA IR prior to modulo pipelining and `$borrow_checker` `Send`/`Sync` verification—incurring zero dynamic wrapper closure overhead.

## 3. Multi-Pass VIR-to-MIR Lowering & Auto-Vectorization Pipeline (`$pl`)

```vetra
$pl: ($name <- "vir_mir_lowering_pipeline"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
    $tc: "compiler_pass_tc";
    $rob: ($entries <- 64; $commit_width <- 4; $precise_exceptions <- true);
    $stage: "IF"  <- $micro_routine:"dequeue_CompilationUnit"() |> $latch[IF_ID];
    $stage: "ID"  <- $micro_routine:"construct_ssa_cfg"()       |> $latch[ID_EX];
    $stage: "EX"  <- $worker_pool:"opt_pass_workers"            ||> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"allocate_registers_lsra"() |> $latch[MEM_WB];
    $stage: "WB"  <- $rob_retire(object_artifact_sink);
}
```

---

# 14. DUAL PSEUDO-PARALLEL-CONCURRENT ($\Delta$-OFFSET) COMPILER FRONT-END (`__par_dep__` / `__dep_delta__`)

Unlike single-pass top-down compilers (such as traditional C) that fail unless every independent `$struct`, `$cls`, `$fn`, or type is declared above its callers/dependents, Vetra's Compilation, Interpreter, and Debug Engines default to **`__par_dep__ <- "on"`**, spawning **2 pseudo-parallel-concurrent workers separated by a slight delta $\Delta$**:

| Worker | Cursor Position | Responsibility & Lock-Free Coordination |
| :--- | :---: | :--- |
| **Worker 1 (`Lead Forward Discovery Indexer`)** | $t + \Delta$ | Scans ahead by `delta = __dep_delta__` tokens (or completes the enclosing module lookahead window immediately upon an unresolved forward hit) to populate **`ConcurrentFwdSymTable`** with prototypes, field layouts, trait bounds, `$stmac` states, `$cls`, `$fn`, `$struct`, `$enum`, `$pl`/`$ppl`, and container descriptors—AND evaluates `$iffn` / `$ifcls` / `$ifstruct`...`$endif` visibility across the full translation unit. |
| **Worker 2 (`Trailing Semantic Resolver & SSA Emitter`)** | $t$ | Trails $\Delta$ behind Worker 1 performing type inference, `$borrow_checker` proofs, SSA lowering, and Tier-0..3 / AOT emission. If Worker 2 references a symbol whose header Worker 1 is still finishing, it waits $\le \Delta$ on a per-symbol atomic readiness flag rather than failing on declaration order. |

1. **Toggling Off Strict Ordering (`__par_dep__ <- "off"`)**: Setting top-level Phase-0 **`__par_dep__ <- "off"`** (or `false`) disables Worker 1 and reverts `vetrac`, the interpreter, and the debugger to strict top-down single-pass declaration checking (requiring manual forward declarations or strict top-to-bottom ordering).
2. **Hard Guards Still Enforced**: Order-independence resolves **declaration ordering**, never infinite by-value self-recursion (`$struct A { B b; }`, `$struct B { A a; }` emits cycle diagnostic) or truly missing symbols (`UndeclaredSymbol`).
3. **Best-Practice Declaration Convention**: Even when `__par_dep__ <- "on"`, **placing independent definitions (`$const`, `$enum`, `$struct`, base `$trait`/`$cls`, leaf `$fn`) at the top and dependent functions/entrypoints at the bottom remains Vetra's strongly recommended Best Practice**—yielding zero Worker-2 synchronization stalls, cleaner architectural readability, and 100% compatibility with strict `__par_dep__ <- "off"` profiles.

```vetra
# Top-level Phase-0 Toggle (default: "on", slight Delta: 64 tokens)
__par_dep__   <- "on"
__dep_delta__ <- 64u

# Dependent function at TOP calling dependent class/struct/fn defined at BOTTOM (Valid!)
$fn:"dispatch_top"(SensorNode n) -> u64 {
    $var: MetricAccumulator acc <- MetricAccumulator::new()
    $ret acc.accumulate_helper(n.reading_id)
}

$cls: "MetricAccumulator" {
    $static $method: "new"() -> MetricAccumulator { $ret MetricAccumulator {}; }
    $mtd:"accumulate_helper"($self_ref, u64 v) -> u64 { $ret leaf_hash(v); }
}

$struct: SensorNode { u64 reading_id; }
$fn:"leaf_hash"(u64 x) -> u64 { $ret x ^ 0x9E37_79B9u64; }
```

## 1. Formal Dual-Worker Scheduler State Machine (`compiler_dual_delta_fsm`)

```vetra
$struct: $state_pdep_idle             { $id: 0; bool par_dep_enabled; u32 delta_tokens; }
$struct: $state_pdep_lead_scanning    { $id: 1; u64 lead_token_pos; u64 indexed_symbols; }
$struct: $state_pdep_trailing_resolve { $id: 2; u64 trail_token_pos; u64 resolved_asts; }
$struct: $state_pdep_fwd_sync_wait    { $id: 3; str pending_symbol; bool burst_lookahead; }
$struct: $state_pdep_strict_topdown   { $id: 4; u64 line_cursor; }
$struct: $state_pdep_converged        { $id: 5; u64 total_symbols; u64 ssa_modules; }

$stmac: ($name <- "compiler_dual_delta_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pdep_idle;

    $transition: ($from <- &$state_pdep_idle,             $to <- &$state_pdep_lead_scanning,    $guard <- (par_dep_enabled == true))  { $current_state <- &$state_pdep_lead_scanning; }
    $transition: ($from <- &$state_pdep_idle,             $to <- &$state_pdep_strict_topdown,   $guard <- (par_dep_enabled == false)) { $current_state <- &$state_pdep_strict_topdown; }
    $transition: ($from <- &$state_pdep_lead_scanning,    $to <- &$state_pdep_trailing_resolve, $guard <- (lead_minus_trail >= delta_tokens)) { $current_state <- &$state_pdep_trailing_resolve; }
    $transition: ($from <- &$state_pdep_trailing_resolve, $to <- &$state_pdep_fwd_sync_wait,    $guard <- (forward_symbol_not_yet_ready == true)) { $current_state <- &$state_pdep_fwd_sync_wait; }
    $transition: ($from <- &$state_pdep_fwd_sync_wait,    $to <- &$state_pdep_trailing_resolve, $guard <- (symbol_published_by_worker1 == true))  { $current_state <- &$state_pdep_trailing_resolve; }
    $transition: ($from <- &$state_pdep_trailing_resolve, $to <- &$state_pdep_converged,        $guard <- (all_eof_resolved == true)) { $current_state <- &$state_pdep_converged; }
}
```


---

# 12. ASYNCHRONOUS COMPILER PIPELINE, LOOKAHEAD INSTRUCTION EMISSION & RING-0 `__pipeline__` LOWERING

The Vetra Compilation Engine operates as a **Hyper-Async multi-stage compilation pipeline with Minimal Internal/Backend Synchronous Gates** ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)). Only required, necessary, and important compiler-internal and backend-necessary tasks—module-DAG cycle detection, global symbol-table lock commits, and final ELF/PE/Mach-O link-edit emission—execute synchronously so dependency order and binary integrity never break. **Everything else**—lexing, parsing, per-module type/borrow checking, VIR/MIR optimization passes, and incremental cache writes—executes **asynchronously via `$intr` / `$intr_cycle` interrupts and non-blocking `$async` / `$handle[T]` calls**.

## 1. Asynchronous Multi-Stage Compilation
- **Non-Blocking AST-to-VIR Pipeline**: Lexing, parsing, semantic type-checking, optimization, and machine-code emission execute concurrently across elastic compiler worker pools.
- **Asynchronous Module Linking**: Symbol tables, relocation records, and GOT entries resolve asynchronously without sequential file blocking.

## 2. Emitting Instructions for Ring-0 `__pipeline__`
- The code generator analyzes dependency graphs and marks dependent operations with metadata directing them to the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Invariant**: `__pipeline__` is emitted as a privileged supervisor queue—strictly separated from CPU/GPU silicon execution units, and separated from userland `$pl` and `$ppl`.
- **PB-FCFE Tagging**: Emits Priority-Based First-Come-First-Executed scheduling tags so that at runtime, instructions wait until predecessor handles complete.

## 3. Emitting Multi-Step Lookahead Directives (`$spec_predict`)
- The optimizer inserts predictive staging hooks:
  - Generates pre-arming instructions that configure MPU systolic tiles and GPU warps $K$ steps before compute kernels are reached.
  - Emits prefetch hints directing unified virtual memory (`$vmem`) to stage operands into L1/L2 caches and accelerator SRAM.
  - Enforces near-prediction zero-loss invariants by ensuring tiled memory blocks align to adjacent branch targets.

## 4. Static Verification of the Strict Free-Only `$vmem` Invariant
- During semantic analysis, the compiler verifies that all memory allocation primitives map **strictly to unallocated, free physical spaces**:
- Rejects any code construct attempting to hard-code or reference memory segments owned or allocated by the host OS or external processes, enforcing the Zero-Violation Law (`E8316`).

## 5. Emitting Synchronous Fallback Trampolines
- For every asynchronous block, the compiler emits a fail-safe synchronous fallback trampoline:
- If an unrecoverable hardware exception, ECC failure, or bus fault trips at runtime, execution cleanly jumps to the synchronous trampoline, drains pipelines in lock-step, and avoids application termination.

## 6. Formal Asynchronous Compiler State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Compiler State Machine Phase (E4001 compliance)
$struct: $state_acomp_idle {
    $field: timestamp: u64
}

$struct: $state_acomp_async_parsing {
    $field: module_id: u32,
    $field: token_count: u64
}

$struct: $state_acomp_lookahead_optimizing {
    $field: module_id: u32,
    $field: lookahead_window_size: u32
}

$struct: $state_acomp_free_vmem_verifying {
    $field: module_id: u32,
    $field: verified_free_blocks: u32
}

$struct: $state_acomp_pipeline_tagging {
    $field: module_id: u32,
    $field: tagged_waitlist_instructions: u32
}

$struct: $state_acomp_trampoline_emitting {
    $field: module_id: u32,
    $field: fallback_trampolines: u32
}

$struct: $state_acomp_completed {
    $field: module_id: u32,
    $field: binary_bytes: u64
}

$stmac: AsyncCompilerPipelineFSM {
    $states: [
        $state_acomp_idle,
        $state_acomp_async_parsing,
        $state_acomp_lookahead_optimizing,
        $state_acomp_free_vmem_verifying,
        $state_acomp_pipeline_tagging,
        $state_acomp_trampoline_emitting,
        $state_acomp_completed
    ]

    $transition: ($state_acomp_idle -> $state_acomp_async_parsing) on "start_compilation"
    $transition: ($state_acomp_async_parsing -> $state_acomp_lookahead_optimizing) on "ast_ready"
    $transition: ($state_acomp_lookahead_optimizing -> $state_acomp_free_vmem_verifying) on "lookahead_planned"
    $transition: ($state_acomp_free_vmem_verifying -> $state_acomp_pipeline_tagging) on "free_invariants_proven"
    $transition: ($state_acomp_pipeline_tagging -> $state_acomp_trampoline_emitting) on "waitlist_tags_inserted"
    $transition: ($state_acomp_trampoline_emitting -> $state_acomp_completed) on "binary_emitted"
}
```

## 7. Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Compiler Stage | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| Module dependency DAG cycle check | **Sync Gate (Vetra-Internal)** | Tarjan SCC topological barrier | Rejects cyclic `$import` graphs before parallel worker dispatch |
| Global symbol-table & relocation lock commit | **Sync Gate (Backend-Necessary)** | Atomic epoch table commit | Prevents duplicate or torn symbol definitions across concurrent modules |
| Final native ELF/PE/Mach-O link-edit emit | **Sync Gate (Backend-Necessary)** | Deterministic linker barrier | Guarantees bit-exact reproducible binary layout and checksums |
| Lexing, parsing & per-module type/borrow check | **Async Call (`$async`, `$handle[T]`)** | Dual-worker / `$pl` pool | Compiles independent modules in parallel without blocking driver |
| VIR/MIR lowering, auto-vectorization & `$spec_predict` | **Async Call & Interrupt** | `$async` + `$intr_cycle` | Runs optimization passes and notifies dependent stages on completion |
| Incremental `.cache/` artifact & debug-info writes | **Async Background** | `$async` + DMA/NVMe IRQ | Flushes object caches asynchronously without stalling codegen |

### Pure-Vetra Sync-Gate + Async-Compiler Pipeline Example

```vetra
$fn:"compile_module_graph_hyper_async"($ref ModuleGraph dag) -> Result[$handle[BinaryArtifact], CompileError] {
    # 1. Minimal Internal Sync Gate: verify acyclic module DAG before parallel dispatch
    __comp_verify_dag_acyclic_sync__(&dag)?;

    # 2. Everything else runs asynchronously via $async + $intr_cycle completion
    $handle: "h_build" <- $async $fn:"async_parallel_compile"($ref ModuleGraph g) -> Result[BinaryArtifact, CompileError] {
        Vec[$handle[ObjectUnit]] units <- __comp_dispatch_modules_async__(g);
        Vec[ObjectUnit] linked <- $intr_cycle.await_all(units)?;
        # 3. Minimal Backend-Necessary Sync Gate: deterministic final link-edit emit
        $ret Ok(__comp_link_emit_sync__(&linked)?);
    }(dag);

    $ret Ok("h_build");
}
```

### Failure & Stability Invariants
- **No Cyclic Deadlocks**: `__comp_verify_dag_acyclic_sync__` runs synchronously before any `$async` module worker is spawned.
- **Reproducible Emission**: Final link-edit runs behind a deterministic synchronous barrier so parallel worker scheduling order never alters output binary hashes.


---

# 15. REFERENCE SUPPLEMENT: DRIVER API, DIAGNOSTICS, REPRODUCIBILITY & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 1. Cross-Language Feature Parity Matrix

| Capability | C (gcc/clang) | C++ | Python | Rust (`rustc`) | Java (`javac`) | Vetra (`vetrac`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Optimization levels | `-O0..-O3,-Os,-Ofast` | same | none (`compile(..., optimize=0/1/2)`) | `-C opt-level=0..3,s,z` | none (JIT decides) | `-O0 -O1 -O2 -O3 -Os`; Phase-0 override `__comp_opt__` |
| Link-time optimization | `-flto` | `-flto` | n/a | `-C lto=thin/fat` | n/a | `--lto=thin` / `--lto=fat` (whole-program SSA merge) |
| Profile-guided opt. | `-fprofile-generate/use` | same | n/a | `-C profile-generate/use` | JIT profile | `--pgo-gen` / `--pgo-use=<file>` |
| Sanitizers | `-fsanitize=*` | same | n/a | `-Zsanitizer` | n/a | `$asan`, `$msan`, `$ubsan` (see [`debug-engine.md`](debug-engine.md)) |
| Conditional compilation | `#if` | `#if`, `constexpr if` | `sys.platform` checks | `#[cfg]` | n/a | `$directive` build profiles (see [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md)) |
| Incremental build | make/ninja | same | `.pyc` | incremental dir | class files | content-addressed `.vtramk` cache (`__mk_hash__`) |
| Cross-compile | `--target`, sysroot | same | n/a | `--target` | n/a | `--target=<triple>` (Section 10) |
| Debug info | `-g` DWARF | same | tracebacks | `-C debuginfo` | `-g` | `-g` DWARF/DAP (`__dbg_dwarf__`) |
| Machine-readable diagnostics | `-fdiagnostics-format=json` | same | `ast`/`warnings` | `--error-format=json` | `-Xdiags` | `--diag-format=json` |
| Reproducible output | `-ffile-prefix-map` | same | `PYTHONHASHSEED` | `--remap-path-prefix` | `-Xlint`/reproducible jars | `--remap-path-prefix`, deterministic pass order, SHA-256 bit identity (bootstrap Stage 2 == Stage 3) |

## 2. Driver Contract (Reference)

| Property | Specification |
| :--- | :--- |
| Entry | `vetrac <subcommand> <inputs> [flags]`; subcommands: `build`, `emit-ir`, `emit-asm`, `check`, `bootstrap` |
| Exit status | `0` success; `1` diagnostics with at least one `error`; `2` driver/usage error; `70` internal compiler error (ICE) |
| Complexity | Lex/parse `O(n)` in source bytes; type inference `O(n * α(n))` with union-find; SSA construction `O(n)` (dominance-frontier based); register allocation `O(n log n)` (linear-scan) |
| Thread-safety | Front-end is data-parallel per translation unit; the shared symbol table is append-only and published via epoch swap; mid-end passes run per-function in parallel, module-level passes are serialized |
| Memory ownership | Each pass owns its output arena; the arena is released to `$vmem` in bulk when the next pass commits (no per-node frees) |
| Determinism | Given identical inputs, flags and `__comp_passes__`, the emitted object bytes MUST be identical on every host (no timestamps, no absolute paths, no hash-map iteration order dependence) |

## 3. Edge Cases & Required Behavior

1. **Empty translation unit**: compiles to an object with an empty `.text`; no `$main` is an error only for `build` of an executable.
2. **Self-import cycle**: fatal diagnostic that prints the full import cycle; compilation of dependent units halts.
3. **Integer literal wider than target register**: promoted through arbitrary-width inference (Section 2.4); lowering to a narrower target emits multi-limb sequences, never silent truncation.
4. **Dead code after `ret`**: removed in the mid-end, but still type-checked and borrow-checked so errors are never hidden by DCE.
5. **ICE handling**: on internal failure the driver writes a reproducer bundle (sources, flags, pass bitvector) and exits `70`; it MUST NOT emit a partial object file.
6. **Phase-0 dunder misuse** (`__comp_opt__` inside `$fn`): rejected with `E0801` before any lowering.
7. **Mixed-ISA features**: requesting AVX-512 lowering on a target without the feature bit falls back to the widest supported width and emits a `warning`, never an illegal instruction.

## 4. Diagnostic Catalog (Driver-Level)

| Condition | Severity | Required content |
| :--- | :-: | :--- |
| Unknown flag | error | flag text + nearest valid flag suggestion |
| Unsupported `--target` triple | error | list of supported triples |
| Phase-0 length/registry violation | error | `E_DUNDER_LENGTH_EXCEEDED` / `E_UNREGISTERED_DUNDER` |
| Pass pipeline conflict | error | both pass names, bitvector index |
| Reproducibility violation detected in CI (`--verify-repro`) | error | first differing section + byte offset |
> **Convention (`ERR-RANGE`)**: Engine diagnostics occupy `E9200`–`E9899` (`E9200`–`E9299` compiler/driver/test toolchain, `E9300`–`E9399` bootstrap targets, `E9500`–`E9599` accelerator gates, `E9600`–`E9699` ML/DL runtime, `E9700`–`E9799` network/process/security) as defined in §8 of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md); engine diagnostics are numeric struct/table codes, and any engine `$enum` MUST carry `@error_band(...)`.

## 5. Worked Example: Bootstrap Reproducibility Gate (Pure Vetra)

```vetra
$struct: $state_repro_build {
    $id: 0;
    $name: "REPRO_BUILD";
    $stage: uint8;
}

$struct: $state_repro_compare {
    $id: 1;
    $name: "REPRO_COMPARE";
    $digest_a: uint256;
    $digest_b: uint256;
}

$struct: $state_repro_ok {
    $id: 2;
    $name: "REPRO_OK";
}

$struct: $state_repro_mismatch {
    $id: 3;
    $name: "REPRO_MISMATCH";
    $first_diff_offset: uint64;
}

$stmac: ($name <- "repro_gate_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_repro_build;

    $transition: ($from <- &$state_repro_build, $to <- &$state_repro_compare, $guard <- (stage3_done == true)){
        $current_state <- &$state_repro_compare;
    }
    $transition: ($from <- &$state_repro_compare, $to <- &$state_repro_ok, $guard <- (digests_equal == true)){
        $current_state <- &$state_repro_ok;
    }
    $transition: ($from <- &$state_repro_compare, $to <- &$state_repro_mismatch, $guard <- (digests_equal == false)){
        $current_state <- &$state_repro_mismatch;
    }
}

$test: "stage2_equals_stage3_bit_identity" {
    uint256 d2 = sha256_file("build/stage2/vetrac");
    uint256 d3 = sha256_file("build/stage3/vetrac");
    assert_exact(d2 == d3);
}
```

## 6. Performance, Platform & Benchmark Guidance

- **Throughput targets** (guidance, not guarantees): front-end >= 1 M lines/s/core; SSA construction and `-O2` mid-end >= 200 k lines/s/core on a 3 GHz x86-64 core.
- **Platform notes**: AArch64 hosts use `CNTVCT_EL0` for pass timing, x86-64 uses `RDTSC` with invariant-TSC check; Windows/macOS/Linux differ only in the linker driver and object format (PE/COFF, Mach-O, ELF).
- **Benchmark**: use `$bench` (see [`testing-and-benchmarking.md`](testing-and-benchmarking.md)) with `$measure: ["ipc","stall_cycles"]` around `vetrac build` of the self-hosting corpus; record per-pass time to detect superlinear passes.
- **Test guidance**: golden-file tests for every diagnostic (`--diag-format=json`), differential tests of Stage 1 vs Stage 2 output, and fuzzing of the lexer with `$fuzz`.

## 7. Cross-Links
[`interpreter-engine.md`](interpreter-engine.md) · [`debug-engine.md`](debug-engine.md) · [`execution-engine.md`](execution-engine.md) · [`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) · [`../vetra/vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md)
