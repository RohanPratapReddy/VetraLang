# DATA TYPES, BUFFERS, REGISTERS AND CONTAINERS SPECIFICATION

- **NOTE**: This specification defines all scalar data types, arbitrary-precision integers, custom micro-floats (FP4/FP8), characters, escape sequences, complex numbers, mathematical constants, hardware descriptors (`pu`, `mem`, `store`), registers, the 9 buffer topologies, arrays, high-level containers, pointers, and memory allocators across Vetra.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: All state representations in state machines remain strictly defined as individual `$struct`s.
- **NOTE**: For the unified, exhaustive catalog of **every** container construct, boolean/numeric/system constant, `$@` container decorator, and lifecycle invariant across all libraries, see `containers-and-constants.md`.

---

# 1. SCALAR & ARBITRARY-PRECISION NUMERIC DATA TYPES

## 1. Signed Integer Types (int4 through int8k)

- Signed integers use two's complement binary representation.
- Bounded scalar integers range from 4-bit sub-byte quantities to 8192-bit arbitrary-precision integers:
  - `int4`: Nibble signed integer (Range: -8 to +7). Optimal for packed neural network weights.
  - `int8`: 1-byte signed integer (Range: -128 to +127).
  - `int16`: 2-byte signed integer (Range: -32,768 to +32,767).
  - `int32` / `int`: 4-byte standard signed integer (Range: -2^31 to +2^31 - 1).
  - `int64` / `long`: 8-byte extended integer (Range: -2^63 to +2^63 - 1).
  - `int128`: 16-byte signed integer for high-precision arithmetic and IPv6/UUID representations.
  - `int256`: 32-byte signed integer for cryptographic hashing and elliptic curve operations.
  - `int512`: 64-byte signed integer matching AVX-512 vector lane widths.
  - `int1k` (1024-bit), `int2k` (2048-bit), `int4k` (4096-bit), `int8k` (8192-bit): Massive hardware-accelerated arbitrary-precision integers.

```vetra
# Signed integer declarations
int4 quantized_weight <- -3;
int8 sensor_offset <- -45;
int16 sample_rate <- 44100;
int32 counter <- 100000;
int64 transaction_id <- 9223372036854775807;
int128 ipv6_network <- 0x20010DB885A3000000008A2E03707334;
int256 private_key <- 0x4F3EDD782C10E86756B32F1A9B67C92045A1D3F8E09B7C6D5E4F3A2B1C0D9E8F;
int1k rsa_modulus_chunk <- 0xABCDEF...;
```

## 2. Unsigned Integer Types (uint4 through uint16k)

- Pure positive binary representation without sign bit overhead:
  - `uint4`: Nibble unsigned integer (Range: 0 to 15).
  - `uint8`: 1-byte unsigned integer / raw byte (Range: 0 to 255).
  - `uint16`: 2-byte unsigned integer (Range: 0 to 65,535).
  - `uint32` / `uint`: 4-byte standard unsigned integer (Range: 0 to 4,294,967,295).
  - `uint64` / `ulong`: 8-byte unsigned integer (Range: 0 to 18,446,744,073,709,551,615).
  - `uint128`, `uint256`, `uint512`: Extended unsigned cryptographic values.
  - `uint1k`, `uint2k`, `uint4k`, `uint8k`, `uint16k`: Massive unsigned cryptographic primitives up to 16384 bits for post-quantum key encapsulation.

```vetra
uint4 nibble_mask <- 0b1101;
uint8 raw_byte <- 0xFF;
uint16 tcp_port <- 8080;
uint32 memory_address <- 0xC0000000;
uint64 high_throughput_bytes <- 18446744073709551615;
uint256 block_hash <- 0x000000000019D6689C085AE165831E934FF763AE46A2A6C172B3F1B60A8CE26F;
uint16k post_quantum_lattice <- 0xDEADBEEF...;
```

## 3. Floating-Point Formats & Custom Micro-Floats

- Supports IEEE 754 standards, extended quad/octal floats, and specialized micro-floats designed for deep learning inference and hardware accelerators.

### a. Custom Exponent-Mantissa Micro-Floats (AI & Quantization)

- `float4-2e1m`: 4-bit float composed of 1 sign bit, 2 exponent bits (bias = 1), and 1 mantissa bit.
- `float8-3e4m`: 8-bit FP8 composed of 1 sign bit, 3 exponent bits (bias = 3), and 4 mantissa bits (High Precision Mantissa).
- `float8-4e3m`: 8-bit FP8 composed of 1 sign bit, 4 exponent bits (bias = 7), and 3 mantissa bits (High Dynamic Range).

```vetra
float4-2e1m micro_weight <- 1.5;
float8-3e4m fp8_forward_activation <- 0.75;
float8-4e3m fp8_backward_gradient <- 12.0;
```

### b. Standard and Extended Floating-Point Types

- `float16`: 16-bit half-precision float (1 sign, 5 exponent, 10 mantissa).
- `float32` / `float`: 32-bit single-precision float (1 sign, 8 exponent, 23 mantissa).
- `float64` / `double`: 64-bit double-precision float (1 sign, 11 exponent, 52 mantissa).
- `float128`: 128-bit quadruple-precision float (1 sign, 15 exponent, 112 mantissa).
- `float256`, `float512`, `float1k`, `float2k`, `float4k`, `float8k`, `float16k`: Arbitrary-precision scientific floating-point formats.

```vetra
float16 half_scalar <- 3.1406;
float32 single_scalar <- 3.1415927;
float64 double_scalar <- 3.141592653589793;
float128 quad_precision <- 3.14159265358979323846264338327950288;
```

## 4. Complex Number Data Types (cmplx) & Notations

- Complex numbers are formed by pairing an underlying real and imaginary component type.
- Formats:
  - Integer-based: `cmplx-int8`, `cmplx-int16`, `cmplx-int32`, `cmplx-int64`, ...
  - Unsigned-based: `cmplx-uint8`, `cmplx-uint16`, `cmplx-uint32`, ...
  - Floating-point: `cmplx-float8`, `cmplx-float16`, `cmplx-float32`, `cmplx-float64`, `cmplx-float128`, ...
- Notations support both engineering `j` and mathematical `i` literals.

```vetra
# Complex number declarations
cmplx-float32 z1 <- 3.5 + 4.2i;
cmplx-float64 z2 <- 10.0 - 5.5j;
cmplx-int16 discrete_phasor <- 12 + 8i;

# Field and method access
real_part = z1.re;                   # 3.5
imag_part = z1.im;                   # 4.2
magnitude = z1.mag();                # sqrt(re^2 + im^2)
phase_angle = z1.arg();              # atan2(im, re)
conjugate = z1.conj();               # 3.5 - 4.2i
```

## 5. Universal Mathematical Constants

- Built-in universal constants accessible directly in arithmetic expressions:
  - `pi`: Ratio of circumference to diameter (~ 3.1415926535).
  - `tau`: Full turn constant (2 \* pi ~ 6.2831853071).
  - `e`: Euler's number (~ 2.7182818284).
  - `phi`: Golden ratio (~ 1.6180339887).
  - `inf`: Positive infinity.
  - `nan`: Not-a-Number (floating-point invalid result).

```vetra
circle_area = pi * (radius ** 2);
angular_freq = tau * frequency;
continuous_growth = initial * (e ** (rate * time));
golden_spacing = width * phi;

if (measurement === inf || measurement === nan){
    intr(0x05);                      # floating-point invalid trap
}
```

---

# 2. CHARACTERS, STRINGS & ESCAPE SEQUENCES

## 1. Character Encodings (char8, char16, char32)

- `char8` / `utf-8`: 1-byte character unit supporting standard ASCII and multi-byte UTF-8 streams.
- `char16` / `utf-16`: 2-byte UTF-16 code unit.
- `char32` / `utf-32`: 4-byte UTF-32 unicode code point representing any valid Unicode scalar value.

```vetra
char8 ascii_char <- 'A';
char16 utf16_char <- 'Ω';
char32 unicode_scalar <- '🚀';
```

## 2. String Data Type (str)

- `str`: Dynamically sized, length-prefixed UTF-8 string container.
- Supports indexing, slicing, concatenation (`+`), formatted interpolation, and comparison operators (`==`, `===`).

```vetra
str service_name <- "auth_service_v2";
str log_entry = "[" + service_name + "] " + "Connection established from 10.0.0.1\n";

# Length and slicing
int32 len = service_name.length;     # returns 15
str prefix = service_name[0:4];      # returns "auth"
```

## 3. Complete Escape Sequences Reference

- Vetra formally recognizes the following 17 escape characters across strings and regex patterns:

| Escape Sequence | Name / Representation | Operational Meaning                                             |
| :-------------- | :-------------------- | :-------------------------------------------------------------- |
| `\n`            | Line Feed             | Moves cursor to the next line (ASCII 0x0A)                      |
| `\t`            | Horizontal Tab        | Advances cursor to the next horizontal tab stop (ASCII 0x09)    |
| `\r`            | Carriage Return       | Returns cursor to the beginning of the line (ASCII 0x0D)        |
| `\b`            | Backspace             | Moves cursor back one position (ASCII 0x08)                     |
| `\f`            | Form Feed             | Advances printer/terminal to the next page/form (ASCII 0x0C)    |
| `\v`            | Vertical Tab          | Advances cursor to the next vertical tab stop (ASCII 0x0B)      |
| `\a`            | Alert / Bell          | Emits an audio beep or visual bell signal (ASCII 0x07)          |
| `\\`            | Backslash             | Literal backslash character (`\`)                               |
| `\'`            | Single Quote          | Literal single quote character (`'`)                            |
| `\"`            | Double Quote          | Literal double quote character (`"`)                            |
| `\0`            | Null Character        | Zero-byte byte terminator (ASCII 0x00)                          |
| `\s`            | Whitespace            | Matches any whitespace character (` `, `\t`, `\n`, `\r`, `\f`)  |
| `\S`            | Non-Whitespace        | Matches any non-whitespace character                            |
| `\d`            | Digit                 | Matches any decimal digit (`0` through `9`)                     |
| `\D`            | Non-Digit             | Matches any character that is not a decimal digit               |
| `\w`            | Word Character        | Matches alphanumeric characters and underscore (`[a-zA-Z0-9_]`) |
| `\W`            | Non-Word Character    | Matches any character not in `\w`                               |

```vetra
# Control escape usage
fprint("Header Line\n\tSub-Item 1\n\tSub-Item 2\r\n");

# Literal escapes
str file_path <- "C:\\Users\\admin\\dataset.bin";
str quoted_msg <- "He said: \"Ready, Set, Go!\"";

# Regex and character class escapes
if (raw_token =~ "\\d+\\s+\\w+"){
    process_pattern(raw_token);
}
```

---

# 3. HARDWARE ARCHITECTURAL DESCRIPTORS (pu, mem, store)

- **NOTE**: `pu`, `mem`, and `store` are first-class hardware architectural types used to bind execution contexts, memory allocations, and storage tiers. They are declared using `$` prefix (`$pu`, `$mem`, `$store`).

## 1. Processing Unit Descriptor ($pu)

- Defines compute execution resources:
  - `type`: Target processor architecture (`"cpu"`, `"gpu"`, `"vcpu"`, `"vgpu"`, `"dsp"`, `"fpga"`).
  - `cores`: Number of physical/compute cores.
  - `threads`: Concurrent execution threads / warp threads.
  - `handles`: Named asynchronous execution queues / handles.

```vetra
$pu: ($name <- "compute_engine_alpha"){
    $type: "gpu";
    $cores: 4096;
    $threads: 8192;
    $handles: ["h_ingest", "h_filter", "h_matrix", "h_egress"];
}
```

## 2. Memory Unit Descriptor ($mem)

- Defines memory tiers, hierarchy sizes, bandwidth, and channel widths:

```vetra
$mem: ($name <- "unified_vram"){
    $type: "hbm3";
    $size: "64 GB";
    $bandwidth: "2.4 TB/s";
    $channels: 16;
}
```

## 3. Storage Unit Descriptor ($store)

- Defines storage persistence tiers, capacity, and IOPS characteristics:

```vetra
$store: ($name <- "high_speed_tier"){
    $type: "nvme";
    $size: "8 TB";
    $iops: 1600000;
    $mount: "/mnt/fast_nvme";
}
```

---

# 4. REGISTERS ($reg / REG[size]) & REGISTER MICRO-OPERATIONS

## 1. Register Declarations (REG[size])

- Hardware registers represent fast, fixed-width silicon storage cells directly addressable at clock cycles:
- Syntax: `REG[size] <name>;` where `size` denotes bit width (8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192).

```vetra
# Scalar and vector registers
REG[8] r_status;
REG[32] r_accumulator;
REG[64] r_control;
REG[512] r_vector_zmm0;
```

## 2. Shift & Rotate Micro-Instructions (LS, RS, LR, RR)

- Low-level instruction-set style operations modifying registers directly:
  - `LS reg, count`: **Left Shift**. Shifts bits left by `count` positions, inserting 0s on the right.
  - `RS reg, count`: **Right Shift**. Shifts bits right by `count` positions, inserting 0s on the left.
  - `LR reg, count`: **Left Rotate**. Circularly rotates bits left; bits shifted out of the MSB re-enter at the LSB.
  - `RR reg, count`: **Right Rotate**. Circularly rotates bits right; bits shifted out of the LSB re-enter at the MSB.

```vetra
LS r_accumulator, 4;                 # Left shift by 4 bits
RS r_status, 1;                      # Right shift by 1 bit
LR r_control, 8;                     # Circular left rotate by 8 bits
RR r_vector_zmm0, 16;                # Circular right rotate by 16 bits
```

## 3. Bitwise Shift & Rotate Operators (<&s, >&s, <&r, >&r)

- Dedicated hardware-level operators for inline arithmetic and register manipulation:
  - `<&s`: Bitwise Left Shift operator.
  - `>&s`: Bitwise Right Shift operator.
  - `<&r`: Bitwise Left Rotate operator.
  - `>&r`: Bitwise Right Rotate operator.

```vetra
# Inline bitwise shift/rotate operations
r_accumulator = r_accumulator <&s 2; # Shift accumulator left by 2
r_status = r_status >&s 1;           # Shift status right by 1
r_control = r_control <&r 4;         # Rotate control left by 4
r_control = r_control >&r 4;         # Rotate control right by 4
```

## 4. Bit Slicing, Masking, and Testing

- Registers support bit indexing and slicing syntax: `reg[start:end]`.

```vetra
r_control[0] = 1;                    # Set bit 0 (Enable)
r_control[1] = 0;                    # Clear bit 1
REG[4] mode = r_control[7:4];        # Extract 4-bit nibble slice
```

---

# 5. BUFFERS ($buf / BUF[type:size]) & BUFFER TOPOLOGIES

## 1. The 9 Shift and I/O Buffer Topologies

- Buffers (`$buf` / `BUF[type:size]`) are hardware-oriented streaming data channels.
- Vetra formally supports **9 distinct structural topologies**:

### 1. SISO (Serial In Serial Out)

- Data enters one element at a time on one end and exits one element at a time on the other end.
- Functions as a synchronous hardware delay line or pipeline stage.

### 2. SIPO (Serial In Parallel Out)

- Data enters sequentially item-by-item until the buffer is loaded, after which the entire contents can be read simultaneously across parallel lines.
- Used in serial-to-parallel communications (e.g. UART/SPI deserializers).

### 3. PIPO (Parallel In Parallel Out)

- Entire buffer contents are loaded simultaneously in a single clock cycle and read simultaneously on the output bus.
- Functions as a bus staging register or latch barrier.

### 4. PISO (Parallel In Serial Out)

- Data is loaded in bulk across a parallel bus in one clock cycle, and then shifted out sequentially one element at a time.
- Used in serializers and network transmitters.

### 5. LILO (Last In Last Out)

- The last item written into the buffer is guaranteed to be the last item drained from the buffer. Preserves sequential tail-anchored order.

### 6. LIFO (Last In First Out)

- Operates as a hardware-level stack buffer. The most recently written item is the first to be popped.

### 7. FIFO (First In First Out)

- Operates as a standard decoupled queue streaming buffer. The earliest written item is the first to be dequeued.

### 8. FILO (First In Last Out)

- The first element written into the buffer remains at the bottom until all subsequent items are drained, exiting last.

### 9. Universal

- Bidirectional universal buffer supporting runtime mode switching (serial left/right shifts, parallel load, parallel read, and circular rotations).

```vetra
# Buffer definitions across topologies
BUF[SISO:float32:64] siso_delay_line;
BUF[SIPO:uint8:8] spi_deserializer;
BUF[PIPO:int32:16] bus_latch;
BUF[PISO:uint8:8] uart_serializer;
BUF[FIFO:int64:1024] packet_stream_fifo;
BUF[LIFO:int32:256] hardware_call_stack;
BUF[Universal:uint32:32] universal_shifter;
```

## 2. Buffer Shift & Rotate Operators (<<&s, >>&s, <<&r, >>&r)

- Specialized multi-element operators shifting or rotating entire value elements inside a buffer:
  - `<<&s`: **Value Left Shift**. Shifts entire buffer contents left by N elements; rightmost N slots filled with defaults.
  - `>>&s`: **Value Right Shift**. Shifts entire buffer contents right by N elements; leftmost N slots filled with defaults.
  - `<<&r`: **Value Left Rotate**. Circularly rotates elements left across the buffer boundary.
  - `>>&r`: **Value Right Rotate**. Circularly rotates elements right across the buffer boundary.

```vetra
packet_stream_fifo <<&s 1;           # Advance FIFO left by 1 element
universal_shifter >>&s 4;            # Shift universal buffer right by 4 slots
bus_latch <<&r 2;                    # Circularly rotate elements left by 2
bus_latch >>&r 2;                    # Circularly rotate elements right by 2
```

## 3. Synchronous Clocking & Triggering (clock, trigger)

- `clock <buf>`: Advances buffer internal pointer or shifts elements by one clock cycle.
- `trigger <buf>`: Forces buffer latching, flush, or event read.

```vetra
clock siso_delay_line;               # advance delay line by 1 tick
trigger uart_serializer;             # trigger serializer transmission
```

---

# 5A. PARAMETRIC TRAINING CONTAINERS (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` / `$parampipeline`)

- **Hard Compile-Time & Runtime Gradient Exclusivity Law**: Gradients for backpropagation and parameter/state updation can **ONLY** be calculated when targets and differentiable state reside inside Vetra's **9 Parametric Training Containers** (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`/`$parampipeline`). Plain containers (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`) are **strictly non-parametric**; invoking `.backward()`, `GradientTape.gradient()`, `GradientTape.watch()`, or `Optimizer.step()` on non-parametric containers raises **`ERR_NON_PARAMETRIC_GRAD_CONTAINER` (`NonParametricContainerError`)**.
- **Mandatory `$ppl` Static-Coercion Law (`ERR_PPL_NON_STATIC_CONTAINER`)**: Inside any **`$ppl` / `$parampipeline`** container (used to build LLMs, Transformers, MoE, Mamba/SSM, and pipeline-parallel topologies), **all non-parametric containers** (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`) captured via `$pass` or declared locally are **automatically forced `$static`** (immutable compile-time metadata/hyperparameters) so zero graph breaks or tape disconnects cut off gradients; mutating them raises **`ERR_PPL_NON_STATIC_CONTAINER` (`PplStaticViolationError`)**.

| Container Keyword                 | Bracket Form                                                                                                       | PyTorch / TensorFlow Parity                                                                                                                                    | Differentiable / Updation Semantics                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| :-------------------------------- | :----------------------------------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **`$param`**                      | `PARAM[dtype:dims...]`                                                                                             | `torch.nn.Parameter` / `UninitializedParameter`; `tf.Variable(trainable=true)`                                                                                 | Auto-registered learnable leaf weight; `requires_grad = true` by default; accumulates `.grad` into `$preg` and updated in-place by optimizers (`@param.chg`)                                                                                                                                                                                                                                                                                                         |
| **`$pbuf`**                       | `PBUF[dtype:dims...]`                                                                                              | `torch.nn.Buffer` / `register_buffer(persistent=...)`; `tf.Variable(trainable=false)`                                                                          | Stateful module buffer (BatchNorm `running_mean`/`running_var`/`num_batches_tracked`, RoPE tables, causal masks, EMA shadows, Keras metric accumulators); updated via forward/EMA (`@pbuf.chg`)                                                                                                                                                                                                                                                                      |
| **`$preg`**                       | `PREG[dtype:dims...]`                                                                                              | `GradientTape` intermediates, `ctx.save_for_backward`, `.grad` / `exp_avg` / `exp_avg_sq` / FP32 AMP master weights                                            | `$tier0_cache` / `$tier1_vram` SRAM parametric register staging VJP/JVP accumulators, clipping/unscaling registers, and optimizer moments                                                                                                                                                                                                                                                                                                                            |
| **`$plist`**                      | `PLIST[ElemType]`                                                                                                  | `torch.nn.ParameterList` / `ModuleList`; TF Trackable `ListWrapper`                                                                                            | Ordered indexed parametric sequence recursively exposing nested `$param`/`$pbuf`/`Module` leaves (unlike `$list`, which is non-parametric)                                                                                                                                                                                                                                                                                                                           |
| **`$pdict`**                      | `PDICT[KeyType, ValType]`                                                                                          | `torch.nn.ParameterDict` / `ModuleDict` / Optimizer `param_groups`; TF Trackable `_DictWrapper`                                                                | Keyed associative parametric container preserving leaf discovery and per-group optimizer hyperparameters (`lr`, `weight_decay`)                                                                                                                                                                                                                                                                                                                                      |
| **`$pshard`**                     | `PSHARD[mesh:place:dtype:dims...]`                                                                                 | `torch.distributed.tensor.DTensor` / `FSDP FlatParameter`; `tf.distribute.MirroredVariable` / `ShardedVariable`                                                | Distributed/sharded parameter synced via NCCL/Gloo collective all-reduce / reduce-scatter across `DeviceMesh` ranks                                                                                                                                                                                                                                                                                                                                                  |
| **`$pslice`**                     | `PSLICE[dtype:idx_dtype]`                                                                                          | `tf.IndexedSlices`; PyTorch sparse `Embedding` / `SparseAdam` / `Adagrad` / `Ftrl` slices                                                                      | Sparse `(indices, values, dense_shape)` slice container allowing exact sparse gradient computation & row-wise updates without dense materialization                                                                                                                                                                                                                                                                                                                  |
| **`$parray`**                     | `PARRAY[dtype:steps:elem_shape]`                                                                                   | `tf.TensorArray`; PyTorch compiled `scan`/`while_loop` sequence staging                                                                                        | Differentiable dynamic-step array preserving reverse-mode VJP tape across variable-length RNN, Mamba, diffusion, and Neural-ODE loops                                                                                                                                                                                                                                                                                                                                |
| **`$ppl`** / **`$parampipeline`** | `PARAMPPL[stages:sched:mb]` (`ml_static_slots` + `dl_param_slots` disjoint offset table + `HybridGradPolicy` tags) | `torch.compile(fullgraph=True)` / `PipelineStage` (`GPipe`/`1F1B`/`ZeroBubble`) / `@tf.function(jit_compile=True)` / Keras Functional Graph / Hybrid ML+DL MoE | Differentiable neural architecture pipeline container (LLM, Transformer, MoE, Hybrid ML+DL MoE, SSM, DiT) compilable from [`$std::flowchart`](../std/graphics-flow/std-flowchart-library.md); forces all non-parametric containers & fitted ML lanes inside `$ppl` to `$static` (`ERR_PPL_NON_STATIC_CONTAINER` / `E6002`) and enforces disjoint `ml::*` vs `dl::*` slots (`ERR_PPL_ML_DL_LANE_COLLISION` / `E6004`, `ERR_PPL_UNFROZEN_ML_ESTIMATOR` / `E6005`) so zero gradients cut off |

```vetra
$param:  PARAM[float32:512, 128] linear_w <- init_kaiming([512u, 128u]);
$pbuf:   PBUF[float32:128] running_var { persistent <- true };
$preg:   PREG[float32:512, 128] linear_w_grad_m1;
$plist:  PLIST[Linear] decoder_blocks;
$pdict:  PDICT[str, $param] lora_adapters;
$pslice: PSLICE[float16:int64] sparse_vocab_grad;
$parray: PARRAY[float32:64:128] hidden_trace { clear_after_read <- true };

# $ppl forces non-parametric config $dict to $static so gradients across MoE + GQA never cut off
$ppl: ($name <- "moe_block_pipeline"; $deps <- [$std::dl, $std::flowchart]) {
    $static $dict[str, usize] cfg <- { "num_experts": 8u, "top_k": 2u };
    $stage: "gqa_attn" <- $fn:"flash_gqa"(&$preg[float16] h, &$pbuf[float16] kv_cache);
    $stage: "moe_ffn"  <- $fn:"sparse_topk_moe"(&$preg[float16] h, cfg); # Continuous backward VJP
}
```

---

# 6. ARRAYS ($arr / Arr[dtype:size]) & TENSOR MEMORY

## 1. Fixed-Size & Bounded Arrays

- Syntax: `Arr[dtype:size] <name>;`
- Statically allocated contiguous memory buffer guarantee zero heap indirection and zero boundary reallocation overhead.

```vetra
Arr[int32:8] int_vector <- [10, 20, 30, 40, 50, 60, 70, 80];
Arr[float64:1024] audio_samples;
```

## 2. Multi-Dimensional & Tensor Layouts

- High-performance multi-dimensional array declaration with row-major memory mapping:

```vetra
# 4x4 Transformation matrix
Arr[float32:4, 4] transform_matrix <- [
    [1.0, 0.0, 0.0, 0.0],
    [0.0, 1.0, 0.0, 0.0],
    [0.0, 0.0, 1.0, 0.0],
    [0.0, 0.0, 0.0, 1.0]
];

# 3D Tensor for spatial image processing
Arr[uint8:3, 1080, 1920] video_frame;
```

## 3. Cumulative Stream Operators (+++, ---) on Arrays

- `+++`: Cumulative streaming sum across array elements.
- `---`: Cumulative streaming difference across array elements.

```vetra
Arr[int32:4] values <- [10, 20, 30, 40];
cumulative_sum = +++ values;         # returns [10, 30, 60, 100]
cumulative_diff = --- values;        # returns [10, -10, -40, -80]
```

## 4. Tensor Algebra, Operators & Zero-Memory Diagonal Conversion ($diagconv, $einsum)

Tensors and multi-dimensional arrays interact directly with the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):
- **Matrix Multiplication**: `C <- A @ B` or `$matmul(A, B)` (evaluated on trailing 2 dimensions of $N$-D tensors).
- **Elementwise Multiplication**: `H <- A @* B` or `A * B` or `$elemul(A, B)` (multidimensional broadcasting).
- **Tensor Product**: `K <- A @@ B` or `$tprod(A, B)` or `$tensorproduct(A, B)` (Kronecker rank sum $\operatorname{rank}(A) + \operatorname{rank}(B)$).
- **Dot Product & Contraction**: `d <- u *@ v` or `$dotprod(u, v)` or `$dotproduct(u, v)`.
- **Eigensolvers**: `$eigval(A)` and `$eigvec(A)` for square matrix spectral decomposition.
- **Virtual Zero-Memory Diagonal Tensors (`$diagconv`)**:
  - Converts an $n$-D tensor $\mathbf{X}$ to an $(n+k)$-D diagonal tensor without allocating additional backing storage ($\Delta \text{Bytes} = 0$).
  - Implemented via the Tensor Engine's virtual strided view mapping: diagonal offsets map directly to the source buffer while off-diagonal elements evaluate branchlessly to zero in hardware.
- **Einstein Summation (`$einsum`)**:
  - Arbitrary index contractions parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md) (`$std::regex`), such as `$einsum("bij,bjk->bik", A, B)`.

## 5. First-Class Mathematical Containers (`$vec`, `$mat`, `$tensor`, `$poly`)
The language core defines native mathematical container types ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):
- **`$vec<T, N>` / `$vec<T>`**: Contiguous SIMD-aligned buffer; maps directly to hardware vector registers (AVX-512/NEON/SVE2); supports dot `*@`, cross `%*`, Hadamard `@*`, dyadic outer `@@`, and prefix scans `+++`.
- **`$mat<T, R, C>` / `$mat<T>`**: 2D strided array; supports row-major standard and column-major BLAS views; hardware tile acceleration on AMX/Tensor Cores; supports matrix product `@`, Hadamard `@*`, Frobenius inner `*@`, and decompositions.
- **`$tensor<T, [Dims...]>` / `$tensor<T, Rank>`**: Generalized $N$-D tensor with strided views, broadcasting `@*`, batch `@`, contraction `*@`, zero-memory diagonal view `$diagconv`, and Einstein summation `$einsum`.
- **`$poly<T, Deg>` / `$poly<T>`**: Dual-basis polynomial container backed by coefficient vector `$vec<T, Deg+1>`; supports Cauchy convolution `*`, Euclidean `divmod` (`/`, `%`), GCD `/*`, LCM `*/`, formal calculus `$deriv`/`$integ`, root finding `$roots`, and matrix functional calculus $P(A)$.

---

# 7. HIGH-LEVEL DATA CONTAINERS

## 1. Variables ($var) & Directional Assignments

- Variables support untyped type-inference or explicit typed declarations:
- Directional assignment operators:
  - `<-` / `=`: Left single assignment.
  - `<--`: Left flat group assignment / unpacking.
  - `<---`: Left nested collection of groups assignment.
  - `->`: Right single assignment.
  - `-->`: Right flat group assignment.
  - `--->`: Right nested collection of groups assignment.

```vetra
# Left single and group assignment
$var: x <- 100;
(a, b, c) <-- (10, 20, 30);
((x1, y1), (x2, y2)) <--- ((0, 0), (1920, 1080));

# Right directional assignment
calculate_metric() -> result_val;
(100, 200, 300) --> (x, y, z);
```

## 2. Lists ($list)

- Dynamic ordered sequence supporting appending, popping, and slicing:

```vetra
$list: $name <- "active_sessions"{
    "session_01",
    "session_02",
    "session_03"
}

active_sessions.push("session_04");
session = active_sessions.pop();
```

## 3. Tuples ($tuple) & Destructuring

- Immutable fixed-length heterogeneous collection:

```vetra
$tuple: point_3d <- (10, 25, -4);
(x, y, z) = point_3d;                # Destructuring unpacking
```

## 4. Dictionaries ($dict)

- Hash-map key-value container:

```vetra
$dict: config_map <- {
    "host": "127.0.0.1",
    "port": 8080,
    "ssl": true
};

config_map["timeout"] = 3000;
str current_host = config_map["host"];
```

## 5. Sets ($set) & Set Algebra

- Unique element container supporting mathematical set operations:
  - `|`: Set union
  - `&`: Set intersection
  - `^`: Symmetric difference
  - `-`: Relative complement / difference

```vetra
$set: group_a <- {1, 2, 3, 4};
$set: group_b <- {3, 4, 5, 6};

$set: union_set = group_a | group_b;         # {1, 2, 3, 4, 5, 6}
$set: intersect_set = group_a & group_b;     # {3, 4}
$set: diff_set = group_a - group_b;          # {1, 2}
$set: symm_diff = group_a ^ group_b;         # {1, 2, 5, 6}
```

## 6. Queues ($queue)

- FIFO and Priority queues with bounded capacity and preemption controls:

```vetra
$queue: ($name <- "priority_rx_queue"; $capacity <- 4096; $preempt <- true);

priority_rx_queue.enqueue(packet, priority <- 0);
pkt = priority_rx_queue.dequeue();
next_peek = priority_rx_queue.peek();
```

## 7. Linked Lists ($ll / linked_list)

- Node chains linked via pointers:

```vetra
$ll: $name <- "kernel_event_chain"{
    $node: (id: 1, val: "INIT");
    $node: (id: 2, val: "AUTH");
    $node: (id: 3, val: "DISPATCH");
}
```

## 8. Trees ($tree)

- Hierarchical binary, multi-branch, and decision trees:

```vetra
$tree: $name <- "routing_decision_tree"{
    $root: "eval_ip"{
        $left: "local_subnet"{
            $leaf: "dispatch_internal";
        };
        $right: "external_wan"{
            $leaf: "dispatch_nat_gateway";
        };
    };
}
```

## 9. Hash Tables ($ht / hash_table)

- High-performance key-value mapping with customizable bucket counts:

```vetra
$ht: ($name <- "symbol_lookup"; $buckets <- 1024; $hash_fn <- "murmur3"){
    "sym_a": 0x1000,
    "sym_b": 0x2000
}
```

## 10. Counters ($counter / counter)

- Hardware and virtual cycle counters supporting clocking, triggers, and count evaluation:

```vetra
$counter: ($name <- "clock_cycle_counter"; $init <- 0; $step <- 1);

clock clock_cycle_counter;           # increment counter
trigger clock_cycle_counter;         # evaluate counter event
int64 cycles = clock_cycle_counter.count;
```

---

# 8. POINTERS, VIRTUAL MEMORY & ALLOCATION PRIMITIVES

## 1. Pointer Relationship Operators

- Direct hardware pointer semantics for safe and explicit memory linking:
  - `<-=>`: **Left points to Right**. Variable on left is declared as a pointer to the variable on right.
  - `<=->`: **Right points to Left**. Variable on right is declared as a pointer to the variable on left.
  - `<==>`: **Mutual Pointers**. Both variables point to each other's memory targets.
  - `<&->`: **Left Address Reference to Right**. Assigns the memory address of the left variable to the right variable.
  - `<-&>`: **Right Address Reference to Left**. Assigns the memory address of the right variable to the left variable.

```vetra
int32 target_val <- 42;
int32 ptr_val;

ptr_val <-=> target_val;             # ptr_val points to target_val
target_val <=-> ptr_val;             # ptr_val points to target_val

int32 node_a;
int32 node_b;
node_a <==> node_b;                  # node_a and node_b mutually point to each other

int64 mem_addr;
node_a <&-> mem_addr;                # mem_addr stores the physical address of node_a
mem_addr <-&> node_a;                # mem_addr stores the physical address of node_a
```

## 2. Constrained Tiny Pointers (tny-ptr)

- `tny-ptr`: An 8-bit or 16-bit offset pointer relative to a base register or local scratchpad, eliminating 64-bit pointer overhead in constrained embedded registers and GPU shared memory.

```vetra
tny-ptr offset_ptr <- 0x1F;          # 8-bit offset relative to base segment
```

## 3. Physical & Virtual Page Table Mapping (page, vpage)

- `page`: Configures physical hardware page frames in the memory management unit (MMU).
- `vpage`: Configures two-stage virtual memory page mappings and hugepage tables (4 KB, 2 MB, 1 GB).

```vetra
page physical_frame <- {
    $base: 0x80000000;
    $size: 4096;
    $flags: [read, write, cached];
};

vpage virtual_mapping <- {
    $virtual_addr: 0x7FFF0000;
    $physical_frame: physical_frame;
    $page_size: "2 MB";              # Hugepage allocation
    $permission: rw;
};
```

## 4. Memory Allocators

- Comprehensive memory allocation primitives:
  - `alloc(size)` / `dealloc(&ptr)`: High-level heap allocator with type safety.
  - `malloc(size)`: Raw uninitialized memory allocation.
  - `calloc(num, size)`: Zero-initialized contiguous memory allocation.
  - `valloc(size)`: Page-aligned virtual memory allocation.
  - `vdealloc(&ptr)`: Virtual memory release.
  - `vmalloc(size)`: High-capacity virtual memory address space reservation.
  - `vcalloc(num, size)`: Zero-initialized virtual page allocation.

```vetra
# Standard heap allocation
&buffer = alloc(65536);
dealloc(&buffer);

# Raw and zeroed allocation
&raw_block = malloc(1048576);
&zeroed_table = calloc(256, 128);

# Page-aligned virtual allocation
&aligned_page = valloc(4096);
&v_table = vcalloc(512, 4096);
vdealloc(&aligned_page);
```

## 5. Garbage Collection & Memory Defragmentation (gc, dfrag)

- `gc`: Triggers a synchronous or asynchronous garbage collection sweep.
- `dfrag`: Compacts fragmented heap arenas and coalesces free memory chunks.

```vetra
gc;                                  # full heap GC sweep
gc(session_heap_pool);               # pool-specific GC

dfrag;                               # compact memory heap
dfrag(fast_nvme_arena);              # compact persistent arena
```

---

# 9. CONTAINER MODIFICATION & METAPROGRAMMING

- **NOTE**: use `$` only when building containers for the first time and `@` for modifying them.

## 1. Dynamic In-Place Modification (@container.add, @container.chg, @container.rm)

```vetra
# Adding elements
@list: "active_sessions".add{
    "session_05";
}

# Modifying elements / buffer size
@buf: "packet_stream_fifo".chg{
    $size: 2048;
}

# Removing elements
@dict: "config_map".rm{
    "timeout";
}
```

## 2. Container Overloading ($overload)

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@queue: "priority_rx_queue"{
    $capacity: 8192;
}
```

## 3. Namespacing Containers (@namespace)

```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@queue: "priority_rx_queue"{
    $capacity: 8192;
}
```

---

# 10. CONCURRENCY, DMA TRANSFERS & HARDWARE INTEGRATION

## 1. SIME Vectorized Containers across GPU Lanes

- Containers can be allocated in contiguous vector batches and processed across GPU warps without boundary divergence:

```vetra
$bulk: ($name <- "vector_container_ops"; $model <- SIME){
    $pu: {$type: "gpu"; $cores: 2048; $threads: 4096;};

    Arr[float32:4096] data_vector;
    Arr[float32:4096] result_vector;

    $kernel: $fn:"vector_scale"(Arr[float32:4096] in_vec, float32 scale){
        result_vector = in_vec * scale;
        $ret result_vector;
    }
}
```

## 2. Direct Memory Access (DMA) Block Transfers (dma_copy)

- Performs asynchronous hardware memory transfers between buffers and devices without CPU intervention:

```vetra
dma_copy(
    from: &incoming_ring_buffer,
    to: &vram_staging_buffer,
    size: 16777216,
    channel: 0
);
```

## 3. Critical Section Protection (en, dis-en)

- Hardware register or container locking:

```vetra
dis-en intr;                         # enter atomic container update
r_control[0] = 1;
packet_stream_fifo.push(priority_event);
en intr;                             # restore interrupts
```

---

# 11. MULTI-SCALE ROUTINE FRAMES, CHANNELS, LATCHES & REORDER BUFFERS

To support Go-style concurrency alongside microprocessor-style execution at zero abstraction cost, the type system natively exposes five first-class runtime container/descriptor primitives:

## 1. Routine Context Descriptors (`$routine_frame`, `$micro_frame`, `$nano_reg_ctx`)

| Descriptor Type      | Size                              | `$vmem` Tier Placement        | Contents                                                                                                      |
| :------------------- | :-------------------------------- | :---------------------------- | :------------------------------------------------------------------------------------------------------------ |
| **`$routine_frame`** | `2 KB - 8 KB` (dynamic)           | `$tier2_dram`                 | Saved GPR/FPU callee registers, stack base/limit pointers, panic unwind landing pad, `$worker_pool` backlink. |
| **`$micro_frame`**   | `128 B - 512 B` (fixed `$struct`) | `$tier0_cache` / `$tier1_hbm` | Compact 16-bit `$tny-ptr` continuation state ID, live local variables, `$chan` wait node.                     |
| **`$nano_reg_ctx`**  | `64 B` (1 cache line / reg file)  | Hardware GPR / SIMD regs      | Immediate operands, predicate mask bits (`k0-k7`), and 64-bit return slot; zero heap allocation.              |

## 2. Typed Lock-Free Channels (`$chan<T>`) & Worker Pools (`$worker_pool`)

```vetra
# Unbuffered synchronous rendezvous channel (cap: 0)
$var: $chan[Signal, cap: 0] sync_handoff;

# Bounded cache-aligned MPMC ring channel in $vmem
$var: $chan[TaskPacket, cap: 8192] task_ring;

# Elastic M:N:K multi-scale worker pool descriptor
$worker_pool: "compute_swarm_pool" {
    $hyperthreads: 16;                 # Physical SMT threads pinned via @smt_affinity
    $os_threads: 8;                    # Underlying OS worker threads (M)
    $routine_cap: 500_000;             # Max live $routine / $micro_routine contexts
    $nano_ring_depth: 4096;            # Per-core $p0 nano-routine ring buffer
}
```

## 3. Hardware-Style Pipeline Latches (`$latch`) & Reorder Buffer (`$rob`)

- **`$latch[STAGE_A_STAGE_B]`**: Clocked/triggered double-buffered register container (`IF_ID`, `ID_EX`, `EX_MEM`, `MEM_WB`) holding instruction word, valid/bubble bit, branch prediction epoch, and forwarding tags.
- **`$rob[T, capacity: N]`**: Circular superscalar Reorder Buffer backed by `$vmem.$tier0_cache` allocating sequence IDs (`rob_idx`) at dispatch, tracking out-of-order completion flags (`completed = true`), and retiring contiguous committed entries strictly in program order (squashing speculative faults instantaneously).

```vetra
$latch[IF_ID]: "fe_latch" {
    $pc: uint64;
    $instr_word: uint64;
    $pred_taken: bool;
    $valid: bool;
    $bubble_injected: bool;
}

$rob[ExecResult, capacity: 128]: "ooo_commit_rob" {
    $head_idx: atomic[uint32];
    $tail_idx: atomic[uint32];
    $commit_width: 8;
    $flush_on_mispredict: true;
}
```

---

# 12. DECORATING CONTAINERS & BUFFERS VIA `$@` (`$std::routines`)

Plain containers (`$arr`, `$buf`, `$list`, `$queue`, `$dict`) can be upgraded transparently at declaration or usage sites by stacking `$@` decorators from `$std::routines` (`BoundedMpmcChanRing`, `ChaseLevWorkStealingDeque`, `CachePaddedWorkerSlotArray`, `SuperscalarReorderBuffer`), preserving `$borrow_checker` ownership while enabling multi-worker lock-free access.

---

## 9. Formal Buffer, Register & Tiered `$vmem` Lifecycle State Machine (`$stmac`)

Every hardware-bound buffer, register bank, and container slab managed by the Vetra memory controller obeys a deterministic `$stmac` where each state is explicitly modeled as an individual `$struct: $state_*`:

```vetra
# Explicit State Struct Definitions (1 $struct: $state_* per state)
$struct: $state_buf_unallocated { $requested_bytes: u64; $alignment: u16; }
$struct: $state_buf_reserved    { $vmem_base: u64; $tier_id: u8; $numa_node: u8; }
$struct: $state_buf_pinned      { $phys_pfn: u64; $dma_iova: u64; $reg_bank_mask: u16; }
$struct: $state_buf_streaming   { $head_idx: u64; $tail_idx: u64; $simd_width: u16; }
$struct: $state_buf_migrating   { $src_tier: u8; $dst_tier: u8; $pages_copied: u32; }
$struct: $state_buf_reclaimed   { $zeroized: bool; $epoch_retired: u64; }

$stmac: $name <- "hardware_buffer_tier_fsm" {
    $initial: $state_buf_unallocated;
    $terminal: $state_buf_reclaimed;

    $state: $state_buf_unallocated {
        $on: $ev_reserve -> $state_buf_reserved {
            $guard: $requested_bytes > 0;
            $action: { reserve_vmem_slab(); }
        }
    }
    $state: $state_buf_reserved {
        $on: $ev_pin -> $state_buf_pinned {
            $action: { lock_physical_pages(); }
        }
        $on: $ev_free -> $state_buf_reclaimed;
    }
    $state: $state_buf_pinned {
        $on: $ev_stream_start -> $state_buf_streaming;
        $on: $ev_tier_migrate -> $state_buf_migrating;
        $on: $ev_unpin        -> $state_buf_reserved;
    }
    $state: $state_buf_streaming {
        $on: $ev_tier_migrate -> $state_buf_migrating;
        $on: $ev_stream_stop  -> $state_buf_pinned;
    }
    $state: $state_buf_migrating {
        $on: $ev_migrate_done -> $state_buf_pinned {
            $guard: $pages_copied > 0;
        }
    }
    $state: $state_buf_reclaimed {
        $entry: { scrub_and_release_tlb(); }
    }
}

# Zero-Copy Register Spill & DMA Ring Transfer Pipeline
$pl: ($name <- "register_dma_ring_pipeline"; $threading <- SIME; $pipelining <- serial; $issue_width <- 4) {
    $tc: "dma_ring_tc_governor";
    $stage: "IF"  <- $nano_routine:"read_ring_head_ptr"()      |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"validate_bounds_tag"()     |> $latch[ID_EX];
    $stage: "EX"  <- $pico_routine:"simd_pack_reg_lanes"()     |> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"submit_io_uring_dma"()    |> $latch[MEM_WB];
    $stage: "WB"  <- $nano_routine:"advance_ring_tail_commit"();
}
```

### Canonical `Origin` Deduplication & `±Delta` Storage Across All Containers & Types

Every buffer, register bank, array (`$arr`, `$buf`), dynamic collection (`$list`, `$dict`, `$tuple`, `$set`), and user `$struct` keeps its **own distinct, independent logical `$vmem` address**, while [`__vetragot__`](dunder-variables-and-special-identifiers.md) (`memory-safety.md`) automatically deduplicates identical values into a **single shared physical `Origin`** and encodes similar values as **`Origin ± delta`** across `$tier0_cache` (CPU/GPU cache), `$tier1_vram` (GPU VRAM), `$tier2_dram` (Host RAM), `$tier3_cxl`, `$tier4_zram`, and `$tier5_storage` (NVMe Storage)—executing atomic Copy-on-Write / Re-Delta updates on writes so sibling containers/variables never alias or break.


---

# 13. TYPE ALIASES, NOMINAL NEWTYPES, UNIONS, NEVER TYPE & PAYLOAD ENUMS (`GAP-CONV-12`, `GAP-SD-02`)

## 1. Transparent Type Aliases (`$type`)
- **Syntax**: `$type: Alias = Target;` (or generic `$type: StringMap<V> = $dict[str, V];`).
- **Semantics**: `Alias` is **transparently identical** to `Target`—values of `Alias` and `Target` are freely interchangeable without casting, and `$typeid(Alias) == $typeid(Target)`.
- **Rules & Error Codes**:
  1. Recursive/cyclic `$type` definitions without indirection (e.g., `$type: Bad = (Bad, int32);`) are rejected at compile time with `E1000`-range `CyclicTypeAlias`.
  2. Generic parameters on `$type` are not checked for trait bounds until instantiation unless explicit constraints are attached.

## 2. Nominal Newtypes (`$newtype` / Tuple `$struct`)
- **Syntax**: `$newtype: Meter = float64;` or single-field tuple struct `$struct: Meter(float64);` (with optional `$derive(Eq, Ord, Hash, Copy)`).
- **Semantics**: Creates a **distinct nominal type** with **zero runtime overhead** (ABI-identical to the wrapped inner type).
- **Rules & Error Codes**:
  1. Implicit coercion between `Meter`, `Second`, and `float64` is forbidden (`E1000`-range `TypeMismatch`), preventing unit/domain confusion at compile time.
  2. Construction uses `Meter(12.5)` and unwrapping uses `.0` (or pattern matching `let Meter(v) <- m;`).

## 3. C-ABI Untagged `$union` (Unsafe-Gated Reads)
- **Syntax**: `$union: Name { FieldType1 f1; FieldType2 f2; ... }` (with optional `$@ repr(C)`).
- **Layout**: All fields share byte offset `0`; `sizeof(Name) == max(sizeof(f_i))` rounded up to `alignof(Name) == max(alignof(f_i))`.
- **Safety & Error Codes**:
  1. Field **writes** to `Copy` fields are safe; **reading** any `$union` field requires an explicit `$unsafe { ... }` block because the compiler does not track the active variant. Reading a `$union` field outside `$unsafe` triggers `E2000`-range `UnsafeUnionFieldAccess`.
  2. Non-`Copy` types with `$drop` destructors cannot be stored directly in a `$union` unless wrapped in `$ManuallyDrop[T]` (`E1000`-range).

## 4. Diverging Never Type (`!` / `$never`)
- **Syntax**: `!` (shorthand) or `$never` (canonical sigil).
- **Semantics**: The uninhabited bottom type ($\bot$) representing computations that never return normally (`$panic(...)`, `process::exit(...)`, infinite `loop {}` without `break`, or `return`/`break`/`continue` expressions).
- **Rules & Error Codes**:
  1. `!` coerces implicitly to **any** type `T`, enabling `$var: int32 x <- match opt { Some(v) => v, None => $panic("missing") };`.
  2. Attempting to construct or allocate a value of type `!` directly, or storing it in a non-diverging field without uninhabited enum optimization, is rejected (`E1000`-range).

## 5. Data-Carrying `$enum` Payloads & `ErrorKind` / `kind()` Pairing (`GAP-SD-02`)
Vetra formally supports **two** complementary `$enum` error/variant patterns:
1. **Algebraic Data-Carrying `$enum` Variants (`Variant(T)` / `Variant { ... }`)**:
   - Variants may carry tuple payloads `Timeout(uint64)` or struct payloads `InvalidHeader { str field; uint16 code; }` alongside unit variants `Closed`.
   - Represented as a tagged union (discriminant + aligned payload); `match` / `if let` must be exhaustive (`E1000`-range `NonExhaustiveMatch`).
2. **C-ABI `u16` Code `$enum` + Paired `$struct` with `.kind()`**:
   - Used across `$std::db`, `$std::file`, `$std::net`, and `$std::crypto` where fixed `u16` error codes and flat ABI structs are required:
     - Define `$enum: FooErrorKind : uint16 { NotFound = 1, Timeout = 2, ... }`.
     - Define `$struct: FooError { FooErrorKind kind; uint16 code; str message; }` with `$mtd: kind(&self) -> FooErrorKind { $ret self.kind; }`.

```vetra
# 1. Transparent type alias & nominal newtype
$type: ByteSlice = &[uint8];
$newtype: Milliseconds = uint64;
$newtype: Seconds      = uint64;

# 2. C-ABI untagged $union (unsafe-gated field reads)
$union: RegisterWord {
    uint64 raw;
    float64 f64_view;
    Arr[uint8:8] bytes;
}

# 3. Data-carrying $enum (GAP-SD-02)
@error_band("E60040..E60059")
$enum: TransportError {
    TimedOut(Milliseconds),
    ProtocolFault { uint16 code; str detail; },
    Disconnected
}

# 4. Paired u16 $enum + $struct with kind() (GAP-SD-02)
@error_band("E60060..E60079")
$enum: StorageErrorKind : uint16 {
    NotFound   = 60061,
    Permission = 60062,
    Corrupted  = 60063
}

$struct: StorageError {
    StorageErrorKind _kind;
    str message;
    $mtd: kind(&self) -> StorageErrorKind { $ret self._kind; }
}

# 5. Diverging never type (!) / $never
$fn: "abort_with"(str msg) -> ! {
    $panic(msg);
}

$fn: "decode_and_check"(RegisterWord w, Option[uint64] limit) -> uint64 {
    $var: uint64 max_val <- match (limit) {
        Option::Some(v) => v,
        Option::None    => abort_with("limit required"),  # ! coerces to uint64
    };
    $var: uint64 bits <- $unsafe { w.raw };               # $union read inside $unsafe
    $ret if (bits > max_val) { max_val } else { bits };
}
```

---

# 14. SUPPLEMENTAL REFERENCE: TYPE CONVERSIONS, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 1. Cross-Language Scalar, Register & Buffer Comparison

| Concept | Vetra | C (C23) | C++ (C++23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Fixed-width integers | `int4`..`int8k`, `uint4`..`uint16k` | `int8_t`..`int64_t`, `_BitInt(N)` | `std::int8_t`..`uint64_t` | Arbitrary-precision `int` | `i8`..`i128`, `u8`..`u128` | `byte`..`long`, `BigInteger` |
| Micro-floats & extended floats | `float4`..`float16k` (E4M3, E5M2, bf16, fp128) | `float`, `double`, `_Float16` | `std::float16_t`..`float128_t` | `float` (64-bit) | `f32`, `f64` (`f16`/`f128` nightly) | `float`, `double` |
| Complex numbers | `cmplx-int*`, `cmplx-float*` | `_Complex` | `std::complex<T>` | `complex` (f64) | `num_complex::Complex` | library |
| Bitfields / HW registers | `REG[size]` (`$reg`) | `struct { unsigned x:4; }` | `std::bitset<N>` | `int` bitmasks | `bitflags!` / packed structs | `BitSet` |
| Streaming buffers | `BUF[topology:dtype:size]` (9 topologies) | ring buffer (manual) | `boost::circular_buffer` | `collections.deque(maxlen=N)` | `VecDeque` / ringbuf | `ArrayBlockingQueue` |
| Compressed pointers | `$tny-ptr` | pointer compression (JVM/V8) | offset_ptr | N/A | `NonZeroU32` index | CompressedOops |
| Type alias / Newtype | `$type` / `$newtype` | `typedef` | `using` | `type` / `NewType` | `type` / tuple `struct` | None |
| Untagged union / Never | `$union` (`$unsafe` read) / `!` (`$never`) | `union` / `_Noreturn` | `union` / `[[noreturn]]` | `NoReturn` / `Never` | `union` / `!` | None |
| Payload `$enum` | `$enum` `Variant(T)` & `u16`+`$struct` | tagged `struct`+`union` | `std::variant` | `Union` / `@dataclass` | `enum` `Variant(T)` | `sealed interface` + `record` |

## 2. Type Conversion & Promotion Rules
1. **No Implicit Narrowing**: Assigning a wider integer or float (`int64` -> `int32`, `float64` -> `float32`) or mixing signed and unsigned operands implicitly is a compile-time type error (`E1000`-range); use explicit checked or bit-exact casts (`$std::cast` / `(T)expr` / `expr as T`).
2. **Sub-Byte & Multi-Limb Integers**:
   - `int4`/`uint4` pack 2 elements per byte inside arrays/buffers (`Arr[uint4:N]`, `$buf`), or widen to 8/32-bit GPRs during scalar ALU ops.
   - `int128`..`int8k` lower to multi-limb arithmetic or wide vector registers (AVX-512 / SVE2) with constant-time carry propagation when tagged `$const_time`.
3. **Buffer Overflow/Underflow Semantics**: Bounded `BUF[FIFO:N]` / `LIFO` / `SISO` return `bool` / `Result` on non-blocking `try_push`/`try_pop` and trap or overwrite-oldest only when configured with `$ring_overwrite: true`.

## 3. Edge Cases, Performance & Testing Guidance
- **Micro-Float Saturation (`float4`, `float8` E4M3)**: E4M3 has no `Inf` representation (saturates or encodes `NaN` at `0x7F`/`0xFF`); E5M2 preserves IEEE `Inf`/`NaN` semantics.
- **`$tny-ptr` Bounds**: Tiny pointers encode offsets relative to an arena base in `$vmem`; exceeding the arena span traps at compile/runtime rather than wrapping silently.
- **Testing**: Test `int4`/`uint4` packing boundaries, multi-limb carry/borrow at 64/128/256/512-bit boundaries, all 9 `$buf` topologies under concurrent producers/consumers, and `$tny-ptr` arena boundary checks.

## 4. Cross-Links
- Constants & literals matrix: [`containers-and-constants.md`](containers-and-constants.md)
- Memory ops & safe casting: [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md)
- Collections & data structures: [`collections-and-data-structures.md`](collections-and-data-structures.md)
