# VETRA (`.vtra`) — CANONICAL LANGUAGE GRAMMAR, KEYWORDS & STATE MACHINES REFERENCE MANUAL

- **NOTE**: This reference manual represents the canonical specification for the foundational building blocks of Vetra, including buffer/register topologies, execution threading architectures, data types, the native keyword dictionary (104 base entries (the earlier 101 plus `$cslf`, `$fslf`, `$lambda`) plus the decorator, directive and console-I/O keyword families), escape sequences, all 11 computational state machine models, and the full operator matrix.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Special Phase-0 engine-only `__xxx__` identifiers (`12`/`28`/`60` char width law, closed registry, zero class/function exceptions) and class anti-dunder visibility markers (`$_` / `_$`) are defined in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: Semicolons (`;`) are optional at balanced end-of-line (`EOL`) across Compiler, Interpreter, and Debugger (though explicit `;` remains Vetra's best practice; [`constants,notations-and-operators.md`](constants,notations-and-operators.md)). Furthermore, with Phase-0 **`__par_dep__ <- "on"`** (default), 2 pseudo-parallel-concurrent $\Delta$-offset workers allow `$fn`/`$cls`/`$struct`/containers in any top-to-bottom source order (while keeping independent definitions at the top and dependent ones below remains best practice). Hardware/software/customizable interrupts (`intr`, `$@ InterruptHandler`, `$@ CustomInterrupt`, `InterruptDisableGuard`, `IsrErrorBridge`) are specified in [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: Execution classes in this manual: dispatch to `SISE`/`SIME`/`MISE`/`MIME`, `$spawn`/`~>`, `$await`, `$select`, `$chan` operations, `Deadline`/`CancelToken` operations and `$tc`-scheduled routines are `ASYNC`; ordinary arithmetic, branching, pattern matching and atomics are pure-local; the only `SYNC-GATE`s are the minimal Vetra-internal/backend gates (top-half ISR ack, atomic `__pipeline__` slot commit, TLB/page-table commit, capability/ECC trap, constant-time zeroization, strict durability fence).
- **NOTE**: `$vmem` has SIX canonical tiers (`$tier0_cache` .. `$tier5_storage`). The "five-tier" routine hierarchy of §2.1 (Tier 0..4) is a **concurrency-scale** hierarchy and is unrelated to memory tiers.

## Table of Contents
1. Buffers & Shift Register Topologies
2. Instructions & Threading Architectures (2.1 routine scales, 2.2 pipelining modes)
3. Comprehensive Data Types Taxonomy
4. The Canonical Native Keywords Dictionary (4.1 decorator / directive / I-O keyword families)
5. Native Escape Characters
6. The 11 Computational State-Machine Models
7. Constants & Notations
8. Conditional & Relational Operators
9. Bitwise, Rotate & Logical Operators
10. Mathematical & Accumulation Operators
11. Assignment & Dataflow Streaming Operators
12. Memory, Pointers & Buffer Relations
13. Multi-Scale Routines, Pipelined Execution & Worker Orchestration
14. Universal `$@` Decorator Attachment & Custom Decorator Keywords
15. Concurrency Memory Model, `$vmem` Coherence & Async Cancellation
16. Supplemental Reference (cross-language comparison, decorator edge cases)
17. Upstream Keyword & Lexical-Form Triage
18. Keyword Resolution, Shadowing & Context Rules

---

# 1. BUFFERS & SHIFT REGISTER TOPOLOGIES (Buffers-and-Registers)

Vetra provides direct hardware bindings for universal register arrays, serial/parallel pipelines, and bitwise shift/rotate register topologies:

| Identifier      | Configuration / Mode   | Primary Hardware Architecture & Description |
| :-------------- | :--------------------- | :------------------------------------------ |
| **`SISO`**      | Hardware Register Mode | Serial In Serial Out                        |
| **`SIPO`**      | Hardware Register Mode | Serial In Parallel Out                      |
| **`PIPO`**      | Hardware Register Mode | Parallel In Parallel Out                    |
| **`PISO`**      | Hardware Register Mode | Parallel In Serial Out                      |
| **`LILO`**      | Hardware Register Mode | Last In Last Out                            |
| **`LIFO`**      | Hardware Register Mode | Last In First Out                           |
| **`FIFO`**      | Hardware Register Mode | First In First Out                          |
| **`FILO`**      | Hardware Register Mode | First In Last Out                           |
| **`Universal`** | Hardware Register Mode | Universal Buffer/Register                   |
| **`LS`**        | Hardware Register Mode | Left Shift                                  |
| **`RS`**        | Hardware Register Mode | Right Shift                                 |
| **`LR`**        | Hardware Register Mode | Left Rotate                                 |
| **`RR`**        | Hardware Register Mode | Right Rotate                                |

### 1.1 Behavioural Semantics of the Topologies
| Mode | Insert | Remove | Typical realisation | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `SISO` | 1 bit per `clock` at the serial input | 1 bit per `clock` at the serial output, appearing after `N` clocks (`N` = register width) | `N` flip-flops chained | pure delay line; latency exactly `N` clocks |
| `SIPO` | serial, 1 bit/clock | all `N` bits at once after `N` clocks | shift register + output taps | serial-to-parallel deserialiser |
| `PIPO` | all `N` bits in one clock (load) | all `N` bits at once | `N` D-flip-flops with common load | plain register |
| `PISO` | parallel load, then serial shift | 1 bit/clock | register with load/shift mux | parallel-to-serial serialiser |
| `FIFO` / `LILO` | enqueue at tail | dequeue at head (oldest first) | ring buffer (head/tail indices, power-of-two capacity) | `LILO` is the same ordering with last-in-last-out naming |
| `LIFO` / `FILO` | push at top | pop at top (newest first) | contiguous stack with top index | `FILO` is the same ordering with first-in-last-out naming |
| `Universal` | selectable per operation: shift-left, shift-right, parallel load, hold | any | multiplexed register | mode chosen per `clock` through `LS`/`RS`/`LR`/`RR` or load |
| `LS` / `RS` | shift by `k`, zero-fill (logical) | n/a | `<&s` / `>&s` | `RS` of a signed value is logical unless cast; see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §4 |
| `LR` / `RR` | rotate by `k` modulo width | n/a | `<&r` / `>&r` | rotate counts are taken modulo the register width (no trap) |

Capacity rules: `$buf[FIFO:N]`/`$buf[LIFO:N]` capacity `N` is fixed at declaration; push on full and pop on empty are non-blocking and return an error (`ERR_*` of the owning library) rather than blocking an OS thread; blocking-looking variants are `ASYNC` (`await buf.push_wait(v)`), completing when space/data is available. Memory placement follows [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) (default `$vmem.$tier2_dram`; `$reg[...]` shift registers are `$tier0_cache`/register resident).

### Hardware Buffer & Shift Register Ingestion Example:

```vetra
# Allocating a 1024-byte FIFO ring buffer and Universal Shift Register
$buf[FIFO:1024]: $packet_fifo;
$reg[Universal:64]: $shift_reg;

$fn:"process_serial_stream"() -> void {
    # Left shift and right rotate operations
    $shift_reg <&s 4;   # Bitwise Left Shift by 4
    $shift_reg >&r 2;   # Bitwise Right Rotate by 2
}
```

---

# 2. INSTRUCTIONS & THREADING ARCHITECTURES (Instructions-and-Threading)

The compiler supports four distinct hardware instruction and execution topology models, abstracting CPU vector units, multi-core clusters, and GPU warps:

| Architecture | Full Expansion                          | Execution Characteristics                                               |
| :----------- | :-------------------------------------- | :---------------------------------------------------------------------- |
| **`SISE`**   | Single Instruction Single Execution     | Hardware execution mode mapped directly to CPU cores or GPU SIMD lanes. |
| **`SIME`**   | Single Instruction Multiple Execution   | Hardware execution mode mapped directly to CPU cores or GPU SIMD lanes. |
| **`MISE`**   | Multiple Instruction Single Execution   | Hardware execution mode mapped directly to CPU cores or GPU SIMD lanes. |
| **`MIME`**   | Multiple Instruction Multiple Execution | Hardware execution mode mapped directly to CPU cores or GPU SIMD lanes. |

### Architecture Dispatch Example:

```vetra fragment
# Dispatching parallel instruction execution
@execution_mode: MIME {
    $threads: 16;
    $fn:"parallel_compute"(i32[] data_chunk) -> void {
        # Executes multiple instructions across multiple execution threads concurrently
        data_chunk ++= 1;
    }
}
```

## 2.1 Five-Tier Multi-Scale Routine & Threading Hierarchy (H-T-W-R)

> **Clarification**: the five tiers below (Tier 0 `$pico_routine` .. Tier 4 `$hyperthread`/`$thread`) classify *concurrency scale*. They are not `$vmem` memory tiers; `$vmem` has six tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`). A routine's frame lives in `$tier2_dram` by default; `$micro_routine` frames up to 512 B and `$nano_routine` register state are `$tier0_cache`-resident.

Complementing the `SISE`, `SIME`, `MISE`, and `MIME` execution paradigms, Vetra defines a hardware-mapped five-tier concurrency hierarchy inspired by Go's M:N green scheduler and extended down to CPU execution ports and SIMD lanes:

|    Tier    | Keyword / Construct                   | Footprint                          | Context Switch                | Execution Scope                                             |
| :--------: | :------------------------------------ | :--------------------------------- | :---------------------------- | :---------------------------------------------------------- |
| **Tier 4** | **`$hyperthread` / `$thread`**        | Kernel TCB / SMT HW context        | `~1-2 us` OS / `0 cycles` SMT | Physical SMT siblings (`H`) and OS worker threads (`T`).    |
| **Tier 3** | **`$routine`** (Language Routine)     | `2 KB - 8 KB` growable stack       | `~30-80 ns`                   | Full M:N green threads managed by `$worker_pool` & `$tc`.   |
| **Tier 2** | **`$micro_routine` / `$mrtn`**        | `128 B - 512 B` `$struct` frame    | `~5-15 ns`                    | Stackless state-machine coroutines using 16-bit `$tny-ptr`. |
| **Tier 1** | **`$nano_routine` / `$nrtn`**         | `0 B` stack (GPR/SIMD registers)   | `1-3 clock cycles`            | Sub-microsecond compute quanta scheduled by `$tc` rings.    |
| **Tier 0** | **`$pico_routine` / `$warp_routine`** | Mask register (`k0-k7` / `P0-P15`) | `< 1 ns` (combinational)      | Predicated SIMD vector lanes & GPU SIMT lockstep warps.     |

## 2.2 Microprocessor-Style Pipelining Modes (`none`, `serial`, `parallel`)

- **Unpipelined (`$pipelining: none`)**: Instruction/routine `N+1` waits until `N` retires end-to-end; zero latch overhead, deterministic single-item latency.
- **Serial Pipelining (`$pipelining: serial`)**: Decomposes execution into `K` scalar in-order stages separated by clocked `$latch` buffers (`IF -> ID -> EX -> MEM -> WB`) with RAW **Data Forwarding (`$forward`)**, **Hazard Stalling (`$stall`)**, and **Pipeline Flushing (`$flush`)**.
- **Parallel Pipelining (`$pipelining: parallel`)**: Superscalar `W`-wide multi-issue lanes (`||>`) dispatching multiple independent routines per cycle into reservation stations, executing out-of-order across worker pools, and retiring in-order through a **Reorder Buffer (`$rob`)** for up to `W x K` bulk acceleration.

---

# 3. COMPREHENSIVE DATA TYPES TAXONOMY (dtype)

Vetra features an expansive, arbitrary-precision and hardware-aligned data type system:

| Data Type Family | Value / Range Specifier                                                                                                                                          | Semantic Description & Memory Layout                                                                     |
| :--------------- | :--------------------------------------------------------------------------------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------- |
| Data Type        | `int4, int8, int16, int32/int, int64/long, int128, int256, int512, int1k, int2k, int4k, int8k, ...`                                                              | Signed integer data types of varying bit widths                                                          |
| Data Type        | `uint4, uint8, uint16, uint32/uint, uint64/ulong, uint128, uint256, uint512, uint1k, uint2k, uint4k, uint8k, uint16k, ....`                                      | Unsigned integer data types of varying bit widths                                                        |
| Data Type        | `float4-2e1m, float8-3e4m, float8-4e3m, float16, float32/float, float64/double, float128, float256, float512, float1k, float2k, float4k, float8k, float16k, ...` | Floating point data types of varying bit widths including custom exponent-mantissa splits                |
| Data Type        | `char8/utf-8, char16/utf-16, char32/utf-32`                                                                                                                      | Character and UTF encoding data types                                                                    |
| Data Type        | `str`                                                                                                                                                            | String data type                                                                                         |
| Data Type        | `cmplx-int8, cmplx-int16, ...., cmplx-uint8, cmplx-uint16, ...., cmplx-float8, cmplx-float16, ....`                                                              | Complex number data types based on underlying integer, unsigned integer, or float types                  |
| Data Type        | `pu`                                                                                                                                                             | to define processing unit attributes like type, cores, threads, and handles (e.g., cpu, gpu, vcpu, vgpu) |
| Data Type        | `mem`                                                                                                                                                            | to define memory unit attributes like type and size (e.g., cpu, gpu, vcpu, vgpu)                         |
| Data Type        | `store`                                                                                                                                                          | to define storage unit attributes like type, level, and size                                             |

### Data Type Usage Example:

```vetra
# Standard and arbitrary-width integer and float declarations
$var: int256 $large_int <- 0x1FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
$var: float16 $half_float <- 1.5;
$var: float8-3e4m $micro_fp <- 0.75;
$var: cmplx-float32 $impedance <- 10.5 + 4.2j;
$var: str $greeting <- "Registrar Native Node";

# Hardware processing & memory unit declarations
$pu: $core_cpu <- pu(type: "cpu", cores: 32, threads: 64);
$mem: $vmem_pool <- mem(type: "unified_vmem", size: 64GB);
$store: $nvme_tier <- store(type: "direct_nvme", level: 5, size: 2TB);
```

---

# 4. THE CANONICAL NATIVE KEYWORDS DICTIONARY (keywords)

The core language grammar is driven by an authoritative set of native keywords (104 base entries below, including `$cslf`, `$fslf`, `$lambda`: the control/low-level/memory/concurrency core, the parametric `$p*` ML containers, plus tensor & linear algebra keywords `$matmul`, `$elemul`, `$tprod`, `$dotprod`, `$eigval`, `$eigvec`, `$diagconv`, `$einsum`, and containers `$vec`, `$mat`, `$tensor`; the earlier "89" / "78" counts in drafts were stale and are superseded). Resolution, shadowing and context rules are in §18; the triage of every upstream reserved word (C23, C++23, Java 21, Python 3.13, Rust 2024) is in §17:

- **Return / yield keywords (normative)**: the only return keyword is `$ret`; the only generator-yield keyword is `$yld`; the cooperative-scheduler yield is `$yield`. `$ret` and `$yld` are *sigil-only* keywords: unlike the dual `$kw` / `kw` rows below, the bare spellings `ret`, `yld` and `yield` are **not** reserved and may be used as ordinary identifiers (variables, fields, function names). A bare `ret x;` / `yld x;` / `yield x;` *statement* is diagnosed as `E0811` (`E_LEGACY_RETURN_YIELD_KEYWORD`) with a fix-it to `$ret` / `$yld`. The `$return:` spelling is likewise undefined and diagnosed with the same code.

| Keyword Identifier                       | Functional Category | Semantic Description & Compiler Operation                                                                                                                                                                                                                                                                                                                          |
| :--------------------------------------- | :------------------ | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **`$trigger`** / **`trigger`**           | Native Keyword      | triggers counter or buffers or registers or state-machines... so on to set/reset/next-state/prev-state/hlt... for multiple ops on sync/async                                                                                                                                                                                                                       |
| **`$clock`** / **`clock`**               | Native Keyword      | triggers counter or buffers or registers or state-machines... so on to set/reset/next-state/prev-state/hlt... for multiple ops only sync                                                                                                                                                                                                                           |
| **`$loop`** / **`loop`**                 | Native Keyword      | calls/execute set of instructions/commands repeatedly                                                                                                                                                                                                                                                                                                              |
| **`$for`** / **`for`**                   | Native Keyword      | similar to loop but takes start index, end index, increment/decrement value                                                                                                                                                                                                                                                                                        |
| **`$while`** / **`while`**               | Native Keyword      | similar to loop but stops after a condition                                                                                                                                                                                                                                                                                                                        |
| **`$do`** / **`do`**                     | Native Keyword      | works in conjunction with `while` which encloses set of instructions/commands to work on after `while` loop is ended                                                                                                                                                                                                                                               |
| **`$if`** / **`if`**                     | Native Keyword      | conditional branching statement to execute set of instructions if condition satisfies                                                                                                                                                                                                                                                                              |
| **`$else`** / **`else`**                 | Native Keyword      | conditional branching statement to execute set of instructions if condition does not satisfy                                                                                                                                                                                                                                                                       |
| **`$switch`** / **`switch`**             | Native Keyword      | multiple branching conditional statement which runs either of conditional branch's instructions                                                                                                                                                                                                                                                                    |
| **`$case`** / **`case`**                 | Native Keyword      | this should be used in conjunction with `switch` statement the `case` will be followed by an value or character or string or enum                                                                                                                                                                                                                                  |
| **`$cmp`** / **`cmp`**                   | Native Keyword      | this compares two values or two buffers or two strings or two arrays. returns 1 if first is bigger, -1 if first is smaller, 0 if both are equal                                                                                                                                                                                                                    |
| **`$jmp`** / **`jmp`**                   | Native Keyword      | unconditional jump statement. can be used to make loops                                                                                                                                                                                                                                                                                                            |
| **`$jz`** / **`jz`**                     | Native Keyword      | jump if zero. conditional jump that branches to a target address if the zero flag is set (e.g., previous cmp result was equal)                                                                                                                                                                                                                                     |
| **`$jnz`** / **`jnz`**                   | Native Keyword      | jump if not zero. conditional jump that branches if the zero flag is clear                                                                                                                                                                                                                                                                                         |
| **`$jc`** / **`jc`**                     | Native Keyword      | jump if carry. conditional jump that branches if the carry flag is set (indicates unsigned overflow)                                                                                                                                                                                                                                                               |
| **`$jnc`** / **`jnc`**                   | Native Keyword      | jump if not carry. conditional jump that branches if the carry flag is clear                                                                                                                                                                                                                                                                                       |
| **`$jp`** / **`jp`**                     | Native Keyword      | jump if positive. conditional jump that branches if the sign flag is positive                                                                                                                                                                                                                                                                                      |
| **`$jn`** / **`jn`**                     | Native Keyword      | jump if negative. conditional jump that branches if the sign flag is negative                                                                                                                                                                                                                                                                                      |
| **`$jpe`** / **`jpe`**                   | Native Keyword      | jump if parity even. conditional jump that branches if the parity flag indicates an even number of set bits                                                                                                                                                                                                                                                        |
| **`$jpo`** / **`jpo`**                   | Native Keyword      | jump if parity odd. conditional jump that branches if the parity flag indicates an odd number of set bits                                                                                                                                                                                                                                                          |
| **`$call`** / **`call`**                 | Native Keyword      | pushes the current execution address onto the stack and jumps to a specified subroutine or function address                                                                                                                                                                                                                                                        |
| **`$ret`** | Native Keyword | canonical return keyword (replaces the former bare `ret`): returns from the current `$fn`/`$mtd`/routine to its caller, optionally with a value (`$ret v;`, `$ret (a, b);`); in low-level `call`/`label` code it pops the return address from the stack and resumes the caller. Bare `ret` is NOT a keyword (ordinary identifier; used as a statement it is `E0811`). The long form `$return:` is not defined and is rejected |
| **`$yld`** | Native Keyword | canonical generator-yield keyword (Python `yield` semantics): suspends a generator/iterator `$fn`, hands one value to the consumer and is resumable at the next pull (`$yld v;`). Bare `yld` and Python-style `yield` are NOT keywords (ordinary identifiers; as statements they are `E0811`). Different from `$yield` |
| **`$yield`** | Native Keyword | cooperative scheduler yield: suspends the current `$routine` (stack swap) or `$micro_routine` (`$state_pc` save) back to the scheduler runqueue; carries no value and does not make a function a generator. Different from `$yld` |
| **`$hlt`** / **`hlt`**                   | Native Keyword      | halts execution and puts the processor or hardware state-machine into an idle/wait state until the next interrupt                                                                                                                                                                                                                                                  |
| **`$goto`** / **`goto`**                 | Native Keyword      | high-level unconditional branch to a specific named label within the code                                                                                                                                                                                                                                                                                          |
| **`$label`** / **`label`**               | Native Keyword      | creates a named marker in the code that serves as a destination address for goto or branch instructions                                                                                                                                                                                                                                                            |
| **`$from`** / **`from`**                 | Native Keyword      | used in iteration ranges or data routing to specify the starting point or source address                                                                                                                                                                                                                                                                           |
| **`$to`** / **`to`**                     | Native Keyword      | used in iteration ranges or data routing to specify the ending point or destination address                                                                                                                                                                                                                                                                        |
| **`$try`** / **`try`**                   | Native Keyword      | defines a protected block of code to execute while monitoring for software exceptions or hardware faults                                                                                                                                                                                                                                                           |
| **`$catch`** / **`catch`**               | Native Keyword      | defines the fallback block of code that executes if a trap or exception is triggered inside the preceding try block                                                                                                                                                                                                                                                |
| **`$intr`** / **`intr`**                 | Native Keyword      | triggers a software interrupt or defines the entry point for a hardware Interrupt Service Routine (ISR)                                                                                                                                                                                                                                                            |
| **`$alloc`** / **`alloc`**               | Native Keyword      | general keyword to allocate a block of memory dynamically from the heap                                                                                                                                                                                                                                                                                            |
| **`$dealloc`** / **`dealloc`**           | Native Keyword      | frees a previously allocated block of standard dynamic memory back to the heap                                                                                                                                                                                                                                                                                     |
| **`$malloc`** / **`malloc`**             | Native Keyword      | allocates a specified amount of uninitialized dynamic memory                                                                                                                                                                                                                                                                                                       |
| **`$calloc`** / **`calloc`**             | Native Keyword      | allocates a block of dynamic memory for an array and initializes all its bits to zero                                                                                                                                                                                                                                                                              |
| **`$valloc`** / **`valloc`**             | Native Keyword      | allocates a block of virtual memory that is strictly aligned to the hardware memory page boundary                                                                                                                                                                                                                                                                  |
| **`$vdealloc`** / **`vdealloc`**         | Native Keyword      | frees a previously allocated block of page-aligned virtual memory                                                                                                                                                                                                                                                                                                  |
| **`$vcalloc`** / **`vcalloc`**           | Native Keyword      | allocates a page-aligned block of virtual memory and initializes it to zero                                                                                                                                                                                                                                                                                        |
| **`$vmalloc`** / **`vmalloc`**           | Native Keyword      | allocates virtual memory that is contiguous in address space but may be fragmented in underlying physical RAM                                                                                                                                                                                                                                                      |
| **`$page`** / **`page`**                 | Native Keyword      | defines, allocates, or manipulates a standard physical memory page block within the MMU                                                                                                                                                                                                                                                                            |
| **`$vpage`** / **`vpage`**               | Native Keyword      | defines, allocates, or manipulates a virtual memory page mapping table entry                                                                                                                                                                                                                                                                                       |
| **`$tny-ptr`** / **`tny-ptr`**           | Native Keyword      | defines a highly constrained, memory-efficient tiny pointer (e.g., 8-bit or 16-bit) optimized for microcontrollers or embedded bounds                                                                                                                                                                                                                              |
| **`$en`** / **`en`**                     | Native Keyword      | enables a specified hardware peripheral, global interrupt line, state machine, or memory feature                                                                                                                                                                                                                                                                   |
| **`$dis-en`** / **`dis-en`**             | Native Keyword      | disables a specified hardware peripheral, global interrupt line, state machine, or memory feature                                                                                                                                                                                                                                                                  |
| **`$namespace`** / **`namespace`**       | Native Keyword      | variables can be overloaded across various namespaces                                                                                                                                                                                                                                                                                                              |
| **`$except`** / **`except`**             | Native Keyword      | to define the exceptions                                                                                                                                                                                                                                                                                                                                           |
| **`$error`** / **`error`**               | Native Keyword      | to define the errors                                                                                                                                                                                                                                                                                                                                               |
| **`$fn`** / **`fn`**                     | Native Keyword      | to define the functions or call routines                                                                                                                                                                                                                                                                                                                           |
| **`$routine`** / **`routine`**           | Native Keyword      | functions but can be on micro or even on nano level instructions                                                                                                                                                                                                                                                                                                   |
| **`$threads`** / **`threads`**           | Native Keyword      | to define for concurrency                                                                                                                                                                                                                                                                                                                                          |
| **`$cls`** / **`cls`**                   | Native Keyword      | to define class or for object oriented programming                                                                                                                                                                                                                                                                                                                 |
| **`$method`** / **`method`**             | Native Keyword      | to define class function can be defined inside class or outside of class for a given class instance.                                                                                                                                                                                                                                                               |
| **`$build`** / **`build`**               | Native Keyword      | builtin to convert anything to an generalized class or function or enum,...                                                                                                                                                                                                                                                                                        |
| **`$attr`** / **`attr`**                 | Native Keyword      | to define class variables or constants can be defined inside class or outside of class for a given class instance.                                                                                                                                                                                                                                                 |
| **`$cslf`** / **`cslf`** | Native Keyword | class self (R3-1): the implicit instance reference inside a non-static method body (the role of Python `self`); the single spelling of the instance reference (the former `$ins` was removed and is rejected by the lexer with `E0815`); never written as a parameter; in a return-type position `-> $cslf` returns the instance by value and `-> &$cslf` returns a reference to the same instance (in-place chaining), see Section 4.5.1 (R3-RECV-03); defined in `struct,classes-and-functions.md` Section 4.5 |
| **`$fslf`** / **`fslf`** | Native Keyword | function self (R3-1): the original function's value inside an `@fn` modification body (`struct,classes-and-functions.md` Section 3.2) |
| **`$iht`** / **`iht`** | Native Keyword (inheritance, add-only R3-INH) | inheritance selection inside `if $pcls` / `if $chcls`: `$iht:$mtd{...}`, `$iht:$attr{...}`, `$iht::$all`, `$iht{...}`. A row `member -> $depth <- n, $degrade <- "..", $reach <- "..", $state <- "..", $share <- "..", $dispatch <- ".."` sets the member's reach and state per level; a child may only narrow (widening is `ERR_OOP_022`). Sigils win: `$_m` is never inheritable (`E0809`), `m_$` is never object-callable (`E0810`). `struct,classes-and-functions.md` Sections 4.1, 4.1.1; definitive in [`inheritance-and-composition.md`](inheritance-and-composition.md) Section 2 |
| **`$idep`** / **`idep`** | Native Keyword (inheritance budget, add-only R3-INH) | depth budget of a hierarchy, written inside `if $pcls`/`if $chcls`: `$idep:set <- n` (deepest absolute level that participates, default `7`), `$idep:max <- n` (hard build ceiling `0..7`), `$idep:mode <- "refuse" \| "seal" \| "flatten"` (boundary policy), `$idep:unbounded;` (explicit, lint-warned unbounded reach). `ERR_OOP_026` past the ceiling; levels `L0..L7`; `inheritance-and-composition.md` Section 3 |
| **`$degrade`** | Native Keyword (member parameter, add-only R3-INH) | state of an inherited `$attr`/`$mtd` at the first level past its `$depth`: `"drop"` (default; absent, `ERR_OOP_023`), `"seal"` (present, not overridable, `ERR_OOP_025`), `"const"` (read-only), `"flatten"` (demoted to a composition member plus free function, `ERR_OOP_027`); `inheritance-and-composition.md` Sections 2.3, 4.3 |
| **`$reach`** | Native Keyword (attribute parameter, add-only R3-INH) | inherited write rights of a `$attr`: `"rw"`, `"r"`, `"init"` (writable only in the declaring `$init`), `"none"`; granted by the ladder and only narrowed by a child; a write above the rung is `ERR_OOP_024`; `inheritance-and-composition.md` Sections 2.3, 4.2 |
| **`$state`** (as a descriptor parameter) | Native Keyword (attribute parameter, add-only R3-INH) | mutability discipline of a `$attr`: `"$ro"` (immutable after construction), `"$frozen"` (deeply immutable shared), `"$own"` (owned/movable, `E0382` after move), `"$vcell"` (explicit atomic/locked interior mutability). Not the `$struct: $state_*` state-machine invariant of `struct,classes-and-functions.md` Section 27; `inheritance-and-composition.md` Section 2.4 |
| **`$share`** | Native Keyword (attribute parameter, add-only R3-INH) | `"copy"` (default, per-instance state) or `"ref"` (explicit sharing through `$arc` / `Shared[T]` / `$frozen`); silent aliasing across levels does not exist; `ERR_OOP_028` on a contradiction; `inheritance-and-composition.md` Section 2.4 |
| **`$dispatch`** | Native Keyword (method parameter, add-only R3-INH) | per-method dispatch of a `$mtd`: `"static"` (default; no vtable slot, inlinable), `"virtual"` (vtable slot, devirtualisable), `"dyn"` (object-safe `$trait` fat pointer, otherwise `ERR_OOP_029`); `inheritance-and-composition.md` Section 2.5 |
| **`$compose`** / **`$delegate`** | Native Keyword (composition, add-only R3-INH) | `$compose: [DataStruct, ...]` embeds the listed `$struct` values as attributes named by the `snake_case` of the type (or `DataStruct <- "alias"`) and promotes their `$pub` fields and `$impl` methods into the class name space (no subtype relation); `$delegate: member -> $mtd: "a", "b"` generates static forwarders for a subset. Both are composition forms with no inheritance; `inheritance-and-composition.md` Sections 5.1, 5.2 |
| **`$fw`** / **`fw`** | Native Keyword | forward-pass special method of machine-learning / deep-learning model classes and `$pl`/`$ppl` pipelines (`$mtd: $fw(args) -> R`); instantiating the class passes class args to `$init`, calling the object `obj(x)` triggers `$fw` with no dot operator (the role of PyTorch `forward`/`__call__`); normative definition in [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) Section 3.2 |
| **`$eval`** / **`.eval()`** | Native Keyword (std ml-dl) | evaluation/inference mode switch of classes, functions, `$pl`/`$ppl` pipelines, containers and types of the ml-dl library (freezes `$param`/`$pbuf`/... state for evaluation, like PyTorch `.eval()`; counterpart `train()`); unrelated to compile-time `$cmplreval` and interpreter `$inptreval`; see [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) Section 3.3 |
| **`$lambda`** / **`lambda`** | Native Keyword | anonymous function literal `$lambda{$name}(*args, **kwargs)?: body` (R3-4): optional name, optional parameter list, single-line body without braces (statements separated by `;`); if it needs braces define a `$fn` and bind it; `struct,classes-and-functions.md` Section 30.1 |
| **`$callable`** | Native Keyword (type word, add-only 2026-11-20) | first-class value-producing call target: a function, class method, lambda, FSM/pipeline/process output or routine, never an object, FSM, struct or plain variable; `$callable f`, `$callable[(float64) -> float64] f`, `Container[$callable]`; `struct,classes-and-functions.md` Section 30.3 |
| **`$obj`** (`$obj::"name"`, `$obj name`) | Native Keyword (add-only 2026-11-20) | first-class reference to an existing object, usable as argument, result, field, container element, pipeline stage input, `$stmac` state or event payload; both spellings are the same construct; Section 30.4 |
| **`$ins`** (`$ins::"name"`, `$ins name`) | Native Keyword (add-only 2026-11-20) | first-class reference to the class itself as a value (constant class descriptor): instantiate, static member read, subclass check, trait selection; names resolve at build time against the closed class table; Section 30.4 |
| **`$idx`** | Native Keyword (index word, add-only 2026-11-21) | the index word of `$par_for` and the named index argument of `pack.pop($idx:n)`, which removes element `n` of a compile-time parameter pack (`n` an integer literal; `struct,classes-and-functions.md` Section 30.7.4); the pack forms `$var *name`, `$callable *name`, `$var **name`, the splat call `f(*ag, **kag)` and the lockstep `for ({a, b} <- {*p, *q})` are in Section 30.7 | `$par_for ($idx in 0..n)`, `func.pop($idx:0)` |
| **`$async`** / **`async`**               | Native Keyword      | to define for asynchronous callbacks and returns and communication for any given function or class                                                                                                                                                                                                                                                                 |
| **`$static`** / **`static`**             | Native Keyword      | depends on context a static method inside class means it doesnot depend on class and can be called directly without instantiating class object and same goes for static attribute. if static is defined before a variable then it is immutable.                                                                                                                    |
| **`$typeid`** / **`typeid`**             | Native Keyword      | Run-Time Type Information (RTTI) operator returning `&TypeInfo` from `.rodata` or polymorphic `vtable[-1]` (whereas C forgets types post-compile); raises `BadTypeId` on null polymorphic dereference                                                                                                                                                              |
| **`$void`** / **`void`**                 | Native Keyword      | depends on context for functions and methods it defines void return type, for pointers it defines null pointer                                                                                                                                                                                                                                                     |
| **`$struct`** / **`struct`**             | Native Keyword      | to define a structured memory layout or record containing grouped variables of mixed data types                                                                                                                                                                                                                                                                    |
| **`$enum`** / **`enum`**                 | Native Keyword      | to define an enumeration of named constant values                                                                                                                                                                                                                                                                                                                  |
| **`$list`** / **`list`**                 | Native Keyword      | to define a dynamic array or ordered, mutable collection of elements                                                                                                                                                                                                                                                                                               |
| **`$tuple`** / **`tuple`**               | Native Keyword      | to define an immutable, ordered collection of elements                                                                                                                                                                                                                                                                                                             |
| **`$set`** / **`set`**                   | Native Keyword      | to define an unordered collection of unique elements                                                                                                                                                                                                                                                                                                               |
| **`$dict`** / **`dict`**                 | Native Keyword      | to define a key-value mapping or dictionary data structure                                                                                                                                                                                                                                                                                                         |
| **`$linked_list`** / **`linked_list`**   | Native Keyword      | to define a sequence of dynamically allocated data nodes connected via pointers                                                                                                                                                                                                                                                                                    |
| **`$queue`** / **`queue`**               | Native Keyword      | to define a standard First-In-First-Out (FIFO) collection for sequential data processing                                                                                                                                                                                                                                                                           |
| **`$hash_table`** / **`hash_table`**     | Native Keyword      | to define a hash map structure for fast key-based memory lookups and storage                                                                                                                                                                                                                                                                                       |
| **`$statemachine`** / **`statemachine`** | Native Keyword      | to define a state-machine which transitions the state on clock/trigger and each state is an struct/class                                                                                                                                                                                                                                                           |
| **`$assign`** / **`assign`**             | Native Keyword      | to assign init values to code/function/class/struct/enum/... so on                                                                                                                                                                                                                                                                                                 |
| **`$counter`** / **`counter`**           | Native Keyword      | acts as timer and control circuit. changes state on trigger/clock. used for multi-instruction/multi-function/multi-system synchronization                                                                                                                                                                                                                          |
| **`$await`** / **`await`**               | Native Keyword      | waits until an async acknowledgement or value is being returned for instructions to be executed and waits until it is received                                                                                                                                                                                                                                     |
| **`$ack`** / **`ack`**                   | Native Keyword      | acknowledge signal or command used for sync/async instructions                                                                                                                                                                                                                                                                                                     |
| **`$count`** / **`count`**               | Native Keyword      | to number of values or count of values                                                                                                                                                                                                                                                                                                                             |
| **`$gc`** / **`gc`**                     | Native Keyword      | the garbage collector                                                                                                                                                                                                                                                                                                                                              |
| **`$dfrag`** / **`dfrag`**               | Native Keyword      | start memory defragmentation engine                                                                                                                                                                                                                                                                                                                                |
| **`$process`** / **`process`**           | Native Keyword      | start a process                                                                                                                                                                                                                                                                                                                                                    |
| **`$start`** / **`start`**               | Native Keyword      | to start an issue                                                                                                                                                                                                                                                                                                                                                  |
| **`$pause`** / **`pause`**               | Native Keyword      | to pause an issue                                                                                                                                                                                                                                                                                                                                                  |
| **`$restart`** / **`restart`**           | Native Keyword      | to restart an issue                                                                                                                                                                                                                                                                                                                                                |
| **`$param`** / **`param`**               | Native Keyword      | declares a learnable differentiable parameter container (`PARAM[...]`, PyTorch `nn.Parameter` / TF `tf.Variable(trainable=true)`); auto-registers for `.backward()` and optimizer updation                                                                                                                                                                         |
| **`$pbuf`** / **`pbuf`**                 | Native Keyword      | declares a persistent/non-persistent parametric buffer container (`PBUF[...]`, PyTorch `nn.Buffer` / TF `tf.Variable(trainable=false)` for BatchNorm stats, masks, EMA weights)                                                                                                                                                                                    |
| **`$preg`** / **`preg`**                 | Native Keyword      | declares a hardware-bound parametric SRAM register (`PREG[...]`, backing `GradientTape` intermediates, `save_for_backward`, `.grad` slots, FP32 AMP master weights, and optimizer moments)                                                                                                                                                                         |
| **`$plist`** / **`plist`**               | Native Keyword      | declares an ordered trackable parametric container (`PLIST[...]`, PyTorch `nn.ParameterList`/`ModuleList`, TF Trackable `ListWrapper`) preserving child leaf discovery                                                                                                                                                                                             |
| **`$pdict`** / **`pdict`**               | Native Keyword      | declares a keyed trackable parametric container (`PDICT[K,V]`, PyTorch `nn.ParameterDict`/`ModuleDict`, optimizer `param_groups`, TF `_DictWrapper`)                                                                                                                                                                                                               |
| **`$pshard`** / **`pshard`**             | Native Keyword      | declares a distributed/sharded parametric container (`PSHARD[...]`, PyTorch `DTensor`/`FSDP FlatParameter`, TF `MirroredVariable`/`ShardedVariable`)                                                                                                                                                                                                               |
| **`$pslice`** / **`pslice`**             | Native Keyword      | declares a sparse indexed-slice parametric container (`PSLICE[...]`, TF `tf.IndexedSlices`, PyTorch sparse embedding gradients/updates)                                                                                                                                                                                                                            |
| **`$parray`** / **`parray`**             | Native Keyword      | declares a differentiable loop-unroll sequence array container (`PARRAY[...]`, TF `tf.TensorArray`, PyTorch compiled scan staging)                                                                                                                                                                                                                                 |
| **`$ppl`** / **`$parampipeline`**        | Native Keyword      | declares a differentiable neural pipeline container (`PARAMPPL[...]`) for LLMs, Transformers, and MoE models; forces all non-parametric containers inside `$ppl` to `$static` (`ERR_PPL_NON_STATIC_CONTAINER` if mutated) so zero gradients cut off, while gradients for updation remain exclusive to the 9 `$p*` containers (`ERR_NON_PARAMETRIC_GRAD_CONTAINER`) |
| **`$matmul`** / **`matmul`**             | Native Keyword      | matrix multiplication on 2D matrices and batched trailing 2 dimensions of $N$-D tensors (symbol alias: `@`)                                                                                                                                                                                                                                                         |
| **`$elemul`** / **`elemul`**             | Native Keyword      | elementwise matrix/tensor multiplication with multi-dimensional broadcasting (symbol aliases: `@*`, `*`)                                                                                                                                                                                                                                                     |
| **`$tprod`** / **`$tensorproduct`**      | Native Keyword      | tensor product / Kronecker outer product expanding tensor rank to $\operatorname{rank}(A) + \operatorname{rank}(B)$ (symbol alias: `@@`)                                                                                                                                                                                                                              |
| **`$dotprod`** / **`$dotproduct`**        | Native Keyword      | vector dot product, matrix Frobenius inner product, and tensor contraction (symbol alias: `*@`)                                                                                                                                                                                                                                                                      |
| **`$eigval`** / **`eigval`**             | Native Keyword      | intrinsic eigenvalue solver for square matrices and trailing matrix blocks                                                                                                                                                                                                                                                                                           |
| **`$eigvec`** / **`eigvec`**             | Native Keyword      | intrinsic eigenvector modal matrix solver for square matrices and trailing matrix blocks                                                                                                                                                                                                                                                                             |
| **`$diagconv`** / **`diagconv`**         | Native Keyword      | zero-memory virtual diagonal tensor conversion ($n$-D to $(n+k)$-D) via Tensor Engine virtual strided view mapping ($\Delta \text{Bytes} = 0$)                                                                                                                                                                                                                      |
| **`$einsum`** / **`einsum`**             | Native Keyword      | Einstein summation convention over multi-tensor equations parsed via the native Regex Parser Engine and compiled into optimal contraction trees                                                                                                                                                                                                                     |
| **`$vec`** / **`vec`**                   | Native Keyword      | rank-1 algebraic vector container (`$vec[T, N]` / `$vec[T]`) supporting SIMD alignment, geometric dot/cross products (`*@`, `%*`), Hadamard scaling (`@*`), and prefix scans (`containers-vector,matrix,tensor-and-polynomials.md`)                                                                                                                            |
| **`$mat`** / **`mat`**                   | Native Keyword      | rank-2 algebraic matrix container (`$mat[T, R, C]` / `$mat[T]`) supporting strided layouts, matrix multiplication (`@`), Hadamard (`@*`), Frobenius inner (`*@`), decompositions, eigensolvers, and matrix calculus                                                                                                                                               |
| **`$tensor`** / **`tensor`**             | Native Keyword      | rank-$N$ generalized multidimensional tensor container (`$tensor[T, [Dims...]]` / `$tensor[T, Rank]`) supporting zero-copy strided views, batch `@`, broadcasting `@*`, outer `@@`, contraction `*@`, zero-memory diagonal `$diagconv`, and `$einsum`                                                                                                          |

### Concrete Keyword Ingestion Examples:

> **v2 layout pointer:** the canonical `$stmac: "<Name>" { ... }` block (twelve components, trackers, execution order) is defined in [`state-machine-v2-format.md`](state-machine-v2-format.md); the `$stmac` example in this block predates it.

```vetra eol
# Control Flow & Branching (if, else, switch, case, loop, while, for)
$fn:"demo_control_flow"(i32 val) -> void {
    if (val > 10) {
        switch (val) {
            case 11: { $ret; }
            case 12: { $ret; }
        }
    } else {
        while (val < 10) {
            val ++;
        }
    }
}

# Low-level Assembly Branching & Comparison (cmp, jmp, jz, jnz, jc, call, $ret, hlt)
$fn:"demo_low_level"(i32 a, i32 b) -> void {
    cmp a, b;
    jz label_equal;
    jmp label_end;
label label_equal;
    hlt;
label label_end;
    $ret;
}

# Dynamic & Virtual Memory Management (alloc, dealloc, malloc, valloc, vcalloc, page, vpage)
$fn:"demo_memory"() -> void {
    $var: *void $raw_ptr <- malloc(4096);
    $var: *void $vpage_ptr <- valloc(65536);
    dealloc($raw_ptr);
    vdealloc($vpage_ptr);
}

# Concurrency & Asynchronous Tasks (async, await, threads, ack)
$async $fn:"fetch_remote_metric"() -> u64 {
    await $std::io::sleep(100);
    ack;
    $ret 42;
}

# State Machine & Synchronization (statemachine, trigger, clock, counter)
$struct: $state_ready { $id: 0; $name: "READY"; }
$struct: $state_active { $id: 1; $name: "ACTIVE"; }

$stmac: ($name <- "pulse_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ready;
    $transition: ($from <- &$state_ready, $to <- &$state_active, $guard <- (trigger == true)) {
        $current_state <- &$state_active;
    }
}

# Linear Algebra & Polynomial Containers ($vec, $mat, $tensor)
$var: v3 <- $vec[f64, 3][1.0, 2.0, 3.0]
$var: M3 <- $mat[f64, 3, 3]::eye()
$var: T4 <- $tensor[f32, [8, 3, 224, 224]]::zeros()
$var: v_res <- M3 @ v3
$var: v_dot <- v3 *@ v_res
```

## 4.1 Decorator, Directive & Console-I/O Keyword Families

These families extend the base dictionary above; their normative semantics live in the linked documents.

| Keyword(s) | Purpose |
| :--- | :--- |
| `$@` | Universal Decorator Attachment Operator (applies bottom-up onto functions, classes, structs, containers, state machines, pipelines, usage blocks) |
| `$dec` | Flat zero-closure custom decorator declaration keyword (`$std::decorators`) |
| `$before` / `$after` / `$around` | Flat callable/usage lifecycle hook phases inside `$dec` definitions |
| `$on_error` / `$finally` / `$proceed` | Flat error interception, cleanup, and wrapped-call proceed handle inside `$dec` |
| `$mix_fields` / `$mix_methods` | Struct field and class method mixin hooks for custom `$@` decorators |
| `$wrap_container` / `$on_push` / `$on_pop` | Container storage upgrade and element interception hooks for `$@` decorators |
| `$on_transition` / `$on_stage` | State-machine (`$stmac`) transition and pipeline (`$pl`) stage hooks for `$@` decorators |
| `$wrap` / `@preserve_meta` | Lower-level callable adapter method and automatic metadata preservation flag |
| **`$iffn`** / **`iffn`** (`$ifnfn`) | Conditional compile-time directive testing whether a function/routine symbol exists (C `#ifdef`-style, kind-aware) |
| **`$ifcls`** / **`ifcls`** (`$ifncls`) | Conditional compile-time directive testing whether a class/object (`$cls`/`$obj`) symbol exists |
| **`$ifstruct`** / **`ifstruct`** (`$ifnstruct`) | Conditional compile-time directive testing whether a `$struct` definition exists |
| **`$iftrait`** / **`iftrait`**, **`$ifenum`** / **`ifenum`**, **`$ifstmac`** / **`ifstmac`** | Conditional symbol-existence directives for `$trait`, `$enum`, and `$stmac` declarations |
| **`$ifvar`**, **`$ifconst`**, **`$ifstatic`**, **`$ifdec`**, **`$ifpl`**, **`$ifppl`**, **`$ifcl`**, **`$ifmod`**, **`$ifpkg`**, **`$ifns`** | Conditional symbol-existence directives for variables, constants, decorators, pipelines, rules, modules, packages, and namespaces (plus container guards `$ifbuf`/`$iftree`/`$ifgraph`/etc.) |
| **`$ifdef`** / **`ifdef`**, **`$ifndef`** / **`ifndef`**, **`$elif`** / **`elif`**, **`$else`** / **`else`**, **`$endif`** / **`endif`** | General C-parity conditional existence directives and block terminators closing `$if*` blocks |
| **`$print`** / **`$println`**, **`$eprint`** / **`$eprintln`**, **`$input`**, **`$flush`** | Unshadowable Python-style console I/O & flush convention intrinsics (`$default` aliases `print`/`println`/`eprint`/`eprintln`/`input`/`flush`; [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §10) |
| **`$printf`** / **`$fprintf`** / **`$sprintf`** / **`$snprintf`**, **`$scanf`** / **`$fscanf`** / **`$sscanf`**, **`$fflush`** | Unshadowable C-style formatted I/O & stream flush convention intrinsics (`$default` aliases `printf`/`fprintf`/`sprintf`/`snprintf`/`scanf`/`fscanf`/`sscanf`/`fflush`) |
| **`$stdin`**, **`$stdout`**, **`$stderr`** | Unshadowable canonical global console stream handles (`$default` aliases `stdin`/`stdout`/`stderr`) |

---

# 5. NATIVE ESCAPE CHARACTERS (escape-characters)

The Vetra lexer recognizes specific escape sequences for formatting, character control, and type coercion in literals:

| Escape Sequence | Semantic Token | Lexer Translation & Description |
| :-------------- | :------------- | :------------------------------ |
| `\\n`           | Token Escape   | new line                        |
| `\\S`           | Token Escape   | space-bar                       |
| `\\t`           | Token Escape   | tab                             |
| `\\d`           | Token Escape   | int dtype                       |
| `\\f`           | Token Escape   | float dtype                     |
| `\\c`           | Token Escape   | char dtype                      |
| `\\s`           | Token Escape   | string dtype                    |
| `\\u`           | Token Escape   | uint dtype                      |
| `\\j`           | Token Escape   | complex dtype                   |

The nine core escapes above are the lexer's **typed-interpolation** escapes; the full table of control/literal escapes (`\\\\`, `\\"`, `\\0`, `\\xNN`, ...), byte/C-string/raw-string literal rules and the Unicode scalar escape (PENDING `R2-A6-03`: `\\U{h...h}`, because `\\u` is the unsigned specifier) are normative in [`strings-and-encoding.md`](strings-and-encoding.md) §1. C `\\a \\b \\f \\v \\? \\ooo` octal escapes, Python `\\N{name}` and Java `\\uXXXX` pre-lexing translation are **not** provided (Java's unicode-escape pre-pass is deliberately absent: escapes are decoded after tokenisation, so they can never change token boundaries).

---

# 6. THE 11 COMPUTATIONAL STATE MACHINE MODELS (state-machines)

Vetra features built-in formal execution engines for 11 distinct mathematical and computational state machine models.

- **Strict Invariant**: In all models, **every individual state MUST strictly be defined as an individual `$struct`**.

| Model Identifier                                             | Mathematical Classification | Formal Definition & Behavioral Scope                                                                                                                              |
| :----------------------------------------------------------- | :-------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **`finite-state-machines`**                                  | Formal State Engine         | A mathematical model of computation consisting of a finite number of states, transitions, and actions, used to design sequential logic and control systems.       |
| **`finite-state-automaton`**                                 | Formal State Engine         | A theoretical formulation of a finite-state machine used in formal language theory to recognize patterns or accept/reject strings of symbols.                     |
| **`mealy-machine`**                                          | Formal State Engine         | A finite-state machine where the output is determined by both the current state and the current input.                                                            |
| **`moore-machine`**                                          | Formal State Engine         | A finite-state machine where the output is determined solely by the current state, regardless of the current input.                                               |
| **`markov-chain`**                                           | Formal State Engine         | A stochastic model describing a sequence of events where the probability of each event depends only on the state attained in the previous event.                  |
| **`regular-expressions`**                                    | Formal State Engine         | A sequence of characters specifying a search pattern, theoretically equivalent to finite-state automata in defining regular languages.                            |
| **`non-finite continuous linear state systems`**             | Formal State Engine         | Systems with an infinite, continuous state space governed by linear differential equations, common in signal processing and control theory.                       |
| **`non-finite continuous non-linear state systems`**         | Formal State Engine         | Systems with a continuous state space governed by non-linear dynamics, where the principle of superposition does not apply.                                       |
| **`continuously approximated non finite state systems`**     | Formal State Engine         | Complex infinite-state systems that are mathematically modeled using continuous approximations (like fluid limits) to simplify analysis.                          |
| **`local space-time approximated non finite state systems`** | Formal State Engine         | Infinite-state systems analyzed by breaking down continuous spatial and temporal dimensions into localized, manageable grids or finite elements.                  |
| **`non-linear chaotic state systems`**                       | Formal State Engine         | Deterministic non-linear systems highly sensitive to initial conditions, where tiny changes result in vastly different outcomes over time (the butterfly effect). |

### 6.1 Model Quick Map (execution class and typical use)
The authoritative per-model syntax, payload conventions and step operators are in [`state-machines.md`](state-machines.md) §1.6; the table below adds the execution view.

| # | Model | Step | Execution class | Typical use |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `finite-state-machines` | `clock` / `trigger` | pure-local; transition bodies may `$await` (then `ASYNC`) | protocol and lifecycle control |
| 2 | `finite-state-automaton` | `clock` per symbol | pure-local, `O(1)` per symbol | tokenizers, validators |
| 3 | `mealy-machine` | `clock` | pure-local | output-on-transition detectors |
| 4 | `moore-machine` | `clock` | pure-local | clock/pattern generators |
| 5 | `markov-chain` | `clock` | pure-local; draws from the deterministic seeded stream when `$deterministic` | stochastic simulation, MCMC kernels |
| 6 | `regular-expressions` | `clock` per char | pure-local | pattern matching engine (`$std::regex`) |
| 7-8 | continuous linear / non-linear | `clock` = one integration step | pure-local per step; bulk steps `SIME` | control systems, ODE solvers |
| 9-10 | continuously / space-time approximated | `clock` (bulk) | `SIME` kernel on `$tier1_vram`/`$tier2_dram` | fluid limits, FEM/FDM grids |
| 11 | non-linear chaotic | `clock` | pure-local; Lyapunov telemetry sampled asynchronously | divergence-controlled simulation |

Invariants common to all models: every state is its own `$struct: $state_*` (`E4001`); a `$stmac` may not mix Form E and Form G transition syntax (state-machines doc §1.6.1); `start`/`pause`/`restart`/`hlt`/`clock`/`trigger` are the only external controls; checkpointing a machine saves exactly the active state struct plus counters.

### State Machine Formal Implementations (With Individual State Structs):

```vetra
# 1. Finite State Machine (finite-state-machines)
$struct: $state_fsm_init { $id: 0; $name: "INIT"; }
$struct: $state_fsm_run  { $id: 1; $name: "RUNNING"; }
$struct: $state_fsm_stop { $id: 2; $name: "STOPPED"; }

$stmac: ($name <- "fsm_core"; $model <- "finite-state-machines") {
    $current_state: &$state_fsm_init;
    $transition: ($from <- &$state_fsm_init, $to <- &$state_fsm_run, $guard <- (start_sig == true)) {
        $current_state <- &$state_fsm_run;
    }
    $transition: ($from <- &$state_fsm_run, $to <- &$state_fsm_stop, $guard <- (stop_sig == true)) {
        $current_state <- &$state_fsm_stop;
    }
}

# 2. Mealy Machine (mealy-machine: output depends on state and input)
$struct: $state_mealy_a { $id: 0; $name: "STATE_A"; }
$struct: $state_mealy_b { $id: 1; $name: "STATE_B"; }

$stmac: ($name <- "mealy_detector"; $model <- "mealy-machine") {
    $current_state: &$state_mealy_a;
    $transition: ($from <- &$state_mealy_a, $to <- &$state_mealy_b, $guard <- (input_bit == 1)) {
        $current_state <- &$state_mealy_b;
        $output <- 1; # Mealy transition-bound output
    }
}

# 3. Moore Machine (moore-machine: output depends solely on current state)
$struct: $state_moore_low  { $id: 0; $name: "LOW";  $out: 0; }
$struct: $state_moore_high { $id: 1; $name: "HIGH"; $out: 1; }

$stmac: ($name <- "moore_generator"; $model <- "moore-machine") {
    $current_state: &$state_moore_low;
    $transition: ($from <- &$state_moore_low, $to <- &$state_moore_high, $guard <- (clock_tick == true)) {
        $current_state <- &$state_moore_high;
    }
}

# 4. Markov Chain (markov-chain: probabilistic transitions)
$struct: $state_mc_sunny  { $id: 0; $name: "SUNNY"; }
$struct: $state_mc_rainy  { $id: 1; $name: "RAINY"; }

$stmac: ($name <- "weather_markov"; $model <- "markov-chain") {
    $current_state: &$state_mc_sunny;
    $transition: ($from <- &$state_mc_sunny, $to <- &$state_mc_rainy, $prob <- 0.2) {
        $current_state <- &$state_mc_rainy;
    }
}
```

---

# 7. CONSTANTS & NOTATIONS (constants-and-notations)

Built-in mathematical and physical constants recognized by the compiler at compile-time:

| Notation | Mathematical Representation | Description      |
| :------- | :-------------------------- | :--------------- |
| `pi`     | Pre-defined Constant        | constant PI      |
| `e`      | Pre-defined Constant        | constant E       |
| `i or j` | Pre-defined Constant        | complex notation |

---

# 8. CONDITIONAL & RELATIONAL OPERATORS (conditional-operations)

Multi-tier relational comparison operators including similarity and exponential magnitude inequalities:

| Operator | Precedence Tier       | Semantic Meaning & Evaluation Logic |
| :------- | :-------------------- | :---------------------------------- |
| `==`     | Relational Evaluation | similar                             |
| `===`    | Relational Evaluation | exact                               |
| `>`      | Relational Evaluation | greater than                        |
| `>>`     | Relational Evaluation | way greater than                    |
| `>>>`    | Relational Evaluation | exponentially way greater than      |
| `<`      | Relational Evaluation | lesser than                         |
| `<<`     | Relational Evaluation | way lesser than                     |
| `<<<`    | Relational Evaluation | exponentially way lesser than       |
| `>=`     | Relational Evaluation | greater than or similar to          |
| `>==`    | Relational Evaluation | greater than or equal to            |
| `<=`     | Relational Evaluation | lesser than or similar to           |
| `<==`    | Relational Evaluation | lesser than or equal to             |

Precise thresholds (authoritative table: [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §3.2): `>>` means `a > 10*b`, `>>>` means `a > 1000*b` or `a >> e^b`, `<<` means `a < b/10`, `<<<` means `a < b/1000`; `>=`/`<=` combine the strict relation with the epsilon-similar `==`, while `>==`/`<==` combine it with bit-exact `===`. Relations are non-chainable (`a < b < c` is a type error), all operands must be `bool`-yielding in conditions, and `NaN` makes every ordered relation `false`. Execution class: pure-local.

---

# 9. BITWISE, ROTATE & LOGICAL OPERATORS (bit-operations)

Hardware bit-manipulation, vector array shifting, and circular rotation operations:

| Operator | Category             | Hardware CPU Instruction / Semantics        |
| :------- | :------------------- | :------------------------------------------ |
| `\|`     | Bitwise / Rotational | bitwise or                                  |
| `\|\|`   | Bitwise / Rotational | or                                          |
| `&`      | Bitwise / Rotational | bitwise and                                 |
| `&&`     | Bitwise / Rotational | and                                         |
| `^`      | Bitwise / Rotational | bitwise xor                                 |
| `^^`     | Bitwise / Rotational | xor                                         |
| `~`      | Bitwise / Rotational | bitwise not                                 |
| `!`      | Bitwise / Rotational | not                                         |
| `<&s`    | Bitwise / Rotational | bitwise left shift                          |
| `<<&s`   | Bitwise / Rotational | value left shift (inside buffer or array)   |
| `>&s`    | Bitwise / Rotational | bitwise right shift                         |
| `>>&s`   | Bitwise / Rotational | value right shift (inside buffer or array)  |
| `<&r`    | Bitwise / Rotational | bitwise left rotate                         |
| `<<&r`   | Bitwise / Rotational | value left rotate (inside buffer or array)  |
| `>&r`    | Bitwise / Rotational | bitwise right rotate                        |
| `>>&r`   | Bitwise / Rotational | value right rotate (inside buffer or array) |

Notes: `&&`/`||` short-circuit and require `bool`; `&`/`|`/`^` on `bool` do not short-circuit; a shift/rotate count `>=` the operand width traps in `$dev`/`$test` and is masked (hardware widths) or defined as `0` for shifts / `count mod W` for rotates (multi-limb widths) in `$release`; rotates by any count never trap (`rotl(x, n mod W)`); `<&s` / `>&s` and `<<&s` / `>>&s`, `<&r` / `>&r`, `<<&r` / `>>&r` distinguish scalar bit shifts from whole-element shifts inside a `$buf`/`$arr` (zero fill for shifts, wrap for rotates). Normative rules: [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §4.3.

---

# 10. MATHEMATICAL & ACCUMULATION OPERATORS (math-operations)

Arithmetic operations featuring cumulative summing, difference tracking, and hardware integer algorithms:

| Operator | Operation Class      | Description & Algorithmic Behavior |
| :------- | :------------------- | :--------------------------------- |
| `+`      | Arithmetic Operation | add                                |
| `++`     | Arithmetic Operation | increment/accumulation             |
| `+++`    | Arithmetic Operation | cumulative sum                     |
| `-`      | Arithmetic Operation | subtract                           |
| `--`     | Arithmetic Operation | decrement/accumulation             |
| `---`    | Arithmetic Operation | cumulative difference              |
| `*`      | Arithmetic Operation | product                            |
| `**`     | Arithmetic Operation | exponent                           |
| `/`      | Arithmetic Operation | division                           |
| `//`     | Arithmetic Operation | integer division                   |
| `*/`     | Arithmetic Operation | LCM                                |
| `/*`     | Arithmetic Operation | GCF                                |
| `%`      | Arithmetic Operation | remainder/modulus                  |

Notes: `//` is floor division (rounds toward negative infinity; `-7 // 2 == -4`), `%` is the remainder; the sign rule `a == (a // b) * b + a % b` (sign of the divisor) is the proposal `R2-A4-02` of the constants doc; `/*` is GCF and `*/` is LCM; `**` is right-associative; `+++`/`---` are prefix sum/difference over a container; `++`/`--` increment/decrement a scalar or accumulate. Integer overflow traps in `$dev` and wraps only through explicit `wrapping_*`/`checked_*`/`saturating_*` operations ([`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md)). Floating-point follows IEEE 754-2019 with `roundTiesToEven` unless a `$fenv` scope says otherwise. Precedence table: [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §14.1.

---

# 11. ASSIGNMENT & DATAFLOW STREAMING OPERATORS (assignment-operations)

Bi-directional assignment, group pipelining, and multi-tier collection streams:

| Operator  | Stream Direction | Assignment Cardinality & Semantics    |
| :-------- | :--------------- | :------------------------------------ |
| `<- or =` | Dataflow Routing | Left Single Assignment                |
| `<--`     | Dataflow Routing | Left Group Assignment                 |
| `<---`    | Dataflow Routing | Left Collection of Groups Assignment  |
| `->`      | Dataflow Routing | Right Single Assignment               |
| `-->`     | Dataflow Routing | Right Group Assignment                |
| `--->`    | Dataflow Routing | Right Collection of Groups Assignment |

Notes: `<-` and `=` are interchangeable single assignment (`a <- b` evaluates `b` once, then stores); `<--`/`-->` destructure a group (tuple/list/struct) positionally and require equal arity (`E1000`-range arity mismatch); `<---`/`--->` do the same over a collection of groups. The right-directional forms evaluate left operand first, then store into the right target. Assignment to a moved-from or `$const` target is an error (`E0382` / `E1000`-range).

---

# 12. MEMORY, POINTERS & BUFFER RELATIONS (memory-operations)

Low-level pointer semantics, cross-referencing address operators, and hardware buffer instantiation:

| Notation / Operator | Syntax Form      | Hardware Memory Operation & Pointer Relationship                                |
| :------------------ | :--------------- | :------------------------------------------------------------------------------ |
| `*{var}`            | Memory Primitive | pointer                                                                         |
| `&{var}`            | Memory Primitive | address location of that `var`                                                  |
| `<-=>`              | Memory Primitive | left `var` is pointer to right `var`                                            |
| `<=->`              | Memory Primitive | right `var` is pointer to left `var`                                            |
| `<==>`              | Memory Primitive | both left and right `var`s are pointers to each other                           |
| `<&->`              | Memory Primitive | left `var` address ref to right `var`                                           |
| `<-&>`              | Memory Primitive | right `var` address ref to left `var`                                           |
| `<*&>`              | Memory Primitive | left `var` receives the bits of the right value (copy, same size plain data)    |
| `<&*>`              | Memory Primitive | right `var` receives the bits of the left value (the mirror)                    |
| `BUF[type:size]`    | Memory Primitive | buffer of specified type and size (e.g., BUF[LIFO:1000] for a buffer of 1000)   |
| `Arr[dtype:size]`   | Memory Primitive | Array of specified dtype and size (e.g., Arr[int:100] for an Array of Size 100) |

### Pointer & Buffer Instantiation Examples:

```vetra
# Buffer and Array allocation with specific topologies
$var: BUF[LIFO:1000] $lifo_stack;
$var: Arr[int32:100] $simd_int_array;

# Bidirectional and Cross-Referencing Pointer Relations
$var: i32 $a <- 100;
$var: i32 $b <- 200;

# Address binding
$a <&-> $b;   # $a address ref to $b
$a <-=> $b;   # $a is pointer to $b
$a <==> $b;   # both $a and $b are pointers to each other
```

---

# 13. MULTI-SCALE ROUTINES, PIPELINED EXECUTION & WORKER ORCHESTRATION REFERENCE

Combining Go-style lightweight concurrency, microprocessor-style staged pipelines, and `$tc` work-stealing across `SISE`/`SIME`/`MISE`/`MIME` execution modes:

```vetra
# 1. Typed lock-free channel and elastic multi-scale worker pool
$chan[PacketFrame, cap: 4096] ingress_ch;
$chan[ProcessedFrame, cap: 4096] egress_ch;

$worker_pool: "packet_fabric_pool" {
    $hyperthreads: 8;                  # SMT sibling awareness enabled
    $threads: 4;                       # OS kernel worker threads (M)
    $tier: "mixed";                    # Hosts $routine + $micro_routine + $nano_routine
    $stealing: "chase_lev_smt_first";  # Steal from SMT sibling -> L3 core -> NUMA
}

# 2. Tier 1 Nano-Routine (0-stack, GPR/SIMD register resident, 1-3 cycle dispatch)
$nano_routine: "decode_hdr"(u64 raw_word) -> u32 {
    @inline;
    $ret (raw_word >&s 32) & 0xFFFF;
}

# 3. Tier 2 Micro-Routine (Stackless FSM coroutine for high-frequency parsing)
$micro_routine: "parse_stream_item"($chan[PacketFrame] rx, $chan[ProcessedFrame] tx) {
    $var: PacketFrame pkt;
    loop {
        $select {
            case pkt <- rx: {
                $var: u32 hdr <- ~> $nano_routine:"decode_hdr"(pkt.header_word);
                tx <- ProcessedFrame { $tag: hdr; $payload: pkt.data; };
            }
            $default: { $yield; }
        }
    }
}

# 4. Traffic-Controlled Parallel Superscalar Pipeline ($tc + $pl + $rob)
$traffic_controller: "bulk_fabric_tc" {
    $p0: "nano_decode_ring";
    $p1: "micro_parse_workers";
    $p2: "routine_flush_workers";
    $high_watermark: 85%;
    $low_watermark: 35%;
    $action: {
        $on_congestion: [ $stall(stage: "IF"), $autoscale($worker_pool:"packet_fabric_pool", delta: +4) ];
        $on_recovery: [ $resume(stage: "IF") ];
    }
}

$pl: ($name <- "bulk_pkt_superscalar"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
    $tc: "bulk_fabric_tc";
    $rob: ($capacity <- 64; $in_order_commit <- true);

    $stage: "IF"  <- $micro_routine:"fetch_ring"();
    $stage: "ID"  <- $nano_routine:"decode_hdr"()  <|> $latch[IF_ID];
    $stage: "EX"  <- $worker_pool:"packet_fabric_pool" <|> $latch[ID_EX];   # $forward enabled
    $stage: "MEM" <- dma_commit_stage()              <|> $latch[EX_MEM];
    $stage: "WB"  <- $rob_retire(egress_ch)          <|> $latch[MEM_WB];
}
```

---

# 14. UNIVERSAL `$@` DECORATOR ATTACHMENT & CUSTOM DECORATOR KEYWORDS (`$std::decorators` / `$std::routines`)

The **`$@`** operator acts identically to Python `@` stacking ergonomics (`outer(inner(target))` bottom-up wrap order), while extending decoration universally across **every** construct in Vetra—and eliminating nested closure boilerplate through [`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md) (`$std::decorators`, built into **`$default`**).

## 14.1 Universal `$@` Target Attachment Matrix

| Target Construct         | Keyword(s) Decorated Above                                            | What `$@` Attaches / Transforms                                                                                                                                                                                                                    |
| :----------------------- | :-------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Functions & Routines** | `$fn`, `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine` | Wraps with flat `$before`/`$after`/`$around`/`$on_error`/`$finally` hooks OR upgrades to async M:N routine/worker execution (`$std::routines`).                                                                                                    |
| **Classes**              | `$cls`, `$obj`                                                        | Mixes in methods (`$mix_methods`), fields, `$build` hooks, worker pools, or lifecycle controllers—without Python metaclasses.                                                                                                                      |
| **Structs**              | `$struct`                                                             | Injects cache-aligned fields (`@align(64)`), headers (`$mix_fields`), or `$micro_frame`/`$tc` descriptors cleanly at zero cost.                                                                                                                    |
| **Containers & Buffers** | `$buf`, `$arr`, `$list`, `$queue`, `$dict`, `$set`, `$chan`, `$deque` | Upgrades backing storage (`ChaseLevWorkStealingDeque`, `BoundedMpmcChanRing`, `SuperscalarReorderBuffer`) or intercepts `$on_push`/`$on_pop`.                                                                                                      |
| **State Machines**       | `$stmac`                                                              | Attaches supervisory FSMs, guard enforcers, or transition loggers (`$on_transition`) while strictly keeping every state as an individual `$struct: $state_...`.                                                                                    |
| **Pipelines**            | `$pl` / `$pipeline`                                                   | Attaches microprocessor stage observers (`$on_stage`), hazard stall recovery (`$on_stall`), `$rob` commit checks, `$tc` watermark governors, or full executable `$flowchart` graphs (`$std::flowchart` dependency via `std-flowchart-library.md`). |
| **Usage Sites & Blocks** | Function calls, `for`/`$par_for` loops, `{ ... }` blocks              | Applies `$@` decorators inline to one specific call or scoped block without altering the global definition.                                                                                                                                        |

## 14.2 Attaching `$@` Across Every Construct Category

```vetra
# Built-in $default libraries resolved automatically: std.decorators + std.routines
at $env:$path::$default <- "std.decorators" get .
at $env:$path::$default <- "std.routines" get .

# A. Build a simple flat custom decorator with ZERO nested closures ($dec)
$dec: "TimedTrace"(string label <- "OP") for [Any] {
    $var: uint64 t0;
    $before: { t0 <- hw_clock_ns(); }
    $after($result): { log(label, "ns:", (hw_clock_ns() - t0)); }
}

# B. Attach $@ onto a Struct & Container
$@ dec_from_struct("TraceHeader")
$struct: PacketItem { $id: uint64; $len: uint32; }

$@ BoundedMpmcChanRing[PacketItem]
$@ BoundedTelemetryQueue(max_len <- 8192)
$var: $queue[PacketItem] rx_queue;

# C. Attach $@ onto a Class ($cls) & Pipeline ($pl)
$@ MetricsMixin
$cls: ($name <- "PacketEngine") {
    $@ TimedTrace(label <- "PIPE_EXEC")
    $@ TrafficControllerGovernor($high_watermark <- 85%, $low_watermark <- 30%)
    $pl: ($name <- "packet_pipe"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
        $stage: "IF" <- fetch_pkt() |> $latch[IF_ID];
        $stage: "EX" <- decode_pkt();
    }
}

# D. Attach $@ onto a Function / Routine & State Machine ($stmac)
$@ TimedTrace(label <- "PARSE_FN")
$@ async_routine(MicroRoutine)
$fn:"parse_one"(PacketItem p) -> uint32 { $ret p.$len; }

$struct: $state_fsm_uninit   { $id: 0; $name: "UNINIT";   $boot_seed: uint64; }
$struct: $state_fsm_ready    { $id: 1; $name: "READY";    $queue_len: uint32; }
$struct: $state_fsm_active   { $id: 2; $name: "ACTIVE";   $worker_id: uint16; $ticks: uint64; }
$struct: $state_fsm_stalled  { $id: 3; $name: "STALLED";  $hazard_stage: uint8; }
$struct: $state_fsm_draining { $id: 4; $name: "DRAINING"; $inflight_ops: uint32; }
$struct: $state_fsm_faulted  { $id: 5; $name: "FAULTED";  $err_code: int32; }

$@ AuditTransitions
$@ stmac_tc_watermark_orchestrator_fsm
$stmac: ($name <- "engine_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fsm_uninit;
    $transition: ($from <- &$state_fsm_uninit, $to <- &$state_fsm_ready, $guard <- (initialized == true)) {
        $current_state <- &$state_fsm_ready;
    }
    $transition: ($from <- &$state_fsm_ready, $to <- &$state_fsm_active, $guard <- (go == true)) {
        $current_state <- &$state_fsm_active;
    }
    $transition: ($from <- &$state_fsm_active, $to <- &$state_fsm_stalled, $guard <- (raw_hazard == true)) {
        $current_state <- &$state_fsm_stalled;
    }
    $transition: ($from <- &$state_fsm_stalled, $to <- &$state_fsm_active, $guard <- (bypass_ready == true)) {
        $current_state <- &$state_fsm_active;
    }
    $transition: ($from <- &$state_fsm_active, $to <- &$state_fsm_draining, $guard <- (stop_requested == true)) {
        $current_state <- &$state_fsm_draining;
    }
    $transition: ($from <- &$state_fsm_draining, $to <- &$state_fsm_ready, $guard <- (inflight_zero == true)) {
        $current_state <- &$state_fsm_ready;
    }
    $transition: ($from <- &$state_fsm_active, $to <- &$state_fsm_faulted, $guard <- (trap_detected == true)) {
        $current_state <- &$state_fsm_faulted;
    }
}

# E. Usage-Site Decoration atop a call or block
$fn:"entry"(Arr[PacketItem:1024] batch) {
    $@ TimedTrace(label <- "HOT_LOOP")
    $@ HyperthreadWorkerPool($hyperthreads <- 8, $tier <- NanoRoutine) {
        for ($var: u32 i <- 0; i < 1024; i++) {
            parse_one(batch[i]);
        }
    }
}
```


---

## 14.3 `$dec` Hook Phases (Reference)
| Hook | Runs | Can see | Execution class |
| :--- | :--- | :--- | :--- |
| `$before` | before the wrapped call/usage | arguments (read), shared decorator state | same as the wrapped callable (pure-local, or `ASYNC` if the target is `$async`) |
| `$after($result)` | after a normal return | the return value (read, or replaced via `$proceed` result rewriting) | same |
| `$around` | wraps the call; must call the single-shot `$proceed(...)` zero or one times; the re-entrant `$proceed_result()` (legal only when every argument is re-readable: borrowed or `Clone`, else `E0382`) may re-invoke the target several times, as `Retry` does ([`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md) §27.2) | arguments (modifiable), result | same |
| `$on_error` | on `Err` return, `$throw` or `$panic` caught by the decorator | the error value | same |
| `$finally` | always, last | nothing beyond decorator state | same |
| `$on_push` / `$on_pop` | container element insertion/removal | element reference | pure-local, must be `O(1)` for lock-free containers |
| `$on_transition` | every `$stmac` transition | from/to state structs, event | pure-local |
| `$on_stage` / `$on_stall` | `$pl` stage entry / hazard stall | stage id, latch snapshot | pure-local |

Constraints: a `$dec` declared `for [Struct]` may only use `$mix_fields`; `for [Fn]` only the call hooks; hooks never introduce a synchronous gate of their own. Decorator state that is shared across calls must be `$atomic` or lock-protected (`E_DEC_BORROW_CONFLICT` when a hook aliases a borrow held by `$proceed`). Applying the same decorator twice to one target is allowed (`$@ A` `$@ A`), the instances are independent.

---

# 15. CONCURRENCY MEMORY MODEL, `$vmem` COHERENCE & ASYNC CANCELLATION (`GAP-CONV-14`, `GAP-SD-04`)

- **NOTE**: Execution class of this section: atomic operations and fences are pure-local instructions (`SYNC-GATE` only for `$fence(..., MemScope::System)` when it must drain a DMA/PCIe write queue: *capability/ECC trap class gate*); `Deadline`/`CancelToken`-taking operations are `ASYNC` (`$handle[Result[T, E]]`).

## 15.1 `MemoryOrder`, `$fence` & Happens-Before Axioms (`GAP-CONV-14`)
Vetra adopts the C++20/Rust sequentially-consistent data-race-free (SC-DRF) memory model extended with explicit `$vmem` tier/device scopes. A program free of data races (every conflicting access pair ordered by happens-before or both atomic) behaves as if it were sequentially consistent; there is **no undefined behaviour** class for races on non-atomics: provable races are compile errors (`DataRaceViolation`, `E3000` range), unprovable ones are reported by the `--sched-fuzz` race detector and, in `$release`, produce an unspecified-but-not-UB value (no out-of-thin-air values, no torn reads for `T` of at most 8 bytes naturally aligned, i.e. the Java-style no-OOTA guarantee).

| `MemoryOrder` Variant | Ordering Guarantee | Valid Operations |
| :--- | :--- | :--- |
| `MemoryOrder::Relaxed` | Atomicity only; no cross-thread ordering | `load`, `store`, `rmw`, `$fence` |
| `MemoryOrder::Consume` | Data-dependency ordering; **specified as an alias of `Acquire`** (as in every production compiler; C++26 deprecates `consume`) | `load` |
| `MemoryOrder::Acquire` | Prevents subsequent reads/writes from reordering before this op | `load`, `rmw`, `$fence` |
| `MemoryOrder::Release` | Prevents prior reads/writes from reordering after this op | `store`, `rmw`, `$fence` |
| `MemoryOrder::AcqRel` | Combined `Acquire` + `Release` | `rmw`, `$fence` |
| `MemoryOrder::SeqCst` | Total global modification order across all `SeqCst` ops | `load`, `store`, `rmw`, `$fence` |

- **Fence Intrinsics**:
  - `$fence(order: MemoryOrder, scope: MemScope <- MemScope::ThreadGroup)`: Emits hardware barrier (`MFENCE`/`DMB ISH`/`fence rw,rw` or GPU `__threadfence_system()`) establishing a synchronizes-with edge between matching `Release` and `Acquire` fences.
  - `$compiler_fence(order: MemoryOrder)`: Emits zero CPU instructions; prevents compiler reordering across the barrier (used with signal handlers / ISR).
- **Happens-Before ($A \prec B$) Axioms**:
  1. **Sequenced-Before**: Within a single routine, statement $A$ before $B$ implies $A \prec B$.
  2. **Atomic Release-Acquire**: An atomic `store(Release | AcqRel | SeqCst)` on `X` synchronizes-with an atomic `load(Acquire | AcqRel | SeqCst)` on `X` that reads the stored value (or a later value in the release sequence).
  3. **Channel Synchronization (`$chan`)**: Sending message `m` on `$chan[T]` happens-before receiving `m` from `$chan[T]`; for a bounded channel of capacity `C`, the `k`-th receive happens-before the `(k+C)`-th send completes.
  4. **Routine Spawn & Join (`$routine`)**: Spawning `$spawn` / `~>` happens-before the child routine's entry; child routine termination happens-before `$await` / `join()` returning.
  5. **Lock Synchronization**: `Mutex.unlock` synchronizes-with the next `Mutex.lock` of the same mutex; `SyncLatch.count_down` to zero synchronizes-with every `wait()` return; barrier phase completion likewise ([`std-concurrency-library.md`](../std/core/std-concurrency-library.md)).
  6. **Async Handles**: completion of a `$handle[T]` (value produced or `$intr` delivered) happens-before the `$await` on it returning; a `CancelSource.cancel()` happens-before every `CancelToken.is_cancelled()` that observes `true`.
  7. **Transitivity**: $\prec$ is the transitive closure of the above; two accesses to the same non-atomic location where neither $\prec$ the other, and at least one is a write, constitute a data race.
- **`$vmem` Cross-Device Coherence Axioms (CPU $\leftrightarrow$ GPU $\leftrightarrow$ MPU $\leftrightarrow$ CXL 3.0)**:
  - Within `$tier0_cache` / `$tier2_dram` (CPU SMP), hardware MESI/MOESI maintains cache coherence; `MemScope::Process` suffices.
  - Across heterogeneous tiers (`$tier1_vram` GPU VRAM, `$tier3_cxl` CXL 3.0, MPU scratchpads), **caches are not implicitly coherent across PCIe/DMA** unless hardware CXL.cache is active:
    1. Producer must flush/release with `$fence(MemoryOrder::Release, MemScope::System)` (or `$dma_commit()`).
    2. Consumer must invalidate/acquire with `$fence(MemoryOrder::Acquire, MemScope::System)` (or `$dma_wait()`) before reading.
  - `$tier4_zram` and `$tier5_storage` are never directly shared-mutable between devices: access goes through the page-in/page-out path, whose completion (`$intr`) is the synchronizes-with edge.
- **Diagnostics** (all compile-time bands of the error doc §8.2; numeric codes inside the bands are assigned by the toolchain registry, see `R2-A1-19`):
  - `E3000`-range `InvalidMemoryOrder`: `load` with `Release`/`AcqRel` or `store` with `Acquire`/`AcqRel` is a compile-time error.
  - `E3000`-range `DataRaceViolation`: Unsynchronized shared mutable access without `$atomic` or `$borrow_checker` exclusivity.
  - `E5000`-range `CrossTierCoherenceFault`: Reading/writing a cross-device `$vmem` mapping (`$tier1_vram` / `$tier3_cxl`) without a matching `MemScope::System` fence or DMA barrier. The runtime ECC/capability trap for the same fault lives in the `$vmem` band (`E8300`-range, [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) §8.6).

> **PENDING CONVENTION (R2-A1-19)**: the `E3000`/`E5000` range diagnostics named above (`InvalidMemoryOrder`, `DataRaceViolation`, `CrossTierCoherenceFault`) have no allocated numeric codes inside their bands; proposed slots `E3001`, `E3002`, `E5001` pending registry allocation.

### 15.1.1 Scope Lattice (`MemScope`)
| `MemScope` | Visibility domain | Typical lowering |
| :--- | :--- | :--- |
| `Thread` | the issuing hardware thread only (compiler fence strength) | none / `$compiler_fence` |
| `ThreadGroup` (default) | all threads of the process on coherent CPU caches; GPU: workgroup/CTA | `dmb ish` / x86 no-op for acquire-release / GPU `bar.sync`+`membar.cta` |
| `Process` | all threads of the process incl. all routines | same as `ThreadGroup` on CPU; GPU `membar.gl` |
| `System` | every agent that can address the location: other devices, DMA engines, CXL peers | `mfence` + `clflush`/`clwb` as needed; ARM64 `dsb sy`; GPU `membar.sys` / `__threadfence_system()` |

A fence's effective strength is the **maximum** of its declared scope and the scopes of the tiers it must order (a `ThreadGroup` fence around a `$tier1_vram` access is silently upgraded and linted `W_FENCE_SCOPE_UPGRADED`).

### 15.1.2 Atomic Operation Set & ISA Lowering (`$atomic[T]`, `Atomic[T]`)
Supported `T`: all integer widths up to 64 bits, `bool`, pointers, `float32`/`float64` (no bitwise RMW), and `uint128`/`int128` where the target has a double-width CAS. Operations (full signatures in [`std-concurrency-library.md`](../std/core/std-concurrency-library.md) §4.2): `load`, `store`, `exchange`, `compare_exchange_strong`, `compare_exchange_weak`, `fetch_add`, `fetch_sub`, `fetch_and`, `fetch_or`, `fetch_xor`, `fetch_nand`, `fetch_min`, `fetch_max`, `wait`, `notify_one`, `notify_all`, `is_lock_free`.

| Operation | x86-64 (TSO) | AArch64 (LSE, ARMv8.1+) | AArch64 (no LSE) | RISC-V (A ext.) |
| :--- | :--- | :--- | :--- | :--- |
| `load(Relaxed/Acquire)` | `mov` | `ldr` / `ldar` | `ldr` / `ldar` | `ld` (+ `fence r,rw`) |
| `store(Relaxed/Release)` | `mov` | `str` / `stlr` | `str` / `stlr` | `sd` (+ `fence rw,w`) |
| `store(SeqCst)` | `xchg` (or `mov`+`mfence`) | `stlr` | `stlr` | `fence rw,w; sd; fence rw,rw` |
| `exchange` | `xchg` | `swp{a,l,al}` | `ldaxr`/`stlxr` loop | `amoswap.{aq,rl,aqrl}` |
| `compare_exchange_*` | `lock cmpxchg` | `cas{a,l,al}` | `ldaxr`/`stlxr` loop (weak may fail spuriously) | `lr`/`sc` loop |
| `fetch_add` / `fetch_sub` | `lock xadd` | `ldadd{a,l,al}` | LL/SC loop | `amoadd` |
| `fetch_and/or/xor` | `lock cmpxchg` loop (or `lock and/or/xor` when result unused) | `ldclr`/`ldset`/`ldeor` | LL/SC loop | `amoand`/`amoor`/`amoxor` |
| 128-bit CAS | `lock cmpxchg16b` (requires `cx16`) | `casp` | `ldaxp`/`stlxp` loop | not lock-free: sharded spinlock fallback |
| `$fence(SeqCst)` | `mfence` | `dmb ish` | `dmb ish` | `fence rw,rw` |
| `$fence(Acquire)` | compiler barrier only | `dmb ishld` | `dmb ishld` | `fence r,rw` |
| `$fence(Release)` | compiler barrier only | `dmb ish` | `dmb ish` | `fence rw,w` |

Rules: `compare_exchange_*` take a success and a failure order; the failure order may not be `Release`/`AcqRel` nor stronger than the success order (`InvalidMemoryOrder`). `compare_exchange_weak` may fail spuriously and is meant for loops; `_strong` never fails spuriously. `wait`/`notify_*` lower to `futex`/`WaitOnAddress`/`__ulock_wait` on hosted targets and to `$await` on the routine's wait queue when called from a `$routine` (the OS thread is never blocked; execution class `ASYNC`).

### 15.1.3 Litmus Tests (Normative Expected Outcomes)
```vetra
# Message passing (MP): with Release/Acquire the reader can never observe flag==1 && data==0.
$routine:"mp_writer"(&$atomic[u32] data, &$atomic[u32] flag) {
    data.store(42, MemoryOrder::Relaxed);
    flag.store(1, MemoryOrder::Release);              # publishes `data`
}

$routine:"mp_reader"(&$atomic[u32] data, &$atomic[u32] flag) -> bool {
    while (flag.load(MemoryOrder::Acquire) == 0) { $yield; }   # cooperative spin: permitted in litmus tests only
    $ret data.load(MemoryOrder::Relaxed) == 42;                # MUST hold under Release/Acquire
}

# Store buffering (SB): r1==0 && r2==0 is FORBIDDEN under SeqCst, ALLOWED under Release/Acquire and Relaxed.
$routine:"sb_t1"(&$atomic[u32] x, &$atomic[u32] y) -> u32 { x.store(1, MemoryOrder::SeqCst); $ret y.load(MemoryOrder::SeqCst); }
$routine:"sb_t2"(&$atomic[u32] x, &$atomic[u32] y) -> u32 { y.store(1, MemoryOrder::SeqCst); $ret x.load(MemoryOrder::SeqCst); }

$test_concurrent: "mp_never_reorders"(permutations: 100_000, seed: 0x9E3779B9) {
    $var: $atomic[u32] data <- $atomic[u32]::new(0);
    $var: $atomic[u32] flag <- $atomic[u32]::new(0);
    $var: $handle[$void] w <- ~> $routine:"mp_writer"(&data, &flag);
    $var: $handle[bool]  r <- ~> $routine:"mp_reader"(&data, &flag);
    $await w;
    assert_true($await r);
}

$test_concurrent: "sb_seqcst_forbids_00"(permutations: 100_000, seed: 0x9E3779B9) {
    $var: $atomic[u32] x <- $atomic[u32]::new(0);
    $var: $atomic[u32] y <- $atomic[u32]::new(0);
    $var: $handle[u32] t1 <- ~> $routine:"sb_t1"(&x, &y);
    $var: $handle[u32] t2 <- ~> $routine:"sb_t2"(&x, &y);
    $var: u32 r1 <- $await t1;
    $var: u32 r2 <- $await t2;
    assert_false(r1 == 0 && r2 == 0);
}
```
| Litmus | Relaxed | Release/Acquire | SeqCst | Notes |
| :--- | :--- | :--- | :--- | :--- |
| MP (`data`,`flag`) forbidden `flag=1,data=0` | allowed | **forbidden** | forbidden | `Release` on flag + `Acquire` on flag |
| SB forbidden `r1=0,r2=0` | allowed | allowed | **forbidden** | needs total order |
| LB (load buffering) `r1=1,r2=1` | allowed in the model (no OOTA still holds: values must exist) | forbidden | forbidden | |
| IRIW (independent reads of independent writes) disagreeing order | allowed | allowed | **forbidden** | `SeqCst` on all four ops |
| CoRR (coherence of reads) | forbidden for every order | forbidden | forbidden | per-location coherence is always guaranteed |

## 15.2 Standard `Deadline` & `CancelToken` Trailing Parameter Convention (`GAP-SD-04`)
All blocking or asynchronous I/O, network, database, and file operations in `$std::*` follow the **trailing optional parameter convention**:
- **Canonical Signature**:
  `$fn: "op"(..., deadline: Option[$std::time::Deadline] <- Option::None, cancel: Option[$std::sync::CancelToken] <- Option::None) -> Result[T, E]`
- **Semantics**:
  1. `Deadline` (`Deadline::after(Duration)`, `Deadline::at(Instant)`) bounds absolute wall-clock completion; expiry completes the operation with `TimeoutError` (`$std::errors`, [`std-errors-library.md`](../std/core/std-errors-library.md) §3; concurrency primitives report `ERR_CONC_010` `OPERATION_TIMED_OUT`; sockets map to the `E7300` net band).
  2. `CancelToken` (created via `CancelSource::new()`, cancelled via `source.cancel()`, derivable via `token.child()`) enables structured cooperative cancellation; cancellation completes the operation with `CancelledError` (`$std::errors`).
  3. Passing `Option::None` for either parameter incurs **zero allocation** and zero timer registration overhead. Raw `f64 timeout_s` parameters are deprecated for new `$std` APIs.
  4. Both are `ASYNC` conventions: the operation returns `$handle[Result[T, E]]`; a deadline is a timer-wheel entry owned by `$tc`, a cancellation is a wake-up of the waiting `$routine`, never a thread interrupt.

| Type | API (all `O(1)` unless noted) | Notes |
| :--- | :--- | :--- |
| `Deadline` | `after(Duration)`, `at(Instant)`, `none()`, `remaining() -> Duration`, `is_expired() -> bool`, `min(other) -> Deadline` | monotonic clock (never wall-clock steps); `min` is how a nested call inherits the tighter of caller and callee deadlines |
| `CancelSource` | `new()`, `token() -> CancelToken`, `cancel()` (idempotent), `is_cancelled()` | dropping the source does **not** cancel (explicit cancel only) |
| `CancelToken` | `is_cancelled() -> bool`, `cancelled() -> $handle[$void]` (completes on cancel), `child() -> CancelToken` (cancelled when the parent is, or individually), `none()` | `Clone` is cheap (shared state, atomic bit + waiter list) |

Propagation rules: a function that receives `deadline`/`cancel` must pass them (or tighter derivatives) to every operation it starts; a function that ignores them while awaiting is linted `L_CANCEL_DROPPED`. Cancellation is **cooperative and idempotent**; resource release uses `$defer`/`$drop`, never "cancel then leak".

```vetra
$use: $std::sync::{AtomicU64, MemoryOrder, MemScope, CancelSource, CancelToken};
$use: $std::time::{Deadline, Duration};

$fn: "publish_vram_frame"(
    $atomic[uint64] &mut ready_flag,
    Arr[float32:1024] &mut vram_buf,
    CancelToken cancel
) -> Result[$void, str] {
    if (cancel.is_cancelled()) {
        $ret Result::Err("cancelled before publish");
    }
    vram_buf[0] <- 1.0;
    $fence(MemoryOrder::Release, MemScope::System);   # Cross-tier CPU -> GPU visibility
    ready_flag.store(1, MemoryOrder::Release);
    $ret Result::Ok(());
}

$fn: "poll_with_deadline"(
    $chan[uint64] rx,
    Duration limit,
    CancelToken cancel                                  # CancelToken::none() when the caller has no source
) -> Result[uint64, str] {
    # Same $select grammar as conditional,control-and-loops.md section 10.2: `case v <- chan:` / `case $timeout(..):`
    $select {
        case val <- rx: {
            $ret Result::Ok(val);
        }
        case $timeout(limit): {
            $ret Result::Err("deadline expired");
        }
        case _ <- cancel.cancelled(): {
            $ret Result::Err("cancelled");
        }
    }
}

$test: "poll_with_deadline_times_out" {
    $var: $chan[uint64] rx <- $chan::new(1);
    $var: auto r <- await poll_with_deadline(rx, Duration::from_millis(5), CancelToken::none());
    assert_exact(r === Result::Err("deadline expired"));
}

$bench: "cancel_token_check"(iterations: 10_000_000, warmup: 100_000) {
    $var: CancelSource src <- CancelSource::new();
    $var: CancelToken tok <- src.token();
    $std::bench::black_box(tok.is_cancelled());           # one relaxed atomic load: ~1 ns
}
```

## 15.3 Cross-Language Memory-Model Mapping
| Concept | C11 / C23 | C++23 | Java 21 (JMM) | Python 3.13 | Rust 2024 | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Relaxed | `memory_order_relaxed` | `std::memory_order_relaxed` | `VarHandle` opaque (`getOpaque`) | none | `Ordering::Relaxed` | `MemoryOrder::Relaxed` |
| Acquire/Release | `acquire`/`release` | same | `getAcquire`/`setRelease` | none | `Acquire`/`Release` | `Acquire`/`Release` |
| Seq-cst | `seq_cst` | `seq_cst` | `volatile` / `getVolatile` | GIL (free-threaded build: per-object locks) | `SeqCst` | `SeqCst` |
| Consume | `consume` (discouraged) | deprecated C++26 | n/a | n/a | n/a | alias of `Acquire` |
| Fence | `atomic_thread_fence` | same + `atomic_signal_fence` | `VarHandle.fullFence/acquireFence/releaseFence` | n/a | `fence`, `compiler_fence` | `$fence`, `$compiler_fence` |
| Data race | UB | UB | allowed, defined (no OOTA) | GIL-serialized (3.13 free-threaded: undefined for non-atomic builtins is guarded by internal locks) | UB in unsafe, impossible in safe | compile error when provable; not UB (§15.1) |
| Wait/notify | `futex` (non-portable) | `atomic_wait`/`notify` | `LockSupport.park` | `threading.Condition` | `parking_lot` / `atomic-wait` | `Atomic.wait`/`notify_*` (ASYNC) |
| Thread-local | `_Thread_local` | `thread_local` | `ThreadLocal` | `threading.local` | `thread_local!` | PENDING `R2-A1-15` (routine-local storage) |
| Not provided | `volatile` as a synchronization tool (it is not one in C/C++ either; use `$atomic`), `memory_order_consume` as a distinct order, Python GIL, Java `synchronized` monitors on arbitrary objects (use `Mutex[T]`) | | | | | |

---

# 16. SUPPLEMENTAL REFERENCE: CROSS-LANGUAGE KEYWORD, MEMORY-MODEL & DECORATOR COMPARISON

## 16.1 Cross-Language Keyword & Concurrency Memory-Model Comparison

| Aspect | Vetra | C (C23) | C++ (C++23) | Python (3.12+) | Rust | Java (21+) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Keyword sigil | `$xxx` (canonical, unshadowable) | bare ASCII (`_Alignas`, etc.) | bare ASCII | bare ASCII (35) + soft keywords | bare ASCII + `r#` raw idents | bare ASCII |
| Concurrency model | H-T-W-R multi-scale routines + `$chan` + `$borrow_checker` | `<threads.h>` + `<stdatomic.h>` | `std::thread` / `jthread` + `std::atomic` | `asyncio` / `threading` (GIL / PEP 703) | `Send`/`Sync` + `std::sync::atomic` | Virtual threads + JMM |
| Memory ordering & fences | `MemoryOrder::{Relaxed..SeqCst}` + `$fence` + `$vmem` `MemScope` | `memory_order_*` + `atomic_thread_fence` | `std::memory_order` + `atomic_thread_fence` | GIL / atomic locks | `Ordering::{Relaxed..SeqCst}` + `fence` | `VarHandle` opaque/acquire/release/volatile |
| Cancellation & deadlines | Trailing `Deadline` + `CancelToken` | manual | `std::stop_token` | `asyncio.timeout` | `tokio_util::CancellationToken` | `Future.cancel` / structured concurrency |
| Data-race guarantee | Compile-time `$borrow_checker` + `$atomic` | UB on data race | UB on data race | Runtime GIL / locks | Compile-time UB-free in safe Rust | No tearing (except non-volatile `long`/`double` legacy), racy visibility |
| Decorator syntax | `$@` (bottom-up composition on any construct) | None | Attributes `[[...]]` | `@decorator` (functions/classes) | `#[attr]` / proc macros | `@Annotation` |
| Keyword count (base dictionary) | 101 table entries + decorator/directive/I-O families (§4) | 44 (C23) | ~95 (+ alternative tokens) | 35 hard + 4 soft | 39 strict + reserved/weak | 51 reserved + ~16 contextual |
| Contextual keywords | none: every keyword has a `$` form; bare forms are statement-position aliases except sigil-only `$ret`/`$yld` | none | `final`, `override`, `import`, `module` | `match`, `case`, `type`, `_` | `union`, `'static`, `macro_rules` | `var`, `record`, `sealed`, `yield`, `when`, ... |

## 16.2 `$@` Decorator Composition & Keyword Edge Cases
1. **Bottom-Up `$@` Evaluation**: When multiple `$@` decorators are stacked, the nearest decorator wraps the target first (`$@ A \n $@ B \n target` evaluates as `A(B(target))`), matching Python `@` semantics.
2. **Target Kind Check**: Applying a `$dec: "..." for [Struct]` decorator to a `$fn` or `$stmac` fails at compile time with `E_DEC_TARGET_MISMATCH` (`ERR_DEC_001`, [`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md) §27.3).
3. **Unshadowable `$xxx` Keywords**: User variables cannot shadow `$`-prefixed keywords (`$if`, `$for`, `$main`, `$var`); bare aliases (`if`, `for`, `while`) are also reserved in statement position (§18).
4. **H-T-W-R Tier Safety**: `$pico_routine` and `$nano_routine` bodies must be non-blocking and stack-free (no heap allocation or blocking I/O); violating this triggers a `E3000`-range concurrency diagnostic.
5. **Decorator hook order**: for one call, hooks run `$before` (outermost decorator first) -> body (via `$proceed`) -> `$after` / `$on_error` / `$finally` (innermost first), i.e. the usual onion; `$finally` always runs, including on `$panic` unwinding.
6. **Zero-cost expansion**: `$@` is expanded at AST level before type-checking of the target (4-stage lowering, [`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md) §25); a decorator that adds no hook generates no code.
7. **Dual `$kw` / `kw` forms**: `$loop` and `loop` are the same token after lexing; mixing within one construct (`$while (...) { } do { }`) is legal; style rule: library code uses `$kw` when the bare name could be mistaken for an identifier (`$fn:"..."`, `$var`, `$ret`), bare names in control-flow bodies.
8. **Sigil-only keywords**: `$ret`, `$yld`, `$yield` have no bare spelling; bare `ret`/`yld`/`yield` statements are `E0811` with a fix-it (`vetra check --fix`).
9. **Reserved numeric/type words** (`int4`...`int8k`, `float8-3e4m`, `cmplx-*`, `str`, `pu`, `mem`, `store`) are type keywords in type position and ordinary identifiers elsewhere only if not followed by `:`/`<`/`[` forms that would parse as a type (the lexer is context-free; the parser disambiguates in declaration position).

## 16.3 Platform, Testing & Cross-Links
- **Hardware Memory Ordering**: On `x86_64` (TSO), `Acquire`/`Release` emit zero fence instructions (`MOV` + compiler barrier) and `SeqCst` stores emit `MFENCE` or `XCHG`; on `aarch64` and `riscv64` (weakly ordered), `Acquire`/`Release` lower to `LDAR`/`STLR` or `fence rw,rw` (full table §15.1.2).
- **Testing**: Run `vetra check --strict-phase0 --strict-stmac` and `vetra test --deadlock-check` on all `$stmac` and multi-scale routine suites; run litmus tests (§15.1.3) under `vetra test --sched-fuzz` on both x86-64 and AArch64 hosts (x86-64 alone cannot expose weak-ordering bugs).
- **Keyword-dictionary conformance tests**: for each row of §4, a lexer test asserts `$kw` and `kw` produce the same token kind; for each sigil-only keyword a negative test asserts `E0811`; for each "N-A" row of §17 a test asserts the diagnostic or the documented replacement compiles.
- **Cross-Links**:
  - State-machine deep dive: [`state-machines.md`](state-machines.md)
  - Operators & precedence: [`constants,notations-and-operators.md`](constants,notations-and-operators.md)
  - Control flow and loops: [`conditional,control-and-loops.md`](conditional,control-and-loops.md)
  - Concurrency & atomics stdlib: [`std-concurrency-library.md`](../std/core/std-concurrency-library.md)
  - Decorators stdlib: [`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md)
  - Dunders & anti-dunder markers: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)

---

# 17. UPSTREAM KEYWORD & LEXICAL-FORM TRIAGE (C23, C++23, Java 21, Python 3.13, Rust 2024)

Every reserved word of the five reference languages is triaged against Vetra. `COVERED` = Vetra has a normative form (stated); `N-A` = deliberately not provided (reason given, replacement named); `GAP` = no Vetra form is defined yet and a gap is logged in `.dmp/.oth/round2/gaps/A1.md`.

## 17.1 Python 3.13 keywords
| Upstream keyword(s) | Status | Vetra form | Notes |
| :--- | :---: | :--- | :--- |
| `False` `True` `None` | COVERED | `false` `true`; absence is `Option::None` / `$void` null pointer | no `None` singleton value; `Option[T]` instead |
| `and` `or` `not` | N-A | `&&` `||` `!` | word operators not provided; symbol operators only (conditional doc §1.4) |
| `as` | COVERED | `as` cast; `P as name` PENDING (R2-A1-05) | import aliasing uses `$import`/`$use` alias syntax of imports doc |
| `assert` | COVERED | `$assert(cond, msg)` / `$static_assert` | always checked; kept in `$release` (error doc) |
| `async` `await` | COVERED | `$async` / `$await` | §4 table; ASYNC execution class |
| `break` `continue` `pass` | COVERED | `break`/`$break`, `continue`/`$continue`, `pass` | conditional doc §4.7 |
| `class` `def` | COVERED | `$cls` / `$fn` |  |
| `del` | COVERED | `$drop` (explicit) / scope end | no name-unbinding at runtime |
| `elif` `else` `if` | COVERED | `else if` / `$else` / `$if` | `elif` also a compile-time directive (`$elif`) in directives doc |
| `except` `finally` `try` `raise` | COVERED | `$except`/`$catch`, `$finally`/`$defer`, `$try`, `$throw`/`$panic` | conditional doc §6.4 |
| `for` `while` | COVERED | `$for` `$while` | plus `from..to`, range and `in` forms |
| `from` `import` | COVERED | `$import` / `$use` ; `$from` used in iteration ranges |  |
| `global` `nonlocal` | N-A | explicit captures (`$move`, `$lambda` capture rules) and `$static` | no implicit rebinding of outer scopes |
| `in` | COVERED | `for (x in c)`; membership test via `.contains(x)` | `in` is not a general infix operator |
| `is` | N-A | `===` on references compares bit-exact address values | identity == bit-exact reference equality |
| `lambda` | COVERED | `$lambda{$name}(*args, **kwargs)?: body`, `$move $lambda(...)` (R3-4) | struct-and-functions doc Section 30.1 |
| `return` | COVERED | `$ret` (bare `ret` is E0811) |  |
| `with` | N-A | `$defer` / RAII `$drop` scope guards | no context-manager protocol |
| `yield` | COVERED | `$yld` (generator) vs `$yield` (scheduler) | E0811 for bare `yield` |
| soft: `match` `case` `type` `_` | COVERED | `$match` / `case` / type alias (`datatypes` doc) / `_` wildcard |  |

## 17.2 Rust 2024 keywords
| Upstream keyword(s) | Status | Vetra form | Notes |
| :--- | :---: | :--- | :--- |
| `as` `break` `continue` `else` `if` `in` `loop` `while` `for` `return` | COVERED | same names, `$ret` for return |  |
| `async` `await` | COVERED | `$async` `$await` |  |
| `const` `static` | COVERED | `$const` `$static` (`static` before a variable makes it immutable, §4 table) |  |
| `crate` `self` `super` `Self` | COVERED | `$pkg`/`$pub(pkg)`; `$cslf` (no receiver parameter, R3-1); `$super`; `Self` | receiver notation fixed by R3-1 |
| `dyn` | COVERED | `$dyn` / `dyn_cast` | oop doc |
| `enum` `struct` `trait` `impl` `fn` `type` | COVERED | `$enum` `$struct` `$trait` `$impl` `$fn`; type alias per datatypes doc |  |
| `extern` | COVERED | `$extern: "C"` |  |
| `false` `true` | COVERED | `false` `true` |  |
| `let` | COVERED | `$var:` binding; `let` only inside `if let`/`while let`/PENDING let-else |  |
| `match` | COVERED | `$match:` / `switch` | conditional doc §15 |
| `mod` `pub` `use` | COVERED | `$module` / `$pub` / `$use` |  |
| `move` | COVERED | `$move` |  |
| `mut` `ref` | COVERED | `&mut` / `&`; `$ref` |  |
| `unsafe` | COVERED | `$unsafe` |  |
| `where` | N-A | bounds in the generic parameter list and `$concepts` | no separate where-clause |
| reserved: `abstract` `final` `override` `virtual` | COVERED | `$abstract` `$final` `$override` `$virtual` in class model | oop doc |
| reserved: `become` | N-A | tail-call attribute is not provided; stack depth bounded by design | datatypes/oop docs |
| reserved: `box` `priv` `unsized` `macro` `do` `typeof` | N-A | owning pointers via `$unique_ptr`; visibility via `$pub(...)`; `type_name_of[T]()` |  |
| reserved: `try` `gen` `yield` | COVERED | `?`/`$try`, `$yld`, `$yield` |  |
| weak: `union` | COVERED | `$union` (unsafe-gated reads) | datatypes doc |
| weak: `macro_rules` `raw` `safe` | N-A | `$@derive`, `@cfg`, `$comptime`, raw strings `r"..."` | no `macro_rules`-style token macros |
| weak: `'static` lifetime | COVERED | lifetimes `'a` (GAP-CONV-16) |  |

## 17.3 Java 21+ keywords
| Upstream keyword(s) | Status | Vetra form | Notes |
| :--- | :---: | :--- | :--- |
| `if` `else` `switch` `case` `default` `for` `while` `do` `break` `continue` `return` | COVERED | same names; `default` -> `$default`/`else` |  |
| `yield` (switch-expression) | COVERED | arm value is the arm expression; generators use `$yld` |  |
| `goto` `const` (reserved, unused) | COVERED | `goto` is defined (restricted, conditional doc §5.6) |  |
| `class` `interface` `enum` `record` `sealed` `permits` `non-sealed` | COVERED | `$cls` `$trait` `$enum` `$struct`/`$newtype` `$sealed ... $permits` | oop doc |
| `extends` `implements` `super` `this` | COVERED | `$parent`/`$super`, `$impl`, `$cslf`; bounded extension through `$idep` + `$iht` descriptors | inheritance-and-composition.md |
| `abstract` `final` `static` `native` `strictfp` `transient` `volatile` `synchronized` | GAP | `$abstract` `$final` `$static` `$extern`; `strictfp` default semantics; `transient`/`volatile`/`synchronized` map to `$atomic`, `Mutex`, `read_volatile` and serialization attributes | R2-A1-17: no `volatile`/`transient` qualifier keyword; library forms only |
| `public` `protected` `private` | COVERED | `$pub` / `$pub(pkg)` / `$_` and `_$` anti-dunder privacy | protected not provided (use `$pub(super)`); per-level inherited reach is `$depth`/`$reach` (inheritance-and-composition.md) |
| `package` `import` | COVERED | `$pkg` `$import` |  |
| `try` `catch` `finally` `throw` `throws` `assert` | COVERED | `$try` `$catch` `$finally` `$throw`; `throws` replaced by `Result[T, E]`; `$assert` | no checked exceptions |
| `new` `instanceof` | COVERED | constructors `T::new()`/`$new` placement; `instanceof` -> type pattern / `$dyn_cast` |  |
| `boolean` `byte` `char` `short` `int` `long` `float` `double` `void` | COVERED | `bool` `int8` `char32` `int16` `int32` `int64` `float32` `float64` `$void` | datatypes doc |
| contextual: `var` | COVERED | `$var:` |  |
| contextual: `module` `requires` `exports` `opens` `uses` `provides` `to` `transitive` `with` | N-A | `registrar.pkg.yml` + `$export`/`$import` | JPMS not applicable |
| contextual: `when` | GAP | guard `if` (PENDING R2-A1-03) |  |
| `_` (unnamed) | COVERED | `_` wildcard pattern |  |

## 17.4 C23 keywords
| Upstream keyword(s) | Status | Vetra form | Notes |
| :--- | :---: | :--- | :--- |
| `if` `else` `switch` `case` `default` `for` `while` `do` `break` `continue` `goto` `return` | COVERED | same |  |
| `auto` `register` | N-A | type inference is default via `$var: x <- e`; `register` is obsolete (allocator decides) |  |
| `alignas` `alignof` | COVERED | `@align(N)` attribute; `align_of[T]()` at `$comptime` |  |
| `sizeof` | COVERED | `size_of[T]()` |  |
| `bool` `true` `false` `nullptr` | COVERED | `bool` `true` `false`; null via `Option::None` or `$void` pointer null |  |
| `char` `short` `int` `long` `float` `double` `signed` `unsigned` `void` | COVERED | fixed-width `intN`/`uintN`/`floatN`; `$void` | no implementation-defined widths |
| `const` `constexpr` `static` `extern` `inline` `restrict` `volatile` `thread_local` `typedef` | GAP | `$const`, `$comptime`, `$static`, `$extern: "C"`, `@inline`; `restrict` subsumed by `&mut` exclusivity; `volatile` -> `read_volatile`/`write_volatile`; `typedef` -> type alias; `thread_local` -> GAP | R2-A1-15 (`thread_local` / `$tls` storage class); R2-A1-17 (volatile qualifier) |
| `enum` `struct` `union` | COVERED | `$enum` `$struct` `$union` |  |
| `static_assert` | COVERED | `$static_assert` |  |
| `typeof` `typeof_unqual` | N-A | `type_name_of[T]()` and inference; `$typeof` not defined | oop/datatypes docs |
| `_Atomic` | COVERED | `$atomic[T]` / `Atomic[T]` |  |
| `_BitInt(N)` | COVERED | `intN`/`uintN` arbitrary widths |  |
| `_Complex` `_Imaginary` `_Decimal32/64/128` | COVERED | `cmplx-*` types; decimal floats via `$std::decimal` (math library) |  |
| `_Generic` | COVERED | generics `[T]`, `$spec`, `if $comptime` |  |
| `_Noreturn` `[[noreturn]]` | COVERED | `@noreturn` | directives doc |
| `[[nodiscard]]` `[[maybe_unused]]` `[[deprecated]]` `[[fallthrough]]` | COVERED | `@must_use`, `@deprecated`, `fallthrough;` (statement) |  |

## 17.5 C++23 keywords
| Upstream keyword(s) | Status | Vetra form | Notes |
| :--- | :---: | :--- | :--- |
| `class` `struct` `union` `enum` `namespace` `template` `typename` `concept` `requires` | COVERED | `$cls` `$struct` `$union` `$enum` `$namespace` `[T]` generics `$concepts` | bounds, not `requires`-expressions |
| `public` `protected` `private` `friend` | GAP | `$pub(...)`, `$_`/`_$` privacy; `friend` not provided | R2-A1-18: no friend equivalent; use `$pub(pkg)` |
| `virtual` `override` `final` `explicit` | COVERED | `$virtual` `$override` `$final`; conversions are always explicit (`as`) |  |
| `new` `delete` `operator` | COVERED | `$new`, `$drop`, `$operator` |  |
| `try` `catch` `throw` `noexcept` | COVERED | `$try` `$catch` `$throw` `$noexcept` |  |
| `const_cast` `dynamic_cast` `reinterpret_cast` `static_cast` | COVERED | `as`, `dyn_cast`, `$unsafe` transmute/`bit_cast` |  |
| `consteval` `constexpr` `constinit` | COVERED | `$comptime`, `$const`, `$static` | no distinct consteval/constinit |
| `co_await` `co_return` `co_yield` | N-A | `$await` `$ret` `$yld` | stackful/stackless routines instead of C++ coroutine frames |
| `decltype` `auto` | N-A | inference + `type_name_of[T]()` |  |
| `this` `mutable` `using` `typeid` `asm` | COVERED | `$cslf`; interior mutability `Cell`; `$use`; `$typeid`; inline asm only in `docs/vetra` bootstrap and `$unsafe` blocks |  |
| `and` `or` `not` `xor` `bitand` `bitor` `compl` `and_eq` `or_eq` `xor_eq` `not_eq` | N-A | `&&` `||` `!` `^^` `&` `|` `~` and compound ops | alternative tokens not provided |
| `<=>`, `std::strong_ordering` | COVERED | `<=>` -> `Ordering` / `Option[Ordering]` | constants doc §13.3 |
| `export` (modules) `import` `module` | COVERED | `$export` `$import` `$module` |  |

## 17.6 Gap Summary for Keyword Triage
| Gap ID | Topic | C / C++ / Java / Python / Rust | Proposed Vetra form |
| :--- | :--- | :--- | :--- |
| `R2-A1-15` | Thread/routine-local storage | C `_Thread_local` / C++ `thread_local` / Java `ThreadLocal` / Python `threading.local` / Rust `thread_local!` | `$tls` storage class on `$static` bindings, one instance per `$hyperthread`-bound OS thread, plus `$routine_local` (one per `$routine`); both zero-initialised or `$comptime`-initialised |
| `R2-A1-17` | `volatile` qualifier | C/C++ `volatile` (MMIO/signal semantics only), Java `volatile` (atomic+ordering, different meaning), Python none, Rust `read_volatile`/`write_volatile` | keep function form `read_volatile`/`write_volatile` (`$std::memops`); **no** `$volatile` qualifier keyword; Java-style `volatile` is `$atomic[T]` with `SeqCst` |
| `R2-A1-20` | Identifier character set | C23/C++/Java/Python/Rust: UAX #31 (C23, C++23, Java partly, Python NFKC-normalises, Rust NFC) | UAX #31 `XID_Start` + `XID_Continue*`, NFC-normalised, reject mixed-script confusables as a lint (`L_CONFUSABLE_IDENT`) |
| `R2-A1-18` | `friend` / `protected` access | C++ `friend`, Java `protected`, Python `_x` convention, Rust `pub(crate)`/`pub(super)` | no `friend`; use `$pub(pkg)` / `$pub(super)`; `protected` = `$pub(super)` for class families |

## 17.7 Lexical Forms Beyond Keywords
| Lexical feature | C / C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Line comment | `//`, C23 `//` | `//` | `#` | `//` | `#` (`//` is floor division) |
| Block comment | `/* */` (non-nesting) | `/* */` | none (docstrings) | `/* */` (nesting) | `/? ... ?/` (non-nesting, E0812 if unterminated) |
| Docstring | none (Doxygen comments) | Javadoc `/** */` | `"""` first statement | `///` doc comments | `'''`/`"""` first statement, `$keep_docs` |
| Raw identifiers | none | none | none | `r#ident` | `r#ident` (ABI symbol strips `r#`) |
| Numeric separators | C23 `'` (`1'000`), C++14 `'` | `_` | `_` | `_` | `_` (`1_000_000`) |
| Digit-group literals | `0b`, `0x`, C23 `0b` | `0b`, `0x` | `0b`,`0x`,`0o` | `0b`,`0x`,`0o` | `0b`/`0x` with `_` digit groups (`0b0000_1111`); octal `0o` not defined |
| Line splicing | `\` + newline | none | `\` + newline | none | none (EOL terminates balanced statements; `;` optional) |
| Preprocessor | `#include`/`#define`/`#if` | none | none | `macro_rules!`, `cfg` | none: `$import`, `$comptime`, `@cfg`, `$if*` directives (no textual macros) |
| Trigraphs / digraphs | C23 removed trigraphs; digraphs `<:` | none | none | none | N-A (no trigraphs/digraphs) |
| Unicode identifiers | C23 UAX #31 | UAX #31 | UAX #31 | UAX #31 | not specified in the conventions; PENDING CONVENTION (R2-A1-20): proposed UAX #31 `XID_Start`/`XID_Continue`, identifiers NFC-normalised before comparison (NFC rules: [`strings-and-encoding.md`](strings-and-encoding.md) §10.1) |


# 18. KEYWORD RESOLUTION, SHADOWING & CONTEXT RULES

1. **Two spellings, one token**: every dual row of §4 (`$loop` / `loop`, ...) lexes to the same keyword token. The bare spelling is reserved **in statement position and as the first token of a declaration**; elsewhere (field names after `.`, struct field declarations, named arguments, `r#`-prefixed raw identifiers) bare spellings are ordinary identifiers (`point.count` is legal although `$count` is a keyword; `r#loop` always an identifier).
2. **Sigil-only keywords** (`$ret`, `$yld`, `$yield`) have no bare keyword form; `ret`, `yld`, `yield` are legal identifiers, and a statement that starts with them followed by an expression is diagnosed `E0811` with fix-it.
3. **Shadowing**: a `$var`/parameter/field/function named like a `$`-keyword is `E0801`-class illegal; naming a local like a *bare* alias in expression position is allowed but linted (`L_SHADOWS_KEYWORD_ALIAS`), because `if`/`for`/`while` aliases are statement-position only.
4. **Type words** (`int32`, `float64`, `str`, `cmplx-float32`, `pu`, `mem`, `store`, `Arr`, `BUF`, `REG`) are resolved by the declaration parser; they can be shadowed only by explicit `$type` aliases within a module, never by variables.
5. **Namespaces**: loop labels (`'x`), `$`-keywords, bare identifiers, decorators (`$@ name`), attributes (`@name`), directives (`$ifxxx`) and Phase-0 dunders (`__xxx__`, engine-only) occupy separate lexical namespaces; collisions across them are impossible by sigil.
6. **Keyword families by role** (for the lexer's token classes): control flow (`$if`..`$call`/`$ret`), low-level branch (`$cmp`, `$j*`, `$hlt`, `$goto`, `$label`), exceptions (`$try`, `$catch`, `$except`, `$error`), memory (`$alloc` family, `$page`, `$vpage`, `$tny-ptr`), concurrency (`$async`, `$await`, `$ack`, `$threads`, `$routine`, `$yield`), declarations (`$fn`, `$lambda`, `$cls`, `$struct`, `$enum`, `$method`, `$attr`, `$cslf`, `$fslf`, `$build`, `$namespace`, `$assign`), containers (`$list`...`$hash_table`, `$vec`, `$mat`, `$tensor`), hardware sync (`$trigger`, `$clock`, `$counter`, `$en`, `$dis-en`, `$statemachine`), ML parametric (`$param`..`$ppl`), tensor algebra (`$matmul`..`$einsum`), runtime services (`$gc`, `$dfrag`, `$process`, `$start`, `$pause`, `$restart`, `$count`).
7. **Forward compatibility**: new keywords are introduced only with the `$` sigil, so adding a keyword can never break existing identifiers (Rust-edition style problems `async`/`try`/`gen` do not occur); bare aliases are added only after an edition boundary (`$edition` in `registrar.pkg.yml`).
8. **Tooling**: `vetra explain E0811` and `vetra fmt` rewrite deprecated spellings; `vetra check --strict-phase0` additionally rejects `__xxx__` anywhere in user code.

