# OPERATIONS AND OPERATORS SPECIFICATION

- **NOTE**: This specification defines all operators, mathematical primitives, conditional branching instructions, bitwise masks, buffer/register shift-rotates, pointer-memory controls, hardware instructions, escape characters, and data types across Vetra.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. No traditional double-underscore forms are used.
- **NOTE**: In all state machine models, **every individual state MUST strictly be defined as a `$struct`**.
- **NOTE (execution class)**: Scalar, bitwise, comparison, register and buffer operators are **pure inline compute** (neither `ASYNC` nor `SYNC-GATE`). Operators and statements that cross a device, tier or scheduling boundary (`~>` spawn, `await`, channel send/receive that parks, `dma_copy`, `page_migrate`, `cohere`, `route`/`dispatch`, `$bulk` launches, `gc`) are `ASYNC` and complete through a `$handle[T]` / `$intr` / `$intr_cycle`. The only `SYNC-GATE` operations are the minimal Vetra-internal/backend gates: top-half ISR acknowledge, atomic `__pipeline__` slot commit (`$latch_push`), TLB/page-table commit (`page`, `vpage`, `page_migrate` commit step), capability/ECC trap delivery, constant-time zeroization, and strict durability fences (`sfence`/`mfence` when used as a persistence fence). Each section states the class where it matters.
- **NOTE (cross-references)**: Evaluation-order rules, tolerance-based `==`, precedence, compound assignments and the I/O operators are normative in [`constants,notations-and-operators.md`](constants,notations-and-operators.md); control flow and low-level jumps are normative in [`conditional,control-and-loops.md`](conditional,control-and-loops.md). This document is the operation-level reference and consolidates only what is unique to it.

## Table of Contents

1. [Assignment Operations](#1-assignment-operations)
2. [Mathematical Operations & Constants](#2-mathematical-operations--constants)
3. [Conditional Operations, Comparisons & Branching](#3-conditional-operations-comparisons--branching)
4. [Bitwise & Boolean Operations](#4-bitwise--boolean-operations)
5. [Buffer & Register Shift/Rotate Operations](#5-buffer--register-shiftrotate-operations)
6. [Memory & Pointer Operations](#6-memory--pointer-operations)
7. [Execution Flow, Concurrency & Hardware Control](#7-execution-flow-concurrency--hardware-control)
8. [Complete Data Types & Escape Characters Reference](#8-complete-data-types--escape-characters-reference)
9. [State Machines Operational Semantics](#9-state-machines-operational-semantics)
10. [Bulk & Large-Scale Operations (SISE, SIME, MISE, MIME)](#10-bulk--large-scale-operations-sise-sime-mise-mime)
11. [Traffic Controller Specification (`$traffic_controller`)](#11-traffic-controller-specification-traffic_controller)
12. [Cache Topology, Coherence & Cache Control Operations](#12-cache-topology-coherence--cache-control-operations)
13. [Multi-Scale Routine, Pipeline & Traffic-Controller Bulk Operations](#13-multi-scale-routine-pipeline--traffic-controller-bulk-operations)
14. [Canonical ALU, Vector SIMD & Pipeline Hazard State Machine (`$stmac`)](#14-canonical-alu-vector-simd--pipeline-hazard-state-machine-stmac)
15. [Matrix, Tensor & Einstein Multidimensional Operations](#15-matrix-tensor--einstein-multidimensional-operations)
16. [Polynomial, Vector, Matrix & Tensor Operation Conventions](#16-extrapolated-polynomial-vector-matrix--tensor-operations-conventions)
17. [Operation Semantics, Safety, Cross-Language Comparison & Testing](#17-operation-semantics-safety-cross-language-comparison--testing)

---

# 1. ASSIGNMENT OPERATIONS

- All assignments can be executed in directional modes (Left-to-Right or Right-to-Left) and across scalar, group, or nested multi-group collections.

## 1.1. Left Single Assignment (`<-` or `=`)
Assigns the evaluated expression on the right-hand side to a single target variable on the left-hand side:

```vetra
x <- 100;
y = 250;
label <- "worker-node-01";
```

## 1.2. Left Group Assignment (`<--`)
Unpacks and assigns a flat group of values on the right-hand side to a matching group of target variables on the left-hand side:

```vetra fragment
# Unpacking 3 values simultaneously
(a, b, c) <-- (10, 20, 30);

# Unpacking mixed types
(id, status, active) <-- (101, "OK", true);
```

## 1.3. Left Collection of Groups Assignment (`<---`)
Unpacks nested collections / hierarchies of groups in a single multi-dimensional assignment operation:

```vetra fragment
# Matrix / coordinate group collection unpacking
((x1, y1), (x2, y2)) <--- ((0, 0), (1920, 1080));

# Group collections with nested records
((in_ip, in_port), (out_ip, out_port)) <--- (("10.0.0.1", 8080), ("192.168.1.1", 9000));
```

## 1.4. Right Single Assignment (`->`)
Evaluates the expression on the left-hand side and writes the result into the target variable on the right-hand side:

```vetra fragment
# Data flow style assignment
calculate_metric() -> current_metric;
500 -> max_threshold;
```

## 1.5. Right Group Assignment (`-->`)
Transfers and unpacks a group of values from left to right into a group of target variables:

```vetra fragment
# Multi-variable rightward distribution
(100, 200, 300) --> (x, y, z);
("admin", 0xFF, true) --> (role, mask, enabled);
```

## 1.6. Right Collection of Groups Assignment (`--->`)
Transfers nested collections of groups from left to right into nested target variable collections:

```vetra fragment
((1, 2), (3, 4)) ---> ((a, b), (c, d));
```

## 1.7 Assignment Operator Inventory & Migration

All assignment forms are **pure inline compute**. Evaluation order, atomicity of group assignment, swap idiom, chained assignment and channel overloads are normative in [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §5.3.

| Token | Direction | Destination shape | Source shape | Value of the expression | Errors |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `<-` / `=` | right to left | one place | one value | stored value, typed as the destination | type mismatch (no implicit narrowing): `E1000`-range / `E1042` |
| `<--` | right to left | flat group `(a, b, c)` | flat group of equal arity | the group | arity mismatch: `E1000`-range |
| `<---` | right to left | nested group `((a, b), (c, d))` | nested group of identical shape | the nested group | shape mismatch: `E1000`-range |
| `->` | left to right | one place on the right | one value on the left | stored value | as `<-` |
| `-->` | left to right | flat group on the right | flat group on the left | the group | as `<--` |
| `--->` | left to right | nested group on the right | nested group on the left | the nested group | as `<---` |

Rules: (1) assignment never converts implicitly beyond the lossless widening set of [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) §14.1; (2) assigning to a `$const` or to a place behind a shared borrow is `E2000`-range; (3) a failed right-hand side (trap, `?` propagation) leaves every destination unchanged; (4) `=` is interchangeable with `<-` in statements (use `<-` in new code; `=` is for compatibility and for C/Python-style declarations).

| Task | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Assign | `x = 1;` | `x = 1;` | `x = 1;` | `x = 1` | `x = 1;` | `x <- 1;` |
| Multiple targets | none | `std::tie(a, b) = t;` | none | `a, b, c = 1, 2, 3` | `(a, b, c) = (1, 2, 3);` | `(a, b, c) <-- (1, 2, 3);` |
| Nested destructuring | none | structured bindings (one level) | none (records, patterns) | `(a, (b, c)) = ...` | `let ((a, b), c) = ...` | `((a, b), c) <--- ((1, 2), 3);` |
| Swap | temp variable | `std::swap(a, b)` | temp variable | `a, b = b, a` | `std::mem::swap` | `(a, b) <-- (b, a);` |
| Right-directional | none | none | none | none | none (pipeline `\|>` in other languages) | `f() -> x;` |
| Chained | `a = b = 0;` | `a = b = 0;` | `a = b = 0;` | `a = b = 0` | none (assignment is `()`) | `a <- b <- 0;` |

---

# 2. MATHEMATICAL OPERATIONS & CONSTANTS

## 2.1. Arithmetic Primitives

```vetra
sum = a + b;           # Addition
diff = a - b;          # Subtraction
product = a * b;       # Multiplication
quotient = a / b;      # Floating-point division
```

## 2.2. Integer Division and Modulus

```vetra
int_div = a // b;      # Floor / integer division (truncates fractional component)
remainder = a % b;     # Modulus / remainder
```

## 2.3. Exponentiation (`**`)

```vetra
power = base ** exponent;   # base raised to the power of exponent (e.g., 2 ** 8 = 256)
decay = base ** -2;         # fractional/negative exponentiation
```

## 2.4. Accumulation and Cumulative Sum (`++`, `+++`)
- `++`: Scalar increment / accumulation.
- `+++`: Cumulative streaming sum across an array, buffer, or collection.

```vetra fragment
# Scalar increment
counter++;
counter += 1;

# Cumulative sum across array or buffer elements
Arr[int32:4] numbers <- [10, 20, 30, 40];
cumulative_result = +++ numbers;    # returns [10, 30, 60, 100]
```

## 2.5. Decrement and Cumulative Difference (`--`, `---`)
- `--`: Scalar decrement / accumulation.
- `---`: Cumulative streaming difference across an array, buffer, or collection.

```vetra fragment
# Scalar decrement
counter--;
counter -= 1;

# Cumulative difference across array or buffer elements
Arr[int32:4] series <- [100, 20, 15, 5];
diff_result = --- series;           # returns [100, 80, 65, 60]
```

## 2.6. Number Theory Primitives (`*/`, `/*`)
- `*/`: Computes the **Least Common Multiple (LCM)** of two operands.
- `/*`: Computes the **Greatest Common Factor (GCF / GCD)** of two operands.

```vetra
# Least Common Multiple (LCM)
lcm_val = 12 */ 18;    # returns 36

# Greatest Common Factor (GCF / GCD)
gcf_val = 48 /* 180;   # returns 12
```

## 2.7. Mathematical Constants and Complex Notations

```vetra
# Universal mathematical constants
$const: float64:PI_VAL <- pi;       # Archimedes' constant pi (3.141592653589793...)
$const: float64:E_VAL <- e;         # Euler's number e (2.718281828459045...)

# Complex number notations (using i or j)
cmplx-float32 phasor_1 <- c'4.0+3.0j';
cmplx-float32 phasor_2 <- c'1.5-2.5i';
```

## 2.8 Numeric Semantics Reference

| Operator | Operand types | Result type | Semantics | Edge cases |
| :--- | :--- | :--- | :--- | :--- |
| `a + b`, `a - b`, `a * b` | both integer of the same type; both float; both `cmplx` | same type | integer: trap in `$dev` / wrap in `$release` on overflow (explicit `checked_*`/`wrapping_*`/`saturating_*`); float: IEEE-754 round-to-nearest-even | mixed signed/unsigned or mixed widths without a lossless widening is `E1000`-range / `E1042` |
| `a / b` | integer or float | **true division**: float (`float64` for integer operands whose width `<= 53` bits, otherwise the smallest float type that represents both exactly) | IEEE-754 division | divisor `0` on floats gives `±inf`/`NaN`; see `PENDING CONVENTION R2-A6-09` for integer `/` by zero |
| `a // b` | integer or float | integer operands: same integer type; float operands: float (the floored integral value) | floor toward $-\infty$ | `b == 0` traps; `T::MIN // -1` traps under `$overflow_checks`; `-7 // 2 == -4`; `7.5 // 2.0 == 3.0` |
| `a % b` | integer or float | same type | `a - b * (a // b)` (floored remainder, **sign follows the divisor**) | `b == 0` traps; `-7 % 3 == 2`; `7 % -3 == -2`; `rem_trunc`/`rem_euclid` give C/Euclidean remainders |
| `a ** b` | integer base, non-negative integer exponent | same integer type (checked/wrapping per profile) | exponentiation by squaring, $O(\log b)$ | `0 ** 0 == 1`; overflow follows the profile |
| `a ** b` | integer base, negative integer exponent | `float64` | `1.0 / (a ** -b)` computed in floating point | `0 ** -1` is `inf`; `(-2) ** -1 == -0.5` |
| `a ** b` | float base, any real exponent | float | `pow` (correctly rounded for integral exponents `<= 2^31`, `<= 1 ulp` otherwise) | negative base with non-integral exponent: `NaN` (use `cmplx` for the principal value) |
| unary `-a` | signed integer, float, `cmplx` | same | negation | `-T::MIN` overflows like `T::MIN // -1` |
| `+++ xs` / `--- xs` | `Arr`, `$buf`, `$list`, `$vec` of a numeric type | same container shape | prefix scan (Section 2.9) | empty input yields empty output; integer scans follow the overflow policy per element |
| `a */ b` (LCM), `a /* b` (GCF) | integers or `$poly` | same type | non-negative result; `gcd(0, 0) == 0`, `gcd(a, 0) == abs(a)`, `lcm(a, 0) == 0`; `lcm(a, b) == abs(a * b) / gcd(a, b)` computed without intermediate overflow | `lcm` result overflow traps / is `None` in `checked_lcm`; polynomial results are monic |

Constants `pi`, `tau`, `e`, `phi`, `inf`, `nan` take the destination float width (see [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) §1.5); using them where no float type can be inferred defaults to `float64`.

## 2.9 Cumulative (Prefix-Scan) Operators, Formal Definition

For input `x[0..n)`:
- `+++ x` yields `y` with `y[0] = x[0]` and `y[k] = y[k-1] + x[k]` (inclusive prefix sum).
- `--- x` yields `y` with `y[0] = x[0]` and `y[k] = y[k-1] - x[k]` (so `[100, 20, 15, 5]` gives `[100, 80, 65, 60]`).
- Both are **associative-reducible**: on `SIME` targets they run as a work-efficient parallel scan ($O(n)$ work, $O(\log n)$ depth, Blelloch); `---` is evaluated as `x[0] - (+++ x[1..])`-equivalent so the parallel form is exact for integers and deterministic (fixed reduction tree) for floats.
- The operators do not mutate their operand; `xs <- +++ xs` is the in-place idiom. `++`/`--` (single token) are scalar increment/decrement statements/expressions on a place and never apply to containers.
- Float scans use the fixed-tree order so results are bit-identical across targets with the same vector width; `$fast_math` allows reassociation.

```vetra
$fn:"running_balance"(Arr[int64:6] deltas) -> Arr[int64:6] {
    $ret +++ deltas;                       # inclusive prefix sum
}

$test: "numeric_operator_semantics" {
    assert_eq(-7 // 2, -4);
    assert_eq(-7 % 3, 2);
    assert_eq(7 % -3, -2);
    assert_eq(2 ** 10, 1024);
    assert_eq(2 ** -2, 0.25);
    assert_eq(12 */ 18, 36);
    assert_eq(48 /* 180, 12);
    assert_eq(running_balance([10, -5, 3, 0, 7, -2]), [10, 5, 8, 8, 15, 13]);
    Arr[int32:4] series <- [100, 20, 15, 5];
    assert_eq(--- series, [100, 80, 65, 60]);
}

$bench: "prefix_sum_1m_f32"(iterations: 200, warmup: 10) {
    Arr[float32:1048576] data <- [1.0; 1048576];
    black_box(+++ data);
}
```

> **RESOLVED (R2 audit; true division is authoritative, constants §2.4/§13.4/§14.3 aligned)**: this document defines `/` as floating-point (true) division, while [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §14.3 and §13.4 speak of integer `/`, `/=` "by zero" trapping. Proposed: `int / int` yields a float (so it never traps on a zero divisor; it produces `±inf`/`NaN`), and the trap rules belong to `//`, `%`, `//=`, `%=`; an integer `/=` target requires an explicit cast. See `gaps/A6.md`.

> **Implementation status (`compl`)**: `%` and `//` behave as this section says. `/` on two integers reaches the documented float result in stages. In program sources it is refused (also as `/=`): write `//` for the floored quotient, `div_trunc(a, b)` for the quotient cut toward zero (the two differ when the signs of the operands differ; `rem_trunc(a, b)` is the matching remainder), or convert both operands to `float64`. The libraries and tools of the tree are being migrated; until then `/` there still yields the integer type and truncates toward zero (`--integer-slash` refuses it there too), as does the first-stage dialect in which the compiler itself is built. Only after the migration is complete does `/` on integers yield the float result.

---

# 3. CONDITIONAL OPERATIONS, COMPARISONS & BRANCHING

## 3.1. Equivalence Comparison (`==`, `===`)
- `==`: **Similar comparison**. Evaluates equivalence with automatic numerical and type coercion.
- `===`: **Exact comparison**. Evaluates strict equivalence without coercion; both data type and exact bitwise value must match.

```vetra
# Similar comparison
if (int32:5 == float32:5.0){
    # Evaluates true (values represent similar quantity)
}

# Exact comparison
if (int32:5 === float32:5.0){
    # Evaluates false (data types differ: int32 !== float32)
}
if (int32:5 === int32:5){
    # Evaluates true (exact value and exact data type match)
}
```

## 3.2. Scaled Inequality Operators (`>`, `>>`, `>>>`, `<`, `<<`, `<<<`)
- `>`: Standard greater than.
- `>>`: **Way greater than**. $a > 10 \cdot b$ (left operand exceeds the right by more than one order of magnitude).
- `>>>`: **Exponentially way greater than**. $a > 1000 \cdot b$ or $a \gg e^{b}$ (asymptotic / exponential divergence; thresholds follow [`constants,notations-and-operators.md`](constants,notations-and-operators.md) §3.2, the earlier draft values `b^2` / `100*b` are superseded).
- `<`: Standard lesser than.
- `<<`: **Way lesser than** ($a < \frac{b}{10}$).
- `<<<`: **Exponentially way lesser than** ($a < \frac{b}{1000}$).

```vetra
if (reading > threshold){
    # simple threshold breach
}

if (pressure >> base_pressure){
    # pressure is an order of magnitude higher than baseline
    trigger pressure_relief;
}

if (signal_divergence >>> tolerance){
    # exponential divergence detected
    hlt system;
}

if (noise_floor <<< signal_strength){
    # noise floor is negligible compared to signal
}
```

## 3.3. Threshold and Composite Relational Operators (`>=`, `>==`, `<=`, `<==`)
- `>=`: Greater than or similar to.
- `>==`: Greater than or exactly equal to (strict type and value equality required on equality branch).
- `<=`: Lesser than or similar to.
- `<==`: Lesser than or exactly equal to (strict type and value equality required on equality branch).

```vetra
if (score >= pass_threshold){ ... }
if (int64:id >== int64:min_id){ ... }
if (latency <= max_latency){ ... }
if (float64:temp <== float64:limit){ ... }
```

## 3.4. Low-Level Comparison and Jump Instructions
Low-level assembly-style branch and control flow primitives:

```vetra
# Compare instruction: returns 1 if a > b, -1 if a < b, 0 if a == b
cmp reg_a, reg_b;

# Conditional jumps based on processor comparison flags
jz target_label;       # Jump if zero (reg_a was equal to reg_b)
jnz target_label;      # Jump if not zero (reg_a was not equal to reg_b)
jc target_label;       # Jump if carry (unsigned arithmetic overflow occurred)
jnc target_label;      # Jump if not carry
jp target_label;       # Jump if positive
jn target_label;       # Jump if negative
jpe target_label;      # Jump if parity even (even number of set bits)
jpo target_label;      # Jump if parity odd (odd number of set bits)

# Unconditional jumps and labels
jmp skip_code;
goto direct_step;

label skip_code;
label direct_step;
```

## 3.5. High-Level Structured Branching (`if`, `else`, `switch`, `case`)

```vetra
# if / else construct
if (voltage > 240){
    state <- "OVERVOLTAGE";
} else {
    state <- "NORMAL";
}

# switch / case construct
switch (packet_type){
    case 0x01:
        $ret "PING";
    case 0x02:
        $ret "DATA";
    case 0xFF:
        $ret "TERMINATE";
    else:
        $ret "UNKNOWN";
}
```

## 3.6 Low-Level Compare/Jump Semantics & ISA Mapping

`cmp a, b` sets the processor flags from `a - b` (it does not store a result) and is **pure inline compute**; the `j*` family reads those flags. The abstract flags are Zero (`Z`), Carry/borrow (`C`), Negative (`N`), Overflow (`V`), Parity (`P`).

| Vetra jump | Condition | x86-64 | AArch64 | RISC-V (no flags; fused compare-branch) |
| :--- | :--- | :--- | :--- | :--- |
| `jz` | `Z` set (equal) | `JZ`/`JE` | `B.EQ` | `BEQ` |
| `jnz` | `Z` clear | `JNZ`/`JNE` | `B.NE` | `BNE` |
| `jc` | unsigned carry/borrow | `JC`/`JB` | `B.CS`/`B.LO` (borrow is inverted on Arm) | `BLTU` |
| `jnc` | no carry | `JNC`/`JAE` | `B.CC`/`B.HS` | `BGEU` |
| `jp` | result positive (`N` clear, `Z` clear) | `JNS`+`JNZ` | `B.PL` | `BGT zero` |
| `jn` | result negative (`N` set) | `JS` | `B.MI` | `BLT` |
| `jpe` | parity even (low byte) | `JPE`/`JP` | not available (software `CNT`+`TBZ`) | not available |
| `jpo` | parity odd | `JPO`/`JNP` | not available | not available |

Targets lacking a flag are lowered to the equivalent compare-and-branch sequence by the VIR backend; `jpe`/`jpo` on non-x86 targets cost one extra instruction. Signed ordering (`<`, `>`) uses `N`/`V` (`JL`/`JG`, `B.LT`/`B.GT`); unsigned ordering uses `C`/`Z`. High-level `if`/`switch` constructs are preferred; `jmp`/`goto`/`label` are confined to the rules of [`conditional,control-and-loops.md`](conditional,control-and-loops.md) §5.6. `switch` has no implicit fallthrough (an explicit `fallthrough;` is the last statement of a case body); duplicate case values are a compile-time error, and a `switch` over an `$enum` without `else:` must be exhaustive.

---

# 4. BITWISE & BOOLEAN OPERATIONS

## 4.1. Bitwise vs. Logical Gates
Bitwise operators operate on binary digits of integer words; logical operators evaluate truth conditions.

```vetra
# Bitwise and Logical OR
c = a | b;             # Bitwise OR: performs bitwise disjunction
if (cond_a || cond_b){ # Logical OR: evaluates true if either condition is true
    # ...
}

# Bitwise and Logical AND
c = a & b;             # Bitwise AND: performs bitwise conjunction
if (cond_a && cond_b){ # Logical AND: evaluates true if both conditions are true
    # ...
}

# Bitwise and Logical XOR
c = a ^ b;             # Bitwise XOR: exclusive disjunction
if (cond_a ^^ cond_b){ # Logical XOR: evaluates true if exactly one condition is true
    # ...
}

# Bitwise and Logical NOT
mask = ~flag;          # Bitwise NOT / Inversion: inverts all bits (one's complement)
if (!is_ready){        # Logical NOT: inverts boolean truth value
    # ...
}
```

## 4.2 Truth Tables & Operand Rules

| `a` | `b` | `a & b` | `a \| b` | `a ^ b` | `a && b` | `a \|\| b` | `a ^^ b` |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| 0 | 0 | 0 | 0 | 0 | false | false | false |
| 0 | 1 | 0 | 1 | 1 | false | true | true |
| 1 | 0 | 0 | 1 | 1 | false | true | true |
| 1 | 1 | 1 | 1 | 0 | true | true | false |

- Bitwise `& | ^ ~` apply to integers of identical type, `bool` (as 1-bit), registers and `$set` (algebra); `~` on an unsigned `T` is `T::MAX - x`; on a signed `T` it is `-x - 1`; width never changes.
- Logical `&& || !` require `bool` operands (no truthiness of integers or containers: `if (n)` is `E1000`-range); `&&`/`||` short-circuit left to right, `^^` evaluates both operands.
- The bitwise result of integer operands narrower than `32` bits is computed at the operand's width (no implicit promotion to `int` as in C), avoiding the C integer-promotion hazard.
- SIME targets evaluate `&`, `|`, `^`, `~` lane-wise on vectors; predicate masks use the same operators on `m*` mask types.

---

# 5. BUFFER & REGISTER SHIFT/ROTATE OPERATIONS

## 5.1. Bitwise Shift vs. Value Shift
- Bitwise shifts (`<&s`, `>&s`) shift individual binary bits within an integer or byte.
- Value shifts (`<<&s`, `>>&s`) shift discrete array or buffer elements across memory slots.

```vetra fragment
# Bitwise Left Shift (<&s)
word = reg <&s 2;      # shifts bits in reg to the left by 2 positions

# Value Left Shift inside Buffer / Array (<<&s)
rx_buffer <<&s 1;      # discards oldest value and shifts all buffer elements left by 1 position

# Bitwise Right Shift (>&s)
word = reg >&s 4;      # shifts bits in reg to the right by 4 positions

# Value Right Shift inside Buffer / Array (>>&s)
tx_buffer >>&s 2;      # shifts all stored elements right by 2 positions
```

## 5.2. Bitwise Rotate vs. Value Rotate
- Bitwise rotates (`<&r`, `>&r`) rotate bits circularly through the register boundaries.
- Value rotates (`<<&r`, `>>&r`) rotate elements circularly through buffer slot boundaries.

```vetra fragment
# Bitwise Left Rotate (<&r)
reg <&r 1;             # circular left bit rotation

# Value Left Rotate inside Buffer (<<&r)
buffer <<&r 1;         # head element moves to tail; all elements rotate left

# Bitwise Right Rotate (>&r)
reg >&r 1;             # circular right bit rotation

# Value Right Rotate inside Buffer (>>&r)
buffer >>&r 1;         # tail element moves to head; all elements rotate right
```

## 5.3. Register Micro-Instructions (`LS`, `RS`, `LR`, `RR`)
Direct hardware register micro-instructions:

```vetra
$reg: ($name <- "R1"; $bits <- 32);

R1.LS(2);              # Left Shift R1 by 2 bits
R1.RS(4);              # Right Shift R1 by 4 bits
R1.LR(1);              # Left Rotate R1 by 1 bit
R1.RR(1);              # Right Rotate R1 by 1 bit
```

## 5.4. Hardware Buffer Topologies (`BUF[type:size]`)
Supported buffer architectures:
- `SISO`: Serial In Serial Out
- `SIPO`: Serial In Parallel Out
- `PIPO`: Parallel In Parallel Out
- `PISO`: Parallel In Serial Out
- `LILO`: Last In Last Out
- `LIFO`: Last In First Out (Stack)
- `FIFO`: First In First Out (Queue)
- `FILO`: First In Last Out
- `Universal`: Multi-mode configurable buffer

```vetra
$buf: $name <- "ingress_fifo" <- BUF[FIFO:1024];
$buf: $name <- "stack_lifo"   <- BUF[LIFO:512];
$buf: $name <- "deserializer" <- BUF[SIPO:64];
$buf: $name <- "univ_buffer"  <- BUF[Universal:4096];
```

## 5.5 Shift/Rotate Semantics Matrix

| Operator | Operand | Count `k` rule | Fill / wrap | Result |
| :--- | :--- | :--- | :--- | :--- |
| `<&s` | integer / register | `k >= W`: `0` in `$release`, trap under `$overflow_checks` | zero fill on the right | `x * 2^k` truncated to `W` bits |
| `>&s` | unsigned / register | same | zero fill on the left (logical) | `x // 2^k` |
| `>&s` | signed integer | cast to the unsigned type first for a logical shift; the arithmetic shift is `x // 2^k` (floor) via `//` | | there is no Java `>>>`: `>>>` is the multi-scale comparison |
| `<&r` / `>&r` | integer / register | `k` taken modulo `W` | bits re-enter at the opposite end | rotate |
| `<<&s` / `>>&s` | `$buf`, `$arr`, `$vec` | `k > N` clamps to `N` (all defaults) under `$release`, traps under `$overflow_checks` | `E::default()` fill | element shift, in place when used as a statement |
| `<<&r` / `>>&r` | `$buf`, `$arr`, `$vec` | `k` taken modulo `N` | circular | element rotate, in place as a statement, value-producing as an expression `v <<&r 1` |

All are **pure inline compute**; buffer forms on ring-backed topologies are pointer rotations (no element copy), see [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) §5.4. Cross-language: C/C++/Java `<<`/`>>`, Python `<<`/`>>`, Rust `<<`/`>>`/`rotate_left`; none has an element-wise buffer shift (NumPy `np.roll` is the rotate analogue).

---

# 6. MEMORY & POINTER OPERATIONS

## 6.1. Pointers and Address Locations
- `&{var}`: Returns the raw physical/virtual memory address of `{var}`.
- `*{var}`: Dereferences a pointer to access or mutate the underlying memory value.

```vetra fragment
int32 sensor_val <- 42;
addr = &sensor_val;    # address location of sensor_val
val = *addr;           # dereference pointer to read value (returns 42)
*addr <- 99;           # dereference pointer to mutate sensor_val
```

## 6.2. Pointer Relationship Operators (`<-=>`, `<=->`, `<==>`, `<&->`, `<-&>`)

```vetra fragment
# Left variable is pointer to right variable (<-=>)
ptr1 <-=> target_var;  # ptr1 is bound as a pointer to target_var

# Right variable is pointer to left variable (<=->)
target_var <=-> ptr2;  # ptr2 is bound as a pointer to target_var

# Mutual pointers pointing to each other (<==>)
node_a <==> node_b;    # node_a points to node_b and node_b points to node_a

# Left variable address reference to right variable (<&->)
ref_var <&-> source;   # ref_var binds memory address reference of source

# Right variable address reference to left variable (<-&>)
source <-&> ref_var;   # ref_var binds memory address reference of source
```

### Reinterpretation of bits: `<*&>`, `<&*>`, `bitcast<T>(x)`

> The owner asked for these two operators (2026-12-04) and gave no meaning; the meaning below was proposed by the compiler pass and is open to change.

```vetra fragment
a <*&> b;                 # a receives the bits of b, read as the type of a
a <&*> b;                 # the mirror: b receives the bits of a, read as the type of b
w <- bitcast<uint64>(d);  # the same as an expression; "$bitcast" and "bitcast[T]" are accepted
```

| Rule | Detail |
| :--- | :--- |
| A copy | the target has its own storage afterwards; nothing is aliased, so the borrow rules are those of an ordinary assignment (the target is borrowed exclusively for the statement) |
| Order | the value is evaluated and copied first, then the target is located: a value that grows or replaces the container of the target is safe |
| Types | integers, floats, and structures and fixed arrays made of them without unused bytes, on both sides; a `bool` may be read but not made. References, pointers, enumerations, text, containers and every type whose destruction runs code (a method `drop` or `$drop`, also in a field or element) are refused |
| Size | the two types have the same size, otherwise the program is refused; a literal has no size and is refused |
| Where | statements and `$var` declarations (`<*&>`); `bitcast` in any expression; not in constants |
| Secrets | a value that depends on a secret stays secret |

The fast inverse square root, written in C as `i = * ( long * ) &y;` and `y = * ( float * ) &i;`. C `long` has 8 bytes on the 64 bit hosts and a `float` 4, so the integer here is `int32`:

```vetra
$fn: inverse_sqrt(float32 number) -> float32 {
    $var: float32 half <- number * 0.5f32;
    $var: float32 y <- number;
    $var: int32 i <*&> y;
    i <- 0x5f3759df - (i >&s 1);
    y <*&> i;
    $ret y * (1.5f32 - half * y * y);
}
```

## 6.3. Dynamic Memory Allocation Primitives

```vetra
# Standard dynamic allocation
ptr = alloc(int32, 256);       # allocates heap memory for 256 int32 items
dealloc(ptr);                  # frees allocated dynamic memory

# Raw uninitialized malloc
raw_mem = malloc(1024);        # allocates 1024 uninitialized bytes

# Zero-initialized calloc
zero_mem = calloc(int64, 128); # allocates and zeros memory for 128 int64 items

# Virtual page-aligned allocation
vmem = valloc(4096);           # allocates virtual memory aligned strictly to MMU page boundary
vdealloc(vmem);                # frees page-aligned virtual memory
vzero = vcalloc(4096);         # allocates page-aligned virtual memory initialized to zero
vfrag = vmalloc(16384);        # allocates virtual memory contiguous in virtual space

# MMU Page Table manipulation
page_blk = page(0x1000);       # manipulates physical MMU page block
vpage_entry = vpage(vmem);     # manipulates virtual memory page table mapping

# Constrained tiny pointer
tny-ptr tptr = &sensor_val;    # 8-bit or 16-bit memory-efficient embedded pointer
```

## 6.4. Memory Maintenance & Engine Keywords

```vetra
# Garbage collection
gc;                            # invokes the garbage collector to reclaim unreachable memory

# Memory defragmentation
dfrag;                         # triggers memory defragmentation engine to coalesce free space
```

## 6.5. Array Allocation Syntax (`Arr[dtype:size]`)

```vetra
Arr[int32:100] int_arr;        # 1D array of 100 int32 elements
Arr[float64:32, 32] matrix;    # 2D array of 32x32 float64 elements
```

## 6.6 Memory Operation Classes & Failure Behavior

| Operation | Execution class | Failure behavior | Tier / notes |
| :--- | :--- | :--- | :--- |
| `&x`, `*p`, pointer relationship operators | pure inline (load/store); dereference of a non-CPU-coherent referent is `ASYNC` (`$handle[T]`) | stale/foreign address: `E8301`/`E8303` (`$vmem` address-translation diagnostics); use after move `E0382`; bounds `E0401` | see [`memory-safety.md`](../engines/memory-safety.md) |
| `alloc` / `malloc` / `calloc` | pure inline fast path, `ASYNC` slow path (page acquisition) | `Err(AllocError)`; never returns null | `$tier2_dram` by default; overload and contract table in [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) §8.4 |
| `valloc` / `vcalloc` / `vmalloc` | `ASYNC` for `>= 2 MiB` | `Err(AllocError)` | page-granular |
| `page`, `vpage` | **`SYNC-GATE`** (page-table / TLB commit) | privilege violation: `E5000`-range | MMU descriptors |
| `gc`, `dfrag` | `ASYNC` (`$handle[GcStats]`); relocation-slot commit is the sole `SYNC-GATE` step | none (best effort); OOM during compaction `E8304` | epoch-based, no stop-the-world |
| `tny-ptr` | pure inline | arena overrun traps (`E9701` `TinyPtrOutOfRange` on the engine path) | 8/16-bit arena-relative offset |

Array allocation `Arr[dtype:size]` is a declaration, not a call: static storage when the size is a `$comptime` constant, otherwise rejected (use `$list`/`alloc`).

---

# 7. EXECUTION FLOW, CONCURRENCY & HARDWARE CONTROL

## 7.1. Instruction & Threading Models
Configured on pipelines (`$pl`) and processes:
- `SISE`: Single Instruction Single Execution (strictly serial processing)
- `SIME`: Single Instruction Multiple Execution (data-parallel vector processing)
- `MISE`: Multiple Instruction Single Execution (pipelined scalar processing)
- `MIME`: Multiple Instruction Multiple Execution (massively parallel multi-core / GPU execution)

## 7.2. Loop Primitives (`loop`, `for`, `while`, `do`, `from`, `to`)

```vetra
# Unconditional / infinite loop
loop {
    if (exit_requested){
        jmp loop_exit;
    }
}
label loop_exit;

# Bounded range for loop
for i from 0 to 100 {
    process_sample(i);
}

# while / do construct
while (queue.count() > 0){
    task = queue.dequeue();
    execute(task);
} do {
    # executed immediately after while loop terminates cleanly
    fprint("Queue successfully drained.\n");
}
```

## 7.3. Subroutine Calls (`call`, `$ret`)

```vetra
call compute_kernel;   # pushes execution address onto stack and branches
# ...
label compute_kernel;
# routine execution
$ret;                   # pops return address and resumes caller
```

## 7.4. Concurrency & Asynchronous Primitives (`threads`, `process`, `async`, `await`, `ack`)

```vetra
# Thread pool configuration
threads: 8;

# Starting an OS/runtime process
process worker_proc <- start_worker();

# Asynchronous function execution
$async $fn: $name <- "fetch_remote_data"(){
    data = await http_client.get(endpoint);
    ack data;          # acknowledge receipt
    $ret data;
}

# Consuming async task
task = fetch_remote_data();
result = await task;
```

## 7.5. Hardware & Synchronization Control (`en`, `dis-en`, `intr`, `counter`, `clock`, `trigger`, `hlt`, `start`, `pause`, `restart`)

```vetra
# Peripheral and interrupt enable / disable
en peripheral_spi;     # enables SPI hardware peripheral
dis-en peripheral_spi; # disables SPI hardware peripheral

# Triggering interrupts
intr(0x80);            # triggers software interrupt ISR vector

# Hardware / virtual counter
counter sync_timer;
clock sync_timer;      # synchronous edge trigger
trigger sync_timer;    # sync/async operational trigger

# Execution lifecycle
start motor_system;
pause motor_system;
restart motor_system;
hlt;                   # halts processor and puts core into idle/wait state
```

## 7.6. Error & Exception Handling (`try`, `catch`, `except`, `error`)

```vetra
try {
    dangerous_io_operation();
} catch {
    except err {
        error("IO operation failed: {err}\n");
        hlt;
    }
}
```

## 7.7 Execution Classes of Flow & Hardware-Control Statements

| Statement / operator | Class | Completion / notes |
| :--- | :--- | :--- |
| `loop`, `for`, `while`, `do` | pure inline | no suspension unless the body contains `await`/channel operations |
| `call` / `$ret` | pure inline | stack push/pop; return address validated against `__pipeline__`/shadow stack where enabled |
| `async $fn` call | `ASYNC` | returns `$handle[T]` immediately |
| `await h` | `ASYNC` suspension | parks the calling `$routine`, never the OS thread |
| `ack x` | pure inline | signals the producer's completion latch |
| `threads: N` | configuration | sets the `$worker_pool` OS-thread count at load |
| `process p <- f()` | `ASYNC` | returns a `$process` handle |
| `en` / `dis-en` peripheral or `intr` | bounded non-suspending critical section | interrupt-mask write belongs to the top-half ISR-ack gate; the body must not suspend |
| `intr(v)` | pure inline trap | delivered to the `$intr` dispatcher; the handler runs asynchronously (top half acks synchronously) |
| `counter`, `clock`, `trigger` | pure inline; device-bound `trigger` is `ASYNC` | completion via `$intr` |
| `start`/`pause`/`restart` | `ASYNC` | lifecycle transitions of `$pl`/`$stmac`/`$tc` return `$handle[()]` |
| `hlt` | pure inline wait-for-interrupt | core idles until the next `$intr`; never busy-waits |
| `try`/`catch`/`except`/`error` | pure inline (two-phase unwind) | maps to the typed error model, see [`conditional,control-and-loops.md`](conditional,control-and-loops.md) §6.4 |

---

# 8. COMPLETE DATA TYPES & ESCAPE CHARACTERS REFERENCE

## 8.1. Scalar Data Types (`dtype`)

| Category | Type Specifiers | Description |
| :--- | :--- | :--- |
| **Signed Integers** | `int4`, `int8`, `int16`, `int32` / `int`, `int64` / `long`, `int128`, `int256`, `int512`, `int1k`, `int2k`, `int4k`, `int8k` | Signed two's-complement integers with bitwidths scaling from 4-bit nibbles up to 8192-bit arbitrary-precision words. |
| **Unsigned Integers**| `uint4`, `uint8`, `uint16`, `uint32` / `uint`, `uint64` / `ulong`, `uint128`, `uint256`, `uint512`, `uint1k`, `uint2k`, `uint4k`, `uint8k`, `uint16k` | Unsigned binary integers scaling from 4-bit nibbles up to 16384-bit words. |
| **Floating Point** | `float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`, `float32` / `float`, `float64` / `double`, `float128`, `float256`, `float512`, `float1k`, `float2k`, `float4k`, `float8k`, `float16k` | Floating point numbers including custom hardware exponent-mantissa splits (e.g. `3e4m` = 3 exponent bits, 4 mantissa bits) up to 16K-bit precision. |
| **Characters & UTF** | `char8` / `utf-8`, `char16` / `utf-16`, `char32` / `utf-32` | Character encodings representing 8-bit, 16-bit, and 32-bit Unicode code points. |
| **Strings** | `str` | Dynamic utf-8 character string sequence. |
| **Complex Numbers** | `cmplx-int8`, `cmplx-int16`, `cmplx-uint8`, `cmplx-uint16`, `cmplx-float8`, `cmplx-float16`, `cmplx32` | Complex numbers with separate real and imaginary components over underlying integer, unsigned, or float types. |
| **Processing Unit** | `pu` | Hardware processing unit descriptor defining type (`cpu`, `gpu`, `vcpu`, `vgpu`), cores, threads, and handles. |
| **Memory Unit** | `mem` | Hardware memory descriptor defining unit type and size (e.g. `size: "16 GB"`). |
| **Storage Unit** | `store` | Hardware storage descriptor defining type (`nvme`, `ssd`, `hdd`), level, and size. |
| **Void / Null** | `void` | Represents empty return type for functions/methods or null pointer for uninitialized pointers. |

## 8.2. Escape Characters

| Escape Code | Target DataType / Representation | Description |
| :--- | :--- | :--- |
| `\n` | Formatter | New line feed |
| `\S` | Formatter | Space-bar character |
| `\t` | Formatter | Horizontal tab stop |
| `\d` | Type Specifier | Integer datatype token format |
| `\f` | Type Specifier | Floating-point datatype token format |
| `\c` | Type Specifier | Character datatype token format |
| `\s` | Type Specifier | String datatype token format |
| `\u` | Type Specifier | Unsigned integer datatype token format |
| `\j` | Type Specifier | Complex number datatype token format |

## 8.3 Type Notes

- Full layouts, ranges, conversion rules and operation reference for every scalar type: [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) §1 and §14; string/char semantics: [`strings-and-encoding.md`](strings-and-encoding.md).
- Hardware descriptor types `pu`, `mem`, `store` are declared as `$pu`, `$mem`, `$store` and validated per the field table in the datatypes document §3.4; they carry no run-time cost.
- `float4-2e1m`, `float8-3e4m`, `float8-4e3m` value tables are in the datatypes document §1.8.1; bfloat16/E5M2 spellings are pending (`R2-A6-07`).
- Complex type naming follows the component convention (`cmplx-float32` is two `float32`); the `cmplx32` entry above is a legacy spelling pending resolution (`R2-A6-08`).

---

# 9. STATE MACHINES OPERATIONAL SEMANTICS

- **CRITICAL INVARIANT**: In all state machines across all 11 models, **every individual state MUST strictly be defined as a `$struct`**.

## Supported State Machine Models

1. **`finite-state-machines` (FSM)**:
   - Mathematical model with a finite set of states, inputs, and state transition functions.
2. **`finite-state-automaton` (FSA)**:
   - Theoretical recognizer formulation to validate or reject symbol streams.
3. **`mealy-machine`**:
   - Sequential machine where outputs depend on **both the current state struct AND current inputs**.
4. **`moore-machine`**:
   - Sequential machine where outputs depend **solely on the active state struct** (output fields embedded directly in state struct).
5. **`markov-chain`**:
   - Stochastic model where transition probabilities to future state structs depend strictly on the present state struct.
6. **`regular-expressions`**:
   - Pattern-matching state automaton for regular languages.
7. **`non-finite continuous linear state systems`**:
   - Infinite continuous state space governed by linear differential equations; states represent continuous vector structs ($x, \dot{x}$).
8. **`non-finite continuous non-linear state systems`**:
   - Continuous state space governed by non-linear dynamics without superposition.
9. **`continuously approximated non finite state systems`**:
   - Infinite-state systems simplified via fluid-limit approximations embedded in structs.
10. **`local space-time approximated non finite state systems`**:
    - Infinite-state systems partitioned into localized spatial/temporal grid structs.
11. **`non-linear chaotic state systems`**:
    - Deterministic systems exhibiting high sensitivity to initial state struct conditions (butterfly effect).

## 9.1 Model Semantics Reference

| # | Model | State space | Transition rule | Output rule | Scheduling in the execution engine | Upstream analogues |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `finite-state-machines` | finite set of `$state_*` structs | `(state, input) -> state` from the `$transition` table; guards evaluated in declaration order, first true wins | none required | event-driven (`$trigger`) or clocked (`clock`) | UML/SCXML statecharts, Ragel, Boost.MSM, Rust `rust-fsm`, Python `transitions` |
| 2 | `finite-state-automaton` | finite, with accepting subset | consumes a symbol stream; rejects on missing edge | accept/reject | run-to-completion per symbol block (SIMD for byte alphabets) | DFA/NFA recognizers, RE2, `automata-lib` |
| 3 | `mealy-machine` | finite | as FSM | `f(state, input)` | clocked | VHDL/Verilog Mealy FSMs |
| 4 | `moore-machine` | finite | as FSM | `g(state)` (fields of the state struct) | clocked | VHDL/Verilog Moore FSMs |
| 5 | `markov-chain` | finite (or countable) | probabilistic: `P(next given state)` row-stochastic matrix; rows must sum to `1` within `1e-12` (`E4000`-range otherwise) | sampled path | seeded RNG stream, reproducible per seed | `numpy.random.choice` chains, `markovify`, Rust `rand` |
| 6 | `regular-expressions` | DFA compiled from the pattern | byte/code-point transitions | match spans | linear time, SIMD-accelerated | RE2, Rust `regex`, PCRE2 (DFA mode) |
| 7 | `non-finite continuous linear state systems` | $\mathbb{R}^n$ | $\dot{x} = A x + B u$ | $y = C x + D u$ | numerical integration (Euler, RK4, adaptive) at a fixed or adaptive step; step control is `ASYNC` per solver tick | SciPy `solve_ivp`, MATLAB `ode45`, Boost.Odeint |
| 8 | `non-finite continuous non-linear state systems` | $\mathbb{R}^n$ | $\dot{x} = f(x, u)$ | $y = h(x, u)$ | as above with Jacobian-based stiff solvers (BDF) available | SciPy `LSODA`, Sundials |
| 9 | `continuously approximated non finite state systems` | fluid/mean-field approximations of large discrete systems | ODE/PDE limit of the discrete model | aggregate observables | coarse time-stepping with error bound | mean-field queueing models, Gillespie tau-leaping |
| 10 | `local space-time approximated non finite state systems` | grid of local cell structs | local update rule over a neighborhood stencil | field values | domain-decomposed, halo exchange via `$chan` | cellular automata, FDTD/FEM stencils |
| 11 | `non-linear chaotic state systems` | $\mathbb{R}^n$ | deterministic with positive Lyapunov exponent | trajectory | divergence monitored with the `>>>` operator (Lyapunov cutoff), re-synchronization on drift | Lorenz/Rossler integrators, shadowing methods |

Rules common to all 11 models: (1) every state is a `$struct: $state_*` (`E4001`); (2) a transition swaps one atomic state-struct pointer (no torn state is ever observable); (3) `start`/`pause`/`restart`/`hlt`/`clock`/`trigger` follow the execution classes of Section 7.7; (4) `$terminal` states have no outgoing transitions; (5) an unguarded dead end in a non-terminal state is a compile-time diagnostic in the `E4000`-range; (6) models 7-11 must declare their solver and step in the `$stmac` header (`$solver: rk4; $dt: 1e-3`).

## Operational Example: Struct-Enforced State Machine

```vetra
# Every state is an individual struct
$struct: $name <- "IdleState"{
    int32 code <- 0;
    str status <- "IDLE";
}

$struct: $name <- "ActiveState"{
    int32 code <- 1;
    str status <- "ACTIVE";
    float32 current_amps <- 12.5;
}

$struct: $name <- "FaultState"{
    int32 code <- 9;
    str status <- "FAULT";
    int32 error_vector <- 0xE001;
}

# State machine configuration
$stmac: ($name <- "power_sequencer"; $model <- mealy_machine){
    $states: [$struct:IdleState, $struct:ActiveState, $struct:FaultState];
    $init: $struct:IdleState;

    # Transitions triggered by clock/trigger and guards
    $transition: (from: IdleState, to: ActiveState, on: trigger, if: voltage > 12.0);
    $transition: (from: ActiveState, to: FaultState, on: trigger, if: current_amps > 50.0);
    $transition: (from: FaultState, to: IdleState, on: reset);
}

# Operational execution
start power_sequencer;
clock power_sequencer;
active_state_struct = power_sequencer.$state;
```

---

# 10. BULK & LARGE-SCALE OPERATIONS (SISE, SIME, MISE, MIME)

- **NOTE**: use `$` only when defining bulk operations for first time and `@` for modifying.
- **NOTE**: This section establishes conventions for ultra-high-throughput, low-latency, and massively parallel operations across all 4 execution models, scaling over multi-core processing units (`$pu`), execution handles, hardware threads, tiered memory (`$mem`), and tiered storage (`$store`).

## 10.1. SISE (Single Instruction Single Execution) Bulk Conventions

- **Scope**: Deterministic single-core sequential batch processing, streaming prefetch, and zero-copy DMA memory pipelines.

```vetra
# SISE Bulk Pipeline Definition
$bulk: ($name <- "sise_stream_batcher"; $model <- SISE){
    $pu: {$type: "cpu"; $cores: 1; $threads: 1;};
    $mem: {$size: "4 GB";};

    # Memory prefetch burst and cache-line streaming
    $stage: 1 <- $routine:"prefetch_burst"(source_ptr, block_size){
        prefetch(&source_ptr, size <- block_size, stride <- 64); # 64-byte L1 cache-line prefetch
        $ret source_ptr;
    };

    # Unrolled sequential streaming processing
    $stage: 2 <- $fn:"unrolled_process"(source_ptr, count){
        # Unrolled sequential execution loop
        for i from 0 to count {
            *(source_ptr + i) <- compute_scalar(*(source_ptr + i));
        }
        $ret source_ptr;
    };

    # Zero-copy DMA transfer to output buffer
    $stage: 3 <- $routine:"dma_serialize"(source_ptr, count){
        dma_copy(from: source_ptr, to: &dma_out_channel, size: count * 4);
    };
}
```

## 10.2. SIME (Single Instruction Multiple Execution) Bulk Conventions

- **Scope**: Data-parallel SIMD, vector processing, and tensor acceleration across GPU warps, CPU vector units (AVX-512, NEON), and wide memory buses.

```vetra
# SIME Vectorized Data Parallelism
$bulk: ($name <- "sime_vector_engine"; $model <- SIME){
    $pu: {$type: "gpu"; $cores: 2048; $threads: 4096;};

    # 1. Broadcast Assignment: Single scalar broadcasted simultaneously to all vector slots
    $fn: $name <- "broadcast_init"(Arr[float32:1024] target_arr, float32 scalar_val){
        scalar_val --> target_arr;     # broadcast scalar to all 1024 elements in 1 clock cycle
        $ret target_arr;
    }

    # 2. Parallel Streaming Reductions across wide arrays
    $fn: $name <- "vector_reductions"(Arr[float64:4096] data_stream){
        parallel_sum = +++ data_stream;    # parallel SIMD accumulation reduction
        parallel_diff = --- data_stream;   # parallel SIMD differential reduction
        $ret (parallel_sum, parallel_diff);
    }

    # 3. Vectorized Shift and Rotate on Buffers
    $fn: $name <- "vector_shift_rotate"(BUF[Universal:8192] stream_buf){
        stream_buf <<&s 4;                 # value left-shift 4 elements simultaneously
        stream_buf >>&r 2;                 # circular right-rotate 2 elements simultaneously
        clock stream_buf;
        $ret stream_buf;
    }

    # 4. Predicated parallel element-wise arithmetic
    $fn: $name <- "vector_clamp"(Arr[float32:2048] vec, float32 floor_val, float32 ceil_val){
        # Parallel SIMD element-wise conditional clamp
        vec <- (vec < floor_val) ? floor_val : ((vec > ceil_val) ? ceil_val : vec);
        $ret vec;
    }
}
```

## 10.3. MISE (Multiple Instruction Single Execution) Bulk Conventions

- **Scope**: High-reliability execution, multi-instruction systolic arrays, speculative instruction races, and 3-way lockstep fault-tolerant voting on a single critical data target.

```vetra
# Triple-Redundant Fault-Tolerant MISE Engine
$bulk: ($name <- "mise_lockstep_engine"; $model <- MISE){
    $pu: {$type: "cpu"; $cores: 3; $threads: 3;};
    $target: &critical_actuator_state;

    # Three independent instruction streams concurrently evaluating the same data input
    $stream: 1 <- $fn:"primary_algorithm"(sensor_packet){
        $ret sensor_packet.value * 1.05;
    };

    $stream: 2 <- $fn:"redundant_algorithm"(sensor_packet){
        $ret sensor_packet.value + (sensor_packet.value * 0.05);
    };

    $stream: 3 <- $fn:"analytic_algorithm"(sensor_packet){
        $ret sensor_packet.raw_reading * calibration_constant;
    };

    # Majority voting logic converging on the single execution target
    $vote: (mode: majority_exact, tolerance: 0.001){
        if ($consensus){
            $target <- $consensus_value;
        } else {
            intr(0xFA);                # trigger fault interrupt on voting disparity
            hlt;
        }
    }
}
```

## 10.4. MIME (Multiple Instruction Multiple Execution) Bulk Conventions

- **Scope**: Massively distributed, heterogeneous computing distributing multiple distinct instruction streams across multiple hardware handles, thread blocks, NUMA memory nodes, and NVMe storage tiers.

```vetra
# MIME Massively Parallel Distributed Engine
$bulk: ($name <- "mime_distributed_grid"; $model <- MIME){
    # Heterogeneous resource allocation across handles
    $pu: {
        $type: "gpu";
        $cores: 4096;
        $threads: 8192;
        $handles: ["h_ingest", "h_filter", "h_spectral", "h_egress"];
    };
    $mem: {$size: "64 GB"; $bandwidth: "1.5 TB/s";};

    # Handle 1: High-throughput ingestion stream
    $handle: "h_ingest" <- $async $fn:"ingest_worker"(raw_source){
        dma_copy(from: raw_source, to: &ingest_fifo, size: 67108864, handle: "h_ingest");
        ack "h_ingest";
    };

    # Handle 2: Vectorized filter and validation
    $handle: "h_filter" <- $async $fn:"filter_worker"(data_chunk){
        filtered = data_chunk |> filter_kernel;
        ack "h_filter";
        $ret filtered;
    };

    # Handle 3: Spectral transformation (FFT)
    $handle: "h_spectral" <- $async $fn:"spectral_worker"(filtered_data){
        spectrum = filtered_data |> audio_fft_pipeline;
        ack "h_spectral";
        $ret spectrum;
    };

    # Handle 4: Storage egress and persistence
    $handle: "h_egress" <- $async $fn:"egress_worker"(spectrum_result){
        await storage_pool.write(spectrum_result);
        ack "h_egress";
    };

    # Scatter-Gather Workload Partitioning
    $orchestrate: {
        # Scatter incoming stream across worker handles
        scatter(input_batch, handles: ["h_ingest", "h_filter"], chunk_size: 16384);

        # Synchronize handles using hardware counter
        counter.trigger;

        # Gather processed outputs from computational handles
        gather(handles: ["h_spectral", "h_egress"], target: final_dataset);
    };
}
```

## 10.5. Multi-Resource Scaling & Topology Descriptor (`$topology`)

- Formal specification for binding complex hardware configurations across cores, handles, multi-tiered memory, and multi-tiered storage:

```vetra
$topology: ($name <- "cluster_node_alpha"; $model <- MIME){
    $pu: {
        $type: "gpu";
        $cores: 8192;
        $threads: 16384;
        $handles: ["h0", "h1", "h2", "h3", "h4", "h5", "h6", "h7"];
    };
    $cache: {
        $l1_shared: "128 KB";        # 96 KB shared memory + 32 KB L1 data per SM
        $l2_unified: "64 MB";        # unified L2 crossbar cache
        $line_size: 128;
        $coherence: hardware_snoop;
    };
    $mem: {
        $vram: "48 GB";
        $main: "256 GB";
        $bandwidth: "2.5 TB/s";
    };
    $store: {
        $tier1: {$type: "nvme"; $size: "4 TB"; $iops: 1500000;};
        $tier2: {$type: "ssd";  $size: "32 TB";};
        $tier3: {$type: "distributed_lake"; $size: "1 PB";};
    };
}

# Tiered memory migration operations
page_migrate(from: $mem.$vram, to: $store.$tier1, pages: 4096); # migrate cold pages to NVMe
page_migrate(from: $store.$tier1, to: $mem.$vram, pages: 4096); # promote hot pages to VRAM
```

`$topology` field mapping onto the six canonical `$vmem` tiers: `$cache.$l1_*`/`$l2`/`$l3` → `$tier0_cache`; `$mem.$vram` → `$tier1_vram`; `$mem.$main` → `$tier2_dram`; CXL-pooled memory → `$tier3_cxl`; compressed RAM → `$tier4_zram`; every `$store.$tierN` entry → `$tier5_storage`. The `$store.$tier1`/`$tier2`/`$tier3` keys are *storage-class levels inside the descriptor*, not `$vmem` tiers. `page_migrate(from:, to:, pages:)` is `ASYNC` (returns `$handle[MigrateResult]`); the page-table commit at its end is the `SYNC-GATE` step.

## 10.6 `$bulk` Clause Reference

| Clause | Applies to | Value domain | Meaning |
| :--- | :--- | :--- | :--- |
| `$name` | all | string, unique per module | Declares the bulk object; `@bulk: "name"` modifies it (Section 10 note on `$` vs `@`) |
| `$model` | all | `SISE`, `SIME`, `MISE`, `MIME` | Instruction/execution model |
| `$pu` | all | `{$type, $cores, $threads, $handles}` (field table: datatypes §3.4) | Compute resources; unsatisfiable requests degrade per the execution engine's co-execution rules or fail with a compile-time hardware diagnostic (`E5000`-range) |
| `$mem` | all | `{$size, $bandwidth}` | Memory budget; allocations beyond `$size` return `Err(AllocError)` |
| `$stage: n <- $routine/$fn` | `SISE`, pipelined models | stage index `1..` | Ordered stage; stages are connected by `\|>` latches and run with the instruction/pipelining matrix of Section 13.3 |
| `$stream: n <- $fn` | `MISE` | stream index `1..N` (`N` odd for majority voting) | Independent redundant instruction streams over one input |
| `$vote` | `MISE` | `mode`, `tolerance` (Section 10.7) | Convergence of the streams to `$target` |
| `$handle: "h" <- $async $fn` | `MIME` | handle name declared in `$pu.$handles` | Asynchronous worker bound to a handle/queue |
| `$orchestrate` | `MIME` | `scatter`, `gather`, `counter.trigger` | Work partitioning (Section 10.8) |
| `$kernel` | `SIME` | `$fn` with lane-uniform control flow | Data-parallel body launched across `$pu.$threads` lanes |
| `$target` | `MISE` | place expression | Critical state written exactly once per vote |

Execution classes: defining a `$bulk` is declaration-only; a **launch** (calling a stage/kernel/handle, `start`, `$orchestrate`) is `ASYNC` and returns a `$handle[BulkResult]`; `$vote` resolution is pure inline compute performed by the committing core, and the write to `$target` is one atomic store (a `SYNC-GATE` only when `$target` is an `__pipeline__` slot).

## 10.7 `MISE` Vote Modes

| Mode | Streams `N` | Accepts when | Output | On disagreement |
| :--- | :---: | :--- | :--- | :--- |
| `majority_exact` | `3`, `5`, ... | at least `floor(N/2)+1` streams produce bit-identical results | the majority value | `$consensus == false`: the `else` branch runs (fault interrupt `intr(0xFA)` in the example), disagreeing stream id is logged to `$tc` telemetry |
| `majority_tolerance` | `3`, `5` | a majority lies within `tolerance` of each other (absolute, or relative with `$rel`) | median of the agreeing set | as above |
| `median` | odd | always (mid-value selection) | median | never fails; reports spread |
| `unanimous` | `2`, `3`, ... | all streams agree (exactly or within `tolerance`) | the common value | DMR lockstep: any mismatch is a fault |
| `first_valid` | any | first stream to finish with a valid result (speculative race) | that result | others are cancelled |

`tolerance` is a non-negative float; `NaN` results never agree (even with other `NaN`s) in tolerance modes. Even `N` is rejected for `majority_*` and `median` (`E1000`-range). Latency is that of the slowest agreeing stream except `first_valid`.

## 10.8 `MIME` Scatter/Gather Semantics

- `scatter(input, handles: [...], chunk_size: n)`: splits `input` into `ceil(len / n)` chunks assigned round-robin to the listed handles; **order is preserved by chunk index**; chunk boundaries align to the element size and (for text) to code-point boundaries. `ASYNC`: returns `$handle[ScatterToken]`.
- `counter.trigger`: a hardware/virtual barrier counter — the issuing routine parks until every outstanding chunk has `ack`ed; implemented as a wait-free countdown (no thread blocks).
- `gather(handles: [...], target: t)`: concatenates per-handle outputs in chunk-index order into `t`; a failed handle yields `Err(BulkError::HandleFailed(name))` for the whole gather (partial results are returned through `$partial`).
- Back-pressure: each handle has a bounded `$tc` queue; a full queue throttles the scatter (parks the producer), it never drops chunks unless the traffic controller policy is `drop`.

## 10.9 Mapping to Upstream Parallel Models

| Upstream | Vetra analogue |
| :--- | :--- |
| OpenMP `#pragma omp parallel for schedule(static/dynamic)` | `$bulk` `MIME` + `$orchestrate` scatter with `chunk_size` (static) / `$tc` `least_loaded` (dynamic) |
| OpenMP `simd`, C/C++ intrinsics, `std::simd`, Rust `portable-simd`, NumPy ufuncs | `SIME` `$bulk`, `$vec`, lane-wise operators |
| CUDA grid/block/warp, HIP, SYCL `parallel_for` | `SIME` `$pu {$type: "gpu"}` + `$kernel` + `barrier($scope <- ...)` (Section 12.3) |
| MPI `Scatter`/`Gather`/`Barrier` | `scatter`/`gather`/`counter.trigger` (single address space, so no explicit marshalling) |
| Java `ForkJoinPool`, Rust `rayon`, Go `errgroup` | `MIME` worker handles with `$routine` pools |
| Lockstep/TMR avionics (e.g. triple modular redundancy) | `MISE` with `majority_exact` |

```vetra
$test: "mise_majority_masks_a_single_faulty_stream" {
    $var: BulkResult r <- await mise_lockstep_engine.run(SensorPacket { value: 100.0, raw_reading: 100.0 });
    assert_true(r.consensus);
    assert_eq(r.disagreeing_streams, [3]);          # stream 3 used a different calibration
    assert_eq(r.value, 105.0);
}

$bench: "sime_vector_clamp_2048"(iterations: 100_000, warmup: 1_000) {
    Arr[float32:2048] v <- [1.5; 2048];
    black_box(sime_vector_engine.vector_clamp(v, 0.0, 1.0));
}
```

---

# 11. TRAFFIC CONTROLLER SPECIFICATION ($traffic_controller)

- **NOTE**: use `$` only when building traffic controller for first time and `@` for modifying.
- **NOTE**: The **Traffic Controller** (`$traffic_controller` or `$tc`) manages runtime load balancing, bus arbitration, priority scheduling, backpressure signaling, and congestion avoidance across pipelines, execution handles, memory channels, and state machines.

## 11.1. Building a Traffic Controller for first time

```vetra
$traffic_controller: $name <- "global_mesh_tc"{
    # Resource topology binding
    $topology: "cluster_node_alpha";

    # Scheduling and load-balancing policy
    # Supported policies: priority_qos, round_robin, least_loaded, token_bucket, weighted_fair
    $policy: priority_qos;

    # Ingress priority queues
    $queues: {
        $p0: $queue: ($name <- "critical_queue"; $capacity <- 1024; $preempt <- true);
        $p1: $queue: ($name <- "high_queue";     $capacity <- 8192);
        $p2: $queue: ($name <- "bulk_queue";     $capacity <- 65536);
    };

    # Congestion control and backpressure thresholds
    $backpressure: {
        $high_watermark: 0.85;       # engage backpressure when queue is 85% full
        $low_watermark:  0.40;       # disengage backpressure when queue drops below 40%
        $action: throttle;           # action on high watermark: throttle, drop, pause, reroute
    };

    # Memory bus and DMA arbitration
    $arbitration: {
        $memory_bus: prioritized;
        $dma_channels: [dma0, dma1, dma2, dma3];
        $conflict_resolution: preemptive;
    };

    # Real-time Telemetry and Monitoring
    $telemetry: {
        $metrics: [throughput, latency, drop_rate, core_utilization, memory_saturation];
        $sample_rate: 100;           # sampling frequency in milliseconds
    };
}
```

## 11.2. Modifying a Traffic Controller

### a. Adding a queue or route

```vetra fragment
@traffic_controller: "global_mesh_tc".add{
    $p3: $queue: ($name <- "telemetry_queue"; $capacity <- 16384);
}
```

### b. Changing routing policy or thresholds

```vetra fragment
@traffic_controller: "global_mesh_tc".chg{
    $policy: weighted_fair;
    $backpressure: {
        $high_watermark: 0.90;
    };
}
```

### c. Removing a queue

```vetra fragment
@traffic_controller: "global_mesh_tc".rm{
    $p3;
}
```

### d. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@traffic_controller: "global_mesh_tc"{
    $policy: least_loaded;
}
```

### e. with namespace

```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@traffic_controller: "global_mesh_tc"{
    $policy: least_loaded;
}
```

## 11.3. Executing and Controlling a Traffic Controller

```vetra
# 1. Lifecycle management
start global_mesh_tc;
pause global_mesh_tc;
restart global_mesh_tc;
hlt global_mesh_tc;

# 2. Routing packets and workloads by priority
global_mesh_tc.route(incoming_packet, priority <- p0);
global_mesh_tc.route(batch_payload,  priority <- p2);

# 3. Directing workload to execution handles
global_mesh_tc.dispatch(task_item, target_handle <- "h0");

# 4. Bus and channel arbitration
global_mesh_tc.arbitrate(channel_a <- "dma0", channel_b <- "dma1");

# 5. Synchronization triggers
clock global_mesh_tc;                # advance synchronous arbitration cycle
trigger global_mesh_tc;              # trigger async queue evaluation

# 6. Reading real-time telemetry
stats = global_mesh_tc.$telemetry;
current_throughput = global_mesh_tc.$telemetry.throughput;
dropped_packets = global_mesh_tc.$telemetry.drop_rate;
saturation = global_mesh_tc.$telemetry.memory_saturation;
```

## 11.4 Policy Reference

| `$policy` | Algorithm | Parameters | Complexity per dispatch | Fairness / starvation |
| :--- | :--- | :--- | :--- | :--- |
| `priority_qos` | strict priority between `$p0`..`$pN`, weighted share inside the tier (default `60:25:15` on `$p0:$p1:$p2`) with aging | `$weights`, `$aging_ms` (default `50`) | $O(1)$ (bitmap of non-empty queues + `ctz`) | `$p0` can starve lower tiers only while its weight is saturated; aging promotes entries older than `$aging_ms` |
| `round_robin` | cycle over queues/handles | none | $O(1)$ | starvation-free |
| `least_loaded` | choose the target handle with the smallest `queue_depth * mean_service_time` | `$sample` (default `2`: power-of-two-choices) | $O(\text{sample})$ | near-optimal balance, no starvation |
| `token_bucket` | per-queue token bucket refilled at `$rate` tokens/s up to `$burst` | `$rate`, `$burst` | $O(1)$ | rate-limits producers; excess is throttled or dropped per `$backpressure.$action` |
| `weighted_fair` | virtual-finish-time scheduling (WFQ) with weights | `$weights` | $O(\log Q)$ | proportional share, bounded delay |

Backpressure actions (`$backpressure.$action`): `throttle` (park producers until `$low_watermark`), `drop` (drop-new, counted in `drop_rate`), `pause` (stop the source stream), `reroute` (redirect to another handle/queue). `$high_watermark > $low_watermark` is validated at compile time (`E_TC_WATERMARK_INVERTED` / `ERR_RTN_005`, see [`std-routines-library.md`](../std/core/std-routines-library.md)). Work stealing between tiers follows Section 13.4.

## 11.5 Operations & Execution Classes

| Operation | Class | Returns / notes |
| :--- | :--- | :--- |
| `start` / `pause` / `restart` / `hlt` on a `$tc` | `ASYNC` | `$handle[()]`; `hlt` drains in-flight work first |
| `tc.route(item, priority <- p)` | `ASYNC` | `$handle[RouteResult]`; enqueue itself is wait-free `O(1)` |
| `tc.dispatch(task, target_handle <- "h")` | `ASYNC` | `$handle[DispatchResult]`; unknown handle is a compile-time error when the handle is a literal |
| `tc.arbitrate(channel_a, channel_b)` | `ASYNC` | grants the bus to the higher-priority channel; `$conflict_resolution` `preemptive`/`cooperative` |
| `clock tc` / `trigger tc` | pure inline | advance one arbitration cycle / force an asynchronous queue evaluation |
| `tc.$telemetry` reads | pure inline | snapshot of lock-free counters; sampled every `$sample_rate` ms |
| `@traffic_controller: "x".add / .chg / .rm` | pure inline definition-time; applied atomically at the next arbitration epoch | queue `rm` with live items migrates them to the next-lower priority queue |

```vetra
$test: "tc_backpressure_and_priority" {
    $var: RouteResult a <- await global_mesh_tc.route(critical_packet, priority <- p0);
    assert_true(a.accepted);
    # fill the bulk queue past the 85% watermark
    for k in 0..60_000 { await global_mesh_tc.route(batch_payload, priority <- p2); }
    assert_true(global_mesh_tc.$telemetry.memory_saturation >= 0.0);
    assert_true((await global_mesh_tc.route(critical_packet, priority <- p0)).accepted);   # p0 still admitted
}
```

---

# 12. CACHE TOPOLOGY, COHERENCE & CACHE CONTROL OPERATIONS

- **NOTE**: The `$cache` and `$cache_topology` descriptors provide direct hardware-level configuration, snooping protocol bindings, and cache hierarchy mapping across CPU, GPU, vCPU, and vGPU platforms.
- **NOTE**: Cache control micro-instructions provide fine-grained deterministic software control over cache prefetching, line flush, writeback, invalidation, non-temporal streaming stores, and multi-level memory barriers.

## 12.1. Cache Hierarchy Topology ($cache_topology / $cache)

### a. CPU Cache Hierarchy Descriptor
- **Split L1 Architecture**: `$l1i` (instruction) and `$l1d` (data), per-core private.
- **Mid-Level L2 Architecture**: Unified non-inclusive/inclusive, per-core or per-compute-cluster.
- **Last-Level Cache (L3 LLC)**: Sliced, shared across all physical cores with hardware interconnect (ring/mesh).
- **Line Granularity & Protocols**: 64-byte or 128-byte cache line size, set associativity, write policies (`write_back`, `write_through`), replacement policies (`lru`, `pseudo_lru`, `lfu`), and cache coherence snooping protocols (`MESI`, `MOESI`, `directory_based`).

```vetra
$cache_topology: ($name <- "cpu_cache_mesh"; $target <- "cpu"){
    # Line granularity across cache hierarchy
    $line_size: 64;                  # bytes per cache line
    $coherence: MOESI;               # hardware coherence snooping protocol

    # L1 Cache (Private per core)
    $l1i: {
        $size: "32 KB";
        $associativity: 8;           # 8-way set associative
        $latency: 4;                 # 4 clock cycles
        $policy: write_through;
    };
    $l1d: {
        $size: "48 KB";
        $associativity: 12;          # 12-way set associative
        $latency: 5;
        $policy: write_back;
        $replacement: lru;
    };

    # L2 Cache (Private or cluster-shared)
    $l2: {
        $size: "1 MB";
        $associativity: 16;          # 16-way set associative
        $latency: 14;
        $inclusive: false;           # non-inclusive of L1
        $policy: write_back;
        $replacement: pseudo_lru;
    };

    # L3 Last-Level Cache (Shared across all cores)
    $l3_llc: {
        $size: "36 MB";
        $slices: 12;                 # 12 cache slices on ring interconnect
        $associativity: 24;          # 24-way set associative
        $latency: 42;
        $inclusive: false;
        $policy: write_back;
        $replacement: pseudo_lru;
    };
}
```

### b. GPU Cache & Scratchpad Hierarchy Descriptor
- **Register Files**: Ultra-wide register file private to Streaming Multiprocessor (SM) / Compute Unit (CU).
- **L1 / Shared Memory (SRAM / LDS)**: Dynamically partitionable scratchpad (Local Data Share) and L1 data cache.
- **Dedicated Caches**: High-bandwidth constant cache (read-only scalar broadcast) and texture/surface read-only cache.
- **Unified L2**: High-capacity crossbar-connected L2 cache partitioned across memory controller channels.
- **Access Alignment**: 32-byte / 128-byte coalesced memory segment transactions.

```vetra
$cache_topology: ($name <- "gpu_compute_cache"; $target <- "gpu"){
    # Warp register file per Streaming Multiprocessor (SM)
    $register_file: {
        $size_per_sm: "256 KB";
        $registers_per_thread: 64;
        $banks: 4;                   # 4-bank access to avoid bank conflicts
    };

    # Configurable L1 Data Cache & Shared Memory (LDS)
    $l1_shared: {
        $total_sram: "128 KB";
        $partition: {
            $shared_memory: "96 KB"; # software-managed scratchpad
            $l1_data: "32 KB";       # hardware data cache
        };
        $line_size: 128;
        $banks: 32;                  # 32 banks for 32-way concurrent warp access
        $bank_width: 4;              # 4 bytes per bank (32-bit words)
    };

    # Read-Only Constant & Texture Cache
    $constant_cache: {
        $size: "64 KB";
        $broadcast: true;            # uniform broadcast across warp
    };
    $texture_cache: {
        $size: "128 KB";
        $filter: hardware_sampler;
    };

    # Unified L2 Cache (Shared across all SMs/CUs and VRAM channels)
    $l2_unified: {
        $size: "64 MB";
        $channels: 16;               # 16 memory channel slices
        $line_size: 128;             # 128-byte sector line
        $bandwidth: "3.2 TB/s";
        $coalesce_granularity: 32;   # 32-byte transaction coalescing
    };
}
```

### c. Virtualized vCPU / vGPU & Multi-Tenant Cache Isolation Descriptor
- **Cache Allocation Technology ($cat)**: Way-masking allocation to partition L3/LLC cache ways across virtual machines or high-priority tenant threads, preventing noisy neighbors.
- **vTLB Hierarchy**: Two-stage translation lookaside buffer hierarchy with hugepage caching (2 MB / 1 GB pages).

```vetra
$cache_topology: ($name <- "virtual_tenant_cache"; $target <- "vcpu"){
    # Intel RDT / AMD QoS Cache Allocation Technology (CAT) Way Partitioning
    $cat: {
        $llc_ways: 16;               # total 16 LLC ways
        $mask: 0x00FF;               # allocate lower 8 ways exclusively to this tenant
        $priority: high;
        $throttling: false;          # disable memory bandwidth throttling
    };

    # Virtual Translation Lookaside Buffer (vTLB)
    $tlb: {
        $itlb_l1: {$entries: 64;  $page_size: "4 KB";};
        $dtlb_l1: {$entries: 64;  $page_size: "4 KB";};
        $stlb_l2: {$entries: 1536; $page_sizes: ["4 KB", "2 MB", "1 GB"];};
    };
}
```

## 12.2. Cache Control Micro-Instructions

- **NOTE**: Micro-instructions execute at hardware or instruction-set architecture level to control cache residency, prefetching, and eviction.

### a. Software Cache Prefetching (`prefetch` / `prefetch_stream`)
- **Hints**:
  - `$level`: Cache destination level (`$l1`, `$l2`, `$l3`).
  - `$intent`: Access intent (`read`, `write`).
  - `$locality`: Temporal locality hint (`$t0` = all levels, `$t1` = L2/L3, `$t2` = L3, `$nta` = non-temporal, minimal cache pollution).
  - `$stride`: Byte distance between successive stride accesses.

```vetra
# 1. Scalar prefetch with level and intent
prefetch(&buffer[idx], $level <- $l1, $intent <- read, $stride <- 64);

# 2. Non-temporal prefetch (fetch into transient buffer, avoid evicting L1/L2)
prefetch(&streaming_data[i], $level <- $l3, $locality <- $nta);

# 3. Stream prefetcher ahead of compute pipeline loop
prefetch_stream(&input_fifo, $distance <- 1024, $channels <- 4);
```

### b. Cache Line Invalidation, Flush & Write-Back (`clflush`, `clwb`, `clinv`)
- `clflush(&ptr)`: Flushes the cache line containing the target address from all cache hierarchy levels back to main memory and invalidates the line in all caches.
- `clwb(&ptr)`: Writes back the modified cache line containing the address from cache to memory **without** evicting it from caches (leaves cache line clean, optimal for persistent memory or concurrent reads).
- `clinv(&ptr)`: Invalidates the cache line containing the target address without write-back (used to discard invalidated temporary buffers).

```vetra
# Flush cache line across all CPU/GPU levels to main memory
clflush(&sensor_packet.timestamp);

# Write back dirty cache line to memory while keeping it cached
clwb(&persistent_log_record);

# Invalidate cache line (discard dirty cache line without memory write)
clinv(&scratch_buffer[offset]);
```

### c. Non-Temporal Streaming Stores (`stream_store` / `stream_copy`)
- Writes data directly to main memory / VRAM via Write-Combining (WC) buffers, bypassing L1 and L2 caches completely.
- Crucial for bulk operations to eliminate cache pollution and preserve working set in L1/L2.

```vetra
# Streaming store writing 256-bit vector directly to memory bypassing caches
stream_store(&dest_array[i], vector_chunk);

# Block streaming copy bypassing cache hierarchy for large datasets
stream_copy(from: &source_matrix, to: &dest_matrix, size: 67108864);
```

## 12.3. Memory Ordering Fences & Multi-Level Barriers

- **NOTE**: Fences and barriers guarantee instruction ordering, write buffer draining, and cross-thread/cross-device memory visibility.

### a. CPU / Host Memory Ordering Fences
- `lfence()`: Load Fence. Serializes all load operations, guaranteeing all prior loads complete before subsequent loads execute.
- `sfence()`: Store Fence. Drains store buffers and write-combining buffers, ensuring all prior stores are globally visible.
- `mfence()`: Full Memory Fence. Serializes both load and store operations across the entire memory subsystem.

```vetra
# Ensure previous non-temporal stream stores are committed to memory
stream_store(&output_buffer[idx], raw_data);
sfence;                              # drain write-combining buffer to memory

# Ensure atomic state reads are fully resolved before proceeding
flag = read_atomic(&control_word);
lfence;                              # serialize load execution

# Full memory barrier across concurrent reader-writer handles
write_barrier: {
    &queue_head <- next_idx;
    mfence;                          # order all memory operations before status update
    &queue_ready <- true;
};
```

### b. GPU Multi-Level Barriers
- `barrier($scope <- $warp)`: Synchronizes threads within a warp (32/64 threads) with implicit register exchange.
- `barrier($scope <- $block)`: Synchronizes all threads within a thread-block (work-group) and guarantees shared memory (`$l1_shared`) consistency.
- `barrier($scope <- $cluster)`: Synchronizes across a cooperative thread-block cluster accessing distributed shared memory.
- `barrier($scope <- $global)`: Synchronizes device-wide across all SMs/CUs and flushes L1 caches to unified L2.

```vetra
# Synchronize within single warp
barrier($scope <- $warp);

# Synchronize thread block and enforce shared memory consistency
barrier($scope <- $block);

# Synchronize cooperative thread block cluster
barrier($scope <- $cluster);

# Global memory fence across entire GPU device
barrier($scope <- $global);
```

## 12.4. Heterogeneous Unified Memory Coherence (`cohere`)

- **NOTE**: Synchronizes unified virtual memory addresses and flushes hardware caches between heterogeneous processing domains (e.g., Host CPU and Device GPU, or multi-GPU interconnects like NVLink / Infinity Fabric).

```vetra
# Synchronize unified buffer from Host CPU domain to GPU Device domain
cohere(
    $domain: unified_memory,
    $range: [&unified_tensor, $size: 134217728],
    $direction: host_to_device
);

# Synchronize processed results from GPU back to CPU host
cohere(
    $domain: unified_memory,
    $range: [&unified_tensor, $size: 134217728],
    $direction: device_to_host
);

# Peer-to-peer GPU cache synchronization over NVLink mesh
cohere(
    $domain: peer_mesh,
    $range: [&shared_weights, $size: 268435456],
    $direction: peer_to_peer,
    $nodes: ["gpu0", "gpu1"]
);
```

## 12.5 Instruction Mapping, Execution Classes & Failure Behavior

| Vetra operation | Class | x86-64 | AArch64 | PTX / GPU |
| :--- | :--- | :--- | :--- | :--- |
| `prefetch(..., $locality <- $t0/$t1/$t2/$nta)` | pure inline hint (never faults) | `PREFETCHT0` / `T1` / `T2` / `NTA`; write intent `PREFETCHW` | `PRFM PLDL1KEEP` / `PLDL2KEEP` / `PLDL3KEEP` / `PLDL1STRM`; write: `PSTL1KEEP` | `prefetch.global.L1` / `L2` |
| `prefetch_stream` | pure inline | software prefetch loop + `PREFETCHNTA` | `PRFM PLDL1STRM` loop | `cp.async.bulk.prefetch` |
| `clflush(&p)` | pure inline | `CLFLUSHOPT` (ordered by `SFENCE`) / `CLFLUSH` | `DC CIVAC` (+ `DSB ISH`) | `discard`/L2 evict (device-specific) |
| `clwb(&p)` | pure inline | `CLWB` | `DC CVAC` / `DC CVAP` for persistent memory | no direct form; L2 write-back via `fence` |
| `clinv(&p)` | privileged; `$unsafe` | no user-mode form (privileged `INVD`/`WBINVD` are never emitted; the compiler uses `CLFLUSHOPT` + discard semantics) | `DC IVAC` (EL1) | `discard.global` |
| `stream_store`, `stream_copy` | pure inline | `MOVNTI`, `(V)MOVNTDQ`, `VMOVNTDQA` for loads | `STNP` | `st.global.cs` / `st.global.wt` |
| `lfence`, `sfence`, `mfence` | pure inline ordering; **`SYNC-GATE`** only when `sfence`/`mfence` is the durability fence after `clwb` to persistent memory | `LFENCE`, `SFENCE`, `MFENCE` | `DMB ISHLD`, `DMB ISHST`, `DMB ISH` (`DSB` for completion) | `fence.acq_rel` / `membar.gl` |
| `barrier($scope <- $warp)` | pure inline (lock-step) | n/a (CPU SIMD is implicitly convergent) | n/a | `bar.warp.sync` |
| `barrier($scope <- $block)` | pure inline on the device | n/a | n/a | `bar.sync` / `__syncthreads()` |
| `barrier($scope <- $cluster)` | device-side | n/a | n/a | `barrier.cluster.arrive` + `wait` |
| `barrier($scope <- $global)` | device-wide; host observes via the stream handle | n/a | n/a | grid sync (cooperative launch) / `membar.gl` |
| `cohere($domain: unified_memory, ...)` | `ASYNC` | host cache flush/invalidate ranges + `MFENCE`, then device acknowledgement | `DC CVAC` ranges + `DSB ISH` | stream-ordered `cuMemPrefetchAsync`/`cudaMemAdvise`-style migration |

Failure behavior: `prefetch` never traps (invalid addresses are ignored, as on hardware); `clflush`/`clwb` on a non-mapped address traps with the memory-safety fault `E0401`; `cohere` to an unreachable domain returns `Err(CohereError::DomainUnreachable)` on its handle; mixing `clinv` on dirty shared data is `$unsafe` and may lose writes by design. Alignment: ranges passed to `cohere`/`stream_copy` must be cache-line (`64` B) aligned and a multiple of the line size, else `Err(CohereError::Misaligned)`.

Cache descriptor validation: `$associativity`, `$size`, `$line_size` must satisfy `size = sets * associativity * line_size` with `sets` a power of two (else compile-time hardware diagnostic, `E5000`-range); `$cat.$mask` must be a contiguous run of set bits no wider than `$llc_ways`; `$tlb` page sizes must be a subset of the target's supported sizes. Cross-language analogues: C/C++ `<xmmintrin.h>` `_mm_prefetch`/`_mm_clflushopt`/`_mm_stream_si*`, `<atomic>` `std::atomic_thread_fence`, Java `VarHandle.fullFence/acquireFence/releaseFence`, Rust `core::arch` and `std::sync::atomic::fence`, CUDA `__syncwarp`/`__syncthreads`/`cooperative_groups::this_grid().sync()`/`__threadfence()`, Linux `smp_mb()`/`dma_wmb()`.

```vetra
# Publishing a log record to persistent memory with the minimal ordering
$fn:"persist_record"(&mut LogRecord rec, LogRecord value) -> void {
    rec <- value;
    clwb(&rec);                  # write back, keep the line cached
    sfence;                      # SYNC-GATE-class durability fence: record is persistent before the commit flag
    rec.committed <- true;
    clwb(&rec.committed);
    sfence;
}

$test: "cohere_roundtrip_is_ordered" {
    $var: h <- cohere($domain: unified_memory, $range: [&unified_tensor, $size: 4096], $direction: host_to_device);
    assert_true((await h).is_ok());
}
```

---

# 13. MULTI-SCALE ROUTINE, PIPELINE & TRAFFIC-CONTROLLER BULK OPERATIONS

## 13.1. Routine & Channel Primitive Operations
| Operation | Syntax Form | Behavioral Semantics |
| :--- | :--- | :--- |
| **Async Routine Spawn** | `~> $routine:"fn"(args)` / `$spawn(...)` | Allocates `$routine`/`$micro_routine`/`$nano_routine` task descriptor and pushes onto local Chase-Lev deque (or `$tc` ring). |
| **Cooperative Yield** | `$yield` | Suspends current `$routine` (stack swap) or `$micro_routine` (`$state_pc` save) back to scheduler runqueue; produces **no value**. Distinct from `$yld` (generator value yield, Python `yield` semantics). |
| **Channel Send / Recv** | `ch <- val;` / `val <- ch;` | Lock-free CAS transfer across `$chan[T]`; parks only the calling routine (never the OS thread) if full/empty. |
| **Multi-Way Select** | `$select { case ... }` | Randomized fair readiness poll over N channels with optional `$timeout` and `$default`. |

## 13.2. Microprocessor Stage, Forwarding & Hazard Operations
- **`$latch_push($latch[S1_S2], payload)`**: Atomically commits stage `S1` outputs into inter-stage register buffer synchronized to `$clock` or async dataflow ack.
- **`$forward(src_latch, dst_operand)`**: Combinational/zero-cycle operand forwarding path across `EX -> EX` or `MEM -> EX` eliminating RAW stalls.
- **`$stall(stage_mask)`**: Freezes upstream latch clock enable (`CE = 0`) and injects NOP bubble downstream.
- **`$flush(stage_mask, &rob)`**: Clears valid bits in speculative latches and invalidates post-branch entries in `$rob`.

## 13.3. Complete Instruction x Execution x Pipelining Matrix (`SI`/`MI` x `SE`/`ME` x `none`/`serial`/`parallel`)
Every bulk workload explicitly selects its execution mode and pipelining depth:

| Mode | Pipelining | Worker Tier | Behavioral Profile | Peak Throughput |
| :--- | :--- | :--- | :--- | :--- |
| **`SISE`** | `none` | Single `$routine` / `$thread` | Strict sequential execution; zero hazard/latch cost | `1 / (K * T_stage)` |
| **`SISE`** | `serial` | Single K-stage `$pl` | Overlapped scalar pipeline (`IF/ID/EX/MEM/WB`) + `$forward` | `~1 / T_stage` |
| **`SIME`** | `none` | Lockstep SIMD / `$warp_routine` | `W` data lanes execute same instruction in unison | `W / (K * T_stage)` |
| **`SIME`** | `parallel` | `W` SIMD/$nano lanes x `K` stages | Parallel pipelined vector engine | `(W * K) / (K * T_stage)` = `W / T_stage` |
| **`MISE`** | `serial` | Lockstep redundant cores | `N` distinct instructions pipelined to a voted target | `1 / T_vote` (TMR safe) |
| **`MIME`** | `serial` | Multi-worker `$routine` pool | Independent concurrent instruction streams, single-issue per core | `N / T_stage` |
| **`MIME`** | `parallel` | `$worker_pool` + `$tc` + `$rob` | `N` cores x `W`-wide superscalar out-of-order pipelines | `(N * W) / T_stage` |

## 13.4. Traffic Controller (`$tc`) Work-Stealing & Backpressure Operations
- **Tiered Priority Dispatch**: `$tc` routes `$nano_routine` (`$p0` real-time bypass) -> `$micro_routine` (`$p1` netpoller/events) -> `$routine` (`$p2` bulk background).
- **Locality-Ordered `$steal` Hierarchy**:
  1. **Step 1**: Steal half of oldest tail entries from **SMT sibling hyperthread** (shared L1/L2 cache).
  2. **Step 2**: Steal from **same-socket core** (shared L3 LLC).
  3. **Step 3**: Steal from **global `$tc` overflow queue** or peer NUMA node only after local threshold expiry.
- **Watermark Backpressure**: When queue saturation reaches `$high_watermark` (e.g. `85%`), `$tc` asserts `$stall` on upstream `IF` fetchers and triggers `$autoscale` on `$worker_pool` until depth recedes below `$low_watermark` (e.g. `30%`).

## 13.5 Routine & Channel Operation Classes

| Operation | Class | Notes |
| :--- | :--- | :--- |
| `~> $routine:"fn"(args)` / `$spawn(...)` | `ASYNC` | returns `$handle[T]`; allocation of the descriptor is `O(1)` from a per-core pool; spawn failure (`$routine_cap` exceeded) is `Err(SpawnError::CapExceeded)` on the handle |
| `$yield` | `ASYNC` suspension point | produces no value; distinct from `$yld` (generator value yield) |
| `ch <- v` / `v <- ch` | pure inline when the ring has space/items, otherwise `ASYNC` suspension of the **routine** | lock-free CAS; unbuffered (`cap: 0`) channels rendezvous |
| `$select` | `ASYNC` | randomized fair choice among ready cases; `$timeout` returns `Err(Timeout)` |
| `$latch_push` | **`SYNC-GATE`** (atomic `__pipeline__` slot commit) | also used by `$forward`/`$stall`/`$flush` bookkeeping |
| `$steal` | pure inline (deque CAS) | locality order of Section 13.4 |

Wait-for cycles on `$chan`/`$select` are detected by the debugger's deadlock detector ([`debug-engine.md`](../engines/debug-engine.md) §13.3) and reported as a diagnostic; the runtime itself does not preempt.

---

# 14. CANONICAL ALU, VECTOR SIMD & PIPELINE HAZARD STATE MACHINE (`$stmac`)

All arithmetic, bitwise, matrix-tensor, and pipelined stream operations adhere to the strict Vetra state-struct invariant where every state in `$stmac` is explicitly defined as an individual `$struct: $state_*`:

```vetra
# Explicit State Struct Definitions (1 $struct: $state_* per state)
$struct: $state_op_fetched     { $opcode: u16; $src1_reg: u8; $src2_reg: u8; $dst_reg: u8; }
$struct: $state_op_decoded     { $alu_port: u8; $simd_width: u16; $saturating: bool; }
$struct: $state_op_executing   { $active_lanes: m16; $latency_cycles: u8; }
$struct: $state_op_forwarding  { $bypass_tag: u16; $forwarded_val: u64; }
$struct: $state_op_stalled     { $raw_dep_reg: u8; $stall_ticks: u16; }
$struct: $state_op_committed   { $rob_slot: u16; $flags_nzcv: u8; }

$stmac: ($name <- "alu_pipeline_operation_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_op_fetched, $struct:$state_op_decoded, $struct:$state_op_executing, $struct:$state_op_forwarding, $struct:$state_op_stalled, $struct:$state_op_committed];
    $init: $struct:$state_op_fetched;
    # terminal state: $state_op_committed (no outgoing transitions; entry action runs on arrival)

    $transition: (from: $state_op_fetched, to: $state_op_decoded, on: $ev_decode, out: decode_instruction_word());
    $transition: (from: $state_op_decoded, to: $state_op_executing, on: $ev_issue, if: $alu_port < 8);
    $transition: (from: $state_op_decoded, to: $state_op_stalled, on: $ev_raw_wait);
    $transition: (from: $state_op_stalled, to: $state_op_forwarding, on: $ev_bypass_ready);
    $transition: (from: $state_op_stalled, to: $state_op_executing, on: $ev_issue);
    $transition: (from: $state_op_forwarding, to: $state_op_executing, on: $ev_issue, out: latch_bypass_operand());
    $transition: (from: $state_op_executing, to: $state_op_forwarding, on: $ev_Forward);
    $transition: (from: $state_op_executing, to: $state_op_committed, on: $ev_writeback, out: retire_rob_instruction());
}
```

---

# 15. MATRIX, TENSOR & EINSTEIN MULTIDIMENSIONAL OPERATIONS

Vetra provides first-class operators and built-in intrinsics for tensor algebra, executed with zero dispatch overhead by the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

## 15.1. Matrix Multiplication (`[@ or $matmul]`)
- **2D Matrix Product**: Computes standard matrix product $\mathbf{C} = \mathbf{A} @ \mathbf{B}$ for $\mathbf{A} \in \mathbb{R}^{M \times K}, \mathbf{B} \in \mathbb{R}^{K \times N} \to \mathbf{C} \in \mathbb{R}^{M \times N}$.
- **Batched $N$-D Tensor Product**: Evaluates on the **last 2 dimensions** of multi-dimensional tensors with NumPy-style leading batch dimension broadcasting:
  $$(B_1, \dots, B_k, M, K) @ (B_1, \dots, B_k, K, N) \to (B_1, \dots, B_k, M, N)$$

```vetra
$var: Mat[float32] C <- A @ B;
$var: Tensor[float32:3] Y <- $matmul(X, W); # Batched GEMM on trailing 2 dimensions
```

## 15.2. Elementwise Multiplication (`[@* or * or $elemul]`)
- Computes elementwise Hadamard product $\mathbf{C}_{i...j} = \mathbf{A}_{i...j} \cdot \mathbf{B}_{i...j}$ across matching shapes or broadcastable shapes with zero intermediate allocation.
- In Vetra, `@*`, `*`, and `$elemul` are functionally interchangeable for tensor elementwise multiplication.

```vetra
$var: Tensor[float32:2] H1 <- A @* B;       # Explicit elementwise matrix operator
$var: Tensor[float32:2] H2 <- A * B;        # Symmetric multiplication
$var: Tensor[float32:3] H3 <- $elemul(T1, T2); # Function keyword with multidimensional broadcasting
```

## 15.3. Tensor Product (`[@@ or $tprod or $tensorproduct]`)
- Evaluates the Kronecker product or outer tensor product $\mathbf{C} = \mathbf{A} \otimes \mathbf{B}$.
- The rank of the result equals the sum of the input ranks: $\operatorname{rank}(\mathbf{C}) = \operatorname{rank}(\mathbf{A}) + \operatorname{rank}(\mathbf{B})$.
- Dimensions expand as $(M, N) \otimes (P, Q) \to (M \cdot P, N \cdot Q)$ for 2D matrices or $(D_1, \dots, D_p, E_1, \dots, E_q)$ for general tensors.

```vetra
$var: Tensor[float32:4] K1 <- A @@ B;       # Outer tensor product
$var: Tensor[float32:4] K2 <- $tprod(A, B);
$var: Tensor[float32:4] K3 <- $tensorproduct(A, B);
```

## 15.4. Dot Product & Inner Product (`[*@ or $dotprod or $dotproduct]`)
- **1D Vectors**: Evaluates standard Euclidean dot product $\mathbf{u} \cdot \mathbf{v} = \sum_{i=0}^{n-1} u_i v_i$.
- **2D Matrices**: Evaluates Frobenius inner product $\langle \mathbf{A}, \mathbf{B} \rangle = \operatorname{Tr}(\mathbf{A}^T \mathbf{B}) = \sum_{i, j} A_{ij} B_{ij}$.
- **$N$-D Tensors**: Evaluates total tensor contraction over all corresponding indices, yielding a scalar or contracted sub-tensor.

```vetra
$var: float32 v_dot <- u *@ v;              # Vector dot product
$var: float32 m_frob <- A *@ B;             # Frobenius matrix inner product
$var: Tensor[float32:1] c <- $dotprod(X, Y);
$var: Tensor[float32:1] c2 <- $dotproduct(X, Y);
```

## 15.5. Eigensolvers (`$eigval` & `$eigvec`)
- **`$eigval(A)`**: Calculates eigenvalues $\mathbf{\lambda}$ of square matrix $\mathbf{A}$ (or batch of square matrices on trailing dimensions).
- **`$eigvec(A)`**: Calculates modal matrix $\mathbf{V}$ whose columns are the eigenvectors satisfying $\mathbf{A} \mathbf{v}_i = \lambda_i \mathbf{v}_i$.
- Hardware acceleration routes symmetric/Hermitian matrices to optimized Divide-and-Conquer (`syevd`/`heevd`) kernels.

```vetra
$var: Vec[float32] lams <- $eigval(cov_matrix);
$var: Mat[float32] vecs <- $eigvec(cov_matrix);
```

## 15.6. Zero-Memory Virtual Diagonal Conversion (`$diagconv`)
- Converts an $n$-dimensional tensor $\mathbf{X}$ to an $(n+k)$-dimensional diagonal tensor **without increasing physical memory size** ($\Delta \text{Bytes} = 0$).
- Backed by the Tensor Engine's virtual strided view mechanism: diagonal coordinates $(i, \dots, i)$ map directly to original storage offsets, while off-diagonal elements evaluate to zero on-the-fly in registers/SRAM.

```vetra
$var: Tensor[float32:2] diag_mat <- $diagconv(vec_1d);    # (N) -> (N, N) diagonal matrix
$var: Tensor[float32:4] diag_4d  <- $diagconv(mat_2d, 2); # (M, N) -> (M, N, M, N) virtual diagonal view
```

## 15.7. Einstein Summation (`$einsum`) via Regex Parser Engine
- Expresses arbitrary multi-tensor contractions, traces, batched GEMMs, and outer products using standard Einstein notation.
- Equation strings are parsed and validated through the [Regex Parser Engine](../engines/regex-parser-engine.md) (`$std::regex`), tokenized into input/output subscript sets, and compiled into an optimal contraction plan executed via fused TensorCore micro-kernels:

```vetra
# Batch matrix multiplication: (B, I, J) x (B, J, K) -> (B, I, K)
$var: Tensor[float32:3] C_batch <- $einsum("bij,bjk->bik", A, B);

# Outer vector product: (I) x (J) -> (I, J)
$var: Tensor[float32:2] outer <- $einsum("i,j->ij", u, v);

# Matrix trace: sum_i A_ii
$var: float32 tr <- $einsum("ii->", A);

# Multi-head attention query-key projection: (B, H, S, D) x (B, H, L, D) -> (B, H, S, L)
$var: Tensor[float32:4] scores <- $einsum("bhsd,bhld->bhsl", Q, K);
```



## 15.8 Shape, Dtype & Diagnostic Rules

Operations are **ASYNC** when dispatched to an accelerator stream (`$handle[Tensor[...]]`, completion via `$intr`; host reads of an unsynchronized result are `E9006` `ERR_TENSOR_IMPLICIT_SYNC_VIOLATION`) and pure inline compute on CPU tiles small enough to stay in registers (`<= 16 x 16`).

| Operation | Shape rule | Result shape | Error | Complexity |
| :--- | :--- | :--- | :--- | :--- |
| `A @ B` / `$matmul` | `(.., M, K) @ (.., K, N)`, leading batch dims broadcast | `(.., M, N)` | `E9001` `ERR_TENSOR_DIM_MISMATCH` (inner dims), `E9002`/`E9107` (batch broadcast) | $O(B \cdot M K N)$; Strassen/tiling by backend |
| `A @* B` / `A * B` / `$elemul` | NumPy broadcasting (right-aligned, size-1 expands) | broadcast shape | `E9002` `ERR_TENSOR_BROADCAST_FAILED` | $O(\text{out})$ |
| `A @@ B` / `$tprod` | any ranks | rank = `rank(A) + rank(B)`; for 2-D Kronecker `(M P, N Q)` | `E9106` rank/overflow of element count | $O(\text{out})$ |
| `u *@ v` / `$dotprod` | same shape (1-D: length; 2-D: Frobenius) | scalar (or contracted sub-tensor for N-D) | `E9101` `ERR_VEC_DIM_MISMATCH` / `E9001` | $O(n)$ |
| `$eigval(A)` / `$eigvec(A)` | square on the last two dims | `(.., n)` / `(.., n, n)` | `E9003` `ERR_TENSOR_NON_SQUARE_EIGEN` | $O(n^3)$ (QR / `syevd`) |
| `$diagconv(x, k)` | any rank | rank `n + k`, zero extra bytes | `E9004` `ERR_TENSOR_DIAGCONV_AXIS_INVALID` | $O(1)$ view |
| `$einsum("...", ops...)` | subscript equation consistent with operand ranks and dim sizes | per equation | `E9005` `ERR_TENSOR_EINSUM_PARSE_ERROR` (syntax), `E9001` (size conflict for a repeated index) | contraction-path optimized, $O(\text{path cost})$ |

Dtype rules: operands must have the same dtype (no implicit mixed-dtype ops; cast explicitly); mixed `float16`/`bfloat16` inputs accumulate in `float32` by default (`$accumulate: float32`) and round once on store; integer matmul accumulates in the next wider integer; `float8`/`float4` operands require a scale factor or `$saturate` policy (see [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md)). In-place forms `@=`, `@*=`, `@@=` require the destination shape to equal the result shape (and `@=` that `A` is square or `B`-compatible), else `E9001`/`E9102`. Autograd: all operators here are differentiable only on `$param`/`$preg` operands (autograd engine); on plain containers they are non-parametric (`E6001` if a gradient is requested).

Backends: x86-64 AMX tiles (`TDPBF16PS`, `TDPBSSD`) and AVX-512 FMA; AArch64 SVE2/SME (`FMOPA`) and NEON `FMLA`; GPU TensorCore `mma.sync` / `wgmma`; TPU XLA `dot_general`. All backends must agree to the documented accumulation dtype; determinism: a fixed reduction tree per shape on a given target (bit-reproducible run to run, not necessarily across targets unless `$strict_fp`).

## 15.9 Migration Tables & Worked Example

| NumPy / PyTorch / other | Vetra |
| :--- | :--- |
| `A @ B`, `np.matmul`, `torch.matmul`, `torch.bmm`, BLAS `gemm`, Eigen `A * B` | `A @ B`, `$matmul(A, B)` |
| `A * B` (elementwise), `np.multiply`, `torch.mul`, Eigen `A.array() * B.array()` | `A * B`, `A @* B`, `$elemul` |
| `np.kron`, `torch.kron` | `A @@ B`, `$tprod` |
| `np.dot` (1-D), `np.vdot`, `np.tensordot`, `torch.dot`, BLAS `dot` | `u *@ v`, `$dotprod` |
| `np.linalg.eigh`/`eigvalsh`, LAPACK `syevd`, `torch.linalg.eigh` | `$eigvec`, `$eigval` |
| `np.diag`, `torch.diag_embed` | `$diagconv` (zero-copy view) |
| `np.einsum`, `torch.einsum`, `jnp.einsum`, `opt_einsum` | `$einsum` |
| `np.trace`, `np.outer`, `np.inner` | `$einsum("ii->", A)`, `u @@ v`, `u *@ v` |

```vetra invalid
$fn:"attention_scores"(Tensor[float16:4] Q, Tensor[float16:4] K) -> Tensor[float32:4] {
    # (B, H, S, D) x (B, H, L, D) -> (B, H, S, L); float16 inputs accumulate in float32
    $var: Tensor[float32:4] scores <- $einsum("bhsd,bhld->bhsl", Q, K);
    $ret scores * (1.0 / $std::math::sqrt((float32)Q.shape()[3]));
}

$test: "tensor_shape_diagnostics" {
    $var: Mat[float32] A <- Mat::zeros(2, 3);
    $var: Mat[float32] B <- Mat::zeros(4, 5);
    $match: A.matmul(B) {
        Err(e) => assert_eq(e.code, 9001),       # E9001 ERR_TENSOR_DIM_MISMATCH
        Ok(_)  => $fail("inner dimensions 3 and 4 must not conform"),
    }
    $var: Vec[float32] d <- $diagconv(Vec::ones(3)).diagonal();
    assert_eq(d.len(), 3);
}
```

---

# 16. EXTRAPOLATED POLYNOMIAL, VECTOR, MATRIX & TENSOR OPERATIONS CONVENTIONS

Building upon the basic language operational conventions (directional assignments, cumulative stream operators, number-theoretic operators, and bit/buffer shifts), Vetra extrapolates these primitives end-to-end to polynomials, vectors (`$vec`), matrices (`$mat`), and tensors (`$tensor`) as defined in [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md):

## 16.1. Directional Assignments on Multidimensional Tensors & Slices
- **Coordinate Assignment (`<-` / `->`)**: Assigns individual coordinates, vector elements, or tensor cells.
- **Group Unpacking (`<--` / `-->`)**: Destructures vectors into scalars `(x, y, z) <-- v`, or slices a matrix into row vectors `(r0, r1) <-- M`.
- **Collection of Groups Unpacking (`<---` / `--->`)**: Tensors and matrices unpack into sub-blocks (e.g. block matrices $\begin{bmatrix} A_{11} & A_{12} \ A_{21} & A_{22} \end{bmatrix}$):

```vetra eol
$var: v <- $vec[f64, 3][1.0, 2.0, 3.0]
$var: (x, y, z) <-- v                      # Vector coordinate destructuring

$var: M <- $mat[f64, 2, 2][[1.0, 2.0], [3.0, 4.0]]
$var: (row0, row1) <-- M                   # Matrix row destructuring into $vec

$var: T4 <- $tensor[f32, [2, 2, 4, 4]]::ones()
$var: (batch0, batch1) <-- T4              # Tensor leading axis destructuring
```

## 16.2. Vector Geometric Operations (`$vec`)
- **Dot Product (`*@` / `$dotprod`)**: Computes $\mathbf{u} \cdot \mathbf{v} = \sum_i u_i v_i$ using SIMD FMA reductions.
- **Cross Product (`%*` / `$cross`)**: Evaluates Euclidean 3D cross product $\mathbf{u} \times \mathbf{v} \in \mathbb{R}^3$ or 7D octonionic cross product $\mathbb{R}^7$.
- **Outer Product (`@@` / `$tprod`)**: Forms dyadic rank-2 matrix $\mathbf{u} \otimes \mathbf{v} \in \$mat[T, N, M]$.
- **Vector Geometric Projections**:
  $$\text{proj}_{\mathbf{v}}(\mathbf{u}) = \frac{\mathbf{u} *@ \mathbf{v}}{\mathbf{v} *@ \mathbf{v}} \mathbf{v}, \quad \text{rej}_{\mathbf{v}}(\mathbf{u}) = \mathbf{u} - \text{proj}_{\mathbf{v}}(\mathbf{u})$$
- **Extrapolated Shifts & Rotates on Vectors**:
  - `v <<&s k`: Zero-padded vector shift by $k$ positions.
  - `v <<&r k`: Circular vector roll/rotation by $k$ positions.
- **Extrapolated Prefix Streams on Vectors**:
  - `+++v`: Computes cumulative prefix sum vector.
  - `---v`: Computes cumulative prefix difference vector.

```vetra eol
$var: u <- $vec[f64, 3][1.0, 0.0, 0.0]
$var: v <- $vec[f64, 3][0.0, 1.0, 0.0]
$var: w <- u %* v                          # Cross product yields [0.0, 0.0, 1.0]
$var: M_dyadic <- u @@ v                   # Outer product yields $mat[f64, 3, 3]

$var: v_stream <- $vec[i32, 4][1, 2, 3, 4]
$var: v_scan   <- +++v_stream              # [1, 3, 6, 10]
$var: v_roll   <- v_stream <<&r 1          # [2, 3, 4, 1]
```

## 16.3. Matrix Algebraic Solvers & Functional Calculus (`$mat`)
- **Matrix Product (`@` / `$matmul`)**: Standard row-by-column matrix multiplication with tiling.
- **Frobenius Inner Product (`*@` / `$dotprod`)**: $\langle A, B \rangle_F = \text{Tr}(A^T B)$.
- **Kronecker Product (`@@` / `$tprod`)**: Block tensor matrix expansion $A \otimes B$.
- **Matrix Powers & Exponential**: $A^k$ via repeated squaring (`A ** k`), and matrix exponential `$expm(A)$`.
- **System Solving (`$solve`)**: Direct linear solving $A x = b$ using LU/Cholesky without computing explicit inverse.

```vetra eol
$var: A <- $mat[f64, 3, 3][[4.0, 1.0, 0.0], [1.0, 4.0, 1.0], [0.0, 1.0, 4.0]]
$var: b <- $vec[f64, 3][1.0, 2.0, 3.0]
$var: x <- $solve(A, b)                    # Exact solution vector
$var: exp_A <- $expm(A)                    # Matrix exponential
```

## 16.4. Polynomial Algebraic Operations & Ring Conventions (`$poly`)
- **Cauchy Convolution Multiplication (`*`)**: Discrete convolution of coefficient vectors accelerated via FFT/NTT ($O(N \log N)$).
- **Euclidean Division (`/`, `%`, `divmod`)**: Polynomial quotient $Q(x)$ and remainder $R(x)$ satisfying $P = Q \cdot D + R$.
- **Polynomial Number Theory Primitives (`/*` GCD, `*/` LCM)**:
  - `P /* Q`: Greatest Common Divisor polynomial via Euclidean algorithm.
  - `P */ Q`: Least Common Multiple polynomial via $(P \cdot Q) / (P /* Q)$.
- **Polynomial Calculus**:
  - `$deriv(P)`: Formal derivative $P'(x) = \sum_{k=1}^n k c_k x^{k-1}$.
  - `$integ(P, const)`: Formal integral $\int P(x) dx = C + \sum_{k=0}^n \frac{c_k}{k+1} x^{k+1}$.
- **Root Solving via Companion Matrix Eigensolvers**:
  - `$roots(P)`: Evaluates eigenvalues of the Frobenius companion matrix `$companion(P)` via `$eigval`.
- **Matrix Functional Calculus ($P(A)$)**:
  - Evaluates polynomial directly on a square matrix $A \in \$mat$: $P(A) = \sum_{k=0}^n c_k A^k$.
  - Characteristic polynomial `$charpoly(A) = \det(\lambda I - A)` satisfies the Cayley-Hamilton theorem: `charpoly(A) == 0`.

```vetra eol
$var: p1 <- $poly[f64][2.0, -3.0, 1.0]     # x^2 - 3x + 2
$var: p2 <- $poly[f64][-1.0, 1.0]          # x - 1

# Polynomial Division & Number Theory
$var: (q, r) <- $poly::divmod(p1, p2)      # q = x - 2, r = 0
$var: p_gcd  <- p1 /* p2                   # GCD: x - 1
$var: p_lcm  <- p1 */ p2                   # LCM: x^2 - 3x + 2

# Roots & Calculus
$var: rts   <- $roots(p1)                  # [1.0, 2.0]
$var: dp    <- $deriv(p1)                  # 2x - 3
$var: int_p <- $integ(p1, const: 0.0)      # 2x - 1.5x^2 + 0.3333x^3

# Matrix Polynomial Evaluation & Cayley-Hamilton Verification
$var: M2 <- $mat[f64, 2, 2][[3.0, 1.0], [0.0, 2.0]]
$var: p_M2 <- p1(M2)                       # Evaluates P(M2) -> $mat[f64, 2, 2]
$var: char_M2 <- $charpoly(M2)             # Characteristic polynomial
$var: ch_zero <- char_M2(M2)               # Yields zero matrix: [[0.0, 0.0], [0.0, 0.0]]
```

---

## 16.5 Complexity, Numerics & Error Rules for Algebraic Operations

| Operation | Complexity | Numerics / determinism | Error |
| :--- | :--- | :--- | :--- |
| `u *@ v` | $O(n)$, SIMD FMA with pairwise partial sums | float: fixed tree, error $O(\log n)$ ulp | `E9101` on mismatched lengths |
| `u %* v` (cross) | $O(1)$ | exact for integers | `E9109` `ERR_CROSS_PROD_INVALID_DIM` outside $\mathbb{R}^3$/$\mathbb{R}^7$ |
| `A @ B` | $O(M K N)$ tiled | accumulation dtype per Section 15.8 | `E9102` `ERR_MAT_NON_CONFORMABLE` |
| `$solve(A, b)` | $O(n^3)$ LU with partial pivoting (Cholesky if `A` is flagged SPD) | backward stable; condition number available as `$cond(A)` | `E9103` non-square, `E9104` `ERR_MAT_SINGULAR`, `E9105` not positive definite (Cholesky) |
| `$expm(A)` | $O(n^3)$ scaling-and-squaring with Padé(13) | relative error $\le 10^{-15}$ for `float64` | `E9103` |
| `$roots(P)` | $O(d^3)$ companion-matrix eigenvalues | roots returned as `cmplx` when non-real | `E9108` for the zero polynomial |
| `P * Q` | $O(d_P d_Q)$ below 64 coefficients, $O((d_P + d_Q) \log (d_P + d_Q))$ FFT/NTT above | integer polynomials use exact NTT (no rounding); float polynomials FFT with error bound documented per size | none |
| `divmod(P, D)` | $O(d_P d_D)$ | exact over fields; over rings requires a monic divisor | `E9108` `ERR_POLY_ZERO_DIVISOR` |

All of these are `ASYNC` when targeted at an accelerator stream and pure inline otherwise (same rule as Section 15.8). Migration: NumPy `np.cross`, `np.linalg.solve`, `scipy.linalg.expm`, `np.roots`, `np.polymul`, `np.polydiv`, `np.polyder`, `np.polyint`, `numpy.polynomial.Polynomial`, SymPy `Poly.gcd/lcm`, Eigen `Matrix::lu().solve`, Boost `polynomial`.

---

# 17. OPERATION SEMANTICS, SAFETY, CROSS-LANGUAGE COMPARISON & TESTING

## 17.1 Cross-Language Arithmetic, Overflow & Barrier Comparison

| Operation / Concept | Vetra | C (C23) | C++ (C++23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Signed integer overflow | Traps in `$dev`; wraps in `$release` (`checked_*`/`saturating_*` explicit) | Undefined Behavior (UB) | Undefined Behavior (UB) | Arbitrary-precision (no overflow) | Panics in debug; wraps in release | Two's-complement wrap (`Math.*Exact` throws) |
| Floor division (`//`) | Floors toward $-\infty$ | `/` truncates toward $0$ | `/` truncates toward $0$ | `//` floors toward $-\infty$ | `/` truncates (`div_euclid` explicit) | `/` truncates (`Math.floorDiv`) |
| Remainder sign (`%`) | follows the divisor (floored) | follows the dividend | follows the dividend | follows the divisor | follows the dividend (`rem_euclid` explicit) | follows the dividend (`Math.floorMod` explicit) |
| Exponent operator | `**` (right associative) | `pow()` (library) | `std::pow` | `**` | `.pow()` / `.powf()` | `Math.pow` |
| GCD / LCM | `/*` / `*/` operators | none | `std::gcd` / `std::lcm` | `math.gcd` / `math.lcm` | `num_integer::gcd` | `BigInteger.gcd` |
| Cache / NT store ops | `prefetch`, `clflush`, `clwb`, `stream_store`, `cohere` | `_mm_prefetch`, `_mm_clflush` | intrinsics | N/A | `core::arch` intrinsics | `VarHandle` fences |
| GPU barrier / fence | Warp / block / cluster / device barriers | CUDA `__syncthreads()` | SYCL / CUDA | CuPy / Triton | `cuda_std` | TornadoVM |
| Bitwise shift | `<&s` / `>&s` (scalar), `<<&s` / `>>&s` (buffer elements) | `<<` / `>>` | `<<` / `>>` | `<<` / `>>` | `<<` / `>>` | `<<` / `>>` / `>>>` |
| Matrix multiply | `@` / `$matmul` | `cblas_*gemm` | Eigen `*` | `@` (`__matmul__`) | `ndarray::dot` / `nalgebra *` | EJML / ND4J |
| Pipeline / forward | `\|>`, `>>\|` | none | `std::views` pipe `\|` | none (`functools` composition) | iterator chains | `Stream` chains |

## 17.2 Safety, Edge Cases & Performance Notes
1. **Overflow & `INT_MIN // -1`**: Under `$overflow_checks: true` (`$dev`), integer overflow and `INT_MIN // -1` (or `INT_MIN % -1`) trap with `$panic`; use `checked_*`, `saturating_*`, or `wrapping_*` methods for explicit behavior across all profiles.
2. **Cache-Line Operations**: `clflush` invalidates and writes back (evicts); `clwb` writes back while retaining the line in cache (preferred for persistent CXL/PMEM); `clinv` discards dirty data and requires privileged/unsafe context.
3. **Heterogeneous `cohere`**: Host-to-device and device-to-device `cohere` operations are asynchronous on accelerator streams unless followed by an explicit stream barrier.
4. **DMA Alignment**: `dma_copy` requires 64-byte or 4 KiB page alignment on `$tier1_vram` / `$tier2_dram` buffers for zero-copy PCIe/NVLink/CXL transfers.
5. **Operator confusion hazards**: `<<`/`>>` are *comparisons* (multi-scale), `/*` and `*/` are *number-theory operators*, `//` is *floor division*; none can start a comment (`#` and `/? ... ?/` do). Code ported from C/Java must translate shifts to `<&s`/`>&s` (scalar) or `<<&s`/`>>&s` (buffer).
6. **Floating-point equality**: `==` is tolerance-based and non-transitive; use `===` or `<=>` for map keys, sorting and deduplication (normative rules in `constants,notations-and-operators.md` §3.3).
7. **Evaluation-order determinism**: operands are evaluated left to right; `&&`/`||` short-circuit; `^^` and bitwise forms evaluate both sides; function arguments are evaluated left to right before the call.
8. **Parallel scans & reductions**: float results of `+++`, `---` and `.sum()` on `SIME` are reproducible for a fixed target and vector width; enabling `$fast_math` removes that guarantee.

## 17.3 Testing & Cross-Links
- **Testing**: Test `checked_*`/`saturating_*`/`wrapping_*` under both `$dev` and `$release`, `//` vs `/` on negative operands (`-7 // 2 == -4`), `%` sign cases, `gcd`/`lcm` zero and negative operands, prefix scans on empty/one-element inputs, `cohere` round-trips between CPU and GPU/MPU, `MISE` majority with injected single-stream faults, `$tc` watermark hysteresis, and tensor shape-diagnostic fixtures for every code in Section 15.8.
- **Cross-Links**:
  - Precedence & operator matrix: [`constants,notations-and-operators.md`](constants,notations-and-operators.md)
  - Control flow & branching: [`conditional,control-and-loops.md`](conditional,control-and-loops.md)
  - Scalar/register/buffer/container types: [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md)
  - Strings and formatting operators: [`strings-and-encoding.md`](strings-and-encoding.md)
  - Memory ops & casting stdlib: [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md)
  - Tensor engine: [`tensor-engine.md`](../engines/tensor-engine.md); execution engine and `$tc`: [`execution-engine.md`](../engines/execution-engine.md)
  - Error registry (`E5000`-range, `E6001`, `E9001`–`E9109`): [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
