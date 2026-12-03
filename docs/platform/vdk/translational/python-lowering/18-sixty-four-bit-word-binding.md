# THE 64-BIT WORD FORM OF PYTHON LOWERING

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). This document is normative for the rest of the set and should be read right after the index.
- **NOTE (owner rule)**: all lowering to VBF and DCVBF follows the 64-bit word format: **upper 32 bits header, lower 32 bits index or payload**, framed `[classifier bits 63:56 | header bits 55:32 | payload or ID bits 31:0]`.
- **NOTE (sources, read only)**: [`../../../vbf/3-container-header-and-section-table.md`](../../../vbf/3-container-header-and-section-table.md) Section 10, [`../../../vbf/6-operation-set.md`](../../../vbf/6-operation-set.md) Section 17, [`../../../vbf/9-canonical-form-and-determinism.md`](../../../vbf/9-canonical-form-and-determinism.md) Section 9, [`../../../vbf/17-textual-form-vbfs.md`](../../../vbf/17-textual-form-vbfs.md) Section 10, [`../../../vbf/33-polyglot-worked-example.md`](../../../vbf/33-polyglot-worked-example.md) Section 9, [`../../../dcvbf/24-foreign-recovery-records.md`](../../../dcvbf/24-foreign-recovery-records.md), the table `vetra/vdk/tools/vetrac/compl/bytecode/vbf/operational-bytecodes.vcf`, the registry `.../vbf/registry/words.vcf` and the workbook `.dmp/.vbf/operational-bytecodes-v14.xlsx`.
- **NOTE (allocation)**: nothing here is allocated. Words built from existing classifiers and existing registry IDs or existing dynamic payload rules are marked **E** (existing rule). Words that need an ID or a header code that no source defines are marked **P** (proposed).

## 1. Notation and the two views of one module

A word is written `0xCC_HHHHHH_PPPPPPPP`: classifier, 24-bit header, 32-bit payload. The upper 32 bits (`CCHHHHHH`) are the header of the owner rule; the lower 32 bits are the index or payload.

| View | What it is | Status of its definition |
| :--- | :--- | :--- |
| **word run** | the sequence of 64-bit words defined here; stored or streamed as UVCF domain 26, subtype 3, `N = 64` (vbf/3 Section 10) | framing defined; the word-level encoding of VBF core operations and of operand lists is **not** defined by any source, so Sections 4 and 5 propose it |
| **section bytes** | the VBF 2.0 container sections (`FLOW` opcode bytes and LEB128 operands, `RFMP` rows and so on) | defined by vbf/3 to vbf/6 and dcvbf/24 |

Decision **D-PY-13**: the Python lowering **emits the word run** as its output record stream. Each word run determines the section bytes exactly and the reverse, so a module has one identity: hashes, seals and the verifier stay as defined on the section bytes until a source defines hashing over word runs. No information may exist in only one view. Where a later document shows `.vbfs` text, each line stands for the words of Section 5.

No section kind carries a word run today (`FREC` chunks "may use" word framing, vbf/25). Where the word run is stored inside a VBF file is open question Q-PY-01.

## 2. Classifiers used by Python lowering

| Classifier | Use by this set | E or P |
| :-: | :--- | :-: |
| `0x00` | error words for traps, diagnostics and escaping refusals: `[ns:24 \| local:32]` | E |
| `0x01` | not emitted by lowering. Signals reach Python code only as cancellation raised by the host | E |
| `0x02` | `$vmem` control words that precede `vmem.*` operations (Section 6.4) | E |
| `0x03` | **never emitted** for Python special methods: `__init__` and the others are ordinary functions of the program, not Vetra Phase-0 dunders | E |
| `0x04` | translation unit word that opens every lowered function run | E |
| `0x05–0x1F` | never emitted (reserved) | E |
| `0x20` | operations: registry words where one fits (Section 4.1), otherwise the proposed operation mirror (Section 4.2) | E and P |
| `0x21` | `D_32` dtype words for operand and result types | E |
| `0x22` | not emitted: Python `print` and formatting are runtime imports, whose semantics the registry words do not state | E |
| `0x23` | math words only where the semantics are those of the registry row (`$matmul` for the array `@` operator, doc 11) | E |
| `0x24` | fixed constants where a Python constant is exactly one of them | E |
| `0x25–0x7F` | never emitted. vbf/6 Section 17 describes `0x25` as a keyword registry; the other sources reserve it (Section 8, DIS-1) | E |
| `0x80` | not emitted | E |
| `0x81` | DCVBF trivia and recovery row references | E and P (section codes 8, 9, 10) |
| `0x82` | one word per third-party distribution used by a `vm_bridge` payload | E |
| `0x83` | one word per runtime import (`FRIT`) or module import (`IMPI`) | E |
| `0x84` | one container word per function, class, generator, enum, foreign block | E |
| `0x85–0xFF` | not emitted. These are dynamically bound per build and would make output depend on the build session | E |

## 3. Header composition

### 3.1 Generic header (classifiers `0x20` to `0x24`)

Workbook Table 3 fields, bit positions inside the 64-bit word:

| Bits | Field | Values used here |
| :-: | :--- | :--- |
| 55:54 | format mode | `00` VBF, `01` DCVBF |
| 53:52 | execution class | `00` compute, `01` async, `10` sync gate, `11` unsafe or constant time |
| 51:50 | compression | `00` |
| 49 | canonical | `1` |
| 48 | continuation | `1` when an extension word follows |
| 47:45 | `$vmem` tier | `7` register or stack for value operations; `0` DRAM for load, store, copy; `6` read-only data for constant references and recovery |
| 44 | secret | `0` (Python has no `$secret` values) |
| 43:41 | order or float policy | `0` relaxed; `4` sequentially consistent for atomics; `5` strict floating point for every floating operation |
| 40 | optional | `0` for code; `1` for `EMHT` hint words |
| 39:36 | revision | `4` (VBF 2.4, polyglot); `5` for DCVBF 2.5 records |
| 35:34 | recovery tier | `00` core; `01` tier 1; `10` tier 2 |
| 33:32 | visibility | `00` local; `01` package; `10` exported; `11` foreign |

Headers used most:

| Header | Meaning |
| :-: | :--- |
| `02E040` | VBF, compute, canonical, last word, register |
| `03E040` | the same with continuation |
| `02EA40` / `03EA40` | strict floating point |
| `12E040` / `13E040` | async execution class |
| `22E040` / `23E040` | sync gate |
| `020040` / `030040` | memory operation on DRAM |
| `43C054` | DCVBF, tier 1 record, continuation |
| `43C058` | DCVBF, tier 2 record, continuation |

**Identity and instance.** Registry rows print every `0x20`-`0x24` word with a zero header. This set reads that as the *identity* of the operation: identity = classifier plus payload (mask `0xFF000000_FFFFFFFF`), and the header carries the attributes of one *use*. A reader that wants the registry meaning masks the header. This is decision **D-PY-14** and Q-PY-02.

### 3.2 Translational header (classifier `0x04`, Table 8)

`direction 55:54 | format 53:52 | mode 51:50 | fidelity 49:48 | lang_id 47:42 | stage 41:40 | arch 39:36 | opt and cache 35:32`

Python uses direction `00` (foreign to VBF), format `00` (VBF) or `01` (DCVBF), `lang_id` 12, stage `00` (parse and lower), arch `0`, opt-and-cache `1010` (O2, cache reuse) in the examples.

| Case | Mode | Fidelity | Header |
| :--- | :-: | :-: | :-: |
| `native_transpile` | `00` | `00` | `00300A` |
| `vm_bridge` (sealed provider required) | `11` | `11` | `0F300A` |

The modes `jit_compile` (`01`) and `ffi_direct` (`10`) are not valid for a Python block (TE Section 3.1) and never appear with `lang_id` 12.

Payload: `[block_id:16 | unit_or_fn_uid:16]`. A unit with more than 65,535 blocks or uids cannot be expressed in this payload (`ERR_PYL_WORD_RANGE`, proposed; gap G-PY-W3).

### 3.3 Container, import, package, `$vmem` headers

| Classifier | Layout (bits 55..32) | Python values |
| :-: | :--- | :--- |
| `0x84` | kind 55:52, composition 51:50, visibility 49:48, lang 47:42, execution 41:40, section 39:36, flags 35:32 | kind 0 module, 1 struct, 2 class, 3 function or lambda, 4 trait (`Protocol`), 6 enum or union, 7 state machine, 9 generator or coroutine, 11 constant, 13 foreign block, 14 generic instance. Composition `10` pure foreign (`01` inside a fused unit). Section 0 `ENTY`. Flags `1000` (has recovery) |
| `0x83` | kind 55:53, binding 52:50, composition 49:48, lang 47:42, visibility 41:40, section 39:36, flags 35:32 | runtime import: kind 6, binding 2, composition `10`, visibility `11`, section 1 `FRIT`, flags `1000` (used) |
| `0x82` | origin 55:53, operation 52:50, composition 49:48, lang 47:42, format 41:40, trust 39:36, scope 35:32 | origin 4 foreign ecosystem, operation 1, composition `10`, trust pinned hash with locked and recovery bits, scope used-only |
| `0x02` | tier 55:53, operation 52:49, gate 48, residency 47:45, policy 44:42, addressing 41:40, key 39:36, epoch 35:32 | tier 0, operation 0 allocate / 1 free, residency 1 host owned |

Examples:

| Word | Reading |
| :--- | :--- |
| `0x84_383008_00000000` | function container, entity 0, module slot 0 |
| `0x84_3A3008_00000001` | exported function, entity 1 |
| `0x84_283008_00000002` | class |
| `0x84_983108_00000003` | coroutine or asynchronous generator (async layout); a synchronous generator is `0x84_983008_…` |
| `0x83_CA3318_80000000` | runtime import, dense `FRIT` row 0 |
| `0x82_863031_00010000` | package slot 1 of a `vm_bridge` payload |
| `0x02_002000_00000001` | allocate, extent 1 |
| `0x02_022000_00000001` | free, extent 1 |

## 4. Operation identities

### 4.1 Reuse of registry words (E)

A registry word is used only when exactly one VBF operation corresponds to it for the given dtype and its description does not contradict Python's rule:

| Registry word | `$` word | VBF operation it stands for | Condition |
| :--- | :--- | :--- | :--- |
| `0x20_hhhhhh_00010002` | `$band` | `and` | integers and bools |
| `0x20_hhhhhh_00010003` | `$bor` | `or` | integers and bools |
| `0x20_hhhhhh_00010001` | `$bxor` | `xor` | integers and bools |
| `0x20_hhhhhh_00010000` | `$bnot` | `not` | integers |
| `0x20_hhhhhh_00010013` | `$eq` | `icmp.eq` / `fcmp oeq` | dtype word selects |
| `0x20_hhhhhh_00010010` | `$neq` | `icmp.ne` / `fcmp une` | Python `!=` is true for NaN |
| `0x20_hhhhhh_00010011` | `$lt` | `icmp.slt` / `fcmp olt` | signed or float dtype |
| `0x20_hhhhhh_00010012` | `$gt` | `icmp.sgt` / `fcmp ogt` | same |
| `0x20_hhhhhh_00010014` | `$lte` | `icmp.sle` / `fcmp ole` | same |
| `0x20_hhhhhh_00010015` | `$gte` | `icmp.sge` / `fcmp oge` | same |
| `0x20_hhhhhh_00000000` | `$add` | `fadd` | `float64` only |
| `0x20_hhhhhh_00000001` | `$sub` | `fsub` | `float64` only |
| `0x20_hhhhhh_00000002` | `$mul` | `fmul` | `float64` only |
| `0x20_hhhhhh_0001004D` | `$ret` | `ret v` | the form with a value |

Integer `+ - *` do **not** reuse `$add`, `$sub`, `$mul`: those rows do not state an overflow rule, and VBF has distinct checked and wrapping operations. `//` and `%` do not reuse `$divint` and `$mod`: the rows do not state the sign rule. `/` does not reuse `$div`: Python raises on a zero divisor while `fdiv` does not trap.

Language-level registry words (`$cls`, `$yld`, `$await`, `$try`, `$match` and so on) describe source constructs, not VBF operations. Lowering does not emit them into code; recovery rows may carry them as construct identities (Section 7.3).

### 4.2 Operation mirror (P-PY-20)

Every other VBF operation takes a word of the **proposed Python sub-domain**:

```text
classifier 0x20, sub-domain 0x010C      (0x01 page for polyglot languages, 0x0C = lang_id 12)
payload    = 0x010C0000 | vbf_opcode    (opcode 0x000 .. 0x1FFF, the number of vbf/6; 0x1xx are the FE-extended operations)
record ids = 0x010C2000 .. 0x010C20FF   (Section 7)
reserved   = 0x010C2100 .. 0x010CFFFF
```

The sub-domain number follows the same pattern as the sibling language sets (`0x0100 + lang_id`: `0x0101`/`0x0102` C and C++, `0x0104` Java, `0x0107`/`0x0108` JavaScript and TypeScript), so the proposals cannot collide with each other.

Collision check (2026-12-03): the registry has 5005 words; classifier `0x20` uses sub-domains `0x0000` to `0x0003` only; no word of the registry, the `.vcf` or the workbook lies in `0x20…010Cxxxx`; `0xFFFFFFFE` and `0xFFFFFFFF` are outside the range.

Examples: `add.ovf.s` `0x20_02E040_010C0021`, `sdiv.fl` `0x20_02E040_010C003C`, `srem.fl` `0x20_02E040_010C003D`, `call` `0x20_02E040_010C00C0`, `br` `0x20_02E040_010C0001`, `brif` `0x20_02E040_010C0002`, `trap` `0x20_02E040_010C0009`, `pay.run` `0x20_12E040_010C01F2`, `exc.class` `0x20_02E040_010C01F3`.

The mirror is a property of VBF, not of Python. The recommendation is that the owner allocate **one** shared sub-domain for the VBF operation set and that this and the sibling sets be renumbered to it by masking the sub-domain (Q-PY-03).

## 5. Instruction records

### 5.1 Lead word and extension words

An instruction is a **lead word** followed by **extension words**. The lead word has the identity of the operation. Every word except the last has the continuation bit set. An extension word keeps the classifier and header of the lead word (continuation bit cleared on the last); its payload is **not** an identity but the next operand field. A reader skips an instruction by following the continuation bit, without knowing the operation. The workbook states the continuation bit but not the form of extension words, so this rule is **P-PY-21**.

Operand fields follow the template letters of vbf/6, in order. The result needs no field (SSA numbering is implicit, as in `FLOW`).

| Template letter | Words | Payload |
| :-: | :-: | :--- |
| `v` value | 1 | function-local SSA value number (absolute, not the relative distance of the byte form) |
| `t` type | 1 | the `TYPS` type id, as in the byte form (scalar rows of `TYPS` correspond to `0x21` words, Section 6.1) |
| `u` unsigned | 1 | the number; larger than `0xFFFFFFFD` is refused |
| `b` byte or flags | 1 | the value |
| `s` signed immediate | `ceil(width/32)`, plus escapes | two's complement, low word first, rule W-IMM |
| `X` entity | 1 | entity uid |
| `L` list | 1 + n | count, then n fields |
| `E` edge | 2 + n | block number, argument count, arguments |
| switch case | per case | `s` value, then `E` |

**Rule W-IMM (reserved payloads).** `0xFFFFFFFE` and `0xFFFFFFFF` are the scope markers and are never written by an operand. In an operand field a 32-bit chunk `c` that is `0xFFFFFFFD`, `0xFFFFFFFE` or `0xFFFFFFFF` is written as two words: the escape `0xFFFFFFFD`, then `0xFFFFFFFF - c` (`2`, `1`, `0`). Every other chunk is written as is. The rule is a bijection, so compact immediate forms survive in the word view. It is part of P-PY-21. Integers wider than 64 bits always use `cref`.

### 5.2 Example

`%3 = add.ovf.s %1, %2` on `int64`:

```text
0x20_03E040_010C0021      lead: add.ovf.s, continuation
0x20_03E040_00000001      value %1
0x20_02E040_00000002      value %2, last
```

`%4 = iconst int64 5` (`iconst.64`, opcode 0x1B):

```text
0x20_03E040_010C001B      lead
0x20_03E040_00000005      low word
0x20_02E040_00000000      high word
```

`brif %5, bb1(%1), bb2()`:

```text
0x20_03E040_010C0002      lead: brif
0x20_03E040_00000005      condition
0x20_03E040_00000001      edge 1: block 1
0x20_03E040_00000001      edge 1: one argument
0x20_03E040_00000001      edge 1: %1
0x20_03E040_00000002      edge 2: block 2
0x20_02E040_00000000      edge 2: no argument, last
```

### 5.3 Function run

```text
0x04_hhhhhh_bbbbuuuu      translation unit word (mode, level of this function)
0x84_hhhhhh_pppppppp      container word (kind, visibility, entity uid)
0x83_......                one per import first used by this function, ascending row
0x20_nnnnnn_FFFFFFFE      $start  (header: kind in bits 55:54 = 0 container, scope index in bits 53:32)
  instruction records, in canonical block order; blocks are delimited by their terminators
0x20_nnnnnn_FFFFFFFF      $end    (same header as its $start)
```

The marker header layout `[kind:2 | scope_idx:22]` (vbf/6 Section 17) differs from the generic header. For markers this set follows vbf/6 (DIS-6): with kind `0` and scope index equal to the function ordinal, function 0 is delimited by `0x20_000000_FFFFFFFE` and `0x20_000000_FFFFFFFF`, function 1 by `0x20_000001_FFFFFFFE` and `0x20_000001_FFFFFFFF`.

Operand fields refer to types and constants by id. `0x21` words are the word view of the scalar rows of `TYPS` and `0x24` words the word view of fixed constants; the pools themselves (`TYPS`, `CNST`, `DATA`, `FTYP`) are bulk payloads carried by UVCF framing (vbf/3 Section 10 item 2).

## 6. Types, constants, errors, memory

### 6.1 Dtype words (E)

| Python static type | Word | VBF type |
| :--- | :--- | :--- |
| `None` result | `0x21_000000_00000000` | `void` |
| `bool` | `0x21_000000_30000000` | `i1`/`i8` |
| `int` | `0x21_000000_40004000` | `i64` |
| `int` annotated 32-bit | `0x21_000000_40002000` | `i32` |
| `int1k` | `0x21_000000_40040000` | `i1024` |
| `float` | `0x21_000000_60004000` | `f64` |
| `bytes` element | `0x21_000000_50000800` | `i8` |
| `str` code point | `0x21_000000_70002000` | `i32` |

These words are the word view of `TYPS` rows. `str`, containers and objects are not dtypes; they have `FTYP` and `TYPS` rows only.

### 6.2 Constant words (E)

| Python constant | Word |
| :--- | :--- |
| `True` / `False` | `0x24_000000_0000002E` / `0x24_000000_0000002F` |
| `math.inf` / `-math.inf` | `0x24_000000_00000020` / `0x24_000000_00000021` |
| `math.nan` | `0x24_000000_00000022` |
| `0.0` / `-0.0` | `0x24_000000_00000024` / `0x24_000000_00000025` |
| `math.pi` / `math.tau` / `math.e` | `0x24_000000_00000010` / `0x24_000000_00000011` / `0x24_000000_00000012` |

The fixed constant bank has **no** small integers; integers use `iconst` records. A `0x24` constant is used only where the binary64 value is identical to Python's.

### 6.3 Error words (E for the framing)

`0x00_<ns:24>_<local:32>`. Namespace 0 holds the classic registry numbers, namespace 1 the `E1-n` numbers, with `local` equal to the number.

| Error | Word |
| :--- | :--- |
| `E9880` `ERR_TRN_UNSUPPORTED_LANG` | `0x00_000000_00002698` |
| `E1-1023` `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC` | `0x00_000001_000003FF` |
| `E1-2200` (first of the proposed Python sub-range, doc 14) | `0x00_000001_00000898` |

A VBF `trap k` is an instruction record of the mirror; the error word appears in diagnostics and in the translation report, not in the code.

### 6.4 `$vmem` words

An allocation that Python lowering places explicitly is the pair: `0x02` control word (tier, operation, extent id), then the `vmem.alloc` (`0x20_…_010C00DE`) or `vmem.free` (`…DF`) record with its operands. The `0x02` header has no continuation bit, so it cannot carry operands itself.

## 7. DCVBF records

### 7.1 Header (classifier `0x81`)

`kind 55:52 | position 51:49 | strippable 48 | tier 47:46 | fidelity 45:44 | codec 43:42 | doc format 41:40 | section 39:36 | segment 35:32`; payload with bit 31 set is a dense row index.

| Record | Kind | Section code | Tier | Segment | Word for row 0 | E or P |
| :--- | :-: | :-: | :-: | :-: | :--- | :-: |
| comment (`RTRV`), leading | 0 | 0 | 2 | 4 | `0x81_01A004_80000000` | E |
| docstring recovery copy | 6, position 2 (inner) | 4 `RTX2` | 2 | 13 (`S13`) | `0x81_65A04D_80000000` | E |
| `RFBL` block row | 10 | 7 `RFBL` | 2 | 12 | `0x81_AFA07C_80000000` | E |
| `RFMP` span row | 10 | **8** | 1 | 0 | `0x81_AF6080_80000000` | P-PY-22 |
| `RFRC` construct row | 10 | **9** | 2 | 13 | `0x81_AFA09D_80000000` | P-PY-22 |
| `RFNM` name row | 10 | **10** | 1 | 9 | `0x81_AF60A9_80000000` | P-PY-22 |

Section codes 8 to 15 are reserved for extension by Table 9; kinds 11 to 15 are not used. The positions for kinds 10 rows are 7 (detached). The workbook's import table also names `RFNM` (`0x83` section 6): that form is used for the name of an **imported** symbol, the `0x81` form for all other names.

### 7.2 Row fields (P-PY-23)

A `0x81` word references a row and has no continuation bit. The row's fields follow as one record of the proposed sub-domain, with generic DCVBF header:

| Record id (payload of lead word) | Row | Extension fields (one word each unless said) |
| :--- | :--- | :--- |
| `0x010C2000` | `RFBL` | lang_id, form, file, start byte, end byte, line base, `text_sha256` (8 words), pinned line count, flags |
| `0x010C2001` | `RFMP` function span | function uid, block row, function start byte, function end byte, span count, then per span: instruction index, start byte offset from function start, length |
| `0x010C2002` | `RFNM` | lang_id, role, visibility, scope, flags, two `S9` string indexes |
| `0x010C2003` | `RFRC` | function uid, code (`lang_id<<8 \| item`), index, argument count, arguments, `S13` text index |

Word run values are absolute; the deltas of the section bytes are a property of those bytes only.

### 7.3 Construct identities

Where a recovery row names a source construct that has a registry word, a tool that displays the row may show that word (`$cls` `0x20_000000_00030001`, `$yld` `…0001003C`, `$await` `…00010090`, `$match` `…0001002A`, `$try` `…00010050`, `$decorator` `…00010096`, `$lambda` `…00030033`). The row's own `code` field stays `lang_id<<8 | item` (dcvbf/24); the registry word is never a substitute for it.

## 8. Disagreements between the sources

Recorded, not resolved in the sources. The choice made here is given.

| Id | Disagreement | Choice here |
| :-: | :--- | :--- |
| DIS-1 | vbf/6 Section 17 lists `0x25` as a keyword and `$`-word registry with 11 banks and `0x26–0x7F` (90) as free; vbf/3, vbf/9, vbf/13, vbf/17, the `.vcf` and the workbook treat `0x25–0x7F` (91) as free and not to be emitted; the registry holds no `0x25` word | emit nothing in `0x25` |
| DIS-2 | registry words have header zero and vbf/9 asks for "minimal canonical IDs", but workbook Table 3 defines header fields for these classifiers, and vbf/17 prints non-zero headers | identity masks the header (D-PY-14) |
| DIS-3 | the `.vcf` example `0x00_000001_370394C0` for `E1-923000000`: 923,000,000 is `0x3703DCC0` | `local` = the number |
| DIS-4 | vbf/17 shows `0x20_000020_00020001` for `add.wrap`; registry `0x00020001` is the container `$list` | examples there are not used as assignments |
| DIS-5 | vbf/33 Section 9 maps small constants `#0 #1 #2` to `0x24`; the constant bank has no integers | `iconst` records |
| DIS-6 | the scope markers use header `[kind:2 \| scope_idx:22]`, unlike the generic header | markers follow vbf/6 |
| DIS-7 | vbf/6 Section 17 says `0x20` "maps the v2.0 core operations" but no source gives a table from VBF opcodes to words; `FLOW` is defined as opcode bytes | operation mirror (P-PY-20) |
| DIS-8 | Table 3 gives a continuation bit but no form for extension words; classifiers `0x01–0x04` and `0x80–0x84` have no continuation bit | P-PY-21; those words never carry operand lists |
| DIS-9 | dcvbf/24 aligns foreign records with `0x04`, `0x81–0x84` and `0x85–0xFF` without saying which record takes which | Section 7 |
| DIS-10 | `0x81` has no section codes for `RFMP`, `RFRC`; `RFNM` appears only under `0x83` and `0x84` is given `RFBL` under section 11 | P-PY-22 |
| DIS-11 | the `.vcf` header states VBF and DCVBF version 2.2, while the docs describe revisions 2.4 and 2.5 that its own revision field already encodes | header revision per record |
| DIS-12 | the registry file has 108 dunders for `0x03`, the workbook 70 (stated as intentional in the `.vcf`) | no effect: `0x03` not emitted |

## 9. What the word form cannot express today

| Id | Gap |
| :-: | :--- |
| G-PY-W1 | no assigned word for any VBF core operation (typed arithmetic, conversions, memory, calls, terminators) |
| G-PY-W2 | no defined extension word, so no defined encoding of operands, immediates, edges or lists |
| G-PY-W3 | 16-bit block and uid fields in the `0x04` payload, 11-bit module slot and 20-bit entity in `0x84`, 11+20 in `0x83`; larger units need the dense-row forms (bit 31) whose index tables are not defined |
| G-PY-W4 | no section kind that stores a word run; no hash or seal rule over word runs |
| G-PY-W5 | specialised headers have no continuation bit, so DCVBF rows need a second record |
| G-PY-W6 | `EMHT`, `GRPH`, `INST`, `FTYP`, `PGLM`, `FPAY` rows have no word form; they are carried as UVCF bulk payloads of their section bytes |
| G-PY-W7 | the reference compiler emits section bytes only |

## 10. Verification rules for a word run (proposed, to be added to verifier check 19)

1. every classifier is one of Section 2 marked as used; reserved classifiers refuse the run;
2. continuation chains end, never cross a marker, and never exceed 65,535 fields;
3. every mirror payload names an operation that vbf/6 defines and that is allowed for lowered Python (vbf/32 Section on forbidden operations);
4. no payload equals `0xFFFFFFFE`/`0xFFFFFFFF` except in a marker (rule W-IMM); markers balance;
5. the word run regenerates the section bytes bit for bit, and the section bytes regenerate the word run;
6. header revision, tier and format mode agree with the container's features.
