# CONDITIONAL, CONTROL FLOW AND LOOPS SPECIFICATION

- **NOTE**: This specification formally defines all conditional operators, relational evaluations, structured branching statements, pattern matching constructs, iterative loop primitives, low-level jump/call instructions, hardware interrupts, exception handling, and first-class conditional logic containers (`$cl`).
- **NOTE**: Semicolons (`;`) at line endings are optional (`EOL` terminates balanced statements identically in compiler, interpreter, and debugger), though explicit `;` remains strongly recommended best practice ([constants,notations-and-operators.md](constants,notations-and-operators.md)). For compile-time symbol-existence conditional directives (`$iffn`, `$ifcls`, `$ifstruct`, ..., `$elif`, `$else`, `$endif` — distinct from runtime `$if`/`else`), see [`directives-and-build-profiles.md`](directives-and-build-profiles.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: All state representations in state machines and conditional state transitions must strictly be individual `$struct` definitions.
- **NOTE**: **Execution class** of every construct in this file is classified in §19: conditionals, `switch`/`$match`, loops and the `cmp`/`j*` family are pure-local; `await`, `$select`, `$spawn`/`~>` and I/O inside loops are `ASYNC`; only `intr`, `dis-en intr` regions, `hlt`, `$fence` and the engine gates (top-half ISR ack, atomic `__pipeline__` slot commit, TLB/page-table commit, capability/ECC trap, constant-time zeroization, strict durability fence) are `SYNC-GATE`.
- **NOTE**: Constructs not yet defined by the conventions are tagged `PENDING CONVENTION (R2-A1-nn)` and logged in `.dmp/.oth/round2/gaps/A1.md`; control-flow diagnostics without a numeric registry code are listed symbolically in §20.3.

## Table of Contents
1. Conditional Operators & Relational Evaluation
2. Structured Conditional Branching
3. Pattern Matching & Switch Constructs
4. Loop Primitives & Iteration Constructs
5. Low-Level Flow Control & Processor Jumps (incl. §5.6 jump rules)
6. Guarded Execution, Interrupts & Fault Handling (incl. §6.4 typed-error mapping)
7. Asynchronous & Real-Time Flow Control
8. First-Class Conditional Logic Containers (`$cl`)
9. Parallel & Bulk Control Flow Dynamics (SISE / SIME / MISE / MIME)
10. Multi-Scale Routine Dispatch, Channel Select & Pipelined Flow Control
11. Canonical Control-Flow & Loop Speculation State Machine
12. Vectorized Tensor Contractions Superseding Nested Loops
13. Iterative Convergence Loops & Polynomial Root-Finding
14. Labeled Loops, Expression-Valued Control Flow, `if let` / `while let`
15. Extended Pattern Matching (`switch`, `$match`, exhaustiveness, lowering)
16. Compile-Time Conditionals (`if $comptime`, `@cfg`, `$iffn` family)
17. Error-Flow Control Inside Branches & Loops
18. Iteration Protocols in Loop Headers (ranges, iterators, generators)
19. Execution Class, Determinism & Hyper-Async Control Flow
20. Supplemental Reference (comparison, edge cases, diagnostics, complexity, platforms, migration)

---

# 1. CONDITIONAL OPERATORS & RELATIONAL EVALUATION

- **NOTE**: Relational operations compare variables, pointers, registers, arrays, and numerical values. Relational operators support both scalar evaluations and multi-dimensional tensor/buffer comparisons.

## 1.1 Equivalence Comparison (== vs ===)
- `==`: **Similar comparison**. Evaluates equivalence with automatic numerical and type coercion between compatible types; for floating-point and continuous values it is an epsilon comparison $|a - b| \le \epsilon$ ([`constants,notations-and-operators.md`](constants,notations-and-operators.md) §3.1), where `ε` is the type's `T::EPSILON` scaled by `max(|a|, |b|, 1)` unless a `tolerance <-` scope overrides it.
- `===`: **Exact comparison**. Evaluates strict equivalence; requires identical data type, bit-width, and bit-exact value.

```vetra
# Similar comparison with type coercion
if (int32:10 == float32:10.0){
    # Evaluates true: values represent equivalent mathematical quantity
}

# Exact comparison (strict type and value equality)
if (int32:10 === float32:10.0){
    # Evaluates false: types differ (int32 !== float32)
}
if (int32:10 === int32:10){
    # Evaluates true: exact value and exact type match
}
```

## 1.2 Scaled & Exponential Inequalities (>, >>, >>>, <, <<, <<<)
- `>`: Standard strict greater-than inequality.
- `>>`: **Way greater than**. Evaluates whether the left operand exceeds the right operand by more than one order of magnitude: $a > 10 \cdot b$ (authoritative table: [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §3.2).
- `>>>`: **Exponentially way greater than**. Evaluates asymptotic or exponential divergence: $a > 1000 \cdot b$ or $a \gg e^b$ (the earlier draft thresholds `b^2` / `100*b` in this file were inconsistent with the constants doc and are superseded).
- `<`: Standard strict lesser-than inequality.
- `<<`: **Way lesser than**. Evaluates whether the left operand is smaller by more than one order of magnitude: $a < b / 10$.
- `<<<`: **Exponentially way lesser than**. Evaluates asymptotic decay / lower divergence: $a < b / 1000$.

```vetra
# 1. Standard threshold comparison
if (pressure > baseline_pressure){
    log("Pressure above baseline");
}

# 2. Order of magnitude spike
if (temperature >> nominal_temp){
    trigger emergency_cooling;       # 10x spike detected
}

# 3. Exponential divergence
if (divergence_metric >>> error_margin){
    intr(0xFA);                      # trigger fatal fault interrupt
    hlt;
}

# 4. Way lesser inequality
if (residual_power << minimum_operational){
    pause non_essential_subsystems;
}

# 5. Exponentially way lesser inequality
if (noise_floor <<< signal_amplitude){
    enable high_precision_filtering;
}
```

## 1.3 Strict & Coercive Relational Thresholds (>=, >==, <=, <==)
- `>=`: Greater than or similar to: $a > b \lor a == b$ (allows numerical coercion).
- `>==`: Greater than or exactly equal to: $a > b \lor a === b$ (requires strict type/value equality on the equality condition).
- `<=`: Lesser than or similar to: $a < b \lor a == b$ (allows numerical coercion).
- `<==`: Lesser than or exactly equal to: $a < b \lor a === b$ (requires strict type/value equality on the equality condition).

```vetra
if (sensor_reading >= calibration_limit){
    # Evaluates true if reading is numerically greater or similar
}

if (int64:transaction_id >== int64:checkpoint_id){
    # Requires exact int64 type matching on equality
}

if (battery_level <= low_battery_threshold){
    # Low power warning
}

if (float64:tolerance <== float64:max_drift){
    # Strict float64 precision boundary check
}
```

## 1.4 Multi-Condition Logical Chaining (&&, ||, !) & Short-Circuit Evaluation
- `&&`: Logical AND. Evaluates right operand only if left operand is true.
- `||`: Logical OR. Evaluates right operand only if left operand is false.
- `!`: Logical NOT. Inverts truth value of boolean operand.

```vetra
if ((status == "ACTIVE" || status == "STANDBY") && !(error_flag)){
    proceed_to_execution();
}
```

---

# 2. STRUCTURED CONDITIONAL BRANCHING

## 2.1 if / else if / else Statements

```vetra
if (system_load > 0.90){
    throttle_ingress_traffic();
} else if (system_load > 0.70){
    allocate_auxiliary_workers();
} else {
    maintain_nominal_flow();
}
```

## 2.2 Directional & Inline Conditional Assignments
Conditional branching can be combined directly with directional assignments (`<-` and `->`):

```vetra fragment
# 1. Inline ternary conditional assignment
target_speed <- (overheated) ? safe_speed : maximum_speed;

# 2. Right-directional conditional assignment
(payload_valid) ? processed_data : error_packet -> output_stream;

# 3. Conditional group unpacking
(state_code, status_str) <-- (is_ready) ? (0x00, "READY") : (0xFF, "PENDING");
```

## 2.3 Guard Clauses & Early Exit
- Guard expressions evaluate constraints at entry points, branching immediately via `$ret` or `jmp` to avoid nested indentation.

```vetra
$fn: $name <- "validate_and_process"(buffer){
    # Guard clauses
    if (buffer == null){ $ret -1; }
    if (buffer.length === 0){ $ret 0; }
    if (buffer.checksum !== compute_crc(buffer)){ $ret -2; }

    # Core execution proceeds unnested
    $ret transform(buffer);
}
```

---

# 3. PATTERN MATCHING & SWITCH CONSTRUCTS

## 3.1 Standard switch / case / else Branching

```vetra
switch (packet_header.op_code){
    case 0x01:
        handle_ping();
        $ret;
    case 0x02:
        handle_data_sync();
        $ret;
    case 0x0F:
        handle_shutdown();
        $ret;
    else:                            # or default:
        handle_unknown_packet();
        $ret;
}
```

## 3.2 Multi-Value and Range Matching

```vetra
switch (cpu_temperature){
    case 0 .. 50:
        fan_mode <- "LOW";
    case 51 .. 75:
        fan_mode <- "MEDIUM";
    case 76 .. 90:
        fan_mode <- "HIGH";
    case 91 .. 120:
        fan_mode <- "TURBO";
        trigger alert_light;
    else:
        intr(0x02);                  # thermal shutdown interrupt
        hlt;
}
```

## 3.3 Type-Matching and Structural Destructuring Cases

```vetra
switch (event_payload){
    case int32: code:
        process_numeric_event(code);
    case str: message:
        process_log_message(message);
    case (header, body):
        process_envelope(header, body);
    else:
        discard(event_payload);
}
```

## 3.4 Fallthrough Semantics

```vetra
switch (log_level){
    case 3:
        enable_debug_tracing();
        fallthrough;                 # cascades into next case
    case 2:
        enable_info_logging();
        fallthrough;
    case 1:
        enable_error_logging();
    else:
        $ret;
}
```

---

# 4. LOOP PRIMITIVES & ITERATION CONSTRUCTS

## 4.1 Unconditional Execution: loop { ... }
- Executes indefinitely until an explicit `break`, `jmp`, `$ret`, or `hlt` is encountered.
- Lowest overhead iteration construct, ideal for bare-metal runtimes, OS dispatchers, and hardware service loops.

```vetra
loop {
    packet = nic.poll();
    if (packet != null){
        dispatch(packet);
    }
    if (shutdown_signal_received()){
        break;                       # or jmp exit_loop;
    }
}
```

## 4.2 Bounded Iteration: for ... from ... to [step]
- **Range syntax**: `for <var> from <start> to <end> [step <val>]`
- Can iterate in forward or reverse directions across signed and unsigned indices.

```vetra
# 1. Forward bounded iteration
for i from 0 to 1024 {
    buffer[i] = 0;
}

# 2. Stepped forward iteration
for offset from 0 to 65536 step 64 {
    prefetch(&ram[offset], $level <- $l1, $intent <- read);
}

# 3. Reverse stepped iteration
for countdown from 100 to 0 step -1 {
    emit_tick(countdown);
}
```

## 4.3 Condition-First Iteration: while (cond) { ... }
- Evaluates test condition before every iteration; loop body is bypassed if initial condition is false.

```vetra
while (ring_buffer.is_not_empty()){
    item = ring_buffer.read();
    item |> process_stage;
}
```

## 4.4 Condition-Last Iteration: do { ... } while (cond);
- Encloses instructions and executes the body at least once before testing the loop condition.

```vetra
do {
    sample = adc.read_raw();
    calibrated_val = calibrate(sample);
} while (calibrated_val.is_unstable());
```

## 4.5 Post-Exhaustion Completion Blocks: while (cond) { ... } do { ... }
- Special construct where `do { ... }` specifies a cleanup/finalization block that executes strictly when `while` terminates naturally (i.e. condition evaluates to false), and is bypassed if loop exits prematurely via `break` or `jmp`.

```vetra
while (work_queue.has_pending()){
    task = work_queue.pop();
    if (task.is_poison_pill()){
        break;                       # skips the do block
    }
    execute(task);
} do {
    # Executed strictly on clean completion of all tasks
    log("Work queue successfully drained.");
    ack queue_drain_signal;
}
```

## 4.6 Collection, Array & Buffer Iteration
- High-level traversal across typed collections (`$list`, `$arr`, `$buf`, `$dict`).

```vetra
# 1. Array element traversal
Arr[int32:8] samples <- [10, 20, 30, 40, 50, 60, 70, 80];
for item in samples {
    total += item;
}

# 2. Dictionary key-value traversal
for (key, val) in connection_registry {
    if (val.is_expired()){
        purge(key);
    }
}
```

## 4.7 Loop Flow Modifiers (break, continue, pass, `$yld`)
- `break`: Immediately exits enclosing loop.
- `continue`: Skips remainder of current iteration and proceeds to next iteration.
- `pass`: No-op placeholder.
- `$yld`: Canonical generator-yield keyword (Python `yield` semantics). Produces one item for the consumer and suspends the enclosing generator/iterator `$fn`; the next pull resumes the frame immediately after the `$yld`. Bare `yield` is **not** a keyword (it is an ordinary identifier; using it as a statement is `E0811`). `$yld` is **different** from `$yield` (the cooperative scheduler yield of a `$routine`/`$micro_routine`, which produces no value and only returns the CPU to the runqueue); see [`struct,classes-and-functions.md`](struct,classes-and-functions.md) and [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md).

```vetra
for idx from 0 to 1000 {
    if (idx % 2 === 0){
        continue;                    # skip even numbers
    }
    if (idx > 500){
        break;                       # terminate loop
    }
    $yld idx;                       # yield value to consumer pipeline
}
```

---

# 5. LOW-LEVEL FLOW CONTROL & PROCESSOR JUMPS

## 5.1 Comparison Instruction (cmp) & Processor Flag Semantics
- `cmp target_a, target_b`: Evaluates difference $(target\_a - target\_b)$ without storing result, updating processor status flags:
  - **Zero Flag (ZF)**: Set if operands are equal ($a - b == 0$).
  - **Sign Flag (SF)**: Set if result is negative ($a < b$ for signed values).
  - **Carry Flag (CF)**: Set if unsigned borrow occurred ($a < b$ for unsigned values).
  - **Parity Flag (PF)**: Set if lowest byte of result contains an even number of set bits.

```vetra
cmp reg_0, reg_1;                    # updates ZF, SF, CF, PF flags
```

## 5.2 Conditional Jump Instructions
- Hardware branch instructions branching to a target `label`:
  - `jz <label>`: Jump if Zero / Equal (ZF = 1).
  - `jnz <label>`: Jump if Not Zero / Not Equal (ZF = 0).
  - `jc <label>`: Jump if Carry / Below (CF = 1).
  - `jnc <label>`: Jump if Not Carry / Above or Equal (CF = 0).
  - `jp <label>`: Jump if Positive (SF = 0).
  - `jn <label>`: Jump if Negative (SF = 1).
  - `jpe <label>`: Jump if Parity Even (PF = 1).
  - `jpo <label>`: Jump if Parity Odd (PF = 0).

```vetra
cmp r_val, r_limit;
jz label_exact_match;
jc label_underflow_detected;
jn label_negative_drift;

# Execution paths
label label_exact_match;
    $ret "EXACT";

label label_underflow_detected;
    $ret "UNDERFLOW";

label label_negative_drift;
    $ret "NEGATIVE";
```

## 5.3 Unconditional Jumps (jmp, goto, label)
- `jmp <label>` / `goto <label>`: Transfers program counter unconditionally to destination label.
- `label <name>`: Designates an execution branch target.

```vetra
jmp skip_payload;

label execute_payload;
    process_raw_buffer();
    jmp finish;

label skip_payload;
    log("Payload bypassed.");

label finish;
    $ret;
```

## 5.4 Subroutine Call Stack Operations (call, `$ret`)
- `call <routine>`: Pushes current instruction pointer onto call stack and transfers execution to target routine.
- `$ret [val]`: Pops (bare `ret` is not a keyword; `E0811`) return address from stack and resumes caller execution, optionally returning a value.

```vetra
call compute_fast_hash;
# returns here upon $ret
log("Hash computed.");

label compute_fast_hash;
    hash_reg = crc32(input_buf);
    $ret;
```

## 5.5 Execution Halting & Core Control (hlt)
- `hlt`: Halts CPU instruction execution until an external hardware interrupt is serviced, or stops execution context.

```vetra
if (fatal_hardware_error){
    intr(0xFF);
    hlt;                             # halt core execution indefinitely
}
```

---

## 5.6 Rules for Low-Level Jumps (`jmp`, `goto`, `label`, `call`, `cmp`/`j*`)
1. **Scope**: a `label` is visible only inside the function (or `$cl` body) that declares it; `jmp`/`goto`/`jz`... to a label in another function is `E_UNDECLARED_LABEL`; use `call` for cross-function transfer.
2. **No jump into a nested scope** and none that bypasses a variable initialisation or a `$defer` registration that is still in scope at the target (`E_JUMP_BYPASSES_INIT`, same band as the label codes; C++ `goto` crossing initialization is ill-formed for the same reason). Jumping **out** of scopes runs their `$defer`s and `$drop`s in LIFO order exactly as `break` would.
3. **Flags**: `cmp a, b` writes ZF/SF/CF/PF as an abstract flag register private to the current function; flag state does not survive a `call`, a `$yield`, an `await` or an interrupt boundary, so `cmp` and the `j*` that consumes it must be in the same basic-block sequence with no intervening call (`E_STALE_FLAGS`). On x86-64 this maps to `cmp` + `jcc`; on ARM64 to `cmp` + `b.cond` with `jc`=`b.lo`, `jnc`=`b.hs`, `jn`=`b.mi`, `jp`=`b.pl`; `jpe`/`jpo` (parity of the low byte) are synthesised (`x86`: `jp`/`jnp`, ARM64: `cnt` + `tbz`) because ARM64 has no parity flag.
4. **Signedness**: `jc`/`jnc` follow unsigned order, `jn`/`jp` the sign flag; for signed `<`/`>` use the high-level `if`; the assembler-level signed-overflow flag (OF) is intentionally not exposed, so signed comparisons through `cmp`/`j*` alone are rejected (`E_SIGNED_CMP_NO_OF`).
5. **`call` / `$ret`**: `call f` pushes the return address on the hardware/shadow call stack; with CET (x86-64) or PAC/BTI (ARM64) enabled the return is checked against the shadow stack / authenticated address, so `call`/`$ret` must be balanced (a `$ret` without a matching `call` is `E_RET_UNBALANCED`).
6. **Hosted profiles**: these instructions are legal in `$baremetal`, `$bootstrap` (Vetra-0 subset) and inline low-level blocks; in application profiles the optimizer treats them as structured control flow and may canonicalize them (loop recognition), so address-taking of labels is not permitted.
7. **Execution class**: all of §5 is pure-local except `hlt` (`SYNC-GATE` under `$baremetal`, see §19).

---

# 6. GUARDED EXECUTION, INTERRUPTS & FAULT HANDLING

## 6.1 Structured Exception Handling (try, catch, except, error)
- `try`: Marks guarded block.
- `catch`: Intercepts general errors.
- `except`: Catches specific error types.
- `error`: Throws/raises an error condition.

```vetra
try {
    if (divisor === 0){
        error "DivisionByZeroError: divisor cannot be zero";
    }
    result = dividend / divisor;
} except ("DivisionByZeroError"){
    log("Handling division by zero - fallback to default");
    result = 0;
} catch (err){
    log("Generic fault intercepted: " + err);
    result = -1;
}
```

## 6.2 Hardware & Software Interrupts (intr)
- Triggers hardware interrupt lines or software traps:

```vetra
intr(0x80);                          # System call software interrupt
intr(0x01);                          # Debug breakpoint interrupt
intr(0xFA);                          # Multi-core voting discrepancy interrupt
```

## 6.3 Interrupt & Feature Enable/Disable Controls (en, dis-en)
- `en`: Enables interrupts or peripheral subsystem lines.
- `dis-en`: Disables / masks interrupts or peripheral subsystem lines.

```vetra
# Critical section protection
dis-en intr;                         # disable all interrupts (enter critical section)
update_shared_memory_pointer();
en intr;                             # re-enable interrupts

# Channel-specific enable/disable
en dma_channel_0;
dis-en timer_irq_4;
```

---

## 6.4 Mapping of the Short-Form `try` / `catch` / `except` / `error` to the Typed Error Model
The short statement forms of §6.1 are the surface of the full model in [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) and [`std-errors-library.md`](../std/core/std-errors-library.md):

| Short form (this file) | Typed form | Notes |
| :--- | :--- | :--- |
| `error "Kind: text";` | `$throw KindError("text");` for exception objects, or `$ret Result::Err(...)` for algebraic errors | the string form is sugar creating a `RuntimeError` whose `kind` is the text before the first `:`; library code should prefer typed errors |
| `except ("Kind") { }` | `$catch (KindError e) { }` | matches by type name; a string that names no registered type is a compile warning |
| `catch (err) { }` | `$catch (Exception e) { }` (catch-all for exceptions, **not** for `$panic`) | `$panic` is caught only by `$recover` |
| `try { } ... ` without `finally` | add `$finally { }` or `$defer { }` for cleanup | `$defer` is preferred (LIFO, scope-based) |

Order of evaluation: `except` clauses are tested top-to-bottom before the general `catch`; the first match wins; an unmatched error propagates after the scope's `$defer`s ran. Algebraic `Result[T, E]` values are never caught by `try`/`catch` (use `?` or `$match`). Execution class: the happy path of `try` is zero-cost and pure-local; a `catch` that awaits is `ASYNC` and runs on the routine's own frame.

---

# 7. ASYNCHRONOUS & REAL-TIME FLOW CONTROL

## 7.1 Asynchronous Execution Guards (async, await, ack)
- `async`: Spawns asynchronous task.
- `await`: Yields/blocks current execution until task completes.
- `ack`: Sends acknowledgement signal for completed task.

```vetra
$async task_handle = fetch_remote_dataset(url);
# Continue background work
do_local_preprocessing();

# Await completion and acknowledge
data = await task_handle;
ack task_handle;
```

## 7.2 Clocking and Event Triggering (clock, trigger)
- `clock <target>`: Steps synchronous clocked state machines, registers, counters, or traffic controllers.
- `trigger <target>`: Fires asynchronous event or counter advancement.

```vetra
# Synchronous clock advancement
clock hardware_counter;
clock state_machine_core;

# Asynchronous event trigger
trigger emergency_cutoff;
trigger cache_coherence_sync;
```

## 7.3 Lifecycle Execution Controls (start, pause, restart, hlt)

```vetra
start data_pipeline;
pause data_pipeline;
restart data_pipeline;
hlt data_pipeline;
```

---

# 8. FIRST-CLASS CONDITIONAL LOGIC CONTAINERS ($cl)

- **NOTE**: The `$cl` construct creates a reusable, named container for complex decision matrices, business rules, routing tables, and pattern matching.
- **NOTE**: use `$` only when building conditional logic container for the first time and `@` for modifying it.

## 8.1 Building a Conditional Logic Container for the First Time

```vetra
$cl: $name <- "ingress_traffic_rules"{
    # Priority arbitration
    switch (packet.priority){
        case 0:
            $ret "FAST_PATH";
        case 1:
            $ret "STANDARD_PATH";
        case 2:
            $ret "BULK_PATH";
        else:
            $ret "DROP";
    }

    # Anomaly detection guard
    if (packet.size >> max_expected_size){
        trigger packet_quarantine;
        $ret "QUARANTINE";
    }

    # Exact threshold verification
    if (packet.checksum === expected_checksum){
        $ret "VALID";
    } else {
        $ret "INVALID";
    }
}
```

## 8.2 Modifying a Conditional Logic Container

### a. Adding rules or cases
```vetra fragment
@cl: "ingress_traffic_rules".add{
    case 3:
        $ret "BACKGROUND_TELEMETRY";
}
```

### b. Changing rule evaluations
```vetra fragment
@cl: "ingress_traffic_rules".chg{
    switch (packet.priority){
        case 0: $ret "ULTRA_LOW_LATENCY_PATH";
    }
}
```

### c. Removing a rule
```vetra fragment
@cl: "ingress_traffic_rules".rm{
    case 3;
}
```

### d. with overload
```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@cl: "ingress_traffic_rules"{
    case 0: $ret "PRIORITY_OVERRIDE";
}
```

### e. with namespace
```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@cl: "ingress_traffic_rules"{
    case 0: $ret "NAMESPACED_OVERRIDE";
}
```

## 8.3 Binding $cl into Pipelines and State Machines

```vetra
# 1. Pipeline integration
$pl: ($name <- "routed_data_pl"; $threading <- SIME){
    $pu: {$type: "cpu"; $cores: 8;};
    $cl: "ingress_traffic_rules";

    $stage: 1 <- $routine:"route_stage"(packet){
        decision = ingress_traffic_rules.evaluate(packet);
        if (decision === "DROP"){
            $ret null;
        }
        $ret packet;
    };
}

# 2. State machine transition integration (Every state as an individual $struct)
$struct: $name <- "IdleState"{ int32 id <- 0; }
$struct: $name <- "ProcessingState"{ int32 id <- 1; }
$struct: $name <- "ErrorState"{ int32 id <- 2; }

$stmac: ($name <- "decision_fsm"; $model <- "finite-state-machines"){
    $states: [$struct:IdleState, $struct:ProcessingState, $struct:ErrorState];
    $init: $struct:IdleState;
    $cl: "ingress_traffic_rules";

    $transition: (from: IdleState, to: ProcessingState, on: trigger, if: ingress_traffic_rules.evaluate(event) === "VALID");
}
```

---

# 9. PARALLEL & BULK CONTROL FLOW DYNAMICS

## 9.1 SISE Serial Control Flow & Deterministic Branching
- In SISE (Single Instruction Single Execution) environments, instructions and conditional branches execute deterministically on a single core / single thread without concurrency hazards or race conditions:

```vetra
$bulk: ($name <- "sise_deterministic_flow"; $model <- SISE){
    $pu: {$type: "cpu"; $cores: 1; $threads: 1;};

    $stage: 1 <- $routine:"process_telemetry"(packet){
        if (packet.id === 0){
            $ret handle_header(packet);
        } else if (packet.id > 1000){
            $ret handle_extended(packet);
        } else {
            $ret handle_standard(packet);
        }
    };
}
```

## 9.2 SIME Vectorized Branching & Masking (Divergence Handling)
- In data-parallel SIME (Single Instruction Multiple Execution) processing, conditional branches execute via **predication / active lane masking** rather than hardware instruction jumps:

```vetra
$bulk: ($name <- "vector_predication_engine"; $model <- SIME){
    $pu: {$type: "gpu"; $cores: 2048; $threads: 4096;};

    $kernel: $fn:"vector_clamp"(Arr[float32:4096] data, float32 min_val, float32 max_val){
        # Execution is vectorized across 4096 elements simultaneously
        # Conditional branches form hardware predication masks
        if (data < min_val){
            data = min_val;          # active only for lanes where condition is true
        } else if (data > max_val){
            data = max_val;          # active only for lanes where else-if condition is true
        }

        $ret data;
    }
}
```

## 9.3 MISE Redundant Voting & Lockstep Convergence
- In high-reliability MISE (Multiple Instruction Single Execution) systems, multiple divergent instruction algorithms evaluate identical inputs and converge via a voting arbiter:

```vetra
$bulk: ($name <- "mise_control_voter"; $model <- MISE){
    $pu: {$type: "cpu"; $cores: 3; $threads: 3;};
    $target: &actuator_lock;

    $vote: (mode: majority_exact){
        if ($consensus){
            $target <- $consensus_value;
        } else {
            intr(0xFA);              # voting fault interrupt
            hlt;
        }
    }
}
```

## 9.4 MIME Distributed Flow Control & Scatter-Gather Coordination
- In massively distributed MIME (Multiple Instruction Multiple Execution) systems, control flow spans multiple execution handles, message passing queues, and synchronization barriers:

```vetra
$bulk: ($name <- "mime_orchestrated_flow"; $model <- MIME){
    $pu: {
        $type: "gpu";
        $cores: 4096;
        $handles: ["h_ingest", "h_filter", "h_egress"];
    };

    $handle: "h_ingest" <- $async $fn:"ingest_step"(){
        while (source.has_data()){
            batch = source.next();
            if (batch.is_corrupted()){
                continue;            # skip bad frames
            }
            scatter(batch, handles: ["h_filter"], chunk_size: 1024);
        }
        ack "h_ingest";
    };

    $handle: "h_filter" <- $async $fn:"filter_step"(chunk){
        result = chunk |> processing_pipeline;
        ack "h_filter";
        $ret result;
    };

    $handle: "h_egress" <- $async $fn:"egress_step"(){
        gather(handles: ["h_filter"], target: unified_output);
        ack "h_egress";
    };
}
```

---

# 10. MULTI-SCALE ROUTINE DISPATCH, CHANNEL SELECT & PIPELINED FLOW CONTROL

## 10.1 Asynchronous Multi-Scale Spawning (`$spawn` / `~>`) & WaitGroups
- Any `$routine`, `$micro_routine`, or `$nano_routine` can be launched asynchronously onto the active `$traffic_controller` (`$tc`) without blocking the caller using `~>` or `$spawn`:

```vetra
$var: RoutineWaitGroup wg <- RoutineWaitGroup::new();

for ($var: i32 i <- 0; i < 10000; i++) {
    wg.add(1);
    ~> $micro_routine:"process_chunk"(chunks[i], &wg);   # Enqueues into local worker Chase-Lev deque
}

$await wg.wait();   # Yields current routine cleanly without blocking underlying OS thread or SMT hyperthread
```

## 10.2 Multi-Channel Non-Blocking Selection (`$select`)
- Directly modeled after Go `select`, `$select` atomically polls multiple typed `$chan[T]` queues, firing the first ready communication arm (random tie-breaking across multiple ready arms to avoid starvation) or falling through to `$default` / `$timeout`:

```vetra
$select {
    case pkt <- ingress_ch: {
        ~> $nano_routine:"fast_classify"(pkt);
    }
    case tx_ack_ch <- result_frame: {
        metrics.sent_count++;
    }
    case $timeout(250us): {
        $tc:"dataplane".trigger_heartbeat();
    }
    $default: {
        $yield;   # Cooperatively yields micro-routine continuation frame
    }
}
```

## 10.3 Parallel Bulk Worker Loops (`$par_for`)
- `$par_for` partitions bulk ranges dynamically across `$worker_pool` hyperthreads/routines, combining work-stealing with SIMD/`$nano_routine` inner lowering:

```vetra
$par_for: ($idx in 0..1_000_000; $pool <- "bulk_workers"; $tier <- "nano_routine"; $chunk <- 256) {
    output_arr[$idx] <- (input_arr[$idx] * alpha) + beta;
}
```

## 10.4 Pipeline Flow Control Directives (`$stall`, `$forward`, `$flush`)
Inside pipelined `$pl` loops and conditional guards, hardware-style hazards are controlled explicitly:
- **`$forward(from_stage, to_stage, reg)`**: Bypasses computed results directly from `EX`/`MEM` latches back to `ID`/`EX` consumers to prevent pipeline bubbles.
- **`$stall(cycles | condition)`**: Holds earlier pipeline stages (`IF`/`ID`) while injecting a no-op bubble downstream when `$tc` signals downstream saturation (`>$high_watermark`).
- **`$flush(target_stage)`**: Discards in-flight speculative `$micro_routine`/`$nano_routine` tokens behind a mispredicted branch or exception and resets `$rob` tail pointer cleanly.

```vetra
if (branch_mispredicted == true) {
    $flush(stages: ["IF", "ID", "EX"], rob: &active_rob);
    pc <- correct_target_addr;
} else if (load_use_hazard == true) {
    $stall(stages: ["IF", "ID"], cycles: 1);
} else {
    $forward(from: $latch[EX_MEM].alu_out, to: $latch[ID_EX].op_a);
}
```

---

# 11. CANONICAL CONTROL-FLOW & LOOP SPECULATION STATE MACHINE (`$stmac`)

All hardware-predicated loops, branch-target caches, and speculative `$pl` control-flow blocks enforce the strict Vetra state-struct invariant where every state in `$stmac` is backed by a dedicated `$struct: $state_*`:

```vetra
# Explicit State Struct Definitions (1 $struct: $state_* per state)
$struct: $state_ctrl_idle         { $entry_pc: u64; $branch_history: u32; }
$struct: $state_ctrl_predicated   { $active_mask: m16; $trip_count: u64; $unroll_factor: u8; }
$struct: $state_ctrl_speculating  { $rob_checkpoint: u16; $predicted_target: u64; }
$struct: $state_ctrl_vector_loop  { $simd_iters: u64; $remainder_lanes: u8; $prefetch_dist: u16; }
$struct: $state_ctrl_mispredicted { $flush_epoch: u64; $recovery_pc: u64; }
$struct: $state_ctrl_retired      { $total_cycles: u64; $ipc_fixed16: u32; }

$stmac: ($name <- "control_flow_speculation_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_ctrl_idle, $struct:$state_ctrl_predicated, $struct:$state_ctrl_speculating, $struct:$state_ctrl_vector_loop, $struct:$state_ctrl_mispredicted, $struct:$state_ctrl_retired];
    $init: $struct:$state_ctrl_idle;
    # terminal state: $state_ctrl_retired (no outgoing transitions; entry action runs on arrival)

    $transition: (from: $state_ctrl_idle, to: $state_ctrl_predicated, on: $ev_enter_branch, out: load_branch_predictor_tage());
    $transition: (from: $state_ctrl_idle, to: $state_ctrl_vector_loop, on: $ev_enter_loop);
    $transition: (from: $state_ctrl_predicated, to: $state_ctrl_speculating, on: $ev_speculate);
    $transition: (from: $state_ctrl_predicated, to: $state_ctrl_retired, on: $ev_retire, out: commit_branch_telemetry());
    $transition: (from: $state_ctrl_speculating, to: $state_ctrl_vector_loop, on: $ev_branch_ok);
    $transition: (from: $state_ctrl_speculating, to: $state_ctrl_mispredicted, on: $ev_mispredict, out: trigger_pipeline_flush());
    $transition: (from: $state_ctrl_vector_loop, to: $state_ctrl_mispredicted, on: $ev_mispredict);
    $transition: (from: $state_ctrl_vector_loop, to: $state_ctrl_retired, on: $ev_loop_done, if: $simd_iters == 0, out: commit_branch_telemetry());
    $transition: (from: $state_ctrl_mispredicted, to: $state_ctrl_predicated, on: $ev_rollback_complete, out: restore_register_alias_table());
}
```

---

# 12. VECTORIZED TENSOR CONTRACTIONS SUPERSEDING NESTED LOOPS

In high-performance numerical routines, deeply nested scalar loops (`$for`, `$while`, `$loop`) are superseded by native tensor operations executed through the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

1. **Eliminating 3-Deep GEMM Loops via `[@ or $matmul]`**:
   - Instead of writing 3 nested `$for` loops over $i, j, k$, writing `C <- A @ B` or `Y <- $matmul(X, W)` triggers hardware TensorCore/AMX systolic matrix tiles with fused memory streaming.
2. **Eliminating Multi-Loop Elementwise Transformations via `[@* or * or $elemul]`**:
   - `H <- A @* B` vectorizes elementwise products with automatic leading-dimension broadcasting across SIME lanes, removing loop counters and branch overhead.
3. **Eliminating Rank-Expansion Loops via `[@@ or $tprod or $tensorproduct]` & `[*@ or $dotprod or $dotproduct]`**:
   - Kronecker outer expansions (`A @@ B`) and inner product contractions (`u *@ v`) execute as single vector instructions without manual iteration.
4. **Branch-Free Zero-Memory Diagonal Expansion (`$diagconv`)**:
   - Replacing conditional diagonal initialization loops (`if (i == j) D[i][j] = v[i]; else D[i][j] = 0;`) with `$diagconv(v)` produces a higher-dimensional diagonal view with **zero loops, zero branching, and zero physical memory growth**.
5. **Declarative Multi-Index Contractions (`$einsum`)**:
   - Arbitrary multi-dimensional loops are replaced by `$einsum("bij,bjk->bik", A, B)`, parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md) (`$std::regex`) and lowered into an optimal tree of fused matrix-multiply and reduction passes.



---

# 13. ITERATIVE CONVERGENCE LOOPS & POLYNOMIAL ROOT-FINDING ON `$vec`, `$mat`, `$tensor`, `$poly`

Numerical algorithms across the first-class algebraic containers ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)) utilize vectorized control flow and bounded convergence loops:

## 13.1 Power Iteration Eigensolver Loop on `$mat` and `$vec`
Instead of unoptimized elementwise iterations, matrix-vector multiplications (`@`) and Euclidean vector normalizations (`norm()`) execute directly in hardware registers:

```vetra eol
$fn: "power_iteration"( $mat[f64, 4, 4] A, u32 max_iters, f64 tol ) -> ($vec[f64, 4], f64) {
    $var: v <- $vec[f64, 4]::ones().normalized()
    $var: lambda_prev <- 0.0

    for ($var: u32 iter <- 0; iter < max_iters; iter++) {
        $var: w <- A @ v                           # Matrix @ Vector product
        $var: lambda <- w *@ v                     # Rayleigh quotient: w dot v
        $var: v_next <- w.normalized()

        if ((lambda - lambda_prev).abs() < tol) {
            $ret (v_next, lambda)
        }
        v <- v_next
        lambda_prev <- lambda
    }
    $ret (v, lambda_prev)
}
```

## 13.2 Aberth-Ehrlich Polynomial Root Convergence Loop on `$poly` and `$vec`
Iterative root refinement evaluates polynomial values $P(z_i)$ and formal derivatives $P'(z_i)$ ($`$deriv(P)`) simultaneously across all root candidates using vectorized SIMD updates:

```vetra eol
$fn: "solve_polynomial_roots"($poly[f64] P, u32 max_iters, f64 tol) -> $vec[cmplx-f64] {
    $var: deg <- P.degree()
    $var: dP  <- $deriv(P)                         # Formal polynomial derivative
    $var: roots <- $vec[cmplx-f64]::initial_circular_guess(deg)

    for ($var: u32 iter <- 0; iter < max_iters; iter++) {
        $var: max_diff <- 0.0
        for ($var: u32 i <- 0; i < deg; i++) {
            $var: p_val  <- P(roots[i])            # Polynomial evaluation
            $var: dp_val <- dP(roots[i])           # Derivative evaluation
            $var: offset <- p_val / dp_val
            roots[i] <- roots[i] - offset
            if (offset.abs() > max_diff) {
                max_diff <- offset.abs()
            }
        }
        if (max_diff < tol) {
            $break
        }
    }
    $ret roots
}
```


---

# 14. LABELED LOOPS, EXPRESSION-VALUED CONTROL FLOW & `if let` / `while let` (`GAP-CONV-11`)

## 14.1 Labeled Loops (`'label:`) with `break 'label` & `continue 'label`
Any `loop`, `for`, `while`, or `while ... do` construct may be prefixed with a lifetime-style loop label `'label:` (apostrophe + identifier, distinct from `$xxx` keywords):
- **Syntax**: `'outer: loop { ... }`, `'row: for (...) { ... }`, `'poll: while (cond) { ... }`.
- **Targeting**:
  - `break 'label` (or `$break 'label`) immediately exits the enclosing loop named `'label`, skipping any inner loops and skipping any trailing `do { ... }` exhaustion block on `'label`.
  - `continue 'label` (or `$continue 'label`) jumps directly to the next iteration header/step of `'label`.
  - `break 'label expr` (allowed only on `'label: loop { ... }`) exits `'label` and yields `expr` as the value of that `loop` expression.
- **Formal Rules & Error Codes**:
  1. Labels are lexically scoped to the loop they annotate; jumping to an undeclared or out-of-scope label is a compile-time error (`E_UNDECLARED_LABEL`, syntax/declaration band `E0600`–`E0800`; numeric code pending `R2-A1-10`, see §20.3).
  2. Crossing a `$fn`, `$lambda`, or `$routine` boundary with `break 'label` or `continue 'label` is forbidden (`E_LABEL_ACROSS_FN`, same band).
  3. Shadowing an outer loop label with the same `'label` name in an inner loop is a compiler warning (or error under `--strict-phase0`).

## 14.2 Value-Returning `if`, `match`, and `loop` Expressions
Control-flow blocks act as expressions when placed on the RHS of an assignment (`<-`, `=`), inside `$ret`, or as a sub-expression:
- **`if` / `else` Expression**:
  - Every branch (`if`, `else if`, `else`) must evaluate to the same type `T` (or diverge via `$ret`, `$break`, `$panic`, which have bottom type `!` / `$never` and unify with any `T`).
  - Omitting `else` when a non-`$void` value is expected is a type error (`E_IF_NO_ELSE_VALUE`, `E1000`–`E1999`).
- **`match` / `switch` Expression**:
  - All arms must unify to a common type `T` (or diverge `!`), and the `match` must be exhaustive (checked statically; missing variants trigger `E_NON_EXHAUSTIVE_MATCH`, `E1000`–`E1999`).
- **`loop` Expression**:
  - `loop { ... break val; }` evaluates to `T` where every `break` targeting that `loop` yields a value of type `T`.
  - An infinite `loop { ... }` with **no** reachable `break` has type `!` (`$never`).
  - `for` and `while` loops evaluate to `$void` (`()`), and `break val` on `for`/`while` is a compile-time error (`E_BREAK_VALUE_IN_FOR`, `E1000`–`E1999`) because their bodies may execute 0 times.

## 14.3 Pattern-Binding Guards (`if let` & `while let`)
Vetra supports irrefutable/refutable pattern matching directly in conditional headers:
- **`if let <pattern> <- <expr> { ... } else { ... }`**:
  - Evaluates `<expr>` once; if it matches `<pattern>`, binds the pattern variables in the `if` scope and executes the body; otherwise executes the optional `else` branch.
  - Supports chained boolean guards: `if let Option::Some(x) <- opt && x > 0 { ... }`.
- **`while let <pattern> <- <expr> { ... } [do { ... }]`**:
  - Repeatedly evaluates `<expr>` and executes the loop body while `<pattern>` matches.
  - If an optional trailing `do { ... }` block is attached, it executes **only** when `<expr>` fails to match `<pattern>` (normal exhaustion), and is skipped on `break` or `$ret`.
- **Borrow-Checker Rule**: Pattern bindings in `if let` / `while let` follow `$borrow_checker` ownership rules; moving a value out of `<expr>` in `while let` when `<expr>` is a non-`Copy` variable outside the header is rejected (`E0382` / `E2000`-range) unless matched by reference (`&x` / `&mut x`).

```vetra
$fn: "find_first_positive_pair"(Arr[Option[int32]:16] grid, Arr[int32:4] keys) -> Option[(uint32, int32)] {
    # 1. Labeled loop + value-returning loop expression
    $var: int32 threshold <- 'search: loop {
        $var: uint32 idx <- 0;
        while (idx < 4) {
            if (keys[idx] > 10) {
                $break 'search keys[idx];        # Yields int32 from 'search loop
            }
            idx += 1;
        }
        $break 'search 10;
    };

    # 2. Value-returning if / match expressions
    $var: int32 scaled <- if (threshold > 50) {
        threshold * 2
    } else {
        threshold + 5
    };

    # 3. Labeled nested loop with continue 'outer / break 'outer + if let
    $var: Option[(uint32, int32)] found <- Option::None;
    'outer: for ($var: uint32 i in 0..4) {
        for ($var: uint32 j in 0..4) {
            $var: uint32 flat <- (i * 4) + j;
            if let Option::Some(val) <- grid[flat] && val > scaled {
                found <- Option::Some((flat, val));
                $break 'outer;
            }
            if (val_skip_check(flat)) {
                $continue 'outer;
            }
        }
    }

    # 4. while let draining an iterator/queue
    $var: $queue[int32] q <- $queue[int32]::from([1, 2, 3]);
    while let Option::Some(item) <- q.try_pop() {
        process_item(item);
    } do {
        log_queue_drained();
    }

    $ret found;
}
```

## 14.4 Labeled-Loop, Loop-Expression & `if let` Edge Cases
| Case | Rule |
| :--- | :--- |
| `break 'outer` out of a loop that has a `do { }` completion block | skips the `do` block of every loop it exits |
| `continue 'outer` from an inner `while ... do` | the inner loop is abandoned without running its `do` block |
| `'l: loop { }` with no reachable `break` | type `$never`; code after it is unreachable (`L_UNREACHABLE_CODE`) |
| `break 'l expr` inside a `$defer` | rejected: a `$defer` body may not transfer control out of its scope (`E_DEFER_ESCAPES`) |
| `if let` / `while let` bindings | scoped to the success block (and the guard); not visible in `else`/`do` blocks |
| Chained `if let P <- e && cond && let Q <- f` | evaluated left to right with short-circuit; later `let`s may use earlier bindings; any failure takes the `else` branch |
| `while let` with side-effecting `<expr>` | `<expr>` is evaluated once per iteration, including the final failing evaluation |
| Loop labels and generators | labels are function-local; a generator frame keeps its loop labels across `$yld` suspensions |
| `$break` / `break`, `$continue` / `continue` | the sigil and bare forms are synonyms in statement position; the labeled forms use the `'label` token in both |

---

# 15. EXTENDED PATTERN MATCHING: `switch`, `$match`, DESTRUCTURING & EXHAUSTIVENESS

- **NOTE**: Pattern matching is pure local computation: no allocation, no blocking, no synchronous gate (execution class: neither `ASYNC` nor `SYNC-GATE`; it is ordinary straight-line/branching code that may appear inside any `$routine`, `$micro_routine` or `$nano_routine`, including stack-free tiers).
- **NOTE**: Forms that are **not yet defined** in `docs/conventions/` are marked `PENDING CONVENTION (R2-A1-nn)`; they are specified here as the proposed Vetra form and logged in `.dmp/.oth/round2/gaps/A1.md`. Everything not so marked is already normative elsewhere.

## 15.1 Two Surface Forms, One Semantics
| Form | Where defined | Result | Typical use |
| :--- | :--- | :--- | :--- |
| `switch (e) { case P: stmts ... else: stmts }` | §3 above | statement; `fallthrough;` explicit | C/Java-style dispatch, hardware opcode tables |
| `$match: e { P => expr_or_block, ... }` | [`collections-and-data-structures.md`](collections-and-data-structures.md) (LRU example), [`directives-and-build-profiles.md`](directives-and-build-profiles.md) | expression (all arms unify to one `T`, or diverge) | `Option` / `Result` / `$enum` destructuring |
| `if let P <- e { } else { }` / `while let` | §14.3 | statement (or expression, §14.2) | single-pattern tests |

All three lower to the same decision tree; `switch` additionally supports explicit `fallthrough;` (which `$match` does not have), and `$match` additionally supports being an expression. In `$match`, arms are comma-separated; the arm separator is `=>` (the `->` spelling appears once in `directives-and-build-profiles.md` and is a documentation inconsistency, logged as `R2-A1-11`).

## 15.2 Pattern Grammar & Status
| Pattern | Example | Matches | Status |
| :--- | :--- | :--- | :--- |
| Literal | `case 0x02:` / `"GET" =>` | equal value (exact `===` semantics for floats, bit-exact) | defined (§3.1) |
| Inclusive/half-open range | `case 51 .. 75:` / `0..=255 =>` | membership; `0..=255` is exhaustive for `uint8` | defined (§3.2; [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §13.2) |
| Wildcard / default | `else:` / `$default:` / `_ =>` | anything | defined |
| Type pattern | `case int32: code:` | runtime-typed `Any`/union with dynamic type `int32`, binds `code` | defined (§3.3) |
| Tuple / struct destructure | `case (header, body):` / `Point { x, y } =>` | structural binding | defined (§3.3; struct doc §3) |
| Enum variant | `Option::Some(x) =>`, `Result::Err(e) =>` | variant + payload bind | defined (§14.3) |
| Reference | `&x =>` / `&mut x =>` | match through a borrow without moving | defined (borrow rule §14.3) |
| Guard | `case x if x > 0:` / `Some(n) if n > limit =>` | pattern **and** boolean | PENDING CONVENTION (R2-A1-03) |
| Or-pattern | `case 1 \| 2 \| 3:` | any alternative (all alternatives must bind the same names with the same types) | PENDING CONVENTION (R2-A1-04) |
| Binding-with-subpattern | `case 1..=9 as digit:` | binds the matched value while testing a subpattern (Rust `n @ 1..=9`; `@` is the matmul operator in Vetra, hence `as`) | PENDING CONVENTION (R2-A1-05) |
| Slice/array pattern | `[first, .., last]`, `[head, ..rest]` | length-checked slice destructuring | PENDING CONVENTION (R2-A1-06) |
| Let-else | `let Option::Some(x) <- e else { $ret Err(...); }` | irrefutable-or-diverge binding | PENDING CONVENTION (R2-A1-07) |
| Init-statement header | `if ($var: n <- parse(); n > 0) {}` / `switch ($var: op <- next(); op) {}` | scoped init before the test (C++17 `if (init; cond)`, Go) | PENDING CONVENTION (R2-A1-08) |

> **PENDING CONVENTION (R2-A1-03)**: `case <pattern> if <cond>` guards. Rust: `P if cond =>`; Java 21: `case P when cond ->`; Python: `case P if cond:`; C/C++: none (C++26 pattern-matching proposal uses `if` guards). Proposed Vetra: `<pattern> if <cond>` (reuses `if`, adds no keyword). A guarded arm never counts toward exhaustiveness (as in Rust/Java).
> **PENDING CONVENTION (R2-A1-04)**: or-patterns `P1 | P2`. Rust `A | B`, Python `A | B`, Java `case A, B ->`, C/C++ stacked `case A: case B:`. Proposed Vetra: `|` in pattern position only (never ambiguous with bitwise-or because patterns are never expressions); stacked `case A: case B:` remains legal and equivalent in `switch`.
> **PENDING CONVENTION (R2-A1-05)**: binding-with-subpattern `P as name`. Rust `name @ P`, Python `P as name`, Java none (type pattern binds directly), C/C++ none. Proposed: `as`.
> **PENDING CONVENTION (R2-A1-06)**: slice patterns. Rust `[a, .., b]`, Python `[a, *rest]`, Java record patterns only, C/C++ none. Proposed: Rust form with `..` as rest-wildcard and `..name` as binding rest.
> **PENDING CONVENTION (R2-A1-07)**: let-else. Rust `let P = e else { diverge };`, Python/Java/C/C++ none. Proposed: `let P <- e else { ... }` where the else block must diverge (`$ret`, `$break`, `$continue`, `$panic`, bottom type `$never`).
> **PENDING CONVENTION (R2-A1-08)**: init-statement in `if`/`switch`/`while` headers. C++17/20 `if (init; cond)`, Go `if x := f(); cond`, Rust none (uses block scope), Java/Python none (walrus `:=` for Python). Proposed: `($var: x <- e; cond)`; binding scope ends with the statement including `else` arms.

## 15.3 Exhaustiveness & Reachability (Normative)
1. The checker implements the *usefulness* algorithm (Maranget, 2007): a pattern matrix is exhaustive iff the wildcard row is not useful; an arm is unreachable iff it is not useful against the rows above it. Complexity is worst-case exponential in the number of constructors per column, but with the default arm-count cap of 4096 and column cap of 64 the checker runs in `O(arms * columns)` for flat enums; exceeding either cap is a diagnostic (`E_MATCH_TOO_COMPLEX`, below), never a silent give-up.
2. **Integer ranges** are split into disjoint intervals (interval tree); `uint8` coverage by `0..=127` plus `128..=255` is exhaustive. Signed ranges cover `T::MIN..=T::MAX`; for `bool`, `true`+`false` is exhaustive.
3. **Floats**: float literals and float ranges are rejected in patterns except as guards (NaN has no total order); use `===` in a guard or `<=>` on an `Option[Ordering]`.
4. **`Option[T]` / `Result[T, E]` / `$enum`**: covering every variant is exhaustive; a trailing `else:`/`_ =>` after full coverage is flagged unreachable (lint `L_UNREACHABLE_ARM`).
5. **Non-exhaustive `switch` statement** (not an expression) over a plain integer without `else:` is permitted and falls out of the `switch` when nothing matches (C parity) but `vetra lint` warns (`L_SWITCH_NO_DEFAULT`); over an `$enum`, `Option` or `Result` it is an error in both statement and expression form.
6. **`fallthrough;`** may only appear as the last statement of a `case` body and is rejected inside `$match`, inside a guarded arm, and when the next arm binds variables (the previous arm cannot supply them).
7. **Moves**: matching by value on a non-`Copy` scrutinee moves the bound parts; the remainder is considered moved (`E0382` on later use). Match by reference (`&e`) to keep ownership. A guard evaluates **before** moves commit, so a failing guard leaves the scrutinee intact.
8. **Evaluation order**: the scrutinee is evaluated exactly once; arms are tested top-to-bottom for semantics, though the optimizer may reorder tests that cannot have side effects (patterns and range checks are pure; guards act as barriers).

## 15.4 Lowering Rules (what the code generator emits)
| Shape of the match | Lowering | Cost | x86-64 / ARM64 notes |
| :--- | :--- | :--- | :--- |
| <= 4 arms, any literals | linear compare chain, hottest arm first when `@likely` info exists | `O(arms)` | `cmp` + `jcc` / `cmp` + `b.cond` |
| Dense integer cases (span <= 4 x count, count >= 5) | jump table in `.rodata`, bounds check + indirect branch | `O(1)` | `jmp [tbl + rax*8]` after `cmp rax, N; ja default`; ARM64 `adr x, tbl; ldr w, [x, w, uxtw #2]; br` |
| Sparse integer cases | balanced binary decision tree (`O(log n)` compares); clusters of dense runs use sub-tables | `O(log n)` | no indirect branch (BTB-friendly) |
| String / byte-string cases | compile-time minimal perfect hash (CHD) + one verify compare; falls back to length-switch then memcmp | `O(len)` | uses `$comptime` hash; `crc32` instruction when `--mcpu` has it |
| Enum with payload variants | switch on the discriminant, then payload extraction | `O(1)` | discriminant is the first field of the tagged union (`datatypes,buffers,registers-and-containers.md`) |
| Range cases | `(x - lo) <= (hi - lo)` unsigned trick: one compare per range | `O(1)` each | `sub` + `cmp` |
| SIME lanes (`$kernel`) | predication / lane masks (§9.2), never jump tables | `O(arms)` lanes-serial worst case | `k0`-`k7` (AVX-512), `p0`-`p15` (SVE2) |

**Speculative-execution hardening**: in `$release` with `--profile` flag `spectre_v1=on` (default for code reachable from untrusted input, e.g. `$std::http` parsers), indirect jump-table indices are clamped branchlessly (`cmp`/`cmova` on x86-64, `csel` on ARM64) so a mispredicted bounds check cannot read out-of-table.

## 15.5 Worked Example: Wire-Frame Decoder
```vetra
$enum: FrameKind { Ping, Data, Close, Unknown }

$struct: Frame { $var: FrameKind kind; $var: u16 stream; $var: $list[u8] payload; }

$fn:"classify"(u8 op) -> FrameKind {
    # Statement-form switch with range arms; every u8 is covered, so `else:` documents the reserved block.
    $switch (op) {
        $case 0x01:        { $ret FrameKind::Ping; }
        $case 0x02 .. 0x0E: { $ret FrameKind::Data; }
        $case 0x0F:        { $ret FrameKind::Close; }
        else:              { $ret FrameKind::Unknown; }    # 0x00 and 0x10..=0xFF
    }
}

$fn:"describe"(Frame f) -> str {
    # Expression-form $match: every arm yields str; FrameKind is fully covered -> no default needed.
    $ret $match: f.kind {
        FrameKind::Ping    => { "ping" },
        FrameKind::Data    => { f"data stream={f.stream} len={f.payload.len()}" },
        FrameKind::Close   => { "close" },
        FrameKind::Unknown => { "unknown" },
    };
}

$fn:"first_payload_byte"(&Frame f) -> Result[u8, str] {
    # if-let with a chained guard (defined, §14.3); no allocation, scrutinee borrowed.
    if let Option::Some(b) <- f.payload.first() && b != 0 {
        $ret Result::Ok(*b);
    }
    $ret Result::Err("empty or zero-led payload");
}

$test: "decoder_totality" {
    for ($var: u16 i in 0..=255) {
        $var: FrameKind k <- classify(i as u8);               # total over all 256 inputs, never traps
        assert_true(k != FrameKind::Unknown || i == 0 || i >= 0x10);
    }
}

$bench: "classify_dense_jump_table"(iterations: 1_000_000, warmup: 10_000) {
    $var: u64 acc <- 0;
    for ($var: u16 i in 0..=255) { acc += classify(i as u8) as u64; }
    $std::bench::black_box(acc);
}
```

## 15.6 Cross-Language Mapping for Matching
| C23 | C++23 | Java 21+ | Python 3.13 | Rust 2024 | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `switch` on integers, implicit fallthrough, `case 1 ... 5` (GNU ext.) | `switch` + `[[fallthrough]]`; `std::visit` for variants | `switch` expression/pattern: `case Circle c ->`, `case A, B ->`, `when` guards, record patterns, sealed exhaustiveness | `match`/`case`: literals, `\|`, `as`, guards, class/sequence/mapping patterns | `match`: all of the above + `@` bindings, slice patterns, exhaustiveness | `switch` (explicit `fallthrough;`), `$match`, `if let`; PENDING guards/or/`as`/slice/let-else |
| `goto` jump tables via computed goto (GNU `&&label`) | same | `tableswitch`/`lookupswitch` bytecode | dict dispatch | `match` -> LLVM `switch` | compiler-selected jump table / decision tree (§15.4) |
| none | `std::variant` + `std::get_if` | `instanceof` pattern | `isinstance` | `if let` | `if let` / type patterns |
| Not provided in Vetra: computed goto (`&&label`) in user code (use `switch`; the interpreter engine uses it internally, [`interpreter-engine.md`](../engines/interpreter-engine.md)), implicit fallthrough, `switch` on non-exhaustive `$enum` without `else:`. | | | | | |

---

# 16. COMPILE-TIME CONDITIONALS: `if $comptime`, `@cfg`, `$iffn` FAMILY

Runtime conditionals (`if`, `switch`, `$match`) evaluate every execution; compile-time conditionals are resolved before code generation and **prune** the untaken branch.

| Mechanism | Condition domain | Pruned branch is... | Defined in | Closest upstream |
| :--- | :--- | :--- | :--- | :--- |
| `if $comptime (cond) { } else { }` | constant expression over types / `$const` / `$std::compiler` target queries | parsed and name-resolved, **not** type-checked against the types that would fail, **never lowered** | [`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md) §15.2 | C++ `if constexpr`, Rust `const { }` + `cfg!`, Zig `comptime if` |
| `@cfg(target_arch = "x86_64")`, `@cfg(feature = "gpu")` | target/profile/feature predicates | removed at the AST level (not even parsed for semantics) | [`directives-and-build-profiles.md`](directives-and-build-profiles.md) §1 | C `#if`, Rust `#[cfg]`, Java none (constant folding of `static final boolean`) |
| `$iffn`, `$ifcls`, `$ifstruct`, ... `$elif`, `$else`, `$endif` | symbol-existence | removed | `directives-and-build-profiles.md` | C `#ifdef` (kind-aware) |
| `$static_assert(cond, msg)` | constant expression | n/a: compile error if false | [`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md) (`$std::generics::meta`) | C `_Static_assert`, C++ `static_assert`, Rust `const _: () = assert!(..)` |

Rules:
1. A condition inside `if $comptime (...)` must be a constant expression; a non-constant one is a type error (`E1000`-range). `if $comptime` may appear wherever `if` may, and as an expression (§14.2); both branches must unify to the same type when used as an expression, **after** pruning only the selected branch participates in type unification (so each branch may have a different "natural" type if the untaken one is erased).
2. Pruning is **per instantiation**: inside a generic `$fn:"f"[T]`, each monomorphization prunes independently.
3. Unlike `@cfg`, a pruned `if $comptime` branch must still be *lexically and syntactically* valid and must resolve identifiers that exist; it need not type-check where a type lacks a method. This is the C++ `if constexpr` discard-statement rule.
4. `$comptime` conditions cannot read mutable runtime state, perform I/O, or call non-`$comptime` functions; the compile-time evaluator is bounded (default fuel `10_000_000` steps, `E_COMPTIME_FUEL` in the toolchain band) so evaluation always terminates.
5. Interaction with `__xxx__` Phase-0 dunders: Phase-0 controls execute **before** `@cfg` gating ([`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)); user code never reads dunders.

```vetra
# Lane width selected at compile time per target; each monomorphization emits exactly one loop body.
# PENDING CONVENTION (R2-A1-14): `$std::compiler::target_has(feature)` is the proposed spelling of the "target ISA query" listed for `$std::compiler` in modules-and-package-manager.md.
$fn:"sum_f32"(&[f32] xs) -> f32 {
    if $comptime ($std::compiler::target_has("avx512f")) {
        $ret sum_f32_avx512(xs);                 # 16 lanes, masked tail
    } else if $comptime ($std::compiler::target_has("sve2")) {
        $ret sum_f32_sve2(xs);                   # vector-length-agnostic loop with whilelt predicate
    } else {
        $var: f32 acc <- 0.0;                    # portable scalar fallback, fixed left-to-right order
        for (x in xs) { acc += *x; }
        $ret acc;
    }
}
```
Determinism note: the three arms may return different bit patterns for the same input (reduction order differs); code that requires bit-identical results across ISAs must call the ordered-reduction variant explicitly (see numerics notes in [`std-math-library.md`](../std/math/std-math-library.md)).

---

# 17. ERROR-FLOW CONTROL INSIDE BRANCHES & LOOPS

This section records how the control-flow primitives above compose with the error model of [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md); it defines no new construct.

| Situation | Behaviour | Cleanup order |
| :--- | :--- | :--- |
| `expr?` inside a loop body | returns `Err(e)` from the **enclosing function** (not the loop); `while let ... do { }` block skipped | `$defer`s of every scope exited, innermost first (LIFO) |
| `break` / `continue` / `break 'label` out of nested scopes with `$defer` | each exited scope runs its `$defer`s before control transfers | LIFO per scope |
| `$panic` inside a loop (unwind strategy) | Phase-1 search for `$recover`/`catch`, Phase-2 cleanup running `$drop`/`$defer`; the loop is abandoned | stack order |
| `$panic` with `-C panic=abort` | `UD2` / `UDF`, no cleanup | none |
| `try { ... } catch (e) { ... }` around a loop | catches typed errors raised by the body; `break` inside `catch` leaves the **enclosing** loop if the try is inside it | catch block first, then outer `$defer`s |
| `await` inside a loop | suspension point: the loop's locals live in the `$routine` frame / `$micro_routine` `$struct` frame across the suspension; borrowed locals must satisfy the "no borrow across `$await` unless `Send`-class" rule (`E2104`-range) | n/a |
| `$yld` inside a loop | generator frame retains loop state; dropping the iterator early runs the generator's pending `$defer`s | LIFO |
| Cancellation (`CancelToken`) | checked cooperatively; the standard idiom polls at loop-back edges every `N` iterations or at every `$await`/`$yield` | `$defer`s run, `CancelledError` surfaces |

```vetra
# Retry loop with bounded attempts, deadline and cancellation; exits via `?`, `break 'retry` or `$ret`.
$fn:"fetch_with_retry"(str url, Option[Deadline] deadline, Option[CancelToken] cancel) -> Result[Bytes, HttpError] {
    $var: u32 attempt <- 0;
    $var: Result[Bytes, HttpError] last <- Result::Err(HttpError::NotAttempted);
    'retry: while (attempt < 5) {
        $defer { metrics.attempts.inc(); }                      # runs on every iteration exit, LIFO with the loop scope
        if let Option::Some(c) <- cancel && c.is_cancelled() {
            $ret Result::Err(HttpError::Cancelled);
        }
        $match: await http::get(url, deadline, cancel) {
            Result::Ok(body)  => { $ret Result::Ok(body); },
            Result::Err(e) if e.is_retryable() => { last <- Result::Err(e); },     # guard form is PENDING R2-A1-03
            Result::Err(e)    => { $ret Result::Err(e); },
        }
        attempt += 1;
        await $std::time::sleep(backoff_ms(attempt));              # jittered exponential backoff
    }
    $ret last;
}
```
Execution class: `fetch_with_retry` is `ASYNC` (`$handle[Result[Bytes, HttpError]]`); the loop itself contains no synchronous gate.

---

# 18. ITERATION PROTOCOLS IN LOOP HEADERS (RANGES, ITERATORS, GENERATORS)

## 18.1 Loop-Header Forms
| Form | Sample | Iterates | Counter semantics |
| :--- | :--- | :--- | :--- |
| Bounded from/to/step | `for i from 0 to N step S` | `from, from+S, ...` while `i < to` (`S > 0`) or `i > to` (`S < 0`) | **`to` is exclusive** (matches `0 .. N` and the §4.2 buffer examples); default `step 1`; `step 0` is a compile error, or a runtime trap `E_LOOP_ZERO_STEP` when dynamic |
| C-style | `for ($var: u32 i <- 0; i < n; i++)` | arbitrary init/test/step | counter may be mutated in the body; overflow of the counter follows the type's overflow policy (trap in `$dev`, wrap only with `wrapping` ops) |
| Range `in` | `for ($var: u32 i in 0..n)`, `for (i in 1..=5)` | `Range`/`RangeInclusive` ([`constants,notations-and-operators.md`](constants,notations-and-operators.md) §13.2) | `0..=255u8` visits all 256 values without wrapping (the iterator carries an exhausted flag) |
| Collection `in` | `for (x in c)` / `for (x in &c)` / `for (x in &mut c)` | by value (`into_iter`) / shared borrow / exclusive borrow | invalidation rules of [`collections-and-data-structures.md`](collections-and-data-structures.md) §12 apply |
| Key/value | `for ((k, v) in dict)` | entries in the container's documented order (insertion for `$dict`, unspecified for `$hash_table`, sorted for `$btree_map`) | mutating the container's key set during iteration is `E0502`-class |
| Adaptor chain | `for ((i, x) in xs.iter().enumerate().skip(1).step_by(2))` | lazy, fused, zero-allocation | `rev()` requires a double-ended source |
| Generator | `for (p in primes().take(10))` | pulls from a `$iter[T]` produced by a `$yld` function | one frame per live generator (stack-class: `$routine` stack or `$micro_routine` struct) |
| Infinite | `loop { }` | until `break`/`$ret`/`hlt` | has type `$never` unless it contains a reachable `break` |
| Lockstep over packs (add-only) | `for ({a, b} <- {*pa, **pb}) { ... }` (also `$for`) | the compile-time parameter packs of [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Section 30.7: unrolled at conversion, no counter at run time | packs of different length are `E2113`; ordinary loops over runtime sequences keep the forms above |

Float-typed loop counters are rejected in `from..to` and range forms; use `$std::iter::linspace(a, b, n)` (exactly `n` samples, endpoint included, no accumulated rounding error) or the C-style form when accumulation is truly intended.

**Semantics of `continue` per loop form**: `for`/range: jumps to the step expression; `while`: re-evaluates the condition; `do { } while (c)`: jumps to the condition test (C parity, not to the body top); `loop`: jumps to the top. `break` inside a `do { }` completion block of `while ... do` is a compile error (the loop already finished); `continue` there likewise.

> **PENDING CONVENTION (R2-A1-12)**: completion block for `for`/range loops (`for (x in c) { ... } do { ... }`). Python: `for ... else:`, Java/C/C++/Rust: none (flag variable or labeled block). Proposed Vetra: same rule as `while ... do` (executes only on normal exhaustion, skipped by `break`/`$ret`); documented today only for `while` and `while let`.
> **PENDING CONVENTION (R2-A1-13)**: labeled blocks (not loops) `'blk: { ... break 'blk value; ... }`. Rust 1.65 labeled blocks, Java labeled statements (`label: { break label; }`), C `goto`, C++ none, Python none. Proposed: allowed where `'label: loop` is, `break 'blk expr` yields the block's value.

## 18.2 Generators in Control Flow
```vetra
# Sieve-free incremental prime generator; consumer stops early, which drops the generator frame immediately.
$fn:"primes"() -> $iter[u64] {
    $var: $list[u64] found <- [];
    $var: u64 n <- 2;
    loop {
        $var: bool is_prime <- true;
        for (p in found.iter().take_while($lambda(q): q * q <= n)) {
            if (n % p == 0) { is_prime <- false; break; }
        }
        if (is_prime) { found.push(n); $yld n; }
        n += 1;
    }
}

$fn:"first_primes_over"(u64 lo, u32 count) -> $list[u64] {
    $ret primes().skip_while($lambda(p): p < lo).take(count).collect[$list[u64]]();
}

$test: "primes_over_100" {
    assert_exact(first_primes_over(100, 3) === [101, 103, 107]);
}
```
- A generator never blocks; if it must await, declare it `$async` and iterate with `async for`-style pulls through `$handle` (see [`std-concurrency-library.md`](../std/core/std-concurrency-library.md) for futures). Execution class: pure generators are neither `ASYNC` nor gates; they run on the caller's stack.
- Complexity: each pull is `O(1)` amortized frame resume (one stack switch for `$routine` generators, one `$state_pc` jump for `$micro_routine` generators); generator frames live in `$vmem.$tier2_dram` by default (`$tier0_cache`-resident for `$micro_routine` frames up to 512 B).

## 18.3 Loop Optimisation Controls & Guarantees
- `@unroll(N)` requests an `N`-fold unroll of a constant-trip-count loop; the compiler may refuse when `N * body_size` exceeds the I-cache budget of the target (`--mcpu`), emitting `W_UNROLL_REFUSED`.
- **Bounds-check elimination**: `for (i in 0..xs.len())` with `xs[i]` has its checks removed (range proof); `for i from 0 to n` with `xs[i]` keeps the check unless `n <= xs.len()` is provable. Use `for (x in &xs)` when the index is not needed.
- **Auto-vectorisation**: `for (i in 0..n)` over disjoint slices with no loop-carried dependency lowers to SIME predicated lanes (§9.2); a reduction is vectorised only when the operation is associative (integers always; floats only under an explicit `$fast_math`/ordered-opt-out profile), otherwise the left-to-right order is preserved for determinism.
- **Invariants**: the loop variable of a `for ... in` is immutable unless declared `&mut`/`$var`; shadowing the loop variable inside the body is allowed but warned (`L_SHADOW_LOOP_VAR`).

---

# 19. EXECUTION CLASS, DETERMINISM & HYPER-ASYNC CONTROL FLOW

Vetra's execution model is Hyper-Async with minimal synchronous gates. Control-flow constructs fall into three classes:

| Class | Constructs | Meaning |
| :--- | :--- | :--- |
| **Pure-local** | `if`, `else if`, `switch`, `$match`, `if let`, `while`, `for`, `loop`, `do-while`, `break`/`continue`, `cmp`/`j*` family, `goto`/`label`, `call`/`$ret`, `$yld` | Straight-line or branching code; no suspension; ordinary stack/register semantics |
| **`ASYNC`** | `await`, `$select`, `$spawn` / `~>`, `async` function calls, `ack`, `RoutineWaitGroup.wait()`, any `$std::*` I/O inside a loop | Returns `$handle[T]` / completes via `$intr` / `$intr_cycle`; the routine is suspended, the OS thread is **not** blocked |
| **`SYNC-GATE`** | `intr(n)` software trap raising a top-half ISR acknowledge; `dis-en intr` ... `en intr` critical sections; `hlt`; `$fence`; strict durability fence; capability/ECC trap | The only blocking-looking constructs; each is one of the minimal Vetra-internal gates (top-half ISR ack, atomic `__pipeline__` slot commit, TLB/page-table commit, capability/ECC trap, constant-time zeroization, strict durability fence) |

Rules:
1. **No busy-wait polling in user code**: `while (!flag.load(Acquire)) { }` is lint `L_SPIN_WAIT`; replace it with `await flag.wait()` or a `$select` arm. The legitimate low-level spin (`$std::time::spin_wait_ns`) is permitted only in `$nano_routine`/driver code with a bounded `Deadline`.
2. **`dis-en intr` regions are bounded**: the compiler rejects `$await`, `$select`, loops without a statically bounded trip count and calls to non-`@noyield` functions inside the region (`E_CRITICAL_SECTION_SUSPEND`, `E3000`-range) because suspending with interrupts masked would deadlock the core.
3. **`hlt`** in user code halts the executing hardware context only under `$baremetal`; in hosted profiles it lowers to `$yield` + `$await interrupt` (power-aware wait) and never stalls an OS thread.
4. **`$par_for`/SIME determinism**: results are lane-order independent for associative reductions; for `$deterministic` builds, reductions use a fixed-shape pairwise tree so output is bit-identical regardless of worker count.
5. **`$select` fairness**: uniform-random choice among ready arms seeded from the routine id when `$deterministic` is set (reproducible), otherwise from a per-worker xoshiro stream.

```vetra
# Polling rewritten as hyper-async: no spin, no blocked OS thread, bounded by a deadline and a cancel token.
$fn:"wait_for_ready"($atomic[bool] flag, Duration limit, CancelToken cancel) -> Result[$void, str] {
    $select {
        case _ <- flag.wait_true(): { $ret Result::Ok(()); }
        case $timeout(limit):       { $ret Result::Err("deadline expired"); }
        case _ <- cancel.cancelled(): { $ret Result::Err("cancelled"); }
    }
}

$test: "wait_for_ready_times_out" {
    $var: $atomic[bool] f <- $atomic[bool]::new(false);
    $var: auto r <- await wait_for_ready(f, Duration::from_millis(5), CancelToken::none());
    assert_true(r.is_err());
}
```

---

# 20. SUPPLEMENTAL REFERENCE: CONTROL-FLOW SEMANTICS, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 20.1 Cross-Language Control Flow & Loop Comparison

| Construct | Vetra | C23 / C++23 | Python 3.13 | Rust 2024 | Java 21+ |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Conditional branch | `if` / `else if` / `else` (`$if`, expr) | `if` / `else if` / `else`; C++17 `if (init; cond)`, C++23 `if consteval` | `if` / `elif` / `else`; conditional expr `a if c else b` | `if` / `else if` / `else` (expr) | `if` / `else if` / `else`; `?:` |
| Ternary | `(c) ? a : b` and value-returning `if` (§14.2) | `c ? a : b` | `a if c else b` | `if c { a } else { b }` | `c ? a : b` |
| Multi-way match | `switch` / `case` / `$match` (expr) | `switch` (fallthrough default) | `match` / `case` | `match` (exhaustive, no fallthrough) | `switch` expr/patterns (Java 21) |
| Infinite & labeled loop | `'lbl: loop { break 'lbl val; }` | `for (;;)` / `while (1)`; labels via `goto` | `while True:` (no labels) | `'lbl: loop { break 'lbl val; }` | `lbl:` `break lbl;` / `continue lbl;` |
| Pattern-binding guard | `if let` / `while let` | C++17 `if (init; cond)` | `:=` walrus | `if let` / `while let` / let-else | `instanceof` pattern |
| Bounded range loop | `for i from A to B [step S]` / `in A..=B` | `for (i = A; i < B; i += S)` | `for i in range(A, B, S):` | `for i in (A..B).step_by(S)` | `for (int i = A; i < B; i += S)` |
| Post-exhaustion block | `while (c) { ... } do { ... }` | None (flag variable) | `while c: ... else: ...`, `for ... else:` | None | None |
| Guarded cleanup | `try` / `catch` / `$defer` / `$finally` | `goto cleanup` / RAII / `scope_exit` (library) | `try` / `except` / `finally` / `with` | `Drop` / `catch_unwind` | `try` / `catch` / `finally`, try-with-resources |
| Parallel loop | `$par_for` | OpenMP `#pragma omp parallel for`, C++17 `std::for_each(par, ...)` | `multiprocessing`, `concurrent.futures` | `rayon::par_iter` | `IntStream.parallel()` |
| Do-while | `do { } while (c);` | `do { } while (c);` | none (`while True: ... if not c: break`) | none (`loop { ...; if !c { break } }`) | `do { } while (c);` |
| Compile-time branch | `if $comptime (...)`, `@cfg` | `#if`, `if constexpr` | `if TYPE_CHECKING:` | `cfg!`, `#[cfg]`, `const` blocks | none (`static final` folding) |
| Unreachable marker | `$panic` / PENDING `$unreachable` (R2-A1-09) | C23 `unreachable()`, C++23 `std::unreachable()` | `typing.assert_never` | `unreachable!()` | `throw new AssertionError()` |
| Goto | `goto`/`jmp` + `label` (restricted, §5.6) | `goto` (C/C++) | none | none | none (`break label` only) |
| Short-circuit | `&&` `\|\|` `!` | `&&` `\|\|` `!` | `and` `or` `not` | `&&` `\|\|` `!` | `&&` `\|\|` `!` |
| Chained comparison | not chainable (`a < b < c` is a type error; use `&&`) | `a < b < c` parses as `(a<b)<c` (bug-prone) | `a < b < c` chained | not chainable | not chainable |

Not provided in Vetra (with reason): C `setjmp`/`longjmp` (use `$try`/`$recover`: no non-local jumps that skip destructors), C++ coroutines `co_*` (use `$yld`/`$await`), Python `with` as control flow (use `$defer`/RAII), Java checked exceptions (use `Result[T, E]`), implicit truthiness of non-`bool` values.

## 20.2 Edge Cases & Exact Semantics
1. **Bounded `for ... from A to B step S`**:
   - If `step == 0`, compilation fails (or traps in dynamic step) to prevent silent infinite loops.
   - If `A >= B` with positive `step > 0` (or `A <= B` with negative `step < 0`), the loop body executes **0 times**.
   - `to` is exclusive; the number of iterations for `S > 0` is `max(0, ceil((B - A) / S))`, computed in a widened type so `from 0 to u32::MAX` cannot overflow the trip count.
2. **`while (cond) { ... } do { ... }` Exhaustion Rule**:
   - The trailing `do { ... }` completion block executes **only** when `cond` evaluates to `false` (normal loop exhaustion); exiting via `break` or `$ret` skips the `do` block (matching Python `while ... else`).
3. **`switch` / `match` Exhaustiveness**:
   - Matching on an `$enum`, `Result[T, E]`, or `Option[T]` without covering all variants or providing a `$default` / `else` branch triggers a lint/compile error (`vetra lint`); see §15.3 for the full algorithm.
4. **SIME Vectorized Branching (`m16`)**:
   - Under `$topology: $SIME`, `if`/`else` inside vector lanes lowers to predicated mask execution (`k0`–`k7` on AVX-512, predicate `p0`–`p7` on SVE2) so divergent lanes do not serialize unless `@pipeline` explicitly requests scalar fallback.
5. **Parallel Loop Safety (`$par_for`)**:
   - `$borrow_checker` rejects shared mutable (`&mut`) captures across `$par_for` iterations unless wrapped in `$atomic` or disjoint slice indexing.
6. **Short-circuit and side effects**: `a && b` / `a || b` evaluate `b` only when needed; the non-short-circuit forms for `bool` are `&` / `|` / `^` and always evaluate both operands. Operands of `&&`/`||` must be `bool` (no truthiness of integers, strings or containers; `if (n)` with `int32 n` is a type error in the `E1000` range, unlike C/Python).
7. **Condition types**: `if`, `while`, `do-while` and `?:` conditions must have type `bool`. Comparison of mixed numeric types with `==` coerces to the wider type; `===` never coerces (§1.1). `NaN == NaN` is `false`; `NaN === NaN` is `true` for bit-identical quiet NaNs ([`constants,notations-and-operators.md`](constants,notations-and-operators.md) §13.1).
8. **Dangling `else`**: `else` binds to the nearest unmatched `if`; braces are mandatory for all statement bodies in canonical form (`vetra fmt` inserts them), so C's dangling-else bug and "goto fail" (`if (x) goto fail; goto fail;`) cannot be written.
9. **`$yld` vs `$yield`**: different keywords (§4.7). Using `$yield` inside a generator `$fn` (to yield a value) is a type error; using `$yld` inside a plain `$routine` is in the `E3000` range (not a generator).
10. **Loop labels**: unique within a function; a label may not be reused by a nested loop under `--strict-phase0`; label names are not keywords and live in a separate namespace from variables (`'x` and `x` coexist).
11. **`do { } while (c)` and `continue`**: `continue` jumps to the condition test, not to the body start (C parity).
12. **Integer-range loop at the type boundary**: `for (i in 0..=255u8)` iterates 256 times and terminates (no wrap); `for ($var: u8 i <- 0; i <= 255; i++)` is a compile-time diagnostic (`L_ALWAYS_TRUE_COND`, condition tautological for `u8`) and traps on overflow in `$dev`.
13. **Empty-collection iteration**: executes zero times; the completion block of a PENDING `for ... do` (R2-A1-12) would execute once (exhaustion, vacuously).
14. **Match on references vs values**: matching `&x` against `Option::Some(v)` binds `v: &T` (auto-reborrow); matching by value moves.
15. **Labeled `break` value typing**: `break 'l v1` and `break 'l v2` in the same `'l: loop` must unify; a bare `break 'l` in a loop that also has a valued break is a type error unless `T = $void`.
16. **Unreachable code**: statements after an unconditional `$ret`/`$break`/`$continue`/`jmp`/`hlt`/divergent call are flagged `L_UNREACHABLE_CODE`; they are still parsed and borrow-checked.

## 20.3 Control-Flow Diagnostics (Symbolic Names, Bands per §8.2 of the Error Doc)
Specific numeric codes for the following diagnostics are not yet allocated in the registry; they are listed by symbolic name with the band they belong to. Existing numeric codes are cited where they exist. See `R2-A1-10`.

> **PENDING CONVENTION (R2-A1-10)**: allocate numeric codes inside the existing compile-time bands for the symbolic diagnostics below (they are not `$enum` error types, so no `@error_band` is involved).

| Symbolic name | Condition | Band / existing code |
| :--- | :--- | :--- |
| `E_UNDECLARED_LABEL` | `break 'x` / `continue 'x` / `jmp x` with no visible label | `E0600`–`E0800` (syntax/declaration) |
| `E_LABEL_ACROSS_FN` | label jump across `$fn`/`$lambda`/`$routine` boundary | `E0600`–`E0800` |
| `W_LABEL_SHADOW` | inner loop reuses an outer label | warning; error under `--strict-phase0` |
| `E_BREAK_VALUE_IN_FOR` | `break val` on `for`/`while` | `E1000`–`E1999` (type system) |
| `E_NON_EXHAUSTIVE_MATCH` | variants/ranges not covered | `E1000`–`E1999` |
| `E_IF_NO_ELSE_VALUE` | value-expression `if` without `else` | `E1000`–`E1999` |
| `E_BRANCH_TYPE_MISMATCH` | arms of `if`/`$match`/`loop` unify to no common type | `E1000`–`E1999` |
| `E_COND_NOT_BOOL` | non-`bool` condition | `E1000`–`E1999` |
| `E_FALLTHROUGH_INVALID` | `fallthrough;` not last in case / into binding arm / in `$match` | `E0600`–`E0800` |
| `E_LOOP_ZERO_STEP` | `step 0` (static) | `E0600`–`E0800`; the dynamic form is a runtime trap in the core-std band `E13000`–`E13999` |
| `E_JUMP_BYPASSES_INIT` | `jmp`/`goto` into a scope or past an initialisation/`$defer` registration (§5.6) | `E0600`–`E0800` |
| `E_STALE_FLAGS` | `j*` consumes flags across a `call`/`$yield`/`await`/interrupt boundary (§5.6) | `E0600`–`E0800` |
| `E_SIGNED_CMP_NO_OF` | signed ordering through bare `cmp`+`j*` (no overflow flag exposed) | `E1000`–`E1999` |
| `E_RET_UNBALANCED` | `$ret` without matching `call` in low-level code | `E0600`–`E0800` |
| `E_DEFER_ESCAPES` | `break`/`continue`/`$ret`/`jmp` leaving a `$defer` body (§14.4) | `E0600`–`E0800` |
| `E_MATCH_TOO_COMPLEX` | arm/column caps exceeded (§15.3) | `E1000`–`E1999` |
| `E_CRITICAL_SECTION_SUSPEND` | suspension point inside `dis-en intr` region | `E3000`–`E3999` (concurrency) |
| `E_COMPTIME_FUEL` | `if $comptime` evaluator fuel exhausted | `E9200`–`E9299` (toolchain) |
| `E0382` / `E2000`-range | use after move in match/`while let`; borrow conflicts | existing |
| `E0811` | bare `ret`/`yld`/`yield`/`$return:` | existing |
| `E3000`-range `DataRaceViolation` | `$par_for` with unsynchronised `&mut` capture | existing range |

Lint-level (never errors by default): `L_UNREACHABLE_ARM`, `L_UNREACHABLE_CODE`, `L_SWITCH_NO_DEFAULT`, `L_SPIN_WAIT`, `L_SHADOW_LOOP_VAR`, `L_ALWAYS_TRUE_COND`, `W_UNROLL_REFUSED` (all configurable through `vetra lint`, [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) §3.3).

## 20.4 Complexity, Concurrency & Memory Summary
| Construct | Time | Space | Thread-safety / concurrency class | Allocation |
| :--- | :--- | :--- | :--- | :--- |
| `if`/`else` | `O(1)` | `O(1)` | pure-local | none |
| `switch`/`$match` | `O(1)`–`O(log n)`; strings `O(len)` | `O(arms)` rodata | pure-local | none |
| `for`/`while`/`loop` | trip count | `O(1)` (locals) | pure-local; body may be `ASYNC` | none |
| `for (x in c)` | `O(n)` | `O(1)` iterator | borrows `c` for the loop duration (shared or exclusive) | none (adaptors fused) |
| generator `$iter[T]` | `O(1)` per pull | one frame (`2-8 KB` routine stack or `128-512 B` micro frame) | single-consumer unless wrapped in `$chan` | frame in `$vmem.$tier2_dram` |
| `$par_for` | `O(n / workers)` + scheduling `O(workers)` | per-worker chunk state | requires disjoint writes or `$atomic`; `ASYNC` completion | none beyond the worker pool |
| `$select` | `O(arms)` poll + park | `O(arms)` waiter nodes | `ASYNC`; fairness per §19 | waiter nodes in a `$tier0_cache`-resident arena |
| `$defer` | `O(1)` register, `O(k)` run | `O(k)` for `k` live defers (stack) | pure-local | none |
| `try`/`catch` happy path | zero cost | `.eh_frame` tables | pure-local | none |

## 20.5 Platform Notes (x86-64 / ARM64 / GPU / TPU)
- **x86-64**: `cmp`+`jcc` macro-fuse into one µop on Intel/AMD cores; loop headers are aligned to 32 B only when `@align_loops` is set (default off, I-cache friendly). Branch-free selects use `cmov`; the compiler chooses `cmov` only when both arms are side-effect free and cheap (< 3 µops) so a long dependency chain is not hidden behind it.
- **ARM64**: `cbz`/`cbnz`/`tbz`/`tbnz` for compare-with-zero/bit-test branches; conditional select via `csel`/`csinc`; jump tables use `adr`+`ldrsw`+`br`. SVE2 loops use `whilelt` predicates for the tail instead of a scalar epilogue.
- **GPU (SIME kernels)**: divergence is handled by masks; an `if` with a warp/wavefront-uniform condition compiles as a uniform branch (no mask). Early `$ret` inside divergent code becomes a lane-retire mask; `break`/`continue` in divergent loops become mask updates with a warp-level `any()` loop-exit test.
- **TPU / MPU targets**: data-dependent control flow is lowered to predicated `select` on tensors or to a host-side `$while` around a device step; `$match` on tensor values is rejected on device (`E5000` range) because the result would be a data-dependent shape.

## 20.6 Migration Table: C / C++ / Java / Python / Rust Idiom -> Vetra
| Upstream idiom | Vetra |
| :--- | :--- |
| C `for (i = 0; i < n; ++i)` | `for i from 0 to n` or `for (i in 0..n)` |
| C `do { } while (c);` | `do { } while (c);` |
| C `goto cleanup;` pattern | `$defer { cleanup(); }` |
| C `switch` with `case 1: case 2:` | `case 1: case 2:` (or PENDING `case 1 \| 2:`) |
| C++ `if (auto it = m.find(k); it != m.end())` | `if let Option::Some(v) <- m.get(k)` (or PENDING init-header) |
| C++ range-for `for (auto& x : v)` | `for (x in &mut v)` |
| C++ `std::visit` over `variant` | `$match: v { A(x) => ..., B(y) => ... }` |
| Java enhanced-for `for (T x : c)` | `for (x in c)` / `for (x in &c)` |
| Java labeled `outer:` + `break outer;` | `'outer: for (...)` + `break 'outer;` |
| Java switch pattern `case Circle c ->` | `case Circle: c:` type pattern (§3.3) / `$match` |
| Python `for i, x in enumerate(xs)` | `for ((i, x) in xs.iter().enumerate())` |
| Python `while ...: ... else:` | `while (...) { ... } do { ... }` |
| Python `for ... else:` | PENDING `for ... do` (R2-A1-12), else a flag variable |
| Python `match` / `case` | `$match` / `switch` |
| Python generator `yield` | `$yld` in a `$fn` returning `$iter[T]` |
| Rust `loop { break v }` | `loop { break v; }` / `$break v` |
| Rust `'a: loop` / `break 'a` | identical |
| Rust `while let Some(x) = it.next()` | `while let Option::Some(x) <- it.next()` |
| Rust `let Some(x) = e else { return }` | PENDING let-else (R2-A1-07) |
| Rust `?` in loops | `?` (returns from the enclosing function) |
| Rust `rayon` `par_iter().for_each` | `$par_for` / `par_iter()` (collections doc §12) |

## 20.7 Performance, Testing & Cross-Links
- **Performance**: Prefer tensor contractions (`@`, `$einsum`) over 3-deep nested scalar loops (§12), and use `@unroll(N)` only when loop bounds are small compile-time constants to avoid I-cache pressure. Prefer `for (x in &xs)` over indexed loops (bounds-check elimination, vectorisation). Prefer `$match` on a dense `$enum` to chains of `==` on strings (jump table vs sequential compare).
- **Testing**: Test loop boundaries (`0`, `1`, `N-1`, `N`), `break` vs normal exhaustion in `while ... do`, and speculative `$rob` rollback on mispredicted branches. Test exhaustiveness diagnostics with negative-compile fixtures (one fixture per row of §20.3), `fallthrough;` placement, label-scope errors, zero-step loops, `0..=255u8` termination and `$par_for` determinism under `--test-threads` of 1 and 64.
- **Benchmark guidance**: use `$bench` with `iterations >= 1_000_000` and `black_box` the result; compare dense-switch vs sparse-switch vs string-switch (§15.4) on x86-64 and ARM64 and record branch-miss rates through `--pmu=branch-misses`.
- **Cross-Links**:
  - Multi-scale routines & `$select`: [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)
  - Exception unwinding & `$recover`: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
  - Operators & precedence: [`constants,notations-and-operators.md`](constants,notations-and-operators.md)
  - Compile-time conditionals: [`directives-and-build-profiles.md`](directives-and-build-profiles.md), [`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md)
  - Iterator adaptors & views: [`collections-and-data-structures.md`](collections-and-data-structures.md) §12
  - State machines driving control flow: [`state-machines.md`](state-machines.md)
  - Testing harness: [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md)
