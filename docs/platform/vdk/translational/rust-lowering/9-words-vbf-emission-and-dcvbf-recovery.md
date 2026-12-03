# 9. 64-BIT WORDS, VBF EMISSION AND DCVBF RECOVERY

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Nothing here is allocated. All new words are **pending** rows; the registry, the `.vcf` and the workbook were not edited.

# 9.1 Framing

```text
 63        56 55                      32 31                               0
 [classifier ] [        header : 24      ] [      payload or index : 32      ]     0xCC_HHHHHH_PPPPPPPP
```

The upper 32 bits are the header (classifier and 24 header bits), the lower 32 bits the payload or index. The word run and the section bytes must regenerate each other exactly.

| Classifier | Use |
| :-: | :--- |
| `0x00` | error words |
| `0x02` | `$vmem` control before `vmem.*` |
| `0x04` | translation unit word of each function |
| `0x20` | operations, operands, scope delimiters |
| `0x21` | dtype identities (payload used as type field) |
| `0x24` | fixed constants where the `f64` value is identical (`f64::INFINITY` `0x24_000000_00000020`, `NEG_INFINITY` `..21`, `NAN` only when the bit pattern matches, otherwise `fconst`) |
| `0x81` to `0x84` | recovery rows, vendored packages, imports, containers |
| `0x01`, `0x03`, `0x05` to `0x1F`, `0x22`, `0x23`, `0x25` to `0x7F`, `0x80`, `0x85` to `0xFF` | never emitted |

# 9.2 Header values

| Words | Headers (without / with continuation) |
| :--- | :--- |
| register operation and operand | `0x02E040` / `0x03E040` |
| strict floating point | `0x02EA40` / `0x03EA40` |
| memory and address | `0x020040` / `0x030040` |
| atomics | file 6.3; continuation adds `0x010000` |
| async class | `0x12E040` / `0x13E040` |
| `0x04` unit, Rust to VBF, x86-64 | `0x04_001410_bbbbffff` |
| `0x04` unit, Rust to DCVBF (byte fidelity), x86-64 | `0x04_121410_bbbbffff` |

`bbbb` is the block index, `ffff` the function uid; larger modules cannot be expressed in this payload.

| `0x84` container | Word |
| :--- | :--- |
| module | `0x84_081400_000uuuuu` |
| local / with recovery / exported function (closures included) | `0x84_381400_...` / `0x84_381408_...` / `0x84_3A1400_...` |
| generic instance | `0x84_E81404_...` |
| future `poll` or exported async driver | `0x84_981500_...` |
| struct / trait (vtable) / enum or union | `0x84_181400_...` / `0x84_481400_...` / `0x84_681400_...` |
| translated block with recovery | `0x84_D814B8_...` |
| `TYPS` row reference: pointer / function type / aggregate | `0x84_B81410_8rrrrrrr` / `0x84_381410_8rrrrrrr` / `0x84_181410_8rrrrrrr` |
| data entity | `0x84_B81400_000uuuuu` |

| Other | Word |
| :--- | :--- |
| runtime import / translated module import | `0x83_CA1718_8rrrrrrr` / `0x83_221408_oooooooo` |
| vendored crate | `0x82_861421_pppppppp` |

# 9.3 Reuse of registry words

Reused only where one VBF operation corresponds and the registry description does not contradict Rust. Identity is classifier plus payload; the header carries the attributes of the use.

| VBF operation | Registry word |
| :--- | :--- |
| `zero` | `$zeroed` `0x20_000000_00000128` |
| `add.wrap`, `sub.wrap`, `mul.wrap` | `$add_wrap` `..00000074`, `$sub_wrap` `..75`, `$mul_wrap` `..76` |
| `add.sat.*` and so on (signedness from the type) | `$add_sat` `..77`, `$sub_sat` `..78`, `$mul_sat` `..79` |
| `rotl`, `rotr`, `popcnt`, `clz`, `ctz`, `bswap`, `bitrev` | `..8C`, `..8D`, `..90`, `..91`, `..92`, `..94`, `..95` |
| `bitcast` | `$bitcast` `0x20_000000_00000122` |
| `and`, `or`, `xor`, `not` | `..00010002`, `..00010003`, `..00010001`, `..00010000` |
| `icmp`/`fcmp` eq, ne, lt, gt, le, ge (type field selects) | `..00010013`, `10`, `11`, `12`, `14`, `15` |
| `select` | `$cmov` `..00010040` |
| `br`, `switch`, `ret v`, `call`, `fence` | `$jmp` `..00010049`, `$switch` `..00010026`, `$ret` `..0001004D`, `$call` `..0001009B`, `$fence` `..0001005C` |
| `unreachable` | `$unreachable` `..00000134` |

Not reused, with reason: `$divint`, `$mod` (the rows do not state truncation); `$add_chk` and its family (the row says "Result/overflow trap", not one VBF operation, and no signedness); `$cast_int` and relatives (checked casts, Rust `as` is not); `$jz`, `$jnz` (flag branches). Language words (`$drop` `..0003000B`, `$move` `..00030035`, `$borrow_imm` `..00030039`, `$borrow_mut` `..0003003A`, `$lifetime` `..0003003B`, `$dyn_trait` `..00030012`, `$vtable_call` `..00030010`, `$lambda` `..00030033`, `$match` `..0001002A`, `$await` `..00010090`, `$pin_obj` `..0003003D`, `$panic` `..00010056`, `$catch_unwind` `..000300AD`, `$unsafe_blk` `..000300EF`, `$extern` `..000300BC`, `$build_script` `..000300DF`, `$macro_def` `..00030020`) describe source constructs: they may label recovery rows and are never code.

# 9.4 Proposed sub-domain `0x0105`

```text
classifier 0x20, sub-domain 0x0105          (0x01 page of polyglot languages, 0x05 = lang_id of Rust)
payload 0x0105_0000 .. 0x0105_01FF          mirrored VBF operation: low half = the VBF opcode
payload 0x0105_2000 .. 0x0105_20FF          DCVBF row record heads
all other payloads of the sub-domain        reserved
```

No new operation is invented: the mirror is a property of VBF and every sibling set proposes the same one in its own sub-domain. **Recommendation: allocate one shared sub-domain for all translators** and renumber by replacing the upper half.

## Pending registry rows

Columns as the registry; all other columns stay empty; status of every row **pending**. `sheet` `rust_lowering`, `msb` `0x20`, `sub` `0x0105`.

| word | code | category | name | symbol | description |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `0x20000000_01050006`, `_07`, `_08` | `0006` to `0008` | Rust Mirror Control | `$rsl_invoke`, `$rsl_invoke_ind`, `$rsl_resume` | `invoke`, `invoke.ind`, `resume` | calls with unwind edge; continue unwinding |
| `0x20000000_01050002`, `_0105000B`, `_0105000C` | `0002`, `000B`, `000C` | Rust Mirror Control | `$rsl_brif`, `$rsl_ret_void`, `$rsl_ret_i` | `brif`, `ret.void`, `ret.i` | |
| `0x20000000_010500C1` | `00C1` | Rust Mirror Control | `$rsl_call_ind` | `call.ind` | indirect call, kept apart from `$call` |
| `0x20000000_010500E8` .. `_010500FB` | `00E8` to `00FB` | Rust Mirror Control | `$rsl_brcmp_*` | `brcmp.<pred>[.i]` | fused compare and branch |
| `0x20000000_01050010` .. `_0105001C` | `0010` to `001C` | Rust Mirror Constants | `$rsl_iconst*`, `$rsl_fconst`, `$rsl_cref`, `$rsl_gaddr`, `$rsl_faddr` | as VBF | constants and addresses |
| `0x20000000_01050021` .. `_0105003D` | `0021` to `003D` | Rust Mirror Integer | `$rsl_<op>` | as VBF | checked, division, remainder, wide and carry forms |
| `0x20000000_01050044` .. `_01050049` | `0044` to `0049` | Rust Mirror Integer | `$rsl_shl_def` .. `$rsl_ashr_trap` | as VBF | shifts |
| `0x20000000_01050062`, `_6C`, `_6E`, `_78`..`_83` | | Rust Mirror Convert | `$rsl_fcmp`, `$rsl_frem`, `$rsl_fneg`, `$rsl_trunc` .. `$rsl_inttoptr` | as VBF | unordered compares and conversions |
| `0x20000000_01050088` .. `_01050097`, `_AA`..`_AF`, `_BA`..`_BF` | | Rust Mirror Memory | `$rsl_<op>` | as VBF | load, store, address, copy, frame slots, layout, checks |
| `0x20000000_01050098` .. `_010500A9` | `0098` to `00A9` | Rust Mirror Atomics | `$rsl_atomic_*`, `$rsl_fence*` | as VBF | order byte also in header bits 11:9 |
| `0x20000000_010500B0` .. `_B9`, `_01050100` .. `_01050157` | | Rust Mirror Vector | `$rsl_vec_*` | as VBF | vector operations |
| `0x20000000_010500C3` .. `_010500CF` | | Rust Mirror Integer | `$rsl_<op>_i` | as VBF | immediate forms |
| `0x20000000_010500DA` .. `_010500E7` | | Rust Mirror Domain | `$rsl_async_*`, `$rsl_vmem_*`, `$rsl_chan_*`, `$rsl_routine_*` | as VBF | only where files 6 and 8 use them |
| `0x20000000_010501F0` .. `_010501F4` | `01F0` to `01F4` | Rust Mirror Foreign | `$rsl_frt_enter`, `_leave`, `$rsl_pay_run`, `$rsl_exc_class`, `$rsl_frt_poll` | as VBF | foreign runtime operations |
| `0x20000000_01052000` | `2000` | Rust Recovery Records | `$rsl_rec_rfbl` | `RFBL` | block row fields |
| `0x20000000_01052001` | `2001` | Rust Recovery Records | `$rsl_rec_rfmp` | `RFMP` | span row fields |
| `0x20000000_01052002` | `2002` | Rust Recovery Records | `$rsl_rec_rfnm` | `RFNM` | name row fields |
| `0x20000000_01052003` | `2003` | Rust Recovery Records | `$rsl_rec_rfrc` | `RFRC` | construct row fields |
| `0x20000000_01052004` | `2004` | Rust Recovery Records | `$rsl_rec_dbgl` | `DBGL` | line row fields |

Rows given as ranges stand for one row per assigned VBF opcode in the range; unassigned opcodes get no row.

## Collision check (2026-12-03, read only)

| Source | Result |
| :--- | :--- |
| `bytecode/vbf/registry/words.vcf` (5193 data rows) | classifier `0x20` uses sub-domains `0x0000` to `0x0004`; no `0x20` word with payload `0x0105xxxx`; no name beginning `$rsl_` |
| `bytecode/vbf/operational-bytecodes.vcf` | no `0x20` word with payload `0x0105xxxx` |
| `.dmp/.vbf/operational-bytecodes-v14.xlsx` (streamed) | no word of that form found in its XML parts |
| bare metal bypass design (`0x20` sub-domain `0x0004`) and sync design (`0x0005`) | disjoint |
| sibling lowering folders (`0x0101`, `0x0102`, `0x0104`, `0x0106`, `0x0107`, `0x0108`, `0x010C`, `0x010E`) | disjoint |

# 9.5 Instruction records

The sources define the word frame and the continuation bit, but no operand word. The sibling sets disagree. This set takes, provisionally, the rule shared by the JavaScript, Go and Python sets:

| Item | Rule |
| :--- | :--- |
| instruction | a lead word naming the operation, then extension words with the same classifier and header; every word but the last has the continuation bit |
| type field | written first when the VBF template has `t`, or when a shared registry head needs it (compares): the `0x21` payload, or `0x80000000 \| row` of a `TYPS` row |
| value `v` | absolute function-local number |
| `u`, `b`, `o`, `m` | the number |
| `s` | one word per 32 bits of the type width, low first |
| `X`, `L`, `E`, switch case | uid; count then items; block, argument count, arguments; value then edge |
| reserved payloads | a chunk `c` in `0xFFFFFFFD..0xFFFFFFFF` is written as `0xFFFFFFFD`, `0xFFFFFFFF - c` |
| function run | `0x04` unit word, `0x84` container, `0x83` imports first used, `$start` (`0x20_C0000n_FFFFFFFE`), blocks in canonical order, `$end` (`..FFFFFFFF`) |

# 9.6 Sections

| Part | Rust content |
| :--- | :--- |
| `META` | profile, pointer width, endianness, entry |
| `IMPI`, `FRIT` | translated module imports; runtime rows |
| `TYPS`, `CNST`, `DATA` | file 3; constant allocations and vtables with relocations |
| `ENTY`, `EXPT`, `FLOW`, `INST` | one function per instance and glue; globals; exports |
| `PGLM` | `lang_id` 5; pins for `rustc` (and the exporter, `role` front end); one block row per block or source file with level, isolation, text hash; `dialect` code per edition (proposed: `2021`, `2024`) |
| `FTYP` | boundary types |
| `FPAY` | sealed native residue only |
| `EMHT` | emission hints |
| features | `POLY`, `SPEC`, `VMEM`, `GENI`, `EH` (unwind), `ATOMIC`, `ASYNC`, `VECTOR`, `WIDEINT` when widths above 128 occur (not from Rust primitives), `DCV` |

# 9.7 DCVBF recovery

| Record | Rust content |
| :--- | :--- |
| `RFBL` | one block per source file of the unit crate (`form` 3) or per inline block; exact bytes; `text_sha256`; pin tool lines with the argument vector |
| `RFMP` | spans from MIR source information; macro expansions map to the invocation |
| `RFNM` | source spelling, v0 or legacy mangled name, scope, visibility, field order |
| `RFRC` | common items `0x00` to `0x0D`; existing Rust items `0x20` derive and attribute list, `0x21` lifetime annotation text, `0x24` receiver form, `0x25` `unsafe` region |
| `RINS` | generic item and arguments of each instance |
| `DBGL`, `SRCH`, `MACX`, `DBGS` | line table, file identities, macro records; variable descriptors once their layout is closed |

**Proposed** `RFRC` items (construct code `0x05ii`): `0x26` macro invocation (kind, defining crate, expansion hash); `0x27` resolved features and `cfg` set; `0x28` drop scope order; `0x29` closure trait kind and capture modes; `0x2A` source form of `match`, `if let`, `?`; `0x2B` enum layout and niche record; `0x2C` allow-listed build-time code row; `0x2D` crate instance identity of a dependency.

Words: `RFBL` `0x81_AFA07B_8…`, `RFMP` `0x81_AF6080_8…`, `RFRC` `0x81_AFA09D_8…`, `RFNM` `0x81_AF60A9_8…`; the `0x81` section values 8, 9, 10 are the shared proposal of the sibling sets. Because `0x81` words have no continuation bit, the fields follow in a record headed `0x20_43C054_010520ss` (tier 1) or `0x20_43C058_010520ss` (tier 2).

# 9.8 What can and cannot be recovered

| Information | Core VBF only | With DCVBF (authorised) |
| :--- | :--- | :--- |
| behaviour, layouts, constants | yes | yes |
| exact source text of the unit, comments, formatting | no | yes, byte identical (`RFBL`) |
| names, module tree, visibility | no | names yes; the tree from the text |
| generic definitions and bounds | no (instances only) | from the text; instance provenance from `RINS` |
| lifetimes, borrow facts | no | text only; borrow checker results are not stored |
| ownership, moves, drop points | calls only | `RFRC` `0x28`, text |
| trait names, impl structure, dyn safety | vtable shapes only | text |
| macros before expansion | no | invocation text; **macro definitions of dependencies and proc-macro code only if their sources are recorded** |
| code removed by `cfg` or features | no | yes if the file is in `RFBL` |
| build script and proc-macro generated source | no | only if the generated files are stored as additional `RFBL` rows (required by this design for allow-listed crates) |
| dependency sources | no | by crate identity and checksum (`0x2D`), not stored by default (RSQ-10) |
| `match`, `for`, `?`, `async` shape | block graph only | text; reconstruction from core is heuristic |
| original optimisation choices, `rustc` internal MIR | no | no: reproduced only by re-running the pinned tool |
| `unsafe` markers | no | yes |
| executed build-time behaviour (what a macro read) | no | no |

Without DCVBF the reverse emitter (engine 26.5.6) produces compilable-looking Rust with `unsafe` pointer code and synthetic names; it is not the original program. Recompile check: the recorded text must re-lower under the recorded pins to the same semantic hash (DCVBF 24 Section 7). It needs the same toolchain, vendor tree and, for allow-listed crates, the stored generated files.
