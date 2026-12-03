# 9. VBF and DCVBF emission: the 64-bit word form, records and source maps

**Owner rule applied throughout this set**: all lowering to VBF and DCVBF follows the 64-bit word format. The upper 32 bits of every word are the header (classifier and metadata), the lower 32 bits are the index or payload.

```text
 63        56 55                        32 31                                    0
 ┌───────────┬────────────────────────────┬───────────────────────────────────────┐
 │ classifier│ header, 24 bits            │ index or payload, 32 bits             │
 └───────────┴────────────────────────────┴───────────────────────────────────────┘
 written 0xCC_HHHHHH_PPPPPPPP
```

Sources: [`vbf/3`](../../../vbf/3-container-header-and-section-table.md) Section 10, [`vbf/6`](../../../vbf/6-operation-set.md) Section 17, [`vbf/9`](../../../vbf/9-canonical-form-and-determinism.md) Section 9, `[header_classifiers]` and `[vbf_dcvbf_spec]` of `operational-bytecodes.vcf`, its word registry `registry/words.vcf` (5005 words), and the `Header Classifier` and `VBF & DCVBF Spec` sheets of the version 14 workbook. None of them was edited.

## 9.1 Two forms and their authority

| Form | Defined by | Status |
| :--- | :--- | :--- |
| **word form**: a run of 64-bit words, carried as UVCF domain 26 subtype 3, `N = 64` | framing in the documents above; per-instruction composition is **not** defined anywhere and is specified here | the normative output of C and C++ lowering in this set |
| **byte form**: `FLOW` opcode bytes, `ULEB` operands, relative distances | [`vbf/5`](../../../vbf/5-function-bodies-ssa-and-control-flow.md), [`vbf/6`](../../../vbf/6-operation-set.md), verifier [`vbf/13`](../../../vbf/13-verifier-rules-and-errors.md) | what the current compiler writes and verifies (**IMPLEMENTED** there) |

The two disagree about what a lowering writes (record D1, Section 9.13). Default: the lowering produces the word form; the byte form is derived from it by the deterministic transcoding of Section 9.8 for every consumer that exists today. The two MUST describe the same functions. `core_hash` stays defined over the byte sections until the container documents say otherwise. A word that this chapter marks **proposed** is not allocated: until it is, a module that needs it is written in byte form only and the word writer refuses.

## 9.2 Classifiers used, and those never emitted

| Classifier | Use in C and C++ lowering | Header |
| :-: | :--- | :--- |
| `0x00` | diagnostics as words | 56-bit band `[namespace:24 \| local:32]` |
| `0x03` | `pay.run` target (sealed payload as a polyglot kernel) | dunder and kernel header |
| `0x04` | translation unit and block words | translational header |
| `0x20` | operations, operand words and delimiters: registry words, plus the **proposed** C sub-domain `0x0101` and C++ sub-domain `0x0102` | generic metadata header |
| `0x21` | scalar dtypes (`D_32`) | zero, as in the registry |
| `0x24` | fixed constants where the source constant is one (`INFINITY`, `NAN`, `DBL_EPSILON`, `INT64_MAX`, `UINT64_MAX`) | zero |
| `0x81` | foreign block recovery (`RFBL`) and trivia | DCVBF trivia header |
| `0x83` | imports: `IMPI` natives and foreign symbols, `FRIT` runtime functions | import header |
| `0x84` | functions, globals, aggregate and function types, macro and instantiation sites | container header |
| `0x05`–`0x1F` | reserved: never emitted | |
| `0x25`–`0x7F` | free or disputed (record D2): never emitted | |
| `0x01`, `0x02`, `0x22`, `0x23`, `0x80`, `0x82`, `0x85`–`0xFF` | not used by this set | |

Payloads `0xFFFFFFFE` (`$start`) and `0xFFFFFFFF` (`$end`) are reserved under `0x20` for scope delimiters and are never produced as an index or as an operand payload.

## 9.3 Headers

All positions are bit positions of the 64-bit word.

| Classifier | Fields from bit 55 down to bit 32 |
| :-: | :--- |
| `0x20` (generic) | `FMT` 55:54, `EXEC` 53:52, `COMP` 51:50, `CANON` 49, `CONT` 48, `VMEM` 47:45, `SECRET` 44, `ORD` 43:41, `OPT` 40, `REV` 39:36, `TIER` 35:34, `VIS` 33:32 |
| `0x04` | `DIR` 55:54, `FMT` 53:52, `MODE` 51:50, `FID` 49:48, `LANG` 47:42, `STAGE` 41:40, `ARCH` 39:36, `OPT` 35:32 |
| `0x83` | `KIND` 55:53, `BIND` 52:50, `COMP` 49:48, `LANG` 47:42, `VIS` 41:40, `SEC` 39:36, `FLAGS` 35:32 |
| `0x84` | `KIND` 55:52, `COMP` 51:50, `VIS` 49:48, `LANG` 47:42, `EXEC` 41:40, `SEC` 39:36, `FLAGS` 35:32 |
| `0x81` | `KIND` 55:52, `POS` 51:49, `STRIP` 48, `TIER` 47:46, `FID` 45:44, `CODEC` 43:42, `DOCFMT` 41:40, `SEC` 39:36, `SEG` 35:32 |
| `0x03` | `KIND` 55:53, `OP` 52:50, `PRIV` 49:48, `ARCH` 47:45, `DET` 44:42, `EXEC` 41:40, `BANK` 39:36, `REV` 35:32 |

Values fixed by this set:

| Field | Value |
| :--- | :--- |
| `LANG` | 1 C, 2 C++ (the `PGLM` `lang_id`) |
| unit composition `COMP` (`0x83`, `0x84`) | `10` pure foreign; `01` when Vetra and foreign code are fused |
| `FID` of `0x04` | `11` pinned sealed provider |
| `DIR`, `STAGE` | `00` forward to VBF or DCVBF; `00` parse and lower |
| `ARCH` | the explicit target: 1 x86-64, 2 AArch64, 3 RISC-V64 |
| `CANON` | 1 in canonical output |
| `FMT` (generic) | `00` for operation, operand and record words of the core; `01` for DCVBF record words |
| `ORD` | the order of `atomic.*`, `cmpxchg` (success order) and fences; 5 strict, 6 fast for floating operations that carry those flags |
| `VMEM` | tier of the memory an operation touches when known: 0 `tier2_dram` (default for C objects), 6 read-only data, 7 register or stack |
| `EXEC` | `10` for fences and `frt.enter`/`frt.leave`, `01` for `pay.run` and `ASYNC` imports, else `00` |
| `REV` | 0 for version 2.0 operations; 4 for polyglot operations and records; 5 for foreign recovery records |
| `SECRET` | 0 (no C or C++ construct maps to `$secret`) |

## 9.4 Instructions as words

An instruction is one **head word** followed by **operand words** in the order of the operand template of [`vbf/6`](../../../vbf/6-operation-set.md) Section 2. Operand words are positional: the head determines how many follow and what each is. A **raw operand word** is a `0x20` word that repeats the header of its head and carries a field, not an identity, in the payload; `CONT` is set on the head and on every raw operand word except a final one. Operand words under `0x21`, `0x83` and `0x84` have their own headers and no continuation bit there, so the template, not the bit, delimits an instruction. This follows the positional operand rule proposed by the Java, JavaScript and Python lowering sets (record D12 lists the differences).

| Template item | Operand word |
| :--- | :--- |
| `v` value | raw operand word, payload = the **absolute** value number (0 is a valid value number) |
| `t` type | scalar: the `0x21` `D_32` word; struct, union, array, function type: `0x84` word with `SEC` = `TYPS`, `KIND` 1, 6, 10, 3, payload bit 31 set and the row index; pointer, vector and other rows: raw operand word with the row index (record D7) |
| `X` entity | local: `0x84` word, `SEC` = `ENTY`, payload `[module_slot:11 \| entity_uid:20]` with slot from 1; imported: `0x83` word, payload `[pkg_slot:11 \| sym_ordinal:20]` |
| `C` constant index, `u`, `b`, `m`, `o` | raw operand word |
| `s` signed immediate | zigzag value `z`, split into groups of 30 bits, low group first, one raw operand word each, bit 31 of the payload set when another group follows. No group can produce a reserved payload |
| `L` list | a count word, then the items |
| `E` edge | target block (layout index), argument count, argument values; the first-edge rule of the byte form is not used |

Every operation whose head comes from the registry and whose result depends on signedness or width takes the **`D_32` dtype word as its first operand** (`uint` forms select the unsigned meaning), because `TYPS` has no signedness.

Immediate, compact and fused forms of VBF (`iconst.<w>`, the `.i` family, `brcmp*`, `store.i`, `ret.i`, `load.n`, `store.n`, `gep.*.p*`) have their own operand templates, so they always use the mirrored head of Section 9.5.2, never a registry head.

### 9.4.1 Dtype words

| C type (LP64) | Word | C type | Word |
| :--- | :--- | :--- | :--- |
| `void` | `0x21_000000_00000000` | `_Bool` | `0x21_000000_30000000` |
| `signed char` | `0x21_000000_40000800` | `unsigned char` | `0x21_000000_50000800` |
| `short` | `0x21_000000_40001000` | `unsigned short` | `0x21_000000_50001000` |
| `int` | `0x21_000000_40002000` | `unsigned` | `0x21_000000_50002000` |
| `long`, `long long` | `0x21_000000_40004000` | unsigned forms | `0x21_000000_50004000` |
| `__int128` | `0x21_000000_40008000` | `unsigned __int128` | `0x21_000000_50008000` |
| `_BitInt(N)` | payload `0x40000000 \| N<<8` | `unsigned _BitInt(N)` | payload `0x50000000 \| N<<8` |
| `_Float16`, `__bf16` | `..._60001000`, `..._60001001` | `float` | `0x21_000000_60002000` |
| `double` | `0x21_000000_60004000` | `long double` (x87) | `0x21_000000_60005000` |
| `_Float128` | `0x21_000000_60008000` | `_Complex float`, `double` | `..._A0002000`, `..._A0004000` |

## 9.5 Operation mapping

### 9.5.1 Registry words reused

| VBF operations | Head payload under `0x20` | Registry name |
| :--- | :--- | :--- |
| `add.wrap`, `sub.wrap`, `mul.wrap` | `0x00000074`, `75`, `76` | `$add_wrap`, `$sub_wrap`, `$mul_wrap` |
| `add.ovf.*`, `sub.ovf.*`, `mul.ovf.*` | `0x00000070`, `71`, `72` | `$add_chk`, `$sub_chk`, `$mul_chk` (trap `overflow`) |
| `add.sat`, `sub.sat`, `mul.sat` | `0x00000077`, `78`, `79` | `$add_sat`, `$sub_sat`, `$mul_sat` |
| `neg.wrap` | `0x0000000F` | `$ainv` |
| `udiv`, `sdiv`; `urem`, `srem` | `0x00000004`; `0x00000005` | `$divint`, `$mod` (traps of [`3-types-layout-abi-and-numerics.md`](3-types-layout-abi-and-numerics.md)) |
| `fadd`, `fsub`, `fmul`, `fdiv` | `0x00000000` to `03` | `$add`, `$sub`, `$mul`, `$div` with a float dtype word |
| `fma`, `fsqrt`, `fabs` | `0x13`, `0x1E`, `0x11` | `$fma`, `$sqrt`, `$abs` |
| `popcnt`, `clz`, `ctz`, `bswap`, `bitrev`, `bext`, `bdep` | `0x90`, `91`, `92`, `94`, `95`, `96`, `97` | same names, `$pext`, `$pdep` |
| `rotl`, `rotr` | `0x8C`, `0x8D` | `$rol`, `$ror` |
| `bitcast`; `fptosi`, `fptoui`; `sitofp`, `uitofp`, `fcvt` | `0x122`; `0x11C`, `0x11D`; `0x11E` | `$bitcast`, `$cast_int`, `$cast_uint` (checked: matches the trapping forms), `$cast_float` |
| `layout.size`, `layout.align`, `layout.offset`, `zero` | `0x123`, `124`, `125`, `128` | `$sizeof`, `$alignof`, `$offsetof`, `$zeroed` |
| `unreachable`, `trap` | `0x134`, `0x13B` | `$unreachable`, `$trap_op` (operand: reason) |
| `and`, `or`, `xor`, `not` | `0x00010002`, `03`, `01`, `00` | `$band`, `$bor`, `$bxor`, `$bnot` |
| `shl.def`; `lshr.def`, `ashr.def` | `0x00010004`; `0x00010005` | `$blsft`; `$brlsft` (dtype signedness selects) |
| `icmp` eq, ne, lt, gt, le, ge; ordered `fcmp` and `une` | `0x00010013`, `10`, `11`, `12`, `14`, `15` | `$eq`, `$neq`, `$lt`, `$gt`, `$lte`, `$gte` |
| `select` | `0x00010040` | `$cmov` |
| `br`; `brif`; `switch`; `ret` | `0x00010049`; `0x00010042`; `0x00010026`; `0x0001004D` | `$jmp`, `$jnz`, `$switch`, `$ret` |
| `call` | `0x0001009B` | `$call` (operands `X L`) |
| `fence` | `0x0001005C` | `$fence`, order in `ORD` |
| `vmem.alloc`, `vmem.free` | `0x000300E0`, `000300E1` | `$vmem_alloc`, `$vmem_free` |

### 9.5.2 Operations without a registry word (proposed, CCL-P40)

Head: classifier `0x20`, payload `0x0101oooo` in a C unit and `0x0102oooo` in a C++ unit (the tables show `0101`), where `oooo` is the existing VBF opcode (`0x0000` to `0x01F4`). No new operation numbering is introduced.

| Operations | Words |
| :--- | :--- |
| constants `iconst*`, `fconst`, `cref`, `gaddr`, `faddr` | `0x20_hhhhhh_01010010` to `0101001C` |
| `sdiv.fl`, `srem.fl`, trapping shifts, `.ovf`-pair and carry operations | `..._0101003C`, `3D`, `47` to `49`, `36` to `3B` |
| unordered `fcmp` other than `une`; `frem`, `fneg` | `..._01010062`, `6C`, `6E` |
| `trunc`, `zext`, `sext`, `ptrtoint`, `inttoptr`, `ptrcast` | `..._01010078`, `79`, `7A`, `82`, `83`, `BF` |
| memory: `load`, `store`, `gep.*`, `memcpy`, `memmove`, `memset`, `alloca`, `alloca.n` | `..._01010088` to `91`, `AA` to `AF`, `BA` |
| `extract`, `insert`, `bounds`, `trap.if`, `assume.range`, `target.query` | `..._010100BB` to `BE`, `95` to `97` |
| atomics | `..._01010098` to `A5`, order in `ORD` |
| vector operations | `..._010100B0` to `B9` and `01010100` to `01010157` |
| `ret.void`, `ret.i`, `ret.i` family, `invoke`, `invoke.ind`, `call.ind`, `tailcall*`, `resume` | `..._0101000B`, `0C`, `06`, `07`, `C1`, `05`, `0A`, `08` |
| immediate and fused forms | `..._010100C3` to `CF`, `E8` to `FB` |
| prefetch, `clwb`, streaming store, `mem.wipe`, `vmem.migrate`, `pin`, `unpin` | `..._010100D5` to `D7`, `D9`, `E0` to `E2` |
| `frt.enter`, `frt.leave`, `pay.run`, `exc.class`, `frt.poll` (pending confirmation as opcodes) | `..._010101F0` to `010101F4`, `REV` 4 |

Other operations of the VBF set follow the same rule. Examples: `frt.enter` of domain 1 is `0x20_230040_010101F0` `0x20_220040_00000001`; `pay.run` of payload kernel 0 of module 1 with no arguments is `0x20_130040_010101F2` `0x03_EB1100_00010000` `0x20_120040_00000000`; `alloca` of type row 3 in tier 2 is `0x20_030000_01010090` `0x20_030000_00000003` `0x20_020000_00000002` (row index shown for a pointer or other row; a struct row uses its `0x84` word).

### 9.5.3 Function bodies

```text
 [0x84 function entity word]
 [0x20 $start: header kind=3 (container) in bits 55:54, scope index in bits 53:32, payload 0xFFFFFFFE]
 instructions of block 0, block 1, ... in canonical reverse postorder
 [0x20 $end: same header, payload 0xFFFFFFFF]
```

Blocks have no marker words: a block ends at its terminator, as in the byte form. Block parameters are derived from the first incoming edge. Only container scopes are used; SSA control flow is not rewritten into structured loop scopes. Example delimiters of the first function: `0x20_C00001_FFFFFFFE`, `0x20_C00001_FFFFFFFF`.

## 9.6 Sections and records

Sections that C and C++ lowering writes: `META` (1), `IMPI` (2), `TYPS` (3), `CNST` (4), `DATA` (5), `ENTY` (6), `EXPT` (7), `FLOW` (10), `INST` (15, with `GENI`), `PGLM` (17), `FTYP` (18), `FRIT` (19), `FPAY` (20, level L3 only), `EMHT` (45), and optional `DBGL` (32), `SRCH` (35), `MACX` (40). Feature bits: `SPEC` (11) always (the module is specialised), `VMEM` (4) because pointers carry tier 2, `POLY` (18) with polyglot sections, `EH` (2), `FLOATX` (6), `ATOMIC` (9), `VECTOR` (10), `WIDEINT` (0), `GENI` (17), `DCV` (12) for recovery, as used.

Record encoding in word form (references from one record to another row are raw row indices in operand words unless a row of the table below says otherwise; the dtype and `0x84` rule of Section 9.4 applies to instruction operands):

| Record | Head word | Following words |
| :--- | :--- | :--- |
| section | `0x20`, payload `0x01013kkk` (`0x01023kkk` in C++), `kkk` = section kind (**proposed** CCL-P41) | row count and the section's fixed fields in the field order of its document |
| type row | `0x20`, payload `0x010131tt` (`0x010231tt`), `tt` = `TYPS` tag (**proposed** CCL-P42) | scalar: its `D_32` word; aggregate or function: its `0x84` row word then the fields; pointer: pointee row, tier |
| entity row (local) | the section head of `ENTY`, then the entity's `0x84` word | `b0`, type row, `ext` and global extras as present |
| import row | the section head of `IMPI` or `FRIT`, then the `0x83` word (`SEC` 0 `IMPI`, 1 `FRIT`) | the row fields; for `FRIT` also `rt_id`, domain, execution class, capability, ABI, signature row |
| polyglot manifest | `0x04` unit word, then the `PGLM` section head | version, flags, language rows (pins), block rows; each block row starts with its `0x04` word `[block_id:16 \| first_uid:16]` |
| foreign type | `FTYP` section head, then `0x84` with `SEC` = 7 | `FTYP` fields |
| sealed payload | `0x03` kernel word (`KIND` 7 polyglot kernel) | payload index; the object bytes are a UVCF byte segment |

**Byte strings** (hashes, data blobs, text, payloads) are not split into 64-bit words. They remain UVCF byte segments referred to by index, because arbitrary bytes could collide with the reserved delimiter payloads and because the bulk framing exists for them.

Unit words: C translation unit `0x04_030410_00010000`, C++ `0x04_030810_00010000` (provider `tool_id` 1 in the upper half of the payload, unit 0; forward direction, VBF, native transpile, pinned provider, x86-64).

### 9.6.1 Section content

| Section | C and C++ content |
| :--- | :--- |
| `META` | profile; optimisation; `ptr_width` and endian of the target; `lang` of the request; entry uid plus one for executables |
| `TYPS` | chapter 3; post-order; pointers tier 2; `NOMINAL` for source structs |
| `CNST`, `DATA` | constants; string literals (one blob per distinct byte string); vtables and type information as blobs with `RELOC` |
| `ENTY`, `EXPT` | chapter 1 Section 1.7; canonical uid order: imports, roots, discovery |
| `PGLM` | version 1; flags; one language row per language with provider pins; one row per block with level, isolation, first uid, count, source hash |
| `FTYP` | rows for types that cross a block boundary and for catchable exception classes |
| `FRIT` | only imports of the closed tables of translational-engine 26.1.4 and 26.2.4 (namespaces `0x46525401`, `0x46525402`) |

## 9.7 Example of a DATA relocation (virtual table)

For `rect` of chapter 12 the vtable blob is 40 bytes: five 8-byte slots `offset_to_top = 0`, type information address, `~rect` complete, `~rect` deleting, `area`. Four slots are relocations: one to a data blob (type information) and three to function uids. The object's vptr is `blob + 16`.

## 9.8 Transcoding word form to byte form

| Step | Rule |
| :--- | :--- |
| opcode | registry head: the VBF operation of the table in 9.5.1 chosen by registry id, dtype word and head; mirrored head: low 16 bits of the payload (`0x01xx` becomes the `FE` prefix form) |
| values | distance = current value number minus operand |
| dtype operand word | dropped (it selects the opcode, for example `udiv` against `sdiv`) |
| edges | `ULEB(zz(target - (block + 1)) << 1 \| A)`; arguments counted only on the first edge to a target |
| immediates | recombine groups, undo zigzag, `SLEB` |
| entities, types, constants | `ULEB` of the uid or row index |
| canonical compact forms | the word form already names them; a non-canonical choice is a verification failure |
| header metadata | `ORD` becomes the order byte `o`; `SECRET`, `VMEM`, `EXEC` have no byte counterpart and MUST agree with what the operation and types imply |

The reverse transcoding is possible without loss except for header fields that are derived; both directions are tested (chapter 11).

## 9.9 DCVBF recovery records

Written only in a recoverable build (`DCV` feature, `HAS_DEBUG`, manifest and key wrapping of the DCVBF documents). Recovery kinds are `RFBL` 68, `RFMP` 69, `RFNM` 70, `RFRC` 71 with manifest bits 4096, 8192, 16384, 32768, text segments S9 to S13, plus `RINS` 67 (bit 2048) for instantiations. Record bytes are as in [`dcvbf/24`](../../../dcvbf/24-foreign-recovery-records.md); their word form is below. A `0x81` word has no continuation bit, so it only indexes the row and a record under the language sub-domain carries the fields (C++ records use `0x0102200x`). The four index words are the same as those proposed by the JavaScript set.

| Record | Index word | Record head and following words |
| :--- | :--- | :--- |
| `RFBL` row `i` | `0x81_AFA07B_8iiiiiii` (kind 10 foreign trivia, detached, strippable, tier 2, byte fidelity, section 7, segment 11) | `0x20_430158_01012000` (**proposed**); `lang_id`, form, file plus one, start, end, line base; the text hash is a byte segment; pin lines, flags |
| `RFMP` row | `0x81_AF6080_8iiiiiii` (section value 8, **proposed**) | `0x20_430154_01012001`; function `0x84` word, block, `fn_start`, `fn_end`, `nspan`, then per span: instruction ordinal, byte start, length |
| `RFNM` row | `0x81_AF60A9_8iiiiiii` (section value 10, **proposed**); imported names use a `0x83` word with `SEC` 6 | `0x20_430154_01012002`; entity word, `lang_id`, role, visibility, scope, flags, spelling string, mangled string |
| `RFRC` row | `0x81_AFA09D_8iiiiiii` (section value 9, **proposed**) | `0x20_430158_01012003`; entity word, construct code `lang_id << 8 \| item`, index, argument count, arguments, text |
| macro invocation site | `0x84_C00498_8nnnnnnn` (container kind 12, C, section `RAST`) | `RAST` node |
| template instantiation site | `0x84_E00898_8nnnnnnn` (container kind 14, C++, section `RAST`) | `RAST` node; the instance is the `RINS` row |

The two site words follow the layout of the workbook rows `MOD-SITE-MACRO` and `MOD-SITE-INST` (`0x84C0009880000000`, `0x84E0009880000000`, language 0) with the language field set; the rows themselves give only the language 0 values (record D8).

Construct items used: common `0x00` loop shape, `0x01` branch, `0x02` error shape, `0x03` macro expansion, `0x04` attributes, `0x05` generic origin, `0x06` import origin, `0x07` original type, `0x08` visibility, `0x09` capture list, `0x0A` intent flags, `0x0B` exception specification, `0x0C` async shape, `0x0D` numeric semantics (0 wrap, 1 trap); C and C++ items `0x20` include list, `0x21` macro constant, `0x22` typedef chain, `0x23` instantiation text, `0x24` goto label names, `0x25` storage spelling. Code for C is `0x01ii`, for C++ `0x02ii`.

`RINS` records provenance `<template>__<shape>` for every instantiation and class descriptors for polymorphic classes. Instantiations are lowered functions; nothing in a recovery record is needed to run the module.

## 9.10 Source maps

| Layer | Content | Key | Visibility |
| :--- | :--- | :--- | :--- |
| `SRCH` (35) | logical file name and SHA-256 | file index | non-core, strippable |
| `DBGL` (32) | rows (block, instruction, file delta, line delta, column) | function uid | non-core, strippable. Word head `0x20_030100_01012004` (**proposed**), operands absolute |
| `MACX` (40) | macro expansion records | | non-core |
| `RFMP` (69) | byte spans of the original source per instruction | uid | encrypted tier 1 |
| `DBGS` (34) | scopes and local variables | | layout pending: not written (limit CCL-L13) |

Rules: every instruction that can trap, call or unwind has a row; an instruction produced from a macro maps to the invocation site and has a `MACX` record leading to the definition; code produced by the lowering itself (cleanup, vptr stores, bit-field sequences) maps to the closing brace or the declaration that caused it; positions are physical byte offsets in the file whose hash is in `RFBL` or `SRCH`; headers are reached through the include list (`RFRC` item `0x20`) because `RFBL` holds one text of at most 4 MiB per block (limit CCL-L14). Paths are logical, never absolute.

## 9.11 Diagnostics as words

An error number is carried as `[0x00 \| namespace:24 \| local:32]`: for example `ERR_TRANSLATE_LOWERING_UNSUPPORTED` (`E1-1018`) is `0x00_000001_000003FA` (chapter 10).

## 9.12 Proposed 64-bit assignments and collision check

Classifier `0x20` payloads are `[sub_domain:16 | op:16]`. This set proposes sub-domain **`0x0101` for C** and **`0x0102` for C++** (page `0x01`, low byte = `lang_id`), the scheme the Java (`0x0104`) and JavaScript and TypeScript (`0x0107`, `0x0108`) sets use. Nothing is allocated.

| Id | Proposed payload (C; C++ with `0102`) | Meaning |
| :--- | :--- | :--- |
| CCL-P40 | `0x01010000` to `0x010101F4` | mirrored VBF operation, low half = opcode |
| CCL-P41 | `0x01013kkk` | record head of section kind `kkk` |
| CCL-P42 | `0x010131tt` | type row head, `TYPS` tag `tt` (section kinds stay below `0x100`, so the two ranges do not meet) |
| CCL-P43 | raw operand words under `0x20`, header of the head word | positional operand |
| CCL-P44 | `0x01010200` to `0x01010203` | `va.start`, `va.arg`, `va.copy`, `va.end` |
| CCL-P45 | `0x01010204` | `br.ind` over a closed label set |
| CCL-P46 | `0x01010205` | signal fence |
| CCL-P47 | `0x01010206`, `0x01010207` | atomic wait and notify |
| CCL-P48 | `0x01012000` to `0x01012004` | `RFBL`, `RFMP`, `RFNM`, `RFRC`, `DBGL` records |
| CCL-P49 | `0x81` section values 8, 9, 10 | `RFMP`, `RFRC`, `RFNM` index words (shared proposal with the sibling sets) |

The mirrored operations are not specific to C or C++. The sibling sets each propose the same mirror in their own sub-domain; the owner should allocate **one** shared sub-domain for the VBF operation set, after which every set is renumbered by replacing the upper half (OQ-CCL-04).

**Check performed** (2026-12-03, read only): `registry/words.vcf` (5005 words) uses `0x20` sub-domains `0x0000` to `0x0003` only; no word with `0x20` and a payload `0x0101xxxx` or `0x0102xxxx` was found in `operational-bytecodes.vcf`, the registry or the shared strings of the version 14 workbook; the sibling folders present use `0x0104`, `0x0107`, `0x0108` and `0x0C00`. Every registry id quoted in 9.5.1 was looked up by name. Neither reserved payload is in range. The check MUST be repeated before allocation (CCL-T02).

## 9.13 Where documents, registry and implementation disagree

| Id | Disagreement | Default taken here |
| :--- | :--- | :--- |
| D1 | `vbf/5` and `vbf/6` define byte `FLOW` as the function encoding and the compiler writes it; `vbf/3` Section 10, `vbf/6` Section 17 and the owner rule require 64-bit words; no document composes instructions from words | word form specified here; byte form by transcoding |
| D2 | `0x25` is a keyword registry in `vbf/6` Section 17, free in the `.vcf` and workbook classifier tables, and forbidden to emit in `vbf/9` Section 9 | never emit `0x25` |
| D3 | the classifier tables allow `0x85`–`0xFF` dynamically; `vbf_is_valid_msb_classifier` of the unified engine accepts only `0x00`–`0x04`, `0x20`–`0x24`, `0x80`–`0x84` | use only classifiers the engine accepts |
| D4 | registry examples have a zero header; the generic header table puts metadata in the same bits; scope delimiters use bits 55:54 for the scope kind, which the generic table calls `FMT` | identity = classifier plus payload; instance words carry the generic header; delimiters follow their own rule |
| D5 | `vbf/6` Section 17 says `0x20` maps the core operations; the registry holds source-language words and has none for load, store, address arithmetic, allocation, atomics, invoke or resume | reuse where semantics match, mirror otherwise |
| D6 | the `0x81` header names target sections up to `RFBL`; `RFMP` and `RFRC` have no code; `RFNM` has one only under `0x83` | propose values 8, 9, 10 (CCL-P49) |
| D7 | `0x84` container kinds have none for pointer or vector type rows | positional operand word |
| D8 | the instantiation and macro site words are given with language 0 only | set the language field |
| D9 | the `.vcf` meta says VBF 2.2 while its tables include 2.4 and 2.5 records | `REV` states the introducing revision |
| D10 | the `0x04` payload is "provider or block" and "unit or function" without a rule for which | unit word: provider and unit; block word: block and first uid |
| D11 | `vbf/32` limits vectors to 8 to 64 bytes; the compiler records blocks up to 512 bytes | the document's limit |
| D12 | the sibling lowering sets differ on details no source defines: Java writes value and block operands plus one and labels blocks; JavaScript and Python write every field raw in extension words and use dtype payloads, not `0x21` words, as type fields; the scope kind of a container is 3 here and in the JavaScript set and 0 in the Java and Python sets | absolute raw values, identity words for types and entities, container kind 3; to be unified with one shared operation range |

## 9.14 Byte-level mapping (the form current tools read)

Container: 96-byte header (magic `89 56 42 46 0D 0A 1A 0A`, major 2, `header_size` 96, flags, required and optional features, `file_size`, `section_count`, `core_hash`, `full_hash`), then the section table in ascending kind order (`kind` ULEB, flags, stored size, raw size if compressed) and payloads without padding ([`vbf/3`](../../../vbf/3-container-header-and-section-table.md)).

| Section | Byte layout used |
| :--- | :--- |
| `TYPS` | count, then tagged entries `01` to `0E`; `struct` `07 layout align n ids`; `ptr` `03 pointee tier`; `fn` `0B n ids ret` |
| `CNST` | `0` integer (type, SLEB), `1` float, `2` data address (blob, offset), `3` zero, `4` aggregate, `5` wide integer, `6` bytes |
| `DATA` | per blob: flags (bit 0 text, bit 1 reloc), `align_log2`, size, bytes, relocations (gap, target: data blob and offset, or function uid) |
| `ENTY`, `EXPT`, `IMPI` | [`vbf/4`](../../../vbf/4-pools-types-and-symbol-tables.md) Sections 8 to 10 |
| `PGLM`, `FTYP`, `FRIT`, `FPAY`, `EMHT` | [`vbf/32`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md) Sections 3 to 7 |

| Source construct | `FLOW` opcodes (bytes) |
| :--- | :--- |
| constants | `10` to `14`, `18` to `1C`; addresses `15`, `16` |
| integer arithmetic | `20` to `2F`, `30` to `3D`; immediates `C3` to `CF` |
| bit operations and shifts | `40` to `52` |
| comparisons, floating operations, conversions | `58` to `63`, `68` to `71`, `78` to `83`, `BF` |
| memory and addresses | `88` to `92`, `AA` to `AF`, `BA`, `BD`, `BE` |
| control flow | `00` to `0C`, `E8` to `FB` |
| calls and exceptions | `C0`, `C1`, `05`, `0A`, `06`, `07`, `08` |
| atomics and fences | `98` to `A9` |
| vectors | `B0` to `B9`, `FE` prefix with `100` to `157` |
| `$vmem`, async (support code only) | `DA` to `E2` |
| foreign runtime | `FE` prefix with `1F0` to `1F4` (pending owner confirmation) |

The byte examples of chapter 12 apply these tables.
