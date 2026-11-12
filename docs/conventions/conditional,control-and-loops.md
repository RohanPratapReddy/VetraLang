# CONDITIONAL, CONTROL FLOW AND LOOPS SPECIFICATION

- **NOTE**: This specification formally defines all conditional operators, relational evaluations, structured branching statements, pattern matching constructs, iterative loop primitives, low-level jump/call instructions, hardware interrupts, exception handling, and first-class conditional logic containers (`$cl`).
- **NOTE**: Semicolons (`;`) at line endings are optional (`EOL` terminates balanced statements identically in compiler, interpreter, and debugger), though explicit `;` remains strongly recommended best practice ([constants,notations-and-operators.md](constants,notations-and-operators.md)). For compile-time symbol-existence conditional directives (`$iffn`, `$ifcls`, `$ifstruct`, ..., `$elif`, `$else`, `$endif` — distinct from runtime `$if`/`else`), see [`directives-and-build-profiles.md`](directives-and-build-profiles.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: All state representations in state machines and conditional state transitions must strictly be individual `$struct` definitions.

---

# 1. CONDITIONAL OPERATORS & RELATIONAL EVALUATION

- **NOTE**: Relational operations compare variables, pointers, registers, arrays, and numerical values. Relational operators support both scalar evaluations and multi-dimensional tensor/buffer comparisons.

## 1. Equivalence Comparison (== vs ===)
- `==`: **Similar comparison**. Evaluates equivalence with automatic numerical and type coercion between compatible types.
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

## 2. Scaled & Exponential Inequalities (>, >>, >>>, <, <<, <<<)
- `>`: Standard strict greater-than inequality.
- `>>`: **Way greater than**. Evaluates whether the left operand exceeds the right operand by at least one order of magnitude ($a \ge 10 \cdot b$ or defined scale threshold).
- `>>>`: **Exponentially way greater than**. Evaluates asymptotic or exponential divergence ($a \ge b^2$ or $a \ge 100 \cdot b$).
- `<`: Standard strict lesser-than inequality.
- `<<`: **Way lesser than**. Evaluates whether the left operand is smaller by at least one order of magnitude ($a \le b / 10$).
- `<<<`: **Exponentially way lesser than**. Evaluates asymptotic decay / lower divergence ($a \le \sqrt{b}$ or $a \le b / 100$).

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

## 3. Strict & Coercive Relational Thresholds (>=, >==, <=, <==)
- `>=`: Greater than or similar to (allows numerical coercion).
- `>==`: Greater than or exactly equal to (requires strict type/value equality on the equality condition).
- `<=`: Lesser than or similar to (allows numerical coercion).
- `<==`: Lesser than or exactly equal to (requires strict type/value equality on the equality condition).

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

## 4. Multi-Condition Logical Chaining (&&, ||, !) & Short-Circuit Evaluation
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

## 1. if / else if / else Statements

```vetra
if (system_load > 0.90){
    throttle_ingress_traffic();
} else if (system_load > 0.70){
    allocate_auxiliary_workers();
} else {
    maintain_nominal_flow();
}
```

## 2. Directional & Inline Conditional Assignments
Conditional branching can be combined directly with directional assignments (`<-` and `->`):

```vetra
# 1. Inline ternary conditional assignment
target_speed <- (overheated) ? safe_speed : maximum_speed;

# 2. Right-directional conditional assignment
(payload_valid) ? processed_data : error_packet -> output_stream;

# 3. Conditional group unpacking
(state_code, status_str) <-- (is_ready) ? (0x00, "READY") : (0xFF, "PENDING");
```

## 3. Guard Clauses & Early Exit
- Guard expressions evaluate constraints at entry points, branching immediately via `ret` or `jmp` to avoid nested indentation.

```vetra
$fn: $name <- "validate_and_process"(buffer){
    # Guard clauses
    if (buffer == null){ ret -1; }
    if (buffer.length === 0){ ret 0; }
    if (buffer.checksum !== compute_crc(buffer)){ ret -2; }

    # Core execution proceeds unnested
    ret transform(buffer);
}
```

---

# 3. PATTERN MATCHING & SWITCH CONSTRUCTS

## 1. Standard switch / case / else Branching

```vetra
switch (packet_header.op_code){
    case 0x01:
        handle_ping();
        ret;
    case 0x02:
        handle_data_sync();
        ret;
    case 0x0F:
        handle_shutdown();
        ret;
    else:                            # or default:
        handle_unknown_packet();
        ret;
}
```

## 2. Multi-Value and Range Matching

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

## 3. Type-Matching and Structural Destructuring Cases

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

## 4. Fallthrough Semantics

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
        ret;
}
```

---

# 4. LOOP PRIMITIVES & ITERATION CONSTRUCTS

## 1. Unconditional Execution: loop { ... }
- Executes indefinitely until an explicit `break`, `jmp`, `ret`, or `hlt` is encountered.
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

## 2. Bounded Iteration: for ... from ... to [step]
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

## 3. Condition-First Iteration: while (cond) { ... }
- Evaluates test condition before every iteration; loop body is bypassed if initial condition is false.

```vetra
while (ring_buffer.is_not_empty()){
    item = ring_buffer.read();
    item |> process_stage;
}
```

## 4. Condition-Last Iteration: do { ... } while (cond);
- Encloses instructions and executes the body at least once before testing the loop condition.

```vetra
do {
    sample = adc.read_raw();
    calibrated_val = calibrate(sample);
} while (calibrated_val.is_unstable());
```

## 5. Post-Exhaustion Completion Blocks: while (cond) { ... } do { ... }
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

## 6. Collection, Array & Buffer Iteration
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

## 7. Loop Flow Modifiers (break, continue, pass, yield)
- `break`: Immediately exits enclosing loop.
- `continue`: Skips remainder of current iteration and proceeds to next iteration.
- `pass`: No-op placeholder.
- `yield`: Produces intermediate generator/stream item and suspends execution frame.

```vetra
for idx from 0 to 1000 {
    if (idx % 2 === 0){
        continue;                    # skip even numbers
    }
    if (idx > 500){
        break;                       # terminate loop
    }
    yield idx;                       # yield value to consumer pipeline
}
```

---

# 5. LOW-LEVEL FLOW CONTROL & PROCESSOR JUMPS

## 1. Comparison Instruction (cmp) & Processor Flag Semantics
- `cmp target_a, target_b`: Evaluates difference $(target\_a - target\_b)$ without storing result, updating processor status flags:
  - **Zero Flag (ZF)**: Set if operands are equal ($a - b == 0$).
  - **Sign Flag (SF)**: Set if result is negative ($a < b$ for signed values).
  - **Carry Flag (CF)**: Set if unsigned borrow occurred ($a < b$ for unsigned values).
  - **Parity Flag (PF)**: Set if lowest byte of result contains an even number of set bits.

```vetra
cmp reg_0, reg_1;                    # updates ZF, SF, CF, PF flags
```

## 2. Conditional Jump Instructions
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
    ret "EXACT";

label label_underflow_detected;
    ret "UNDERFLOW";

label label_negative_drift;
    ret "NEGATIVE";
```

## 3. Unconditional Jumps (jmp, goto, label)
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
    ret;
```

## 4. Subroutine Call Stack Operations (call, ret)
- `call <routine>`: Pushes current instruction pointer onto call stack and transfers execution to target routine.
- `ret [val]`: Pops return address from stack and resumes caller execution, optionally returning a value.

```vetra
call compute_fast_hash;
# returns here upon ret
log("Hash computed.");

label compute_fast_hash;
    hash_reg = crc32(input_buf);
    ret;
```

## 5. Execution Halting & Core Control (hlt)
- `hlt`: Halts CPU instruction execution until an external hardware interrupt is serviced, or stops execution context.

```vetra
if (fatal_hardware_error){
    intr(0xFF);
    hlt;                             # halt core execution indefinitely
}
```

---

# 6. GUARDED EXECUTION, INTERRUPTS & FAULT HANDLING

## 1. Structured Exception Handling (try, catch, except, error)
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

## 2. Hardware & Software Interrupts (intr)
- Triggers hardware interrupt lines or software traps:

```vetra
intr(0x80);                          # System call software interrupt
intr(0x01);                          # Debug breakpoint interrupt
intr(0xFA);                          # Multi-core voting discrepancy interrupt
```

## 3. Interrupt & Feature Enable/Disable Controls (en, dis-en)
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

# 7. ASYNCHRONOUS & REAL-TIME FLOW CONTROL

## 1. Asynchronous Execution Guards (async, await, ack)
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

## 2. Clocking and Event Triggering (clock, trigger)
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

## 3. Lifecycle Execution Controls (start, pause, restart, hlt)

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

## 1. Building a Conditional Logic Container for the First Time

```vetra
$cl: $name <- "ingress_traffic_rules"{
    # Priority arbitration
    switch (packet.priority){
        case 0:
            ret "FAST_PATH";
        case 1:
            ret "STANDARD_PATH";
        case 2:
            ret "BULK_PATH";
        else:
            ret "DROP";
    }

    # Anomaly detection guard
    if (packet.size >> max_expected_size){
        trigger packet_quarantine;
        ret "QUARANTINE";
    }

    # Exact threshold verification
    if (packet.checksum === expected_checksum){
        ret "VALID";
    } else {
        ret "INVALID";
    }
}
```

## 2. Modifying a Conditional Logic Container

### a. Adding rules or cases
```vetra
@cl: "ingress_traffic_rules".add{
    case 3:
        ret "BACKGROUND_TELEMETRY";
}
```

### b. Changing rule evaluations
```vetra
@cl: "ingress_traffic_rules".chg{
    switch (packet.priority){
        case 0: ret "ULTRA_LOW_LATENCY_PATH";
    }
}
```

### c. Removing a rule
```vetra
@cl: "ingress_traffic_rules".rm{
    case 3;
}
```

### d. with overload
```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@cl: "ingress_traffic_rules"{
    case 0: ret "PRIORITY_OVERRIDE";
}
```

### e. with namespace
```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@cl: "ingress_traffic_rules"{
    case 0: ret "NAMESPACED_OVERRIDE";
}
```

## 3. Binding $cl into Pipelines and State Machines

```vetra
# 1. Pipeline integration
$pl: ($name <- "routed_data_pl"; $threading <- SIME){
    $pu: {$type: "cpu"; $cores: 8;};
    $cl: "ingress_traffic_rules";

    $stage: 1 <- $routine:"route_stage"(packet){
        decision = ingress_traffic_rules.evaluate(packet);
        if (decision === "DROP"){
            ret null;
        }
        ret packet;
    };
}

# 2. State machine transition integration (Every state as an individual $struct)
$struct: $name <- "IdleState"{ int32 id <- 0; }
$struct: $name <- "ProcessingState"{ int32 id <- 1; }
$struct: $name <- "ErrorState"{ int32 id <- 2; }

$stmac: $name <- "decision_fsm"{
    $type: "discrete";
    $states: [$struct:IdleState, $struct:ProcessingState, $struct:ErrorState];
    $cl: "ingress_traffic_rules";

    $transition: {
        from: $struct:IdleState,
        to: $struct:ProcessingState,
        when: ingress_traffic_rules.evaluate(event) === "VALID"
    };
}
```

---

# 9. PARALLEL & BULK CONTROL FLOW DYNAMICS

## 1. SISE Serial Control Flow & Deterministic Branching
- In SISE (Single Instruction Single Execution) environments, instructions and conditional branches execute deterministically on a single core / single thread without concurrency hazards or race conditions:

```vetra
$bulk: ($name <- "sise_deterministic_flow"; $model <- SISE){
    $pu: {$type: "cpu"; $cores: 1; $threads: 1;};

    $stage: 1 <- $routine:"process_telemetry"(packet){
        if (packet.id === 0){
            ret handle_header(packet);
        } else if (packet.id > 1000){
            ret handle_extended(packet);
        } else {
            ret handle_standard(packet);
        }
    };
}
```

## 2. SIME Vectorized Branching & Masking (Divergence Handling)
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

        ret data;
    }
}
```

## 3. MISE Redundant Voting & Lockstep Convergence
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

## 4. MIME Distributed Flow Control & Scatter-Gather Coordination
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
        ret result;
    };

    $handle: "h_egress" <- $async $fn:"egress_step"(){
        gather(handles: ["h_filter"], target: unified_output);
        ack "h_egress";
    };
}
```

---

# 10. MULTI-SCALE ROUTINE DISPATCH, CHANNEL SELECT & PIPELINED FLOW CONTROL

## 1. Asynchronous Multi-Scale Spawning (`$spawn` / `~>`) & WaitGroups
- Any `$routine`, `$micro_routine`, or `$nano_routine` can be launched asynchronously onto the active `$traffic_controller` (`$tc`) without blocking the caller using `~>` or `$spawn`:

```vetra
$var: RoutineWaitGroup wg <- RoutineWaitGroup::new();

for ($var: i32 i <- 0; i < 10000; i++) {
    wg.add(1);
    ~> $micro_routine:"process_chunk"(chunks[i], &wg);   # Enqueues into local worker Chase-Lev deque
}

$await wg.wait();   # Yields current routine cleanly without blocking underlying OS thread or SMT hyperthread
```

## 2. Multi-Channel Non-Blocking Selection (`$select`)
- Directly modeled after Go `select`, `$select` atomically polls multiple typed `$chan<T>` queues, firing the first ready communication arm (random tie-breaking across multiple ready arms to avoid starvation) or falling through to `$default` / `$timeout`:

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

## 3. Parallel Bulk Worker Loops (`$par_for`)
- `$par_for` partitions bulk ranges dynamically across `$worker_pool` hyperthreads/routines, combining work-stealing with SIMD/`$nano_routine` inner lowering:

```vetra
$par_for: ($idx in 0..1_000_000; $pool <- "bulk_workers"; $tier <- "nano_routine"; $chunk <- 256) {
    output_arr[$idx] <- (input_arr[$idx] * alpha) + beta;
}
```

## 4. Pipeline Flow Control Directives (`$stall`, `$forward`, `$flush`)
Inside pipelined `$pl` loops and conditional guards, hardware-style hazards are controlled explicitly:
- **`$forward(from_stage, to_stage, reg)`**: Bypasses computed results directly from `EX`/`MEM` latches back to `ID`/`EX` consumers to prevent pipeline bubbles.
- **`$stall(cycles | condition)`**: Holds earlier pipeline stages (`IF`/`ID`) while injecting a no-op bubble downstream when `$tc` signals downstream saturation (`>$high_watermark`).
- **`$flush(target_stage)`**: Discards in-flight speculative `$micro_routine`/`$nano_routine` tokens behind a mispredicted branch or exception and resets `$rob` tail pointer cleanly.

```vetra
if (branch_mispredicted == true) {
    $flush(stages: ["IF", "ID", "EX"], rob: &active_rob);
    pc <- correct_target_addr;
} elif (load_use_hazard == true) {
    $stall(stages: ["IF", "ID"], cycles: 1);
} else {
    $forward(from: $latch[EX_MEM].alu_out, to: $latch[ID_EX].op_a);
}
```

---

## 10. Canonical Control-Flow & Loop Speculation State Machine (`$stmac`)

All hardware-predicated loops, branch-target caches, and speculative `$pl` control-flow blocks enforce the strict Vetra state-struct invariant where every state in `$stmac` is backed by a dedicated `$struct: $state_*`:

```vetra
# Explicit State Struct Definitions (1 $struct: $state_* per state)
$struct: $state_ctrl_idle         { $entry_pc: u64; $branch_history: u32; }
$struct: $state_ctrl_predicated   { $active_mask: m16; $trip_count: u64; $unroll_factor: u8; }
$struct: $state_ctrl_speculating  { $rob_checkpoint: u16; $predicted_target: u64; }
$struct: $state_ctrl_vector_loop  { $simd_iters: u64; $remainder_lanes: u8; $prefetch_dist: u16; }
$struct: $state_ctrl_mispredicted { $flush_epoch: u64; $recovery_pc: u64; }
$struct: $state_ctrl_retired      { $total_cycles: u64; $ipc_fixed16: u32; }

$stmac: $name <- "control_flow_speculation_fsm" {
    $initial: $state_ctrl_idle;
    $terminal: $state_ctrl_retired;

    $state: $state_ctrl_idle {
        $on: $ev_enter_branch -> $state_ctrl_predicated {
            $action: { load_branch_predictor_tage(); }
        }
        $on: $ev_enter_loop -> $state_ctrl_vector_loop;
    }
    $state: $state_ctrl_predicated {
        $on: $ev_speculate -> $state_ctrl_speculating;
        $on: $ev_retire    -> $state_ctrl_retired;
    }
    $state: $state_ctrl_speculating {
        $on: $ev_branch_ok   -> $state_ctrl_vector_loop;
        $on: $ev_mispredict  -> $state_ctrl_mispredicted {
            $action: { trigger_pipeline_flush(); }
        }
    }
    $state: $state_ctrl_vector_loop {
        $on: $ev_mispredict  -> $state_ctrl_mispredicted;
        $on: $ev_loop_done   -> $state_ctrl_retired {
            $guard: $simd_iters == 0;
        }
    }
    $state: $state_ctrl_mispredicted {
        $on: $ev_rollback_complete -> $state_ctrl_predicated {
            $action: { restore_register_alias_table(); }
        }
    }
    $state: $state_ctrl_retired {
        $entry: { commit_branch_telemetry(); }
    }
}
```

---

# 11. VECTORIZED TENSOR CONTRACTIONS SUPERSEDING NESTED LOOPS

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

# 12. ITERATIVE CONVERGENCE LOOPS & POLYNOMIAL ROOT-FINDING ON `$vec`, `$mat`, `$tensor`, `$poly`

Numerical algorithms across the first-class algebraic containers ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)) utilize vectorized control flow and bounded convergence loops:

## 1. Power Iteration Eigensolver Loop on `$mat` and `$vec`
Instead of unoptimized elementwise iterations, matrix-vector multiplications (`@`) and Euclidean vector normalizations (`norm()`) execute directly in hardware registers:

```vetra
$fn: "power_iteration"( $mat<f64, 4, 4> A, u32 max_iters, f64 tol ) -> ($vec<f64, 4>, f64) {
    $var: v <- $vec<f64, 4>::ones().normalized()
    $var: lambda_prev <- 0.0

    for ($var: u32 iter <- 0; iter < max_iters; iter++) {
        $var: w <- A @ v                           # Matrix @ Vector product
        $var: lambda <- w *@ v                     # Rayleigh quotient: w dot v
        $var: v_next <- w.normalized()

        if ((lambda - lambda_prev).abs() < tol) {
            $return: (v_next, lambda)
        }
        v <- v_next
        lambda_prev <- lambda
    }
    $return: (v, lambda_prev)
}
```

## 2. Aberth-Ehrlich Polynomial Root Convergence Loop on `$poly` and `$vec`
Iterative root refinement evaluates polynomial values $P(z_i)$ and formal derivatives $P'(z_i)$ ($`$deriv(P)`) simultaneously across all root candidates using vectorized SIMD updates:

```vetra
$fn: "solve_polynomial_roots"($poly<f64> P, u32 max_iters, f64 tol) -> $vec<cmplx-f64> {
    $var: deg <- P.degree()
    $var: dP  <- $deriv(P)                         # Formal polynomial derivative
    $var: roots <- $vec<cmplx-f64>::initial_circular_guess(deg)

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
    $return: roots
}
```
