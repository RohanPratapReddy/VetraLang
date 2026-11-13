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
$fn:"worker_step"(Packet p) -> void { $ret process(p); }
```

---

# 9. COMMENTS, DOCSTRINGS, OPTIONAL SEMICOLON, END-OF-LINE (`EOL`) STATEMENT SEGMENTATION & BEST PRACTICE CONVENTION

## 9.1 Comments (Normative Lexical Rules)

Vetra has exactly two comment forms. Both are removed by the lexer and behave as whitespace; neither is ever visible to the parser.

| Form | Syntax | Spans lines | Nesting | Notes |
| :--- | :--- | :-: | :-: | :--- |
| **Line comment** | `# text` | No (ends at the next `\n` / `\r\n`) | N/A | Starts at any `#` outside a string/char literal and outside the raw-identifier prefix `r#` (`r#type`). |
| **Block comment** | `/? text ?/` | Yes | **Not nested** | Starts at `/?`, ends at the **first** following `?/`. A `/?` inside a block comment is plain comment text. |

Related tokens that are **not** comments: `//` is *only* floor division (and `//=` its compound assignment); `/*` and `*/` are *only* the GCF and LCM operators; `?` is the error-propagation postfix operator. C/Java/Rust-style `//` and `/* ... */` comments do not exist in Vetra.

```vetra
# Single-line comment (whole line)
$var: i32 total <- 10;       # trailing single-line comment

/? A block comment
   may span many lines.
   A second /? inside is just text (block comments do not nest). ?/

$var: i32 g <- 12 /* 18;    /? GCF of 12 and 18 -> 6 ?/
$var: i32 q <- 17 // 5;     # floor division -> 3
```

**Lexer rules (maximal munch)**
1. Outside string/char literals and comments, the two-character sequence `/?` **always** starts a block comment (maximal munch gives `/?` priority over `/` followed by `?`). There is no context in which `/?` lexes as "divide, then propagate".
2. Inside a block comment the lexer searches only for `?/`; strings, `#`, `/?`, `/*`, `//` and quotes inside the comment have no effect. Inside a line comment, `/?` and `?/` have no effect.
3. A `#` or `/?` inside a string literal (`"..."`, `'...'`, `f"..."`, raw strings, `'''...'''` / `"""..."""` strings) is string content, never a comment start.
4. `?/` outside a block comment is **not** a token: it lexes as `?` followed by `/` (so `parse(x)?/2` is "propagate the error, then divide by 2").
5. An unterminated block comment (end of file reached before `?/`) is a fatal lexical error **`E0812`** (`E_UNTERMINATED_BLOCK_COMMENT`) reported at the opening `/?` position.
6. Block-comment text is not scanned for `$`-directives. To disable code that itself contains `?/` (for example `a?/b`), use `#` on each line or insert a space (`a? /b`), otherwise the comment ends early.

**Disambiguation of `/` with `?` and comments**

| Source | Lexes as | Why |
| :--- | :--- | :--- |
| `a /? x ?/ b` | `a`, comment, `b` | `/?` starts a block comment |
| `a / ?x` | `a`, `/`, `?`, `x` | the space breaks the `/?` pair; any further legality of `?x` is decided by the parser, not the lexer |
| `r?/2` | `r`, `?`, `/`, `2` | `?/` is not a token outside a comment |
| `r? / 2` | `r`, `?`, `/`, `2` | same, written with spaces (recommended for readability) |
| `a /? b` | `a`, comment start | write `a / b?` or `a / (b?)` instead |
| `a // b` | `a`, `//`, `b` | floor division, never a comment |
| `a /* b` | `a`, `/*`, `b` | GCF operator |
| `a */ b` | `a`, `*/`, `b` | LCM operator (outside a block comment `*/` is never a closer) |

**EOL interaction (see 9.3):** a line comment is stripped before the EOL continuation test; a block comment that contains at least one line break counts as one line break for the EOL rule, and a block comment without a line break counts as a single space. The operator and precedence tables are unaffected: `/?` and `?/` are never operators.

## 9.2 Docstrings (`'''...'''` / `"""..."""`)

A docstring is a triple-quoted string literal that is the **first statement** of a module, `$fn`, `$mtd`, `$cls`, `$struct`, `$trait`, `$enum` or `$stmac` body (only comments and blank lines may precede it). Python-style `'''...'''` and `"""..."""` are equivalent; the closing delimiter must match the opening one.

```vetra
$fn:"mean"([f64] xs) -> Result[f64, MathError] {
    '''
    Arithmetic mean of `xs`.

        Returns `MathError::Empty` when `xs` has no elements.
    '''
    $ret Ok(sum(xs) / xs.len());
}
```

| Aspect | Rule |
| :--- | :--- |
| Position | First statement of the body. The same literal elsewhere is an ordinary multi-line string expression statement (not documentation). |
| Attachment | Stored as the compile-time attribute **`$doc`** of the enclosing item (`$doc` is a read-only `str`). |
| Reflection | Readable through `$std::reflect` (`item.$doc`) and at `$comptime`. |
| Normalisation | `inspect.cleandoc`-style: the first line is trimmed of leading blanks; for the remaining lines the smallest common indentation (ignoring blank lines) is removed; leading and trailing blank lines are dropped; tabs expand to 8 columns before measuring. |
| Raw / escapes | Escape sequences are processed as in any non-raw string; an `r` prefix (`r'''...'''`) disables escape processing. Normalisation applies in both cases. |
| Build profiles | Retained in `$dev` / `$test`; **stripped** from the binary in `$release` unless `$keep_docs: true` (see [`directives-and-build-profiles.md`](directives-and-build-profiles.md)). Stripping removes only the stored string; `$doc` stays available at compile time. |
| Interpolation | Docstrings are never `f`-strings; an `f`-prefixed first-statement literal is an ordinary string, not a docstring. |
| Comments | `#` and `/? ... ?/` inside a docstring are text. The terminator cannot appear inside it unescaped. An unterminated triple-quoted literal is `E0813` (`E_UNTERMINATED_TRIPLE_QUOTE`). |

A **plain multi-line string** is any other triple-quoted literal (assigned, passed, returned, or not in first-statement position): it is an ordinary `str` value, is not attached to `$doc`, is never stripped, and keeps its whitespace exactly (no `cleandoc` normalisation).

## 9.3 Optional Semicolon, EOL Segmentation & Best Practice

Across Vetra's **Compiler** ([compilation-engine.md](../engines/compilation-engine.md)), **Interpreter/JIT** ([interpreter-engine.md](../engines/interpreter-engine.md)), and **Debugger** ([debug-engine.md](../engines/debug-engine.md)), **semicolons (`;`) are optional at line endings**:

1. **Deterministic End-of-Line (`EOL`) Segment Rule**: Whenever a line ends (`\n` / `\r\n`), all grouping delimiters `( )`, `[ ]`, `{ }` are balanced (`depth == 0`), and the final non-comment token on that line (line comments `#` and block comments `/? ... ?/` are removed first; a block comment spanning a line break counts as a line break) is NOT an explicit continuation/infix operator (`+`, `-`, `*`, `/`, `<-`, `->`, `<--`, `-->`, `|>`, `||>`, `&&`, `||`, `.`, `::`, `,`, `\`), the lexer emits a virtual statement terminator **`$TOK_SEMI`** automatically—treating the next non-empty line as the next independent statement or segment.
2. **Multi-Line Span Continuation**: Parenthesized conditions, slice/index chains, argument lists, and lines trailing with a binary/pipeline operator continue cleanly onto subsequent lines without emitting a premature `$TOK_SEMI`.
3. **Single-Line Multiple Statements**: Explicit `;` remains required when packing two or more statements onto the same physical line (`$var: i32 a <- 1; $var: i32 b <- 2;`).
4. **Best-Practice Style Law**: Although omitting trailing `;` is 100% valid everywhere (compiler, REPL/interpreter, and debugger), **ending every standalone statement with an explicit semicolon (`;`) remains Vetra's strongly recommended Best Practice** for unambiguous visual diffs, strict industrial lint profiles (`--pedantic-semi` / `$pedantic_semi: true`), and polyglot C/Rust readability.

```vetra
# Valid in Compiler, Interpreter & Debugger (EOL acts as implicit statement boundary):
$fn:"compute_sum"(i32 x, i32 y) -> i32 {
    $var: i32 total <- x +
                       y        # Continues across newline due to trailing `+`, terminates cleanly at EOL
    $ret total                   # Optional semicolon omitted cleanly
}

# Best Practice (explicit trailing semicolons recommended across all production code):
$fn:"compute_sum_recommended"(i32 x, i32 y) -> i32 {
    $var: i32 total <- x + y;
    $ret total;
}
```

---

# 10. STANDARD INPUT/OUTPUT, `printf`/`scanf`, `print`/`input` & STREAM FLUSH CONVENTIONS

Vetra standardizes **first-class dual-idiomatic console and formatted I/O** directly into the `$default` prelude ([`std-io-library.md`](../std/core/std-io-library.md), [`std-streams-library.md`](../std/core/std-streams-library.md), [`std-clib-library.md`](../std/core/std-clib-library.md), [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md)), supporting both **Python-ergonomic** (`print`, `println`, `eprint`, `eprintln`, `input`, `read_password`, `flush`, `flush_all`, `stdin`/`stdout`/`stderr`) and **C/POSIX `<cstdio>`-ergonomic** (`printf`, `fprintf`, `sprintf`, `snprintf`, `dprintf`, `v*printf`, `scanf`, `fscanf`, `sscanf`, `v*scanf`, `getchar`, `putchar`, `puts`, `fputs`, `fgets`, `getline`, `getdelim`, `ungetc`, `fflush`, `perror`, `setvbuf`) idioms—alongside unshadowable **`$`-prefixed intrinsic forms** (`$print`, `$println`, `$input`, `$printf`, `$scanf`, `$flush`, `$fflush`, `$stdin`, `$stdout`, `$stderr`).

## 1. Python-Ergonomic Builtins (`print`, `println`, `input`, `flush`)

| Convention / Function | Canonical Signature & Semantics | Python Parity Notes |
| :--- | :--- | :--- |
| **`print(...)`** / **`$print(...)`** | `print(string fmt <- "", ...any args, string sep <- " ", string end <- "", &mut Writer file <- &mut stdout, bool flush <- false) -> void` | Positional brace (`{}` / `{name}`) or variadic args joined by `sep`; default `end <- ""` preserves Rust/Vetra inline prompting, while `end <- "\n"` matches Python `print()`. |
| **`println(...)`** / **`$println(...)`** | `println(string fmt <- "", ...any args, string sep <- " ", string end <- "\n", &mut Writer file <- &mut stdout, bool flush <- false) -> void` | Always terminates with `end` (default `"\n"`). |
| **`eprint(...)`** / **`eprintln(...)`** | Same parameters, defaulting `file <- &mut stderr` | Writes unbuffered diagnostics directly to `stderr`. |
| **`input(...)`** / **`$input(...)`** | `input(Option[string] prompt <- None, bool strip_newline <- true) -> Result[string, IoError]` | Writes optional `prompt` (if present), **automatically flushes `stdout`** before blocking on `stdin`, reads UTF-8 line, and strips trailing `\r\n` / `\n`. |
| **`read_password(...)`** | `read_password(string prompt <- "Password: ") -> Result[$tier1_secure_sram[string], IoError]` | Python `getpass.getpass()` parity: disables terminal echo (`ECHO=off`), reads secret into `$vmem.$tier1_secure_sram`, and restores TTY flags atomically. |
| **`flush()`** / **`$flush()`** | `flush() -> Result[void, IoError]`; `flush_stream(&mut Writer s)`; `flush_all()` | Forces immediate OS writeback of staged stream buffers (`_IOLBF` / `_IOFBF` -> kernel `write()`). |

## 2. C-Ergonomic Formatted I/O (`printf`, `scanf`, `fflush`, Char/Line)

- **Formatted Output Family**: `printf`, `fprintf`, `sprintf`, `snprintf`, `asprintf`, `dprintf`, `vprintf`, `vfprintf`, `vsprintf`, `vsnprintf` (plus raw FFI `c_*` counterparts in `$std::clib::stdio`).
- **Formatted Input Family**: `scanf`, `fscanf`, `sscanf`, `vscanf`, `vfscanf`, `vsscanf` returning `Result[u32, ScanError]` (the exact matched/assigned field count or structured `ScanError { kind, items_matched, byte_offset, message }`).
- **Unformatted Character, Line & Pushback Family**: `getchar`, `putchar`, `puts`, `fputs`, `fgets`, `gets_s` (bounds-checked replacement for unsafe C `gets`), `ungetc_byte`, `getline`, `getdelim`, `perror`, `set_buffer_mode` / `c_setvbuf`.
- **Compile-Time Format & Bounds Safety**: Format literals in `printf` / `scanf` / `print` / `println` are statically checked against argument arity and types at compile time. In Vetra, `%n` write-back counters are disallowed on non-literal format strings (and require explicit `@unsafe_allow_pct_n` on verified fixed literals) to eliminate format-string memory-corruption vulnerabilities.

| Format Specifier | Output (`printf` / `{}`) Role | Input (`scanf`) Target Type | Length / Modifiers |
| :--- | :--- | :--- | :--- |
| **`%d` / `%i`** (`{}` / `\d`) | Signed decimal integer (`i32` / `i64`) | `&mut i32` / `&mut i64` / `&mut i16` / `&mut i8` | `hh`, `h`, `l`, `ll`, `z`, `t`, `j` |
| **`%u`, `%o`, `%x`, `%X`** (`\u`) | Unsigned decimal, octal, hex (`u32` / `u64`) | `&mut u32` / `&mut u64` | `hh`, `h`, `l`, `ll`, `z`, `j` |
| **`%f`, `%F`, `%e`, `%E`, `%g`, `%G`, `%a`** (`\f`) | IEEE-754 decimal, scientific, shortest, hex-float | `&mut f32` / `&mut f64` | Optional precision `.p`, width `w`, `l`/`L` |
| **`%c`** (`\c`) / **`%s`** (`\s`) | Scalar character / UTF-8 string slice | `&mut char8`/`&mut char32` / `&mut string` or `&mut $buf[u8]` | **Best Practice**: always bound buffer scans (`%63s`) or scan directly into `&mut string`. |
| **`%p`** / **`%[...]`** / **`%[^...]`** | Pointer address hex (`*void`) / Scanset match | `&mut usize` / `&mut string` | `%*` suppresses assignment (reads & discards token). |
| **`%%`** | Literal `%` character | Matches literal `%` in input stream | — |

## 3. Buffering Tiers, Auto-Tie (`stdin -> stdout`) & Optional-Semicolon Rules

1. **Default Stream Buffering Modes**:
   - `stdin`: Line-buffered on interactive TTYs, automatically **tied to `stdout`** (`tie_stdin_to_stdout <- true`) so calling `input()`, `scanf()`, `read_line()`, `getchar()`, or `cin >> x` automatically invokes `flush(&mut stdout)` before blocking for keyboard input.
   - `stdout`: **`BufferMode::LineBuffered` (`_IOLBF`)** when attached to an interactive TTY (`is_tty(1) == true`); **`BufferMode::BlockBuffered(65536)` (`_IOFBF`)** when piped/redirected to a file.
   - `stderr`: **`BufferMode::Unbuffered` (`_IONBF`)** — every `eprint`, `eprintln`, `fprintf(&mut stderr, ...)`, or `perror()` flushes immediately without staging delay.
2. **Deterministic Flush Triggers**: Explicit `flush()`, `fflush(null)`, `print(..., flush <- true)`, `cout << endl`, buffer capacity saturation, `stdin` tied input call, clean return from `main()`, and panic/trap emergency unwind flush.
3. **Optional Semicolon Compatibility**: Console and formatted I/O calls (`print(...)`, `printf(...)`, `scanf(...)`, `input(...)`, `flush()`) follow the standard `EOL` segmentation rule (§9)—valid with or without trailing `;` in Compiler, Interpreter/REPL, and Debugger, with trailing `;` strongly recommended as Best Practice.

```vetra
# Python-idiomatic & C-idiomatic I/O unified seamlessly with best-practice semicolons:
$fn:"interactive_io_demo"() -> Result[void, IoError] {
    $var: string user <- input(Some("Operator ID: "))?;              # Prompts + auto-flushes stdout + reads line
    print("Connecting", user, sep <- ":", end <- " ... ", flush <- true);

    $var: i32 port <- 0;
    $var: f64 gain <- 0.0;
    printf("Enter port & gain: ");
    fflush(null);                                                     # Explicit flush before C-style scanf
    $var: u32 matched <- scanf("%d %lf", &mut port, &mut gain)?;
    println(" -> OK (matched={}, port={}, gain={:.2f})", matched, port, gain);
    $ret Ok(());
}
```

---

# 11. TENSOR, MATRIX & EINSTEIN LINEAR ALGEBRA OPERATORS

Vetra provides dedicated mathematical operators and keywords for multidimensional array and tensor computation, executed natively through the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

| Operator / Keyword | Name | Mathematical Semantics | Supported Types & Dimension Rules |
| :--- | :--- | :--- | :--- |
| **`@`** or **`$matmul`** | Matrix Multiplication | $\mathbf{C} = \mathbf{A} @ \mathbf{B}$ | 2D matrices $(M \times K) @ (K \times N) \to (M \times N)$; $N$-D tensors evaluate batched GEMM on trailing 2 dimensions $(..., M, K) @ (..., K, N) \to (..., M, N)$. |
| **`@*`** or **`*`** or **`$elemul`** | Elementwise Multiplication | $\mathbf{C}_{i...j} = \mathbf{A}_{i...j} \cdot \mathbf{B}_{i...j}$ | Multi-dimensional arrays/tensors with standard NumPy-style leading/singleton dimension broadcasting. |
| **`@@`** or **`$tprod`** or **`$tensorproduct`** | Tensor Product | $\mathbf{C} = \mathbf{A} \otimes \mathbf{B}$ | Kronecker product / outer tensor product; rank expands to $\operatorname{rank}(A) + \operatorname{rank}(B)$. |
| **`*@`** or **`$dotprod`** or **`$dotproduct`** | Dot Product / Inner Product | $\langle \mathbf{A}, \mathbf{B} \rangle = \sum A_{i...} B_{i...}$ | 1D vector dot product $\mathbf{u} \cdot \mathbf{v}$; 2D Frobenius inner product $\operatorname{Tr}(\mathbf{A}^T \mathbf{B})$; or total contraction over paired axes. |
| **`$eigval`** | Eigenvalue Solver | $\det(\mathbf{A} - \lambda \mathbf{I}) = 0$ | Evaluates eigenvalues $\mathbf{\lambda}$ of square 2D matrices or batched square trailing matrices. |
| **`$eigvec`** | Eigenvector Solver | $\mathbf{A} \mathbf{v}_i = \lambda_i \mathbf{v}_i$ | Evaluates modal matrix of eigenvectors $\mathbf{V}$ corresponding to eigenvalues of square matrices. |
| **`$diagconv`** | Virtual Diagonal Conversion | $\text{diag}(X)$ | Converts an $n$-D tensor to an $(n+k)$-D diagonal tensor **without increasing physical memory size** ($\Delta \text{Bytes} = 0$) via backend virtual strided views. |
| **`$einsum`** | Einstein Summation | $\mathbf{Y} = \sum_{\dots} \prod \mathbf{X}_k$ | Equation string parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md), compiled into optimal contraction trees and executed via fused micro-kernels. |

```vetra
# Matrix, elementwise, tensor product, and dot product operations
$var: Mat[float32] C <- A @ B;                     # Matrix multiplication
$var: Tensor[float32:3] Y <- $matmul(X, W);        # Batched matmul on trailing 2 dims
$var: Tensor[float32:2] H <- A @* B;               # Elementwise Hadamard product
$var: Tensor[float32:4] K <- A @@ B;               # Tensor / Kronecker product
$var: float32 d <- u *@ v;                         # Vector dot product
$var: float32 frob <- A *@ B;                      # Matrix Frobenius inner product

# Eigensolvers & Virtual Zero-Memory Diagonal Conversion
$var: Vec[float32] lams <- $eigval(A);             # Eigenvalues
$var: Mat[float32] vecs <- $eigvec(A);             # Eigenvectors
$var: Tensor[float32:2] D <- $diagconv(u);         # (N) -> (N, N) diagonal with ZERO physical memory growth!

# Einstein summation convention via Regex Parser Engine
$var: Tensor[float32:3] batched <- $einsum("bij,bjk->bik", A, B);
$var: Tensor[float32:2] outer   <- $einsum("i,j->ij", u, v);
$var: float32 trace             <- $einsum("ii->", A);
```





---

# 12. FIRST-CLASS ALGEBRAIC CONTAINERS (`$vec`, `$mat`, `$tensor`, `$poly`) & POLYNOMIAL CONVENTIONS

In addition to scalar arithmetic and matrix operators, Vetra defines native mathematical container types and polynomial algebra notations ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

| Container / Operator | Type Signature / Notation | Description & Algebraic Properties |
| :--- | :--- | :--- |
| **`$vec`** | `$vec<T, N>` (static) / `$vec<T>` (dynamic) | Rank-1 algebraic vector with 64-byte SIMD alignment; supports dot `*@`, cross `%*`, Hadamard `@*`, dyadic outer `@@`, norms, and prefix scans `+++`. |
| **`$mat`** | `$mat<T, R, C>` (static) / `$mat<T>` (dynamic) | Rank-2 algebraic matrix with strided layout; supports matrix multiply `@`, Hadamard `@*`, Frobenius inner `*@`, Kronecker `@@`, matrix power `**`, and eigensolvers `$eigval`/`$eigvec`. |
| **`$tensor`** | `$tensor<T, [Dims...]>` / `$tensor<T, Rank>` | Rank-$N$ tensor; supports multi-axis broadcasting `@*`, batch `@`, contraction `*@`, zero-memory diagonal view `$diagconv`, and Einstein summation `$einsum`. |
| **`$poly`** | `$poly<T, Deg>` / `$poly<T>` | Polynomial container represented over coefficient vector `$vec<T, Deg+1>`; supports Cauchy convolution `*`, Euclidean `divmod` (`/`, `%`), GCD `/*`, LCM `*/`, and calculus `$deriv`/`$integ`. |
| **`%*`** or **`$cross`** | Vector Cross Product | $\mathbf{u} 	imes \mathbf{v} \in \mathbb{R}^3$ (or 7D octonionic cross product $\mathbb{R}^7$). |
| **`/*`** (Polynomial) | Polynomial GCD | Greatest Common Divisor polynomial $P /* Q$ via Euclidean polynomial division algorithm. |
| **`*/`** (Polynomial) | Polynomial LCM | Least Common Multiple polynomial $P */ Q = (P \cdot Q) / (P /* Q)$. |
| **`$deriv`** / **`$integ`** | Formal Polynomial Calculus | Formal derivative $P'(x)$ and antiderivative $\int P(x) dx$ computed purely in coefficient space. |
| **`$roots`** | Polynomial Root Solver | Solves roots of $P(x)$ via companion matrix eigenvalues: `$eigval($companion(P))`. |
| **`P(A)`** | Matrix Polynomial Evaluation | Direct evaluation of polynomial on square matrix $A \in \$mat$ via Horner or Paterson-Stockmeyer algorithms. |

```vetra
# Vector cross product and dyadic outer product
$var: u <- $vec<f64, 3>[1.0, 0.0, 0.0]
$var: v <- $vec<f64, 3>[0.0, 1.0, 0.0]
$var: w_cross <- u %* v                            # [0.0, 0.0, 1.0]
$var: M_dyadic <- u @@ v                           # $mat<f64, 3, 3>

# Polynomial Cauchy product, GCD, and formal calculus
$var: p1 <- $poly<f64>[2.0, -3.0, 1.0]             # x^2 - 3x + 2 = (x-1)(x-2)
$var: p2 <- $poly<f64>[-1.0, 1.0]                  # x - 1
$var: p_gcd <- p1 /* p2                            # GCD yields x - 1
$var: p_lcm <- p1 */ p2                            # LCM yields x^2 - 3x + 2
$var: dp <- $deriv(p1)                             # 2x - 3
$var: rts <- $roots(p1)                            # [1.0, 2.0]

# Matrix functional calculus: P(A) on square matrix
$var: A <- $mat<f64, 2, 2>[[1.0, 2.0], [3.0, 4.0]]
$var: poly_on_mat <- p1(A)                         # Evaluates A^2 - 3A + 2I -> $mat<f64, 2, 2>
```


---

# 13. STRICT NON-IDENTITY (`!==`), INCLUSIVE RANGES (`..=`), THREE-WAY COMPARISON (`<=>`) & COMPOUND-ASSIGNMENT MATRIX (`GAP-CONV-10`)

## 1. Strict Non-Identity (`!==`)
- **`!==`** is the exact logical complement of **`===`** (`a !== b` $\equiv$ `!(a === b)`), distinct from approximate inequality `!=` (`!(a == b)`):
  - **Bitwise exactness**: Returns `true` if `a` and `b` differ in any bit of their representation (including sign bit `-0.0 !== +0.0` or distinct `NaN` payloads), and `false` if and only if every bit matches.
  - **Floating-point `NaN` rule**: Two canonical quiet `NaN` values with identical bit patterns yield `NaN !== NaN` $\to$ `false` (whereas `NaN != NaN` yields `true` because `NaN == NaN` is `false`).
  - **Type rule**: Both operands must share an identical or comparable representation; mismatched incompatible types trigger `E1000`-range compile-time type error.

## 2. Inclusive & Half-Open Range Operators (`..`, `..=`)
Vetra provides two range-construction operators usable in `for` loops, slice indexing, `match` / `switch` case patterns, and `$std::core::Range` / `RangeInclusive` values:

| Operator | Syntax | Mathematical Interval | Type Produced | Empty Condition |
| :--- | :--- | :--- | :--- | :--- |
| **`..`** | `a..b` | $[a, b)$ (half-open, excludes `b`) | `Range[T]` | `a >= b` |
| **`..=`** | `a..=b` | $[a, b]$ (inclusive, includes `b`) | `RangeInclusive[T]` | `a > b` |
| **`..=`** (prefix) | `..=b` | $(-\infty, b]$ (inclusive upper bound) | `RangeToInclusive[T]` | Never (bounded at `T::MIN`) |

- **Formal Rules**:
  1. `a` and `b` must share an ordered integer or character type (`Ord` / `Step`); floating-point ranges in `for` loops are rejected (`E1000`-range) unless stepped explicitly via `$std::iter::linspace`.
  2. In slice indexing `buf[i..=j]`, if `j >= buf.len()` or `i > j + 1`, runtime bounds checking traps with an out-of-bounds panic (`E5000`-range / `IndexOutOfBounds`).
  3. In `match` / `switch` patterns, `0..=255` includes `255` and satisfies exhaustiveness checks for `uint8`.

## 3. Three-Way Comparison (`<=>`)
- **`<=>`** (spaceship operator) performs a single-pass three-way comparison between two operands of compatible ordered type `T`:
  - Returns `$std::core::Ordering` (`Ordering::Less` $= -1$, `Ordering::Equal` $= 0$, `Ordering::Greater` $= +1$) for total-ordered types (`$trait: Ord`).
  - For IEEE-754 floating-point types (`float16`..`float128`), `a <=> b` returns `Option[Ordering]` (`None` when either operand is `NaN`), or raises `E1000`-range if used where total `Ordering` is required without unwrapping.
  - **Exactness**: `<=>` uses exact value comparison (not epsilon-approximate `==`), except `-0.0 <=> +0.0` evaluates to `Ordering::Equal` per IEEE-754 total/partial order conventions (use `===` / `!==` to distinguish `-0.0` from `+0.0`).

## 4. Full Compound-Assignment Operator Matrix
Every binary arithmetic, scalar/buffer bitwise-shift, and tensor/algebraic operator has a corresponding compound-assignment form `lhs <op>= rhs`:

| Category | Compound Operators | Desugaring / Semantics | Constraints & Diagnostics |
| :--- | :--- | :--- | :--- |
| **Arithmetic** | `+=`, `-=`, `*=`, `/=`, `//=`, `%=`, `**=` | `lhs = lhs <op> rhs` (with single LHS evaluation) | Integer `/=`, `//=`, `%=` by `0` traps; overflow obeys `$overflow_checks` |
| **Bitwise Logic** | `&=`, `\|=`, `^=` | `lhs = lhs <bitop> rhs` | Integral, `bool`, or `$set` operands only (`E1000`-range otherwise) |
| **Scalar Shift & Rotate** | `<&s=`, `>&s=`, `<&r=`, `>&r=` | `lhs = lhs <shift_op> rhs` | Shift count $\ge$ bit-width masks/traps per profile |
| **Buffer Shift & Rotate** | `<<&s=`, `>>&s=`, `<<&r=`, `>>&r=` | In-place `$buf` / `$arr` element shift/rotate | Requires `$mut` buffer in `$vmem` (`E2000`-range if borrowed) |
| **Tensor / Matrix** | `@=`, `@*=`, `@@=` | In-place matmul (`@`), Hadamard (`@*`), Kronecker (`@@`) | `@=` requires conformable square/compatible shape (`E9001`/`E9102`) |

- **Formal Rules**:
  1. **Single Evaluation of LHS**: In `place_expr <op>= rhs`, `place_expr` (e.g., `arr[idx()]`) is evaluated **exactly once** before applying `<op>` and storing back.
  2. **Precedence & Associativity**: All compound-assignment operators sit at **Precedence Level 18** (lowest, alongside `<-` and `=`) with **Right-to-Left** associativity.
  3. **Borrow & Mutability**: `lhs` must be a mutable binding (`$var`, `&mut`, or non-`$const`); mutating a `$const` or immutably borrowed place triggers `E2000`-range borrow-checker failure.

```vetra
$use: $std::core::Ordering;

$fn: "conv10_operator_showcase"(Arr[uint8:8] &mut buf, float64 a, float64 b) -> Ordering {
    # 1. Strict non-identity (!==) vs approximate inequality (!=)
    $var: bool bit_diff <- ((-0.0) !== (+0.0));     # true (sign bit differs)
    $var: bool approx_eq <- ((0.1 + 0.2) != 0.3);    # false (within epsilon)

    # 2. Inclusive range (..=) in loop, slice, and match
    $var: uint32 acc <- 0;
    for ($var: uint8 i in 1..=5) {                   # iterates 1, 2, 3, 4, 5
        acc += (i as uint32);
    }
    $var: &[uint8] sub <- buf[0..=3];                # 4-element inclusive slice

    # 3. Compound-assignment matrix (arithmetic + scalar/buffer shift)
    $var: uint32 mask <- 0b0000_1111;
    mask <&s= 4;                                     # 0b1111_0000
    mask >&r= 2;                                     # circular rotate right by 2
    mask *= 2;
    buf <<&s= 1;                                     # in-place buffer element shift left by 1

    # 4. Three-way comparison (<=>)
    $var: uint32 x <- 42;
    $var: uint32 y <- 99;
    $ret (x <=> y);                              # Ordering::Less
}
```

---

# 14. SUPPLEMENTAL REFERENCE: OPERATOR PRECEDENCE, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 1. Unified Operator Precedence & Associativity Table (Highest to Lowest)

| Precedence | Operators | Category | Associativity |
| :---: | :--- | :--- | :---: |
| **1** | `::`, `.`, `()`, `[]`, `?` | Scope, member, call, index, error-propagate | Left-to-Right |
| **2** | `++`, `--` (postfix), `!`, `~`, `-`, `+`, `*{var}`, `&{var}`, `+++`, `---` | Unary & prefix-scan operators | Right-to-Left |
| **3** | `**` | Exponentiation | Right-to-Left |
| **4** | `*`, `/`, `//`, `%`, `*/`, `/*`, `@`, `@*`, `@@`, `*@`, `%*` | Multiplicative, LCM/GCF, & Tensor/Vector products | Left-to-Right |
| **5** | `+`, `-` | Additive | Left-to-Right |
| **6** | `<&s`, `>&s`, `<&r`, `>&r`, `<<&s`, `>>&s`, `<<&r`, `>>&r` | Scalar & in-buffer bit/element shifts & rotates | Left-to-Right |
| **7** | `>>\|` | Pipeline data forwarding | Left-to-Right |
| **8** | `\|>`, `\|\|>` | Serial & parallel superscalar pipeline stages | Left-to-Right |
| **9** | `<`, `<<`, `<<<`, `>`, `>>`, `>>>`, `<=`, `<==`, `>=`, `>==`, `<=>` | Relational, multi-scale & three-way comparisons | Left-to-Right |
| **10** | `==`, `===`, `!=`, `!==` | Similarity, bitwise identity, & non-identity | Left-to-Right |
| **11** | `&` | Bitwise AND / Set intersection | Left-to-Right |
| **12** | `^` | Bitwise XOR / Set symmetric difference | Left-to-Right |
| **13** | `\|` | Bitwise OR / Set union | Left-to-Right |
| **14** | `&&` | Logical short-circuit AND | Left-to-Right |
| **15** | `^^` | Logical XOR | Left-to-Right |
| **16** | `\|\|` | Logical short-circuit OR | Left-to-Right |
| **17** | `..`, `..=`, `~>` | Half-open/inclusive ranges & async routine spawn | Right-to-Left |
| **18** | `<-`, `=`, `<--`, `<---`, `->`, `-->`, `--->`, `<-=>`, `<=->`, `<==>`, `<&->`, `<-&>`, `<&>`, `+=`, `-=`, `*=`, `/=`, `//=`, `%=`, `**=`, `&=`, `\|=`, `^=`, `<&s=`, `>&s=`, `<&r=`, `>&r=`, `<<&s=`, `>>&s=`, `<<&r=`, `>>&r=`, `@=`, `@*=`, `@@=` | Assignments, compound assignments, pointer/ref bindings, & work-steal | Right-to-Left |

## 2. Cross-Language Operator Pitfalls & Comparison

| Feature / Token | Vetra Meaning | C / C++ / Rust / Java Meaning | Python Meaning |
| :--- | :--- | :--- | :--- |
| `<<` / `>>` | Way Lesser (`< b/10`) / Way Greater (`> b*10`) | Bitwise shift left / right | Bitwise shift left / right |
| `<&s` / `>&s` | Scalar bitwise shift left / right | N/A (`<<` / `>>`) | N/A (`<<` / `>>`) |
| `/*` / `*/` | GCF (GCD) / LCM (or Poly GCD / LCM) | Block comment delimiters (`/* ... */`) | N/A |
| `#` | Line comment | Preprocessor directive (C/C++) | Line comment |
| `/? ... ?/` | Block comment (non-nesting, may span lines) | No meaning (`/` then `?` operator in Rust-style code) | N/A (Python has no block comment) |
| `==` vs `===` | Approximate (`\|a-b\| <= eps`) vs Bitwise exact | `==` is exact (C/C++/Rust/Java) | `==` value vs `is` identity |
| `//` | Floor division only (never a comment) | Line comment (C/C++/Rust/Java) | Floor division |
| `@` | Matrix multiplication (`$matmul`) | N/A (Java annotation) | Matrix multiplication (`__matmul__`) |

## 3. Edge Cases & Evaluation Rules
1. **Short-Circuiting**: `&&` and `||` strictly short-circuit left-to-right; `^^` (logical XOR) always evaluates both operands.
2. **Division & Modulo by Zero**: Integer `/`, `//`, `%` with divisor `0` triggers `$panic` (or hardware `#DE` trap); IEEE-754 float division by `0.0` yields `±Inf` or `NaN` per IEEE-754-2019.
3. **NaN under `==` vs `===`**: For floating-point `NaN`, `NaN == x` is `false` (including `NaN == NaN`); `NaN === NaN` compares raw bit patterns (same canonical quiet NaN bits yield `true`).
4. **Shift Count Bounds**: Scalar shifts `<&s` / `>&s` by `>= bit_width` mask or trap per safe-arithmetic profile (`$overflow_checks: true` in `$dev` traps; wrapping in `$release`).
5. **No C-Style Comments**: Because `/*` and `*/` are the GCF/LCM operators and `//` is floor division, Vetra has no C/Java/Rust-style comments. Single-line comments use `#`; multi-line (block, non-nesting) comments use `/? ... ?/`; documentation uses triple-quoted docstrings (`'''...'''` / `"""..."""`). `/?` always starts a block comment outside strings (lexer maximal munch); an unterminated block comment is `E0812`. See Sections 9.1 and 9.2.
6. **Three-Way Comparison (`<=>`) on Floats & Chaining**: `<=>` is non-associative/non-chainable (`a <=> b <=> c` is a compile-time `E0001`-range syntax/type error); for IEEE-754 floats, `NaN <=> x` yields `Option::None` (use `.unwrap()` or `match` rather than assuming total order).
7. **Inclusive Range (`..=`) Bounds**: For unsigned integers, `0u8..=255u8` is valid and iterates all 256 values without overflow; reversed bounds (`5..=1`) produce an empty range (0 iterations).
8. **Compound-Assignment Single Evaluation**: In `a[f()] += 1`, `f()` is invoked once; if `a` is a `$const` or immutably borrowed, compilation fails with `E2000`-range borrow-checker error.

## 4. Testing & Cross-Links
- **Testing**: Golden-test operator precedence pairs (`a + b * c`, `a ** b ** c`, `A @ B + C`, `x <<< y && z >== 0`) and edge cases (`0` divisor, `NaN`, `INT_MIN // -1`).
- **Cross-Links**:
  - Control-flow & `match` operators: [`conditional,control-and-loops.md`](conditional,control-and-loops.md)
  - Exhaustive constants & literals: [`containers-and-constants.md`](containers-and-constants.md)
  - Full operations reference: [`operations.md`](operations.md)
