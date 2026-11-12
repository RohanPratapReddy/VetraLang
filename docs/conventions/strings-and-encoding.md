# END-TO-END STRINGS, ENCODINGS & ESCAPE SEQUENCES SPECIFICATION

- **NOTE**: This specification defines the complete syntax, character bit-widths, memory representations, escape characters, typed formatting specifiers, and string manipulation conventions of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ESCAPE CHARACTERS & TYPED FORMAT SPECIFIERS

Vetra standardizes 9 core escape sequences serving dual roles: standard whitespace/layout formatting and typed data-type interpolation specifiers.

## 1. Complete Escape Sequences Table

| Escape Sequence | Semantic Name | Category | Description | Hardware / Byte Representation |
| :--- | :--- | :--- | :--- | :--- |
| `\n` | Line Feed / Newline | Layout | Moves cursor/stream to the beginning of the next line | ASCII `0x0A` (`LF`) |
| `\S` | Explicit Space-Bar | Layout / Token | Explicit non-collapsing whitespace symbol | ASCII `0x20` (`SPACE`) |
| `\t` | Horizontal Tab | Layout | Advances cursor to the next horizontal tab-stop (default 4 columns) | ASCII `0x09` (`HT`) |
| `\d` | Integer Specifier | Format Specifier | Formats and interpolates signed integer values (`int4`–`int8k`) | Value-to-string decimal formatting |
| `\f` | Float Specifier | Format Specifier | Formats and interpolates floating-point values (`float4`–`float16k`) | IEEE-754 decimal / scientific notation |
| `\c` | Character Specifier | Format Specifier | Formats and interpolates single character values (`char8`, `char16`, `char32`) | Unicode scalar code-point |
| `\s` | String Specifier | Format Specifier | Formats and interpolates string slices and text sequences (`str`) | UTF-8 byte stream copy |
| `\u` | Unsigned Specifier | Format Specifier | Formats and interpolates unsigned integers (`uint4`–`uint16k`) | Unsigned decimal / hexadecimal formatting |
| `\j` | Complex Specifier | Format Specifier | Formats and interpolates complex numbers (`cmplx-int*`, `cmplx-float*`) | Cartesian string formatting ($a + bj$) |

## 2. Layout Escape Sequences (\n, \S, \t)
- `\n`: Inserts a platform-independent newline sequence.
- `\S`: Explicitly designates an intentional whitespace character. In string templates, parsers, and regular expressions, `\S` prevents whitespace stripping or minifier compression.
- `\t`: Inserts a horizontal tab-stop boundary.

```vetra
# Layout formatting example
str report_header = "ID\t\tMetric_Name\t\tStatus\n";
str spaced_output = "Field1\S\SField2\S\SField3\n";
```

## 3. Typed Data-Type Interpolation Specifiers (\d, \f, \c, \s, \u, \j)
Vetra utilizes inline typed escape characters for type-safe string interpolation:
- `\d`: Ingests any signed integer operand (`int8`, `int32`, `int64`, `int512`).
- `\f`: Ingests any floating-point operand (`float16`, `float32`, `float64`, `float128`).
- `\c`: Ingests any single character operand (`char8`, `char16`, `char32`).
- `\s`: Ingests any string slice (`str`).
- `\u`: Ingests any unsigned integer operand (`uint8`, `uint32`, `uint64`).
- `\j`: Ingests any complex number operand (`cmplx-float32`, `cmplx-float64`).

```vetra
int32 sensor_id = 42;
float64 temperature = 98.65;
char8 unit = 'C';
uint32 packets = 1048576;
cmplx-float64 impedance = 50.0 + 12.5j;

# Typed string interpolation using escape formatters
str log_entry = format("Sensor [\d]: Temp = \f\c, Total Packets = \u, Impedance = \j\n",
                       sensor_id, temperature, unit, packets, impedance);
```

---

# 2. CHARACTER DATA-TYPES & UNICODE ENCODINGS (char8, char16, char32)

Vetra defines 3 distinct character primitives providing precise control over memory footprint and Unicode code-point widths.

## 1. Character Type Hierarchy

| Type | Bit-Width | Standard Encoding | Memory Size | Valid Range | Use Cases |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `char8` / `utf-8` | 8 bits | UTF-8 Scalar Unit | 1 byte | `0x00`–`0xFF` (ASCII & multi-byte UTF-8 units) | High-density text streams, ASCII protocols, network packets |
| `char16` / `utf-16` | 16 bits | UTF-16 Code Unit | 2 bytes | `0x0000`–`0xFFFF` (BMP code points & surrogate pairs) | Windows API interoperability, Java / C# runtime bridges |
| `char32` / `utf-32` | 32 bits | UTF-32 Code Point | 4 bytes | `0x00000000`–`0x0010FFFF` (Full Unicode code space) | Direct constant-time code-point indexing, glyph processing |

## 2. Character Declarations & Code-Point Literals

```vetra
char8  ascii_char   = 'A';
char16 wide_char    = 'Ω';
char32 unicode_char = '🚀';

# Numeric code-point conversions
uint32 codepoint = (uint32)unicode_char; # yields 0x1F680
```

---

# 3. STRING DATA-TYPE (`str`) & MEMORY ARCHITECTURE

## 1. The `str` Memory Representation
A string (`str`) in Vetra is a verified, fat pointer slice allocated within Unified Virtual Memory (`$vmem`):
- `data_ptr`: 64-bit reference into `$vmem` pointing to a contiguous sequence of `char8` (UTF-8 bytes).
- `length`: 64-bit integer representing the number of valid UTF-8 bytes.
- `capacity`: 64-bit integer representing allocated buffer capacity in `$vmem`.

```vetra
$struct: $string_descriptor {
    $data_ptr: &$vmem.char8;
    $length: uint64;
    $capacity: uint64;
    $encoding: uint8;                # 0 = UTF-8, 1 = UTF-16, 2 = UTF-32
}
```

## 2. Memory Tier Placement in $vmem
- **Read-Only String Literals**: Stored in immutable `$vmem.$tier0_cache` or `$rodata`.
- **Dynamic Resizable Strings**: Allocated in `$vmem.$tier2_dram` or `$vmem.$tier1_vram` with automatic borrow-check tracking.
- **Persistent Text Corpora**: Mapped via kernel-bypass direct I/O into `$vmem.$tier5_storage`.

```vetra
# Allocating string in specific memory tier
$own str telemetry_log @tier_hint(dram) = "System telemetry stream ignited.\n";
```

## 3. String Slicing & Zero-Copy Substrings
- Slicing a string produces a borrowed sub-slice without allocating new memory:

```vetra
$own str full_message = "ERROR: Sensor fault detected at cycle 1084\n";

# Zero-copy borrowed slice with explicit lifetime
$ref(&str) prefix = full_message[0..5]; # references "ERROR"
```

---

# 4. RAW STRINGS, MULTI-LINE LITERALS & REGEX INTEGRATION

## 1. Raw String Literals (`r"..."`)
- Raw strings preserve escape sequences literally without parsing backslashes:

```vetra
# Raw string preserves backslashes for regex patterns and file paths
str regex_pattern = r"(\S+)\s*=\s*(\d+)";
str windows_path  = r"C:\Registrar\Language\Runtimes";
```

## 2. Multi-Line Text Blocks
- Multi-line strings preserve formatting and line breaks cleanly:

```vetra
str sql_query = '''
    SELECT sensor_id, temperature, voltage
    FROM telemetry_table
    WHERE cycle_count > \d
    ORDER BY timestamp ASC;
''';
```

## 3. Integration with Regular Expressions (`regular-expressions`)
- The `regular-expressions` state machine model compiles regex strings into deterministic finite automata (DFA), where every state is strictly defined as an individual `$struct`:

```vetra
$struct: $state_match_start {
    $id: 0;
    $expected_char: 'E';
}

$struct: $state_match_error {
    $id: 1;
    $expected_char: 'R';
}

$struct: $state_utf8_lead_byte {
    $id: 2;
    $expected_len: uint8;
}

$struct: $state_utf8_continuation {
    $id: 3;
    $remaining_bytes: uint8;
}

$struct: $state_format_specifier_parsed {
    $id: 4;
    $specifier_code: char8;
}

$struct: $state_string_interned {
    $id: 5;
    $rodata_hash: uint64;
}

$stmac: ($name <- "error_regex_dfa"; $model <- "regular-expressions"){
    $current_state: &$state_match_start;

    $transition: ($from <- &$state_match_start, $to <- &$state_utf8_lead_byte, $guard <- (byte_val >= 0x80)) {
        $current_state <- &$state_utf8_lead_byte;
    }
    $transition: ($from <- &$state_utf8_lead_byte, $to <- &$state_utf8_continuation, $guard <- (cont_valid == true)) {
        $current_state <- &$state_utf8_continuation;
    }
    $transition: ($from <- &$state_utf8_continuation, $to <- &$state_string_interned, $guard <- (codepoint_complete == true)) {
        $current_state <- &$state_string_interned;
    }
}
```

---

# 5. STRING OPERATIONS & HARDWARE-ACCELERATED ENCODING

## 1. SIMD-Accelerated String Operations
- Hardware vector units (AVX-512 / ARM NEON) accelerate string operations across `$vmem`:
  - `strlen`: 64-byte parallel null-terminator search via AVX-512 mask registers (`K0`).
  - `strcmp`: 64-byte vector comparison producing instant similarity masks.
  - `to_upper` / `to_lower`: Vectorized ASCII bit-flipping across 512-bit registers.

## 2. UTF-8 Validation & Transcoding
- The runtime verifies UTF-8 byte sequences in parallel:
  - Validates leading byte masks (`110xxxxx`, `1110xxxx`, `11110xxx`) and continuation bytes (`10xxxxxx`).
  - Converts between `char8` (UTF-8), `char16` (UTF-16), and `char32` (UTF-32) with zero memory allocations when writing into pre-sized buffers.

---

# 6. PIPELINED SIMD UTF-8 VALIDATION & FORMATTER (`$pl` / `$tc`)

```vetra
$pl: SimdUtf8TranscodePipeline ($mode: $parallel, $topology: $SIME, $tc: "utf8_simd_tc") {
    $stage: LeadMaskStage ($routine: $pico_routine) -> uint64;
    $stage: SurrogateDecodeStage ($routine: $nano_routine) -> char32;
    $stage: FormatInterpolateStage ($routine: $micro_routine) -> str;
}
```

---

# 7. EINSTEIN EQUATION STRING PARSING (`$einsum`) & TENSOR STRING FORMATTING

The string subsystem works closely with the [Regex Parser Engine](../engines/regex-parser-engine.md) (`regex-parser-engine.md`) and the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`) to parse algebraic equations and format multi-dimensional arrays:

1. **Einstein Summation Equation Parsing (`$einsum`)**:
   - Equation strings (e.g., `"bij,bjk->bik"`, `"i,j->ij"`, `"...ij,...jk->...ik"`) are scanned using a SIMD-accelerated regex pattern matching subscript tokens `[a-zA-Z]+|\.\.\.`, operand separators `,`, and the output projection arrow `->`.
   - Whitespace is stripped zero-copy, and malformed equations emit `E9005` (`ERR_TENSOR_EINSUM_PARSE_ERROR`) with exact column error indicators.
2. **Matrix, Tensor & Diagonal View Formatting**:
   - Tensors, eigenvalues (`$eigval`), eigenvectors (`$eigvec`), and virtual diagonal tensors (`$diagconv`) support pretty-printing via `format()`, `$fmt`, `println()`, and LaTeX export:

```vetra
# Parsing einsum equation string
$var: Tensor[float32:3] Y <- $einsum("bij,bjk->bik", A, B);

# Formatting tensor matrices & virtual diagonal views
$var: Mat[float32] D <- $diagconv(u);
println("Virtual Diagonal Matrix:\n{}", D.to_string(precision: 4));
println("LaTeX Export:\n{}", D.to_latex());
```



---

# 8. MATHEMATICAL STRING PARSING & FORMATTING FOR `$vec`, `$mat`, `$tensor`, `$poly`

The string subsystem provides native serialization, pretty-printing, and algebraic equation parsing for mathematical containers ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

```vetra
// 1. Vector Formatting
$var: v <- $vec<f64, 3>[1.5, -2.25, 0.0]
$var: str_v <- v.to_string(precision: 2)           // "[1.50, -2.25, 0.00]"

// 2. Matrix Formatting & LaTeX Generation
$var: M <- $mat<f64, 2, 2>[[1.0, 2.0], [3.0, 4.0]]
$var: str_m <- M.to_string()                       // "[[1.0, 2.0], [3.0, 4.0]]"
$var: ltx_m <- M.to_latex()                        // "\begin{bmatrix} 1.0 & 2.0 \\ 3.0 & 4.0 \end{bmatrix}"

// 3. Polynomial Algebraic String Parsing & Formatting
$var: p <- $poly<f64>[2.0, -3.0, 1.0]              // x^2 - 3x + 2
$var: str_p <- p.to_algebraic_string()             // "x^2 - 3x + 2"

// Parsing polynomial string representation into $poly container
$var: parsed_p <- $poly<f64>::parse("3x^3 - 5x + 4")
$var: deg <- parsed_p.degree()                     // 3
```
