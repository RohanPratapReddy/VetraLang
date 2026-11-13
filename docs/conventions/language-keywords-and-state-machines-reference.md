# VETRA (`.vtra`) — CANONICAL LANGUAGE GRAMMAR, KEYWORDS & STATE MACHINES REFERENCE MANUAL

- **NOTE**: This reference manual represents the canonical specification for the foundational building blocks of Vetra, including buffer/register topologies, execution threading architectures, data types, the complete 89 native keywords dictionary, escape sequences, all 11 computational state machine models, and the full operator matrix.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Special Phase-0 engine-only `__xxx__` identifiers (`12`/`28`/`60` char width law, closed registry, zero class/function exceptions) and class anti-dunder visibility markers (`$_` / `_$`) are defined in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: Semicolons (`;`) are optional at balanced end-of-line (`EOL`) across Compiler, Interpreter, and Debugger (though explicit `;` remains Vetra's best practice; [`constants,notations-and-operators.md`](constants,notations-and-operators.md)). Furthermore, with Phase-0 **`__par_dep__ <- "on"`** (default), 2 pseudo-parallel-concurrent $\Delta$-offset workers allow `$fn`/`$cls`/`$struct`/containers in any top-to-bottom source order (while keeping independent definitions at the top and dependent ones below remains best practice). Hardware/software/customizable interrupts (`intr`, `$@ InterruptHandler`, `$@ CustomInterrupt`, `InterruptDisableGuard`, `IsrErrorBridge`) are specified in [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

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

```vetra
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

# 4. THE CANONICAL 89 NATIVE KEYWORDS DICTIONARY (keywords)

The core language grammar is driven by an authoritative set of native keywords (including the core 78 plus tensor & linear algebra keywords `$matmul`, `$elemul`, `$tprod`, `$dotprod`, `$eigval`, `$eigvec`, `$diagconv`, `$einsum`, and containers `$vec`, `$mat`, `$tensor`):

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
| **`$ins`** / **`ins`**                   | Native Keyword      | to define for class object instance within class works just like self inside python                                                                                                                                                                                                                                                                                |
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
| **`$vec`** / **`vec`**                   | Native Keyword      | rank-1 algebraic vector container (`$vec<T, N>` / `$vec<T>`) supporting SIMD alignment, geometric dot/cross products (`*@`, `%*`), Hadamard scaling (`@*`), and prefix scans (`containers-vector,matrix,tensor-and-polynomials.md`)                                                                                                                            |
| **`$mat`** / **`mat`**                   | Native Keyword      | rank-2 algebraic matrix container (`$mat<T, R, C>` / `$mat<T>`) supporting strided layouts, matrix multiplication (`@`), Hadamard (`@*`), Frobenius inner (`*@`), decompositions, eigensolvers, and matrix calculus                                                                                                                                               |
| **`$tensor`** / **`tensor`**             | Native Keyword      | rank-$N$ generalized multidimensional tensor container (`$tensor<T, [Dims...]>` / `$tensor<T, Rank>`) supporting zero-copy strided views, batch `@`, broadcasting `@*`, outer `@@`, contraction `*@`, zero-memory diagonal `$diagconv`, and `$einsum`                                                                                                          |

### Concrete Keyword Ingestion Examples:

```vetra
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
label: label_equal;
    hlt;
label: label_end;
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
$var: v3 <- $vec<f64, 3>[1.0, 2.0, 3.0]
$var: M3 <- $mat<f64, 3, 3>::eye()
$var: T4 <- $tensor<f32, [8, 3, 224, 224]>::zeros()
$var: v_res <- M3 @ v3
$var: v_dot <- v3 *@ v_res
```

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

The **`$@`** operator acts identically to Python `@` stacking ergonomics (`outer(inner(target))` bottom-up wrap order), while extending decoration universally across **every** construct in Vetra—and eliminating nested closure boilerplate through [`std-decorators-library.md`](../std/core/std-decorators-library.md) (`$std::decorators`, built into **`$default`**).

## 1. Universal `$@` Target Attachment Matrix

| Target Construct         | Keyword(s) Decorated Above                                            | What `$@` Attaches / Transforms                                                                                                                                                                                                                    |
| :----------------------- | :-------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Functions & Routines** | `$fn`, `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine` | Wraps with flat `$before`/`$after`/`$around`/`$on_error`/`$finally` hooks OR upgrades to async M:N routine/worker execution (`$std::routines`).                                                                                                    |
| **Classes**              | `$cls`, `$obj`                                                        | Mixes in methods (`$mix_methods`), fields, `$build` hooks, worker pools, or lifecycle controllers—without Python metaclasses.                                                                                                                      |
| **Structs**              | `$struct`                                                             | Injects cache-aligned fields (`@align(64)`), headers (`$mix_fields`), or `$micro_frame`/`$tc` descriptors cleanly at zero cost.                                                                                                                    |
| **Containers & Buffers** | `$buf`, `$arr`, `$list`, `$queue`, `$dict`, `$set`, `$chan`, `$deque` | Upgrades backing storage (`ChaseLevWorkStealingDeque`, `BoundedMpmcChanRing`, `SuperscalarReorderBuffer`) or intercepts `$on_push`/`$on_pop`.                                                                                                      |
| **State Machines**       | `$stmac`                                                              | Attaches supervisory FSMs, guard enforcers, or transition loggers (`$on_transition`) while strictly keeping every state as an individual `$struct: $state_...`.                                                                                    |
| **Pipelines**            | `$pl` / `$pipeline`                                                   | Attaches microprocessor stage observers (`$on_stage`), hazard stall recovery (`$on_stall`), `$rob` commit checks, `$tc` watermark governors, or full executable `$flowchart` graphs (`$std::flowchart` dependency via `std-flowchart-library.md`). |
| **Usage Sites & Blocks** | Function calls, `for`/`$par_for` loops, `{ ... }` blocks              | Applies `$@` decorators inline to one specific call or scoped block without altering the global definition.                                                                                                                                        |

## 2. Attaching `$@` Across Every Construct Category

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

# 15. CONCURRENCY MEMORY MODEL, `$vmem` COHERENCE & ASYNC CANCELLATION (`GAP-CONV-14`, `GAP-SD-04`)

## 1. `MemoryOrder`, `$fence` & Happens-Before Axioms (`GAP-CONV-14`)
Vetra adopts the C++20/Rust sequentially-consistent data-race-free (SC-DRF) memory model extended with explicit `$vmem` tier/device scopes:

| `MemoryOrder` Variant | Ordering Guarantee | Valid Operations |
| :--- | :--- | :--- |
| `MemoryOrder::Relaxed` | Atomicity only; no cross-thread ordering | `load`, `store`, `rmw`, `$fence` |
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
  3. **Channel Synchronization (`$chan`)**: Sending message `m` on `$chan<T>` happens-before receiving `m` from `$chan<T>`.
  4. **Routine Spawn & Join (`$routine`)**: Spawning `$spawn` / `~>` happens-before the child routine's entry; child routine termination happens-before `$await` / `join()` returning.
- **`$vmem` Cross-Device Coherence Axioms (CPU $\leftrightarrow$ GPU $\leftrightarrow$ MPU $\leftrightarrow$ CXL 3.0)**:
  - Within `$tier0_cache` / `$tier2_dram` (CPU SMP), hardware MESI/MOESI maintains cache coherence; `MemScope::Process` suffices.
  - Across heterogeneous tiers (`$tier1_vram` GPU VRAM, `$tier3_cxl` CXL 3.0, MPU scratchpads), **caches are not implicitly coherent across PCIe/DMA** unless hardware CXL.cache is active:
    1. Producer must flush/release with `$fence(MemoryOrder::Release, MemScope::System)` (or `$dma_commit()`).
    2. Consumer must invalidate/acquire with `$fence(MemoryOrder::Acquire, MemScope::System)` (or `$dma_wait()`) before reading.
- **Error Codes**:
  - `E3000`-range (`InvalidMemoryOrder`): `load` with `Release`/`AcqRel` or `store` with `Acquire`/`AcqRel` is a compile-time error.
  - `E3000`-range (`DataRaceViolation`): Unsynchronized shared mutable access without `$atomic` or `$borrow_checker` exclusivity.
  - `E5000`-range (`CrossTierCoherenceFault`): Reading/writing a cross-device `$vmem` mapping (`$tier1_vram` / `$tier3_cxl`) without a matching `MemScope::System` fence or DMA barrier.

## 2. Standard `Deadline` & `CancelToken` Trailing Parameter Convention (`GAP-SD-04`)
All blocking or asynchronous I/O, network, database, and file operations in `$std::*` follow the **trailing optional parameter convention**:
- **Canonical Signature**:
  `$fn: "op"(..., deadline: Option[$std::time::Deadline] <- Option::None, cancel: Option[$std::sync::CancelToken] <- Option::None) -> Result[T, E]`
- **Semantics**:
  1. `Deadline` (`Deadline::after(Duration)`, `Deadline::at(Instant)`) bounds absolute wall-clock completion; expiry returns `TimeoutError` (`E7300`-range / `E3000`-range).
  2. `CancelToken` (created via `CancelSource::new()`, cancelled via `source.cancel()`, derivable via `token.child()`) enables structured cooperative cancellation; cancellation returns `CancelledError` (`E3000`-range).
  3. Passing `Option::None` for either parameter incurs **zero allocation** and zero timer registration overhead. Raw `f64 timeout_s` parameters are deprecated for new `$std` APIs.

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
    deadline: Option[Deadline] <- Option::Some(Deadline::after(Duration::from_millis(250))),
    cancel: Option[CancelToken] <- Option::None
) -> Result[uint64, str] {
    $select {
        $case: val <- rx.recv() => $ret Result::Ok(val),
        $case: _ <- deadline_wait(deadline) => $ret Result::Err("deadline expired"),
        $case: _ <- cancel_wait(cancel)     => $ret Result::Err("cancelled"),
    }
}
```

---

# 16. SUPPLEMENTAL REFERENCE: CROSS-LANGUAGE KEYWORD, MEMORY-MODEL & DECORATOR COMPARISON

## 1. Cross-Language Keyword & Concurrency Memory-Model Comparison

| Aspect | Vetra | C (C23) | C++ (C++23) | Python (3.12+) | Rust | Java (21+) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Keyword sigil | `$xxx` (canonical, unshadowable) | bare ASCII (`_Alignas`, etc.) | bare ASCII | bare ASCII (35) + soft keywords | bare ASCII + `r#` raw idents | bare ASCII |
| Concurrency model | H-T-W-R multi-scale routines + `$chan` + `$borrow_checker` | `<threads.h>` + `<stdatomic.h>` | `std::thread` / `jthread` + `std::atomic` | `asyncio` / `threading` (GIL / PEP 703) | `Send`/`Sync` + `std::sync::atomic` | Virtual threads + JMM |
| Memory ordering & fences | `MemoryOrder::{Relaxed..SeqCst}` + `$fence` + `$vmem` `MemScope` | `memory_order_*` + `atomic_thread_fence` | `std::memory_order` + `atomic_thread_fence` | GIL / atomic locks | `Ordering::{Relaxed..SeqCst}` + `fence` | `VarHandle` opaque/acquire/release/volatile |
| Cancellation & deadlines | Trailing `Deadline` + `CancelToken` | manual | `std::stop_token` | `asyncio.timeout` | `tokio_util::CancellationToken` | `Future.cancel` / structured concurrency |
| Data-race guarantee | Compile-time `$borrow_checker` + `$atomic` | UB on data race | UB on data race | Runtime GIL / locks | Compile-time UB-free in safe Rust | No tearing (except non-volatile `long`/`double` legacy), racy visibility |
| Decorator syntax | `$@` (bottom-up composition on any construct) | None | Attributes `[[...]]` | `@decorator` (functions/classes) | `#[attr]` / proc macros | `@Annotation` |

## 2. `$@` Decorator Composition & Keyword Edge Cases
1. **Bottom-Up `$@` Evaluation**: When multiple `$@` decorators are stacked, the nearest decorator wraps the target first (`$@ A \n $@ B \n target` evaluates as `A(B(target))`), matching Python `@` semantics.
2. **Target Kind Check**: Applying a `$dec: "..." for [Struct]` decorator to a `$fn` or `$stmac` fails at compile time with a target-kind mismatch error.
3. **Unshadowable `$xxx` Keywords**: User variables cannot shadow `$`-prefixed keywords (`$if`, `$for`, `$main`, `$var`); bare aliases (`if`, `for`, `while`) are also reserved in statement position.
4. **H-T-W-R Tier Safety**: `$pico_routine` and `$nano_routine` bodies must be non-blocking and stack-free (no heap allocation or blocking I/O); violating this triggers a `E3000`-range concurrency diagnostic.

## 3. Platform, Testing & Cross-Links
- **Hardware Memory Ordering**: On `x86_64` (TSO), `Acquire`/`Release` emit zero fence instructions (`MOV` + compiler barrier) and `SeqCst` stores emit `MFENCE` or `XCHG`; on `aarch64` and `riscv64` (weakly ordered), `Acquire`/`Release` lower to `LDAR`/`STLR` or `fence rw,rw`.
- **Testing**: Run `vetra check --strict-phase0 --strict-stmac` and `vetra test --deadlock-check` on all `$stmac` and multi-scale routine suites.
- **Cross-Links**:
  - State-machine deep dive: [`state-machines.md`](state-machines.md)
  - Operators & precedence: [`constants,notations-and-operators.md`](constants,notations-and-operators.md)
  - Concurrency & atomics stdlib: [`std-concurrency-library.md`](../std/core/std-concurrency-library.md)
