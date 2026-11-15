# VBF TEXTUAL FORM: `.vbfs`

- **NOTE**: `.vbfs` is the stable textual form of VBF, for tooling, diffing, review and tests. It is a **tool format**, not part of a module (like `.vasm` for `.vmar`, [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 11). This file decides its relation to the compiler's `.vir`, defines its grammar, its operand syntax for every template letter, the canonical printing rules and the round-trip guarantees. Status: **DESIGN**. A complete example is in [`18-worked-example.md`](18-worked-example.md).
- **NOTE (decision)**: **yes, a text form is defined**, and it is a **new dialect, not `.vir`**. Reasons: `.vir` is a printing of in-memory VIR and may contain names, LIR constructs and non-canonical numbering; `.vbfs` must be **one-to-one with the bytes of a canonical module**. Operation mnemonics are the VIR names so a reader of `.vir` recognizes them ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.1); a converter `vbf dis --vir` that prints the `.vir` dialect is proposed in [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md).

## Table of Contents

1. [Design Rules](#1-design-rules)
2. [Lexical Structure](#2-lexical-structure)
3. [Grammar](#3-grammar)
4. [Operand Syntax by Template Letter](#4-operand-syntax-by-template-letter)
5. [Declarations](#5-declarations)
6. [Canonical Printing](#6-canonical-printing)
7. [Round-Trip Guarantees](#7-round-trip-guarantees)
8. [Assembler Modes and Diagnostics](#8-assembler-modes-and-diagnostics)
9. [Debug Sections in Text](#9-debug-sections-in-text)
10. [Cross-Links](#10-cross-links)

---

# 1. Design Rules

| Rule | Detail |
| :--- | :--- |
| line oriented | one declaration, block header or instruction per line; blank lines and `#` comments are ignored |
| explicit ids | every id (type, constant, function, value, block) is printed as its number so the text maps to bytes without inference |
| names are text | identifiers appear as text in quotes (`"sum_to"`) or as paths; the 6-bit packing is a byte-level matter and invisible here |
| no abbreviations | each operation prints with all its operands in template order |
| `LF` line endings, UTF-8 | the only non-ASCII bytes allowed are inside comments and quoted debug text |
| deterministic | the disassembler output is a pure function of the module bytes |

# 2. Lexical Structure

| Token | Form |
| :--- | :--- |
| comment | `#` to end of line |
| integer | decimal `-?[0-9]+` or hexadecimal `0x[0-9a-fA-F]+` |
| type id | `%t` followed by decimal |
| constant id | `%c` followed by decimal |
| data id | `%d` followed by decimal |
| value | `%v` followed by decimal (an absolute value number; the assembler converts to distance) |
| block | `bb` followed by decimal |
| function | `@f` followed by decimal |
| global | `@g` followed by decimal |
| import | `@i` followed by decimal |
| name | `"..."` double-quoted path of identifier segments joined by `::`; a leading `$std::` marks `root`; characters outside the 6-bit alphabet (and `::`, `$std`) are a lexical error |
| text string | `"..."` with `\"`, `\\`, `\n`, `\xNN` escapes (used only for debug text) |
| mnemonic | `[a-z][a-z0-9_.]*` |
| flag word | `[a-z_]+` (such as `seqcst`, `volatile`, `contract`) |

# 3. Grammar

The header words map to binary values as follows: `endian little` is `0`, `big` is `1`, `erased` is `2`; `ptr-width erased` is `0`, a number is that width in bits; `profile` words are `dev`, `release`, `bootstrap`, `baremetal` (`0` to `3`); `opt` words are `0` to `3`, `s`, `z` (`0` to `5`).

```ebnf
module      = header { declaration } ;
header      = "vbf" version NL
              "flags" { flagword } NL
              "features" [ featurelist ] NL
              "module" name "version" int "." int "." int
                       "profile" word "opt" word
                       "ptr-width" ( "erased" | int ) "endian" ( "erased" | "little" | "big" )
                       [ "entry" func ] NL ;
declaration = typedecl | constdecl | datadecl | importdecl | globaldecl
            | funcdecl | exportdecl | variantdecl | requiredecl | debugblock ;
typedecl    = "type" typeid "=" typebody NL ;
typebody    = "i" int | "intptr" | "f16" | "bf16" | "f32" | "f64" | "f80" | "f128"
            | "ptr" "(" typeid "," "tier" int ")"
            | "vec" "(" typeid "," int ")" | "svec" "(" typeid "," int ")"
            | "array" "(" typeid "," int ")" | "handle" "(" typeid ")"
            | "void" | "never"
            | "struct" "{" structattr "}" "(" [ typeid { "," typeid } ] ")"
            | "union" "{" structattr "}" "(" typeid { "," typeid } ")"
            | "fn" "(" [ typeid { "," typeid } ] ")" "->" typeid
            | "fnvar" "(" [ typeid { "," typeid } ] ")" "->" typeid ;
structattr  = "layout" ( "auto" | "c" | "packed" | "transparent" ) [ "align" int ] [ "name" name ] ;
constdecl   = "const" constid "=" constbody NL ;
constbody   = "int" typeid int | "float" typeid hexbytes | "dataaddr" dataid int
            | "zero" typeid | "aggregate" typeid "(" [ constid { "," constid } ] ")"
            | "wideint" typeid hexbytes ;
datadecl    = "data" dataid "=" ( "text" string | "bytes" hexbytes ) "align" int NL ;
importdecl  = "import" ( "fn" | "data" | "native" ) importid name name ":" typeid
              { "weak" | "c" | "pinned" hex64 | "cap" int } NL ;
globaldecl  = "global" globalid ":" typeid { "mutable" | "threadlocal" | "weak" | "readonly"
              | "zeroinit" | "variantset" } [ "align" int ] [ "init" constid ] NL ;
funcdecl    = "fn" funcid ":" typeid { "weak" | "c" | "cold" | "noreturn" | "pure"
              | "inline_always" | "inline_never" | "kernel" | "variantset" }
              [ "{" NL { block } "}" ] NL ;
exportdecl  = "export" ( "fn" | "global" ) name "=" ( funcid | globalid ) NL ;
block       = blockid "(" [ param { "," param } ] ")" { "pad" | "cold" | "loop" } ":" NL { instruction } ;
param       = valueid ":" typeid ;
instruction = [ valueid "=" ] mnemonic [ operand { "," operand } ] { flagword } NL ;
operand     = valueid | typeid | int | blockid | edge | funcid | globalid | importid | constid
            | "[" [ valueid { "," valueid } ] "]" ;
edge        = blockid "(" [ valueid { "," valueid } ] ")" ;
```

`NL` is a line end; `hexbytes` is `0x` followed by an even number of hex digits; `hex64` is `0x` followed by 64 hex digits. Declarations of variant sets and requirements use the forms of Section 5.

# 4. Operand Syntax by Template Letter

| Letter | Text | Example |
| :-: | :--- | :--- |
| `v` | `%vN` | `%v3` |
| `t` | `%tN` | `%t0` |
| `s`, `u` | integer | `-5`, `0x20` |
| `b` | integer, or a word where a byte table defines names | `fcmp`: `olt`; `vec.reduce`: `add`; `target.query`: `cache_line_bytes` |
| `B` | `bbN` | `bb2` |
| `E` | `bbN(%v..)` | `bb1(%v5, %v7)` |
| `F`, `G`, `I`, `C` | `@fN`, `@gN`, `@iN`, `%cN` | `@f3` |
| `L` | `[%v1, %v2]` | `[%v4, %v5]` |
| `m` | trailing flag words and `align N`: `align 4`, `align natural`, `volatile`, `nontemporal`, `nonnull`, `noalias` | `load %t0, %v3 align 4 volatile` |
| `f` | trailing flag words `contract`, `fast` | `fadd %v1, %v2 contract` |
| `o` | one of `relaxed`, `acquire`, `release`, `acqrel`, `seqcst` as an operand word | `atomic.load %t0, %v3, acquire` |

Mnemonics are those of [`6-operation-set.md`](6-operation-set.md); an `fcmp` prints as `fcmp olt, %v1, %v2`. A `switch` prints as `switch %v1, bb4(), 2, 0, bb5(), 7, bb6(%v2)` (selector, default edge, case count, then value and edge pairs). A call result edge of `invoke` is implicit: `invoke @f2 [%v1] , bb5(), bb9()`.

# 5. Declarations

| Declaration | Notes |
| :--- | :--- |
| variant set | `variants fn @f4 = [ (pred 0, @f5), (pred 1, @f6) ]` and `variants global ...`; predicates are printed first as `pred 0 = all(arch "aarch64", os "linux")`, `pred 1 = true` with keys `arch os env vendor endian pointer_width feature` (the value of `pointer_width` is a number) |
| requirements | `require pred 2` lines |
| ids | declarations are printed in id order; ids are consecutive from 0 |
| entry | `entry @f0` in the header |
| debug blocks | Section 9 |

# 6. Canonical Printing

The disassembler prints a canonical module in a fixed order: header, types, constants, data, imports, globals, functions (declaration, then body), exports, variants, requirements, debug blocks. Block parameters print as `%vN: %tM`; the entry block lists the function parameters (they must match the function type). Instructions with a result print `%vN = ...` with `N` the value number; the numbers print in layout order and are consecutive. Operand values print by **absolute** number; the encoding's distance form is an implementation detail of the binary encoding. Flag words print in the order of the tables of [`6-operation-set.md`](6-operation-set.md). A name prints with `::` between segments. Hexadecimal constants print in lowercase with the minimal number of bytes.

# 7. Round-Trip Guarantees

| Guarantee | Statement |
| :--- | :--- |
| binary to text to binary | `assemble(disassemble(m)) == m` byte for byte for every **canonical** module `m` |
| text to binary to text | `disassemble(assemble(t)) == t` for every text `t` that the disassembler could have printed |
| non-canonical modules | the disassembler prints them faithfully; the assembler in `--strict` mode reproduces them; in default mode it canonicalizes |
| comments | not preserved (a tool format) |
| hashes | the assembler recomputes `core_hash` and `full_hash`; text carries no hash lines (a `# core_hash ...` comment line may be printed by `inspect` for humans) |

# 8. Assembler Modes and Diagnostics

| Mode | Behaviour |
| :--- | :--- |
| default | accepts ids in any order, recomputes canonical ids by the traversal of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md), sorts names, writes a canonical module |
| `--strict` | requires that ids and order **are** canonical and that the text equals what the disassembler prints; otherwise reports the first difference; used for golden tests |
| `--no-verify` | skips the verifier (for building negative tests) |
| diagnostics | `file:line:col: message` for lexical and grammar errors; verifier failures print the payload of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 6 mapped back to the text line |

Deliberate-corruption directives (the analogue of the `.vasm` `.corrupt`) are **not** part of `.vbfs`; negative tests mutate bytes with the tool's `patch` subcommand ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)).

# 9. Debug Sections in Text

```text
debug names
  fn @f0 "sum_to"
  value @f0 %v2 "acc"
  block @f0 bb1 "loop_head"
debug lines
  @f0 bb0 0 file 0 line 4 col 5
debug sources
  file 0 "demo_sum.vtra" sha256 0x...
```

Names in `debug names` obey the alphabet rules; text in `debug sources` and doc strings is quoted text. Debug blocks print only when the module has debug sections and the disassembler is run without `--no-debug`.

# 10. Cross-Links

[`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`6-operation-set.md`](6-operation-set.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`18-worked-example.md`](18-worked-example.md) · [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
