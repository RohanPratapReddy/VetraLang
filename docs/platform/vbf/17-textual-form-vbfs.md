# VBF TEXTUAL FORM: `.vbfs`

- **NOTE**: `.vbfs` is the stable textual form of VBF, for tooling, diffing, review and tests. It is a **tool format**, not part of a module (like `.vasm` for `.vmar`, [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 11). This file decides its relation to the compiler's `.vir`, defines its grammar, its operand syntax for every template letter, the canonical printing rules and the round-trip guarantees. Status: **DESIGN** (version 2.0, extended for Unified 64-Bit Word Framing and UVCF bulk literals). A complete example is in [`18-worked-example.md`](18-worked-example.md).
- **NOTE (decision)**: **yes, a text form is defined**, and it is a **new dialect, not `.vir`**. Reasons: `.vir` is a printing of in-memory VIR and may contain names, LIR constructs and non-canonical numbering; `.vbfs` must be **one-to-one with the bytes of a canonical module**. Operation mnemonics are the VIR names so a reader of `.vir` recognizes them ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.1); a converter `vbf dis --vir` that prints the `.vir` dialect is proposed in [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md).
- **NOTE (SDO canonical form)**: version 2 prints every instruction in the **SDO form** `(sources) -> dest : op` (sources, destination, operation; decision Q5). Each opcode table of [`6-operation-set.md`](6-operation-set.md) has a `dest_class` column (`value`, `effect`, `control`) that fixes the destination: `%vN`, `-` or `ctl`. The binary format is not changed by the text form: the destination of a value is implicit in the binary (it is the next value number), the text only makes it visible. **There are no names in the text**: entities print as `@eN`, imports by identity hash, and there is no module name.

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
10. [Unified 64-Bit Word Notation and UVCF Bulk Literals](#10-unified-64-bit-word-notation-and-uvcf-bulk-literals)
11. [Cross-Links](#11-cross-links)

---

# 1. Design Rules

| Rule | Detail |
| :--- | :--- |
| line oriented | one declaration, block header or instruction per line; blank lines and `#` comments are ignored |
| explicit ids | every id (type, constant, entity, value, block) is printed as its number so the text maps to bytes without inference; entities are `@eN` with `N` the **assigned** uid |
| no names | the text contains no module name, no export or import name, no struct name, no predicate name: imports print their identity hash, predicates print registry numbers (the 6-bit packing and every name pool are gone from the format) |
| SDO form | every instruction is `(sources) -> dest : mnemonic [flagwords]`; sources are in template order; the destination follows the `dest_class` of the opcode |
| derived block headers | a block header prints the **derived** parameters (they are not in the binary); `pad`, `cold` and `loop` words do not exist |
| no abbreviations | each operation prints with all its operands in template order; a compact or immediate form prints under its own mnemonic (`iconst.32`, `add.i`, `brcmp.slt`, `store.i`, `load.n`) |
| `LF` line endings, UTF-8 | the only non-ASCII bytes allowed are inside comments and quoted data text |
| deterministic | the disassembler output is a pure function of the module bytes |

# 2. Lexical Structure

| Token | Form |
| :--- | :--- |
| comment | `#` to end of line |
| integer | decimal `-?[0-9]+` or hexadecimal `0x[0-9a-fA-F]+` |
| immediate | `#` followed by an integer: `#0`, `#-5`, `#0x30` (an immediate source) |
| type id | `%t` followed by decimal |
| constant id | `%c` followed by decimal |
| data id | `%d` followed by decimal |
| value | `%v` followed by decimal (an absolute value number; the assembler converts to distance) |
| block | `bb` followed by decimal (the layout index) |
| entity | `@e` followed by decimal (the assigned uid; replaces `@f`, `@g`, `@i`) |
| destination | a value (`%vN`), `-` (no value) or `ctl` (a terminator) |
| module identity | `0x` followed by 64 hex digits (a module `core_hash`) or 8 hex digits (a native namespace id) |
| 64-bit VBF word | `0xCC_HHHHHH_PPPPPPPP` (16 hex digits grouped as 8-bit MSB classifier `CC`, 24-bit header `HHHHHH`, 32-bit payload/IDs `PPPPPPPP`) |
| UVCF bulk literal | `uvcf(...)` container header followed by `[ ... ]` or `compressed(...)` frame for `CNST`/`DATA`, tensors, and `INOD`/`ELNK` arrays |
| data text | `"..."` with `\"`, `\\`, `\n`, `\xNN` escapes; used only for the content of a `data` blob |
| mnemonic | `[a-z][a-z0-9_.]*` |
| flag word | `[a-z_]+` (such as `seqcst`, `volatile`, `contract`, `natural`) |

# 3. Grammar

The header words map to binary values as follows: `endian little` is `0`, `big` is `1`, `erased` is `2`; `ptr-width erased` is `0`, a number is that width in bits; `profile` words are `dev`, `release`, `bootstrap`, `baremetal` (`0` to `3`); `opt` words are `0` to `3`, `s`, `z` (`0` to `5`); `lang` is the source language level (`0` not declared). These three fields are packed into the `META` byte `pof` and the two `ULEB` fields of the binary; the text prints them as words.

```ebnf
module      = header { declaration } ;
header      = "vbf" version NL
              "flags" { flagword } NL
              "features" [ featurelist ] NL
              "module" "version" int "." int "." int
                       "profile" word "opt" word
                       "ptr-width" ( "erased" | int ) "endian" ( "erased" | "little" | "big" )
                       "lang" int [ "entry" entity ] NL ;
declaration = typedecl | constdecl | datadecl | importdecl | entitydecl
            | exportdecl | variantdecl | requiredecl | graphdecl | funcbody | debugblock ;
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
structattr  = "layout" ( "auto" | "c" | "packed" | "transparent" ) [ "nominal" ] [ "align" int ] ;
constdecl   = "const" constid "=" constbody NL ;
constbody   = "int" typeid int | "float" typeid hexbytes | "dataaddr" dataid int
            | "zero" typeid | "aggregate" typeid "(" [ constid { "," constid } ] ")"
            | "wideint" typeid hexbytes | uvcfliteral ;
datadecl    = "data" dataid "=" ( "text" string | "bytes" hexbytes | uvcfliteral ) "align" int NL ;
uvcfliteral = "uvcf" "(" "domain" int "subtype" int "width" int "count" int [ "compressed" int "raw_length" int ] ")" ( "[" [ ( int | hexbytes | word64 ) { "," ( int | hexbytes | word64 ) } ] "]" | hexbytes ) ;
importdecl  = "import" "module" hex64 "{" ( "dep-only" | "used" int { int } ) "}" NL
            | "import" "native" hex8 "{" "used" int { int } "}" NL ;
entitydecl  = "entity" entity ":" kind typeid { entityflag } NL ;
kind        = "fn" | "global" | "varset" | "import-fn" | "import-data" | "import-native" ;
entityflag  = "keep" | "weak" | "c" | "cold" | "noreturn" | "pure" | "inline_always"
            | "inline_never" | "kernel" | "mutable" | "threadlocal" | "readonly"
            | "zeroinit" | "align" int | "init" constid | "cap" int ;
exportdecl  = "export" entity [ ".." entity ] { "," entity [ ".." entity ] } NL ;
funcbody    = "fn" entity "{" NL { block } "}" NL ;
block       = blockid "(" [ param { "," param } ] ")" ":" NL { instruction } ;
param       = valueid ":" ( typeid | typebody ) ;
instruction = ( "(" [ source { "," source } ] ")" "->" dest ":" mnemonic { flagword } | word64 [ "#" comment ] ) NL ;
source      = valueid | immediate | typeid | entity | constid | word | edge | word64
            | "[" [ valueid { "," valueid } ] "]" ;
dest        = valueid | "-" | "ctl" ;
edge        = blockid "(" [ valueid { "," valueid } ] ")" ;
```

`NL` is a line end; `hexbytes` is `0x` followed by an even number of hex digits; `hex64` is `0x` followed by 64 hex digits and `hex8` `0x` followed by 8. A `word` source is a name from a byte table of [`6-operation-set.md`](6-operation-set.md) (Section 4). Declarations of variant sets, requirements and graph rows use the forms of Section 5. A block has the parameters the **first edge** to it defines; the text prints them and the assembler checks them (Section 8).

The `dest` of an instruction follows the `dest_class` of its opcode: a `value` operation has a `%vN` destination (the next value number); an `effect` operation has `-`; a `control` operation has `ctl`. A call or `async.await` whose result is `void` is an `effect` and prints `-`.

# 4. Operand Syntax by Template Letter

| Letter | Text | Example |
| :-: | :--- | :--- |
| `v` | `%vN` | `%v3` |
| `t` | `%tN` | `%t0` |
| `s`, `u` | `#` and an integer (an immediate source) | `#-5`, `#0x20` |
| `b` | `#` and an integer, or a word where a byte table defines names | `fcmp`: `olt`; `vec.reduce`: `add` (words `add mul and or xor smin smax umax fadd fadd.fast fmul fmin fmax umin`); `target.query`: `cache_line_bytes`; `trap`: `oob` |
| `E` | `bbN(%v..)` | `bb1(%v5, %v7)` |
| `X` | `@eN` | `@e19` |
| `C` | `%cN` | `%c3` |
| `L` | `[%v1, %v2]` | `[%v4, %v5]` |
| `m` | trailing flag words and `align N` (**bytes**) or `align natural` (flag value 15): `align 4`, `align natural`, `volatile`, `nontemporal`, `nonnull`, `noalias` | `(%t0, %v3) -> %v4 : load align 4 volatile` |
| `f` | trailing flag words `contract`, `fast` | `(%v1, %v2) -> %v3 : fadd contract` |
| `o` | one of `relaxed`, `acquire`, `release`, `acqrel`, `seqcst` as a source word | `(%t0, %v3, acquire) -> %v4 : atomic.load` |
| `U` | `[` and lane immediates `#N` separated by commas `]` (a list of immediates, not values) | `(%v0, %v1, %t4, [#0, #4, #1, #5]) -> %v9 : vec.shuffle` |

Removed letters: `B`, `F`, `G`, `I`. Mnemonics are those of [`6-operation-set.md`](6-operation-set.md); an `fcmp` prints as `(olt, %v1, %v2) -> %v3 : fcmp`.

| Construct | Text |
| :--- | :--- |
| constants | `(#0) -> %v1 : iconst.32`, `(%t5, #-1) -> %v2 : iconst` (a width such as `i24`), `(%c3) -> %v4 : cref` |
| immediate arithmetic | `(%v3, #1) -> %v5 : add.i` |
| register arithmetic | `(%v2, %v3) -> %v4 : add.wrap` |
| compact memory | `(%v7) -> %v8 : load.n`, `(%v8, %v7) -> - : store.n`, `(%v7, #0) -> - : store.i`, `(%v7, #2) -> %v9 : gep.field.p`, `(%v7, %v6) -> %v10 : gep.elem.pu` |
| general memory | `(%t0, %v7) -> %v8 : load align 4 volatile`, `(%v8, %v7) -> - : store align natural` |
| checks | `(%v1, %v2) -> - : bounds`, `(%v4, oob) -> - : trap.if` |
| aggregates | `(%v3, #1) -> %v4 : extract`, `(%v3, %v5, #1) -> %v6 : insert` |
| pointer cast | `(%t4, %v7) -> %v8 : ptrcast` |
| calls | `(@e19, [%v0, %v1]) -> %v2 : call`, `(@e19, []) -> - : call` (a `void` result), `(%v4, %t6, [%v0]) -> %v5 : call.ind` |
| fused branch | `(%v3, %v0, bb2(), bb3()) -> ctl : brcmp.slt`, `(%v0, #48, bb1(), bb3()) -> ctl : brcmp.uge.i` |
| `brif` | `(%v4, bb2(%v1), bb3()) -> ctl : brif` |
| `switch` | `(%v1, bb4(), #2, #0, bb5(), #7, bb6(%v2)) -> ctl : switch` (selector, default edge, case count, then value and edge pairs) |
| `invoke` | `(@e2, [%v1], bb5(), bb9()) -> ctl : invoke` (the call result of the normal edge is implicit, it is the first derived parameter of `bb5`) |
| returns | `(%v2) -> ctl : ret`, `() -> ctl : ret.void`, `(#0) -> ctl : ret.i` |

A call prints its callee as an entity source followed by the argument list, in template order (`X L`); the entity is **not** a trailing word of the mnemonic, and a space follows every comma (finding F20). A fused branch with an immediate prints the `.i` mnemonic, so a `#` source never changes the meaning of the register mnemonic.

# 5. Declarations

| Declaration | Notes |
| :--- | :--- |
| import | `import module 0x<64 hex> { used 0 1 5 }` (the sorted ordinals of the used exports of the module with that `core_hash`), `import module 0x<64 hex> { dep-only }` (a compile-time dependency folded into constants or types: no entity row), `import native 0x<8 hex> { used 3 }` (a host native table, namespace id registry **PENDING CONVENTION (R14-VBF2-09)**). The printed order is the `IMPI` order: sorted by `(native, identity)` |
| entity | `entity @e0 : fn %t1`, `entity @e3 : global %t2 mutable align 8 init %c5`, `entity @e5 : varset %t4`, `entity @e0 : import-fn %t3 weak`, `entity @e1 : import-native %t7 cap 1`; rows print in uid order from 0, imports first; the flag words are the `ext` bits of the entity kind and `keep` the `KEEP` bit; no name |
| export | `export @e0 .. @e18` (a run prints as a range; the runs are the `EXPT` runs, which are maximal) |
| entry | `entry @e0` in the header (a library omits it and prints `flags library`) |
| variant set | `variants fn @e5 = [ (pred 0, @e6), (pred 1, @e7) ]` and `variants global ...`; the set is the `varset` entity; predicates print first as `pred 0 = all(arch 2, os 1)`, `pred 1 = true` with keys `arch os env vendor endian pointer_width feature` and **registry numbers** as values (the starting registry is [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 6.2); the assembler also accepts the registry spelling as input (`arch aarch64`) and prints the number |
| requirements | `require pred 2` lines |
| graph rows | `graph 0 state-machine`, then `node 0 fn @e3 prev - next 1 edges [ (2, 1), (5, 0) ]` (event, target node), one line per node; `pipeline` has no edges; feature `GRAPH` |
| ids | declarations are printed in id order; type, constant and data ids are consecutive from 0 and entity uids are consecutive from 0 |
| debug blocks | Section 9 |

## 5.1 Implemented subset of the declarations (`vetra/platform/vbf/text`)

| Form | Text printed and accepted |
| :--- | :--- |
| float types | `f16`, `bf16`, `f32`, `f64` (`f80` and `f128` are refused: they need `FLOATX`) |
| constants | `const %c0 = int %t1 -5`, `const %c1 = float %t0 0x3ff8000000000000` (the bit pattern as a numeral with two digits per byte of the type), `const %c2 = dataaddr %d0 0`, `const %c3 = zero %t4`, `const %c4 = aggregate %t5 (%c0, %c1)`, `const %c5 = bytes %t6 %d1` (the leading bytes of blob 1, the rest zero); a blob with relocations prints `data %d0 reloc { 8: dataaddr %d0 16, 24: faddr @e3 }` (slot offset, then the target); `wideint` is not accepted. The types come before the constants |
| data | `data %d0 = text "hi\n" align 1`, `data %d1 = bytes 0x00ff align 4`; `align` counts **bytes** (a power of two up to 4096), the escapes are `\"`, `\\`, `\n`, `\xNN`; control bytes print as `\xNN`, bytes from 0x80 print raw |
| global entities | `entity @e2 : global %t4 { mutable align 8 init %c2 }`, `entity @e1 : global %t3 { readonly zeroinit }`, `entity @e5 : import-data %t3 { weak }`; the flag words are `mutable threadlocal weak readonly zeroinit` (ext bits 0 to 4), `align N` (bytes, ext bit 5) and `init %cN` (ext bit 6); `keep` as for functions |
| operands | `fconst` prints `(%t0, 0x4000000000000000) -> %v5 : fconst`; `cref` prints `(%c1) -> %v6 : cref`; `fcmp` prints the predicate word first (`(olt, %v1, %v2) -> %v3 : fcmp`); the float operations print the flag words `contract` and `fast` after the mnemonic; `gaddr` prints `() -> %v2 : gaddr @e2` like the other entity operations |

# 6. Canonical Printing

The disassembler prints a canonical module in a fixed order: header, types, constants, data, imports, entities, exports, variants, requirements, graph rows, functions (in uid order), debug blocks. Block parameters print as `%vN: %tM`; the entry block lists the function parameters (they must match the function type); every other block prints the parameters **derived** from its first incoming edge, with the type as `%tM` when it exists in the type table and as a structural type body (`i1`, `ptr(%t0, tier 0)`) when it does not, because derived types need not occur in `TYPS` ([`6-operation-set.md`](6-operation-set.md) Section 1). Instructions with a result print `%vN` as the destination with `N` the value number; the numbers print in layout order and are consecutive; effect forms print `-` and do not advance the number. Operand values print by **absolute** number; the encoding's distance form is an implementation detail of the binary encoding. Block targets print as layout indices (`bbN`), not as the zigzag offsets of the encoding. Flag words print in the order of the tables of [`6-operation-set.md`](6-operation-set.md). Hexadecimal constants print in lowercase with the minimal number of bytes.

Example (COMPUTED; the lowered `demo_sum` of [`18-worked-example.md`](18-worked-example.md), with the flow bytes `18 1a 00 01 01 02 01 01 ee 01 04 00 04 20 02 01 c3 02 01 01 06 02 01 00 04`):

```text
vbf 2.0
flags library
features
module version 0.0.0 profile release opt 1 ptr-width erased endian erased lang 0

type %t0 = i32
type %t1 = fn(%t0) -> %t0

entity @e0 : fn %t1
export @e0

fn @e0 {
bb0(%v0: %t0):
  (#0) -> %v1 : iconst.32
  (bb1(%v1, %v1)) -> ctl : br
bb1(%v2: %t0, %v3: %t0):
  (%v3, %v0, bb2(), bb3()) -> ctl : brcmp.slt
bb2():
  (%v2, %v3) -> %v4 : add.wrap
  (%v3, #1) -> %v5 : add.i
  (bb1(%v4, %v5)) -> ctl : br
bb3():
  (%v2) -> ctl : ret
}
```

# 7. Round-Trip Guarantees

| Guarantee | Statement |
| :--- | :--- |
| binary to text to binary | `assemble(disassemble(m)) == m` byte for byte for every **canonical** module `m` |
| text to binary to text | `disassemble(assemble(t)) == t` for every text `t` that the disassembler could have printed |
| non-canonical modules | the disassembler prints them faithfully (a general form where a compact one is required prints as the general mnemonic); the assembler in `--strict` mode reproduces them; in default mode it canonicalizes |
| derived headers | block headers are derived output: the assembler recomputes them from the first edges and checks them against the printed header |
| comments | not preserved (a tool format) |
| hashes | the assembler recomputes `core_hash` and `full_hash`; text carries no hash lines (a `# core_hash ...` comment line may be printed by `inspect` for humans); the identity hashes in `import` lines are data of the module, not recomputed hashes |

# 8. Assembler Modes and Diagnostics

| Mode | Behaviour |
| :--- | :--- |
| default | accepts ids in any order, recomputes canonical uids by the traversal of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) (imports first, then roots, then discovery), rewrites general forms into the compact and immediate forms and fuses compare-and-branch pairs, sorts the sorted arrays, derives the block headers and checks the printed ones, and writes a canonical module |
| `--strict` | requires that ids and order **are** canonical, that every compact, immediate and fused form is used where the canonical rules require it, and that the text equals what the disassembler prints; otherwise reports the first difference; used for golden tests |
| `--no-verify` | skips the verifier (for building negative tests) |
| diagnostics | `file:line:col: message` for lexical and grammar errors; a destination that disagrees with the `dest_class` of the mnemonic is a grammar error; a printed block header that disagrees with the derived parameters is a grammar error; verifier failures print the payload of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 6 mapped back to the text line |

Deliberate-corruption directives (the analogue of the `.vasm` `.corrupt`) are **not** part of `.vbfs`; negative tests mutate bytes with the tool's `patch` subcommand ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)).

# 9. Debug Sections in Text

```text
debug lines
  @e0 bb0 0 file 0 line 4 col 5
debug scopes
  @e0 scope 0 parent - bb0 0 bb3 2
debug sources
  file 0 sha256 0x...
```

Debug sections carry **no names** (the `DBGN` section is retired: names are a DCVBF recovery fact). `debug lines` rows are keyed by the function uid `@eN`, then `(block, instruction)`; `debug scopes` rows are keyed by function uid and carry scopes and variables by uid and index only (the byte layout of `DBGS` is **PENDING CONVENTION (R14-VBF2-11)**, so the scope syntax is provisional); `debug sources` lists source file identities by hash. Text in `debug sources` is limited to hashes and numbers. Debug blocks print only when the module has debug sections and the disassembler is run without `--no-debug`.

# 10. Unified 64-Bit Word Notation and UVCF Bulk Literals

When disassembling or assembling in the Unified 64-Bit (8-Byte) Word Framing (`operational-bytecodes-v14.xlsx` `Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12), each 8-byte word `[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]` prints and parses as `0xCC_HHHHHH_PPPPPPPP` alongside its SDO mnemonic comment:

| Classifier `CC` | Band / Meaning | `.vbfs` Example |
| :-: | :--- | :--- |
| `0x00` | 56-bit Error Band (`[0x00:8 \| ns:24 \| local:32]`, `err.vrg`, `ns` `0..16777215`) | `0x00_000001_00002481 # err.vrg ns=1 local=0x2481` |
| `0x01` | Signals / Syscalls / `SIGTERM` / IRQs (3B Ring-0<->3 Fast-Ctrl for `__pipeline__`/`__vetragot__`/`__vctrl__` + 4B bands/wave desc) | `0x01_000003_00010000 # fast-ctrl __pipeline__ wave` |
| `0x02` | `$vmem` Control | `0x02_000010_00000004 # vmem.alloc tier=0` |
| `0x03` | Dunders & Kernels | `0x03_000001_00000000 # dunder kernel` |
| `0x04` | Translational Engine | `0x04_000002_00000001 # trans.marshal` |
| `0x05–0x1F` | Reserved (`27` classifiers; rejected by verifier) | — |
| `0x20–0x24` | 5 Consolidated System Domains (`0x20` Core/ALU/Control/Containers, `0x21` `D_32` Dtypes, `0x22` IO/Formatting, `0x23` Math/Science/Automata/Engines, `0x24` Fixed Constants `0x0000–0x00CF`) | `0x20_000020_00020001 # add.wrap d2, d1` |
| `0x25–0x7F` | Free Sys (`91` classifiers) | — |
| `0x80` | User Custom IRQs (`R3<->R3` + `0x80->0x01` chaining) | `0x80_000000_00000001 # user.irq` |
| `0x81` | DCVBF Trivia | `0x81_000000_0000000A # dcvbf.trivia` |
| `0x82–0x84` | Dynamic Packages (`0x82`), Dynamic Imports (`0x83`), Dynamic Modules & Containers (`0x84`) | `0x83_000001_00000005 # dyn.import` |
| `0x85–0xFF` | Dynamic Workspace / 3rd-Party / FFI / JIT | `0x85_000000_00000001 # ffi.jit` |

For large homogeneous values (`CNST`/`DATA`, tensors, `INOD`/`ELNK` DAG arrays), `.vbfs` supports **UVCF** ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) bulk literal syntax with 8-byte header factoring (`[Count:32 | Value:32]` + `K*N` payload), `Domain 26` subtype `3` (`N=64`) for 64-bit bytecode word arrays, and `compressed=1` (`[codec:16][raw_length:64][frame]`, `1024×` cap):

```text
data %d0 = uvcf(domain 26 subtype 3 width 64 count 2) [ 0x20_00001A_00000000, 0x20_000000_00000004 ] align 8
data %d1 = uvcf(domain 0 subtype 1 width 8 count 128 compressed 2 raw_length 4096) 0x00020000000000001000... align 8
```

# 11. Cross-Links

[`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`6-operation-set.md`](6-operation-set.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`18-worked-example.md`](18-worked-example.md) · [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
