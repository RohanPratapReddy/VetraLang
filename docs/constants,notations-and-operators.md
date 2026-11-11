# END-TO-END CONSTANTS, NOTATIONS & OPERATORS SPECIFICATION

- **NOTE**: This specification defines the complete syntax, mathematical semantics, multi-scale comparisons, cumulative arithmetic, in-buffer bit shifts/rotations, multi-level assignments, and pointer/reference operators of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: For the unified, exhaustive catalog of **all** constants (`$const`, `$static`, `$enum`, `$comptime`/`$eval`, `bool`/`$bool`, literals, numeric bounds, `$vmem`/ISA/compiler/diagnostic constants) and **all** language/stdlib containers, see `containers-and-constants.md`.

---

# 1. MATHEMATICAL CONSTANTS & COMPLEX NOTATIONS

Vetra provides built-in arbitrary-precision mathematical constants and native complex number representations.

## 1. Universal Mathematical Constants (pi, e)
- `pi`: Represents Archimedes' constant $\pi$ with precision automatically scaling to match the destination scalar width (`float32` up to `float16k`):
  $$\pi = 3.14159265358979323846...$$
- `e`: Represents Euler's number $e$ with precision automatically scaling up to `float16k`:
  $$e = 2.71828182845904523536...$$

```vetra
float64 circle_area = pi * (radius ** 2);
float64 decay_factor = e ** (-lambda * time);
```

## 2. Complex Number Notations (i or j)
- `i` or `j`: Identifies the imaginary unit ($\sqrt{-1}$) for complex arithmetic. Both symbols are interchangeably supported:
- Forms complex scalar types (`cmplx-int8` through `cmplx-float128`):

```vetra
# Complex number declarations using i and j
cmplx-float64 impedance = 50.0 + 10.5j;
cmplx-float32 wave_function = 1.0 - 0.707i;

# Arithmetic preserves Cartesian coordinates
cmplx-float64 combined = impedance * wave_function;
```

---

# 2. CUMULATIVE & ADVANCED MATHEMATICAL OPERATORS

Vetra extends traditional arithmetic with hardware-accelerated cumulative transforms, integer division, and number-theoretic primitives.

## 1. Arithmetic Operators Reference Table

| Operator | Mnemonic | Operation | Description |
| :--- | :--- | :--- | :--- |
| `+` | Addition | $a + b$ | Scalar addition across integers, floats, and vectors |
| `++` | Accumulate / Increment | $a \mathrel{++}$ or $a \mathrel{++} b$ | In-place increment or accumulator register addition |
| `+++` | Cumulative Sum | $+++\,arr$ | Prefix scan producing cumulative sum array ($S_k = \sum_{i=0}^k a_i$) |
| `-` | Subtraction | $a - b$ | Scalar subtraction |
| `--` | Decrement | $a \mathrel{--}$ or $a \mathrel{--} b$ | In-place decrement or accumulator register subtraction |
| `---` | Cumulative Difference | $---\,arr$ | Running prefix difference array |
| `*` | Multiplication | $a \times b$ | Scalar / matrix product |
| `**` | Exponentiation | $a^b$ | Power function ($a$ raised to exponent $b$) |
| `/` | Division | $a / b$ | Standard floating-point division |
| `//` | Floor Division | $\lfloor a / b \rfloor$ | Integer floor division |
| `*/` | Least Common Multiple (LCM) | $\text{lcm}(a, b)$ | Calculates the least common multiple of two integers |
| `/*` | Greatest Common Factor (GCF) | $\text{gcf}(a, b)$ | Calculates the greatest common factor / GCD of two integers |
| `%` | Modulus / Remainder | $a \pmod b$ | Remainder of division |

## 2. Cumulative Sum (+++) and Difference (---)
- `+++`: Computes an unrolled prefix sum in parallel using hardware SIMD vector lanes (AVX-512 / ARM SVE2):

```vetra
Arr[int32:4] values = [10, 20, 30, 40];

# Prefix sum produces: [10, 30, 60, 100]
Arr[int32:4] cum_sum = +++ values;

# Prefix difference produces: [10, -10, -40, -80]
Arr[int32:4] cum_diff = --- values;
```

## 3. LCM (*/) and GCF (/*) Operators
- Native binary operators for hardware synchronization clock alignment and frequency division:

```vetra
int64 clock_a = 24;
int64 clock_b = 36;

int64 sync_period = clock_a */ clock_b; # LCM yields 72
int64 common_base = clock_a /* clock_b; # GCF yields 12
```

---

# 3. MULTI-SCALE CONDITIONAL COMPARISON OPERATORS

Vetra provides multi-scale conditional operators designed to distinguish between approximate similarity, bitwise exactness, and magnitude-scaled relationships.

## 1. Equality & Similarity Operators (==, ===)
- `==`: **Similar / Approximate Equality**. Compares values within an epsilon tolerance for floating-point and continuous state variables:
  $$|a - b| \le \epsilon$$
- `===`: **Exact / Bitwise Identity**. Requires strict bitwise equality across all bits:

```vetra
float64 x = 0.1 + 0.2;
float64 y = 0.3;

bool approx_match = (x == y);        # TRUE (evaluates within epsilon tolerance)
bool exact_match  = (x === y);       # FALSE (detects floating-point rounding delta)
```

## 2. Multi-Scale Magnitude Comparison (>, >>, >>>, <, <<, <<<)

| Operator | Semantic Name | Threshold / Condition | Use Case |
| :--- | :--- | :--- | :--- |
| `>` | Greater Than | $a > b$ | Standard scalar comparison |
| `>>` | Way Greater Than | $a > (b \times 10)$ | Significant magnitude disparity (order-of-magnitude check) |
| `>>>` | Exponentially Way Greater | $a > (b \times 1000)$ or $a \gg e^b$ | Lyapunov chaotic trajectory divergence cutoff |
| `<` | Lesser Than | $a < b$ | Standard scalar comparison |
| `<<` | Way Lesser Than | $a < (b / 10)$ | Significant sub-magnitude check |
| `<<<` | Exponentially Way Lesser | $a < (b / 1000)$ | Asymptotic convergence threshold |
| `>=` | Greater or Similar | $a > b \lor a == b$ | Approximate upper bound |
| `>==` | Greater or Equal | $a > b \lor a === b$ | Strict upper bound |
| `<=` | Lesser or Similar | $a < b \lor a == b$ | Approximate lower bound |
| `<==` | Lesser or Equal | $a < b \lor a === b$ | Strict lower bound |

```vetra
# Triggering Lyapunov emergency resynchronization when drift is exponentially way greater
if (instance_drift >>> baseline_threshold){
    trigger chaotic_orbit_resync;
}
```

---

# 4. BITWISE & IN-BUFFER SHIFT / ROTATE OPERATORS

Vetra provides distinct operators differentiating scalar bit manipulation from value-level buffer transformations.

## 1. Bitwise and Logical Primitives
- `|` (Bitwise OR) vs. `||` (Logical Short-Circuit OR).
- `&` (Bitwise AND) vs. `&&` (Logical Short-Circuit AND).
- `^` (Bitwise XOR) vs. `^^` (Logical Exclusive OR).
- `~` (Bitwise NOT / One's Complement) vs. `!` (Logical NOT).

## 2. Scalar vs. Buffer Shift & Rotate Matrix

| Operation Type | Scalar Bitwise Shift | In-Buffer Element Shift | Scalar Bitwise Rotate | In-Buffer Element Rotate |
| :--- | :--- | :--- | :--- | :--- |
| **Left Direction** | `<&s` (bit-shift left) | `<<&s` (shift elements left in buffer) | `<&r` (bit-rotate left) | `<<&r` (rotate elements left in buffer) |
| **Right Direction** | `>&s` (bit-shift right) | `>>&s` (shift elements right in buffer) | `>&r` (bit-rotate right) | `>>&r` (rotate elements right in buffer) |

```vetra
# Scalar bit shifts
uint32 mask = 0x01 <&s 4;            # bit shift yields 0x10
uint32 rotated = 0x80000001 <&r 1;   # bit rotate yields 0x00000003

# In-Buffer element shifts across array in $vmem
BUF[FIFO:8] queue_buf = [1, 2, 3, 4, 5, 6, 7, 8];

# Shift elements left by 2 positions (inserts zero fill)
queue_buf <<&s 2;                    # [3, 4, 5, 6, 7, 8, 0, 0]

# Rotate elements right by 2 positions (circular wrap)
queue_buf >>&r 2;                    # wraps elements circularly
```

---

# 5. MULTI-LEVEL ASSIGNMENTS & POINTER / REFERENCE OPERATORS

## 1. Directional Multi-Level Assignment Operators

| Assignment Token | Semantic Name | Description |
| :--- | :--- | :--- |
| `<-` or `=` | Left Single Assignment | Assigns right scalar value to left destination variable |
| `<--` | Left Group Assignment | Assigns a group or tuple of values in parallel to left destinations |
| `<---` | Left Collection of Groups | Assigns a matrix or nested collection of groups to destination arrays |
| `->` | Right Single Assignment | Directs left evaluation value into right target variable |
| `-->` | Right Group Assignment | Directs left tuple into right group of destination variables |
| `--->` | Right Collection of Groups | Directs left collection into right multi-target array structure |

```vetra
# Single assignment
int32 a <- 10;
20 -> int32 b;

# Group assignment
(int32 x, int32 y, int32 z) <-- (100, 200, 300);
(100, 200, 300) --> (int32 i, int32 j, int32 k);

# Collection of groups assignment
Arr[int32:2, 2] matrix <--- [[1, 2], [3, 4]];
```

## 2. Memory Pointer & Address Reference Operators

| Operator Token | Operation | Description |
| :--- | :--- | :--- |
| `*{var}` | Pointer Dereference | Dereferences a verified `$vmem` memory address |
| `&{var}` | Address-Of | Obtains the 64-bit reference address of variable within `$vmem` |
| `<-=>` | Left Pointer to Right | Left variable is initialized as a pointer referencing the right variable |
| `<=->` | Right Pointer to Left | Right variable is initialized as a pointer referencing the left variable |
| `<==>` | Mutual Pointers | Both left and right variables are mutual pointers referencing each other |
| `<&->` | Left Address Reference | Left variable holds an address reference binding to the right variable |
| `<-&>` | Right Address Reference | Right variable holds an address reference binding to the left variable |

```vetra
int64 target_node = 999;
int64* ptr_a;
int64* ptr_b;

# Establishing pointer binding
ptr_a <-=> target_node;              # ptr_a points to target_node
target_node <=-> ptr_b;              # ptr_b points to target_node

# Mutual pointer binding across linked structures
node1 <==> node2;

# Direct address reference binding (zero-copy alias)
Arr[float32:1024] slice_view <&-> tensor_master_buffer;
```

---

# 6. STATE MACHINE TRANSITIONS USING MULTI-SCALE OPERATORS ($stmac)

Multi-scale comparisons and assignment tokens drive state transitions:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_nominal {
    $id: 0;
    $name: "NOMINAL";
}

$struct: $state_chaotic {
    $id: 1;
    $name: "CHAOTIC_DIVERGENCE";
}

$struct: $state_prefix_accumulating {
    $id: 2;
    $name: "PREFIX_ACCUMULATING";
    $running_sum: float64;
}

$struct: $state_buffer_rotating {
    $id: 3;
    $name: "BUFFER_ROTATING";
    $shift_count: uint16;
}

$struct: $state_channel_handshaking {
    $id: 4;
    $name: "CHANNEL_HANDSHAKING";
    $items_transferred: uint64;
}

$struct: $state_pipeline_forwarding {
    $id: 5;
    $name: "PIPELINE_FORWARDING";
    $bypass_lane: uint8;
}

$stmac: ($name <- "divergence_fsm"; $model <- "non-linear chaotic state systems"){
    $current_state: &$state_nominal;

    # Using >>> exponential magnitude comparison in transition guard
    $transition: ($from <- &$state_nominal, $to <- &$state_chaotic, $guard <- (orbit_divergence >>> threshold)){
        $current_state <- &$state_chaotic;
    }

    $transition: ($from <- &$state_nominal, $to <- &$state_prefix_accumulating, $guard <- (cum_op_active == true)){
        $current_state <- &$state_prefix_accumulating;
    }

    $transition: ($from <- &$state_prefix_accumulating, $to <- &$state_buffer_rotating, $guard <- (rotate_triggered == true)){
        $current_state <- &$state_buffer_rotating;
    }

    $transition: ($from <- &$state_buffer_rotating, $to <- &$state_channel_handshaking, $guard <- (chan_ready == true)){
        $current_state <- &$state_channel_handshaking;
    }

    $transition: ($from <- &$state_channel_handshaking, $to <- &$state_pipeline_forwarding, $guard <- (forward_bypass == true)){
        $current_state <- &$state_pipeline_forwarding;
    }
}
```

---

# 7. MULTI-SCALE ROUTINE, CHANNEL & PIPELINE OPERATORS

The operator grammar integrates asynchronous routine spawning, lock-free channel messaging, Chase-Lev work stealing, and microprocessor serial/parallel pipeline routing directly as first-class primitives:

| Operator | Name | Arity / Fixity | Precedence | Exact Hardware & Scheduler Semantics |
| :--- | :--- | :--- | :---: | :--- |
| **`~>`** | Async Routine Spawn | Unary prefix / Binary | Low (Statement) | Dispatches `$routine`, `$micro_routine`, or `$nano_routine` asynchronously onto the target `$worker_pool` or default `$tc`. |
| **`\|>`** | Serial Pipeline Stage Pipe | Binary Infix (Left) | Medium-Low | Connects sequential scalar pipeline stages through a clocked/triggered inter-stage `$latch` (`$pipelining: serial`). |
| **`\|\|>`** | Parallel Superscalar Pipe | Binary Infix (Left) | Medium-Low | Fans out stage outputs across `W`-wide superscalar worker lanes / reservation stations retired by `$rob` (`$pipelining: parallel`). |
| **`<-`** | Channel Send / Recv | Binary Infix | Assignment | Context-typed overload: `ch <- val` pushes into `$chan<T>`; `x <- ch` pulls atomically from `$chan<T>`. |
| **`<&>`** | Atomic Work-Steal | Binary Infix | Assignment | Transfers half-deque batch from victim worker's Chase-Lev tail to thief worker (`victim_dq <&> thief_dq`). |
| **`>>\|`** | Pipeline Data Forward | Binary Infix | Medium | Bypasses computed value across `$latch` boundaries directly to dependent downstream ALU/worker operand (`EX >>\| ID`). |

### Concurrency & Pipeline Operator Composition Example:
```vetra
# 1. Async spawn at different scales onto $tc worker pool
~> $routine:"monitor_loop"(metrics_ch);
~> $micro_routine:"handle_conn"(sock_fd);
$var: u32 hash <- ~> $nano_routine:"fnv1a_hash"(key_ptr);

# 2. Channel send & receive + work steal
metrics_ch <- MetricSample { $latency_ns: 42; };
$var: Command next_cmd <- cmd_ch;
idle_worker_dq <&> busy_sibling_dq;

# 3. Serial vs Superscalar Parallel Pipelines
raw_packets |> decode_hdr_stage |> validate_crc_stage;          # Serial in-order 1-wide
batch_frames ||> parallel_aes_workers ||> rob_commit_stage;       # W-wide superscalar MIME
```

---

# 8. THE `$@` PYTHON-STYLE DECORATOR & CAPABILITY-ATTACHMENT OPERATOR

| Operator | Name | Fixity & Application | Exact Semantics (Python `@` Equivalent) |
| :--- | :--- | :--- | :--- |
| **`$@`** | Capability Decorator | Prefix Line / Usage Wrapper | Applies containers, `$pl` pipelines, `$stmac` FSMs, `$struct`s, `$fn`/`$routine` wrappers, or `$cls` objects from `$std::routines` (or custom `$decorator`s) bottom-up (`outer(inner(target))`) onto declarations or usage expressions. |

```vetra
$@ tc_governed(high_wm: 85, low_wm: 30, steal: SmtSiblingFirst)
$@ async_routine(MicroRoutine)
$fn:"worker_step"(Packet p) -> void { ret process(p); }
```

