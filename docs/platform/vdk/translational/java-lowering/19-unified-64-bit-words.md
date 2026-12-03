# UNIFIED 64-BIT WORDS FOR THE JAVA LOWERING

- **NOTE**: Status **DESIGN**. **Owner rule (2026-12-03)**: all lowering to VBF and DCVBF follows the unified 64-bit word format, **upper 32 bits header, lower 32 bits index or payload**. This file is normative for the whole folder. Wherever another file writes a VBF mnemonic (`add.wrap`, `invoke`, `RFBL`), that name stands for the word sequence defined here.
- **NOTE (sources)**: [`../../../vbf/3-container-header-and-section-table.md`](../../../vbf/3-container-header-and-section-table.md) Section 10, [`../../../vbf/5-function-bodies-ssa-and-control-flow.md`](../../../vbf/5-function-bodies-ssa-and-control-flow.md) Section 11, [`../../../vbf/6-operation-set.md`](../../../vbf/6-operation-set.md) Section 17, [`../../../vbf/9-canonical-form-and-determinism.md`](../../../vbf/9-canonical-form-and-determinism.md) Section 9, the DCVBF notes on the same framing, UVCF domain 26 subtype 3 (`N` = 64), the registry `vetra/vdk/tools/vetrac/compl/bytecode/vbf/registry/words.vcf` (5005 words), `.../vbf/operational-bytecodes.vcf` and the workbook `.dmp/.vbf/operational-bytecodes-v14.xlsx`. The three data files were only read.
- **NOTE (allocation)**: words marked **existing** are in the registry. Words marked **proposed** (`JP-W..`) are **not allocated**.

## 1. Word frame and notation

```text
63        56 55                              32 31                               0
+-----------+----------------------------------+---------------------------------+
| classifier|          header (24 bits)        |      payload / index (32 bits)   |
+-----------+----------------------------------+---------------------------------+
\_________________ upper 32 bits _______________/\________ lower 32 bits ________/
```

Written `0xCC_HHHHHH_PPPPPPPP`. A word run is stored little-endian as 8-byte words in a UVCF segment of domain 26 subtype 3. The **identity** of a registry word is its classifier and payload; the header holds attributes of one occurrence, and the registry lists words with a zero header.

## 2. Classifiers used by the Java lowering

| Classifier | Band | Java use |
| :-: | :--- | :--- |
| `0x00` | error band `[ns:24 \| local:32]` | diagnostics `E1-nnnn` as `0x00_000001_<n>` (Section 8) |
| `0x02` | `$vmem` control | Java arena extents: allocate, pin, unpin, free (Section 8) |
| `0x04` | translational engine | one word per Java language block (Section 8) |
| `0x20` | core operations | every executable operation, scope delimiters, positional operand words |
| `0x21` | `D_32` dtypes | primitive type operands |
| `0x81` | DCVBF trivia and recovery | `RTRV`, `RFBL` and the other foreign recovery records (Section 9) |
| `0x82` | packages | one word per vendored JAR or jmod |
| `0x83` | imports | runtime-support imports (`FRIT` rows) |
| `0x84` | modules and containers | functions, classes, layouts, globals, foreign blocks |
| `0x01`, `0x03`, `0x22`, `0x23`, `0x24`, `0x80` | signals, dunders, IO, math, constants, user interrupts | **not emitted** by this lowering: Java semantics do not rest on them. `Math.PI` is an ordinary constant, not a `0x24` word, because the fixed constant bank does not promise the Java value bit for bit |
| `0x05–0x1F`, `0x25–0x7F` | reserved | **never emitted** |
| `0x85–0xFF` | dynamic | **not emitted**: their identifiers are bound per build, which would make Java output depend on the registrar state |

## 3. Header layouts

### 3.1 Operation, type and positional words (`0x20`, `0x21`)

The generic 24-bit header: `FMT[55:54] EXEC[53:52] COMP[51:50] CANON[49] CONT[48] VMEM[47:45] SEC[44] ORD[43:41] OPT[40] REV[39:36] TIER[35:34] VIS[33:32]`.

`H = FMT<<22 | EXEC<<20 | COMP<<18 | CANON<<17 | CONT<<16 | VMEM<<13 | SEC<<12 | ORD<<9 | OPT<<8 | REV<<4 | TIER<<2 | VIS`

| Field | Java rule |
| :--- | :--- |
| `FMT` | `00` in the core run, also inside a DCVBF module (recovery never changes core words) |
| `EXEC` | `00` compute; `01` for `async.*`, `routine.*`, `frt.poll` and calls of ASYNC imports; `10` for SYNC-GATE operations (`frt.enter`, `frt.leave`, pin, unpin) and calls of SYNC-GATE imports; `11` never (no unsafe or constant-time code is produced) |
| `COMP` | `00` (compression is applied to the UVCF segment) |
| `CANON` | `1` in every emitted word |
| `CONT` | `1` if another word of the same instruction follows |
| `VMEM` | `000` (tier 2, the Java heap); `110` for addresses of read-only data; `111` for stack allocations |
| `SEC` | `0` |
| `ORD` | `0` relaxed, `1` acquire, `2` release, `3` acqrel, `4` seqcst, `5` strict floating point (every Java floating operation); `0` on operations without memory or floating semantics |
| `OPT`, `TIER` | `0` |
| `REV` | `0`; the polyglot revision is carried by the section words |
| `VIS` | `00` |

So the common headers are `0x030000` (canonical, more words follow), `0x020000` (canonical, last word), `0x030A00` (strict floating point), `0x030200` acquire, `0x030400` release, `0x030800` seqcst, `0x120000` and `0x130000` ASYNC, `0x220000` and `0x230000` SYNC-GATE.

### 3.2 Specialised headers

| Classifier | Header formula | Java values |
| :-: | :--- | :--- |
| `0x84` | `KIND<<20 \| COMP<<18 \| VIS<<16 \| LANG<<10 \| EXEC<<8 \| SEC<<4 \| FLAGS` | `LANG` = 4; `COMP` = `10` pure foreign, `01` when fused into a Vetra unit; `KIND` 1 struct, 2 class, 3 function or method, 6 enum, 11 constant or data, 13 foreign block; `SEC` 0 `ENTY`, 1 `TYPS`, 11 `RFBL`; `FLAGS` bit 3 has DCVBF recovery |
| `0x83` | `IKIND<<21 \| BIND<<18 \| COMP<<16 \| LANG<<10 \| VIS<<8 \| SEC<<4 \| FLAGS` | runtime import: `IKIND` 6 foreign runtime, `BIND` 2 native transpile, `VIS` `11`, `SEC` 1 `FRIT`, `FLAGS` bit 3 used and verified |
| `0x82` | `ORIG<<21 \| OP<<18 \| COMP<<16 \| LANG<<10 \| FMT<<8 \| TRUST<<4 \| SCOPE` | vendored archive: `ORIG` 4 foreign ecosystem, `OP` 4 verify hash, `TRUST` = `0x2` (pinned SHA-256, locked), plus `0x1` when recovery is present; `SCOPE` bit 0 used-only guard |
| `0x04` | `DIR<<22 \| FMT<<20 \| MODE<<18 \| FID<<16 \| LANG<<10 \| STAGE<<8 \| ARCH<<4 \| OPT` | `DIR` `00`; `FMT` `00` VBF, `01` DCVBF; `MODE` `00` native transpile, `11` `vm_bridge`; `FID` `11` when a pinned provider compiled source, `00` for class input; `ARCH` 0 |
| `0x81` | `TKIND<<20 \| POS<<17 \| STRIP<<16 \| TIER<<14 \| FID<<12 \| CODEC<<10 \| FMT<<8 \| SEC<<4 \| SEG` | `STRIP` = 1 always; recovery records use `POS` 7 (detached), `FID` 10, `CODEC` 00 and the text segment in `SEG` |
| `0x02` | `VTIER<<21 \| VOP<<17 \| GATE<<16 \| RES<<13 \| POL<<10 \| ADDR<<8 \| PKEY<<4 \| EPOCH` | `VTIER` 0 DRAM, `ADDR` 0 |

## 4. Operation words that already exist

Reused because the registry meaning equals the VBF meaning once the type word fixes the operand type. Checked by script against `words.vcf` on 2026-12-03.

| VBF operation | Registry name | Identity word (header zero) | Use in this folder |
| :--- | :--- | :--- | :--- |
| `const` | `$const` | `0x20_000000_0000006C` | `iconst.*`, `fconst`, `cref` (operand: constant pool row) |
| `zero` | `$zeroed` | `0x20_000000_00000128` | `zero` |
| `add.wrap` | `$add_wrap` | `0x20_000000_00000074` | `add.wrap` |
| `sub.wrap` | `$sub_wrap` | `0x20_000000_00000075` | `sub.wrap`; `neg.wrap x` is `sub.wrap 0, x` |
| `mul.wrap` | `$mul_wrap` | `0x20_000000_00000076` | `mul.wrap` |
| `fadd` | `$add` | `0x20_000000_00000000` | `fadd` (float type word, `ORD` = 5) |
| `fsub` | `$sub` | `0x20_000000_00000001` | `fsub` |
| `fmul` | `$mul` | `0x20_000000_00000002` | `fmul` |
| `fdiv` | `$div` | `0x20_000000_00000003` | `fdiv` |
| `fneg` | `$ainv` | `0x20_000000_0000000F` | `fneg` |
| `fsqrt` | `$sqrt` | `0x20_000000_0000001E` | `fsqrt` |
| `fma` | `$fma` | `0x20_000000_00000013` | `fma` |
| `and` | `$band` | `0x20_000000_00010002` | `and` |
| `or` | `$bor` | `0x20_000000_00010003` | `or` |
| `xor` | `$bxor` | `0x20_000000_00010001` | `xor` |
| `shl.def` | `$blsft` | `0x20_000000_00010004` | `shl.def` with the count already masked |
| `lshr.def` | `$brlsft` | `0x20_000000_00010005` | `lshr.def` (unsigned type word) |
| `icmp.eq` | `$eq` | `0x20_000000_00010013` | `icmp.eq`, `fcmp oeq` |
| `icmp.ne` | `$neq` | `0x20_000000_00010010` | `icmp.ne`, `fcmp une` |
| `icmp.lt` | `$lt` | `0x20_000000_00010011` | `icmp.slt`, `icmp.ult` (by type word), `fcmp olt` |
| `icmp.gt` | `$gt` | `0x20_000000_00010012` | `icmp.sgt`, `icmp.ugt`, `fcmp ogt` |
| `icmp.le` | `$lte` | `0x20_000000_00010014` | `icmp.sle`, `icmp.ule`, `fcmp ole` |
| `icmp.ge` | `$gte` | `0x20_000000_00010015` | `icmp.sge`, `icmp.uge`, `fcmp oge` |
| `select` | `$cmov` | `0x20_000000_00010040` | `select` |
| `sext/zext` | `$cast_int` | `0x20_000000_0000011C` | `sext`, `zext` (lossless widening only; signedness from the source type word) |
| `sitofp/fcvt` | `$cast_float` | `0x20_000000_0000011E` | `sitofp`, `fcvt` |
| `bitcast` | `$bitcast` | `0x20_000000_00000122` | `bitcast` |
| `addr` | `$addr` | `0x20_000000_00010087` | `gaddr`, `faddr` (entity operand) |
| `br` | `$jmp` | `0x20_000000_00010049` | `br` |
| `switch` | `$switch` | `0x20_000000_00010026` | `switch` |
| `ret` | `$ret` | `0x20_000000_0001004D` | `ret`, `ret.void` |
| `call` | `$call` | `0x20_000000_0001009B` | `call` (entity or import operand), `call.ind` (value operand) |
| `label` | `$label` | `0x20_000000_0001004B` | basic block head |
| `unreachable` | `$unreachable` | `0x20_000000_00000134` | `unreachable` |
| `fence` | `$fence` | `0x20_000000_0001005C` | `fence` (`ORD`) |
| `await` | `$await` | `0x20_000000_00010090` | `async.await` (`EXEC` = 1) |
| `spawn` | `$spawn` | `0x20_000000_00010066` | `async.spawn`, `routine.spawn` (`EXEC` = 1) |
| `yield` | `$yield_coop` | `0x20_000000_0001006A` | `routine.yield` (`EXEC` = 1) |
| `vmem.alloc` | `$vmem_alloc` | `0x20_000000_000300E0` | `vmem.alloc` |
| `vmem.free` | `$vmem_free` | `0x20_000000_000300E1` | `vmem.free` |
| `vmem.pin` | `$vmem_pin` | `0x20_000000_000300E3` | `vmem.pin` (`EXEC` = 2) |
| `vmem.unpin` | `$vmem_unpin` | `0x20_000000_000300E4` | `vmem.unpin` (`EXEC` = 2) |
| `popcnt` | `$popcnt` | `0x20_000000_00000090` | `popcnt` |
| `clz` | `$clz` | `0x20_000000_00000091` | `clz` |
| `ctz` | `$ctz` | `0x20_000000_00000092` | `ctz` |
| `bswap` | `$bswap` | `0x20_000000_00000094` | `bswap` |
| `bitrev` | `$bitrev` | `0x20_000000_00000095` | `bitrev` |
| `rotl` | `$rol` | `0x20_000000_0000008C` | `rotl` |

`Math.floorDiv` and `Math.floorMod` reuse `$divint` (`0x20_000000_00000004`) and `$mod` (`0x20_000000_00000005`), whose convention is floored division; the zero test of the Java method precedes them and `MIN / -1` is handled as for `idiv`.

### 4.1 Registry words that look usable and are not

| Registry word | Why not |
| :--- | :--- |
| `$divint`, `$mod` for `idiv`, `irem` | floored, sign of the divisor; Java truncates, sign of the dividend |
| `$trunc` (`0x20_000000_0000004A`) | rounds a floating value toward zero; it is not integer narrowing |
| `$cast_int` for narrowing or `f2i` | "checked cast"; Java narrowing discards bits and `f2i` saturates |
| `$vtable_call` (`0x20_000000_00030010`) | dispatch of a Vetra trait object `(data, vtable)`; the Java vtable lives behind the object header, so dispatch is explicit loads plus `$call` |
| `$error_raise`, `$except`, `$try`, `$catch`, `$finally` | source constructs with Vetra `Result` and panic semantics; the lowered form is a control-flow graph with unwind edges |
| `$jz`, `$jnz` | branches on a machine flag, not on an SSA value |
| `$async`, `$sync` operator words (`~>`, `<->`) | source operators; `$await` and `$spawn` are used |
| `$is_inst`, `$downcast`, `$obj_new` | Vetra type identity and construction protocol; Java type tests and allocation go through class records and `frt_java_new` |
| `$stack_alloc` | a container word, not a frame slot |

## 5. Proposed operation words (Java sub-range)

**JP-W1.** Proposed sub-domain `0x0104` of classifier `0x20` (`0x01` page for polyglot languages, `0x04` = `lang_id` of Java), payload `0x0104_nnnn`. No word with classifier `0x20` and a payload `0x0104xxxx` exists in `words.vcf`, `operational-bytecodes.vcf` or the workbook; the registry uses sub-domains `0x0000` to `0x0003` only.

| Proposed identity word | Name | VBF operation it frames |
| :--- | :--- | :--- |
| `0x20_000000_01040000` | `jw.load` | `load`, `load.n` |
| `0x20_000000_01040001` | `jw.store` | `store`, `store.n`, `store.i` |
| `0x20_000000_01040002` | `jw.atomic.load` | `atomic.load` (`ORD`) |
| `0x20_000000_01040003` | `jw.atomic.store` | `atomic.store` (`ORD`) |
| `0x20_000000_01040004` | `jw.cmpxchg` | `cmpxchg` (`ORD`) |
| `0x20_000000_01040005` | `jw.xchg` | `xchg` (`ORD`) |
| `0x20_000000_01040006` | `jw.rmw` | `rmw.*` (the operation is the first operand: the registry identity word of the operation) |
| `0x20_000000_01040007` | `jw.gep.field` | `gep.field`, `gep.field.p` |
| `0x20_000000_01040008` | `jw.gep.elem` | `gep.elem`, `gep.elem.p*` |
| `0x20_000000_01040009` | `jw.ptrcast` | `ptrcast` |
| `0x20_000000_0104000A` | `jw.alloca` | `alloca` |
| `0x20_000000_01040010` | `jw.sdiv.trunc` | `sdiv` (truncating) |
| `0x20_000000_01040011` | `jw.srem.trunc` | `srem` |
| `0x20_000000_01040012` | `jw.ashr.def` | `ashr.def` |
| `0x20_000000_01040013` | `jw.frem.fmod` | `frem` |
| `0x20_000000_01040014` | `jw.trunc` | `trunc` |
| `0x20_000000_01040015` | `jw.fptosi.sat` | `fptosi.sat` |
| `0x20_000000_01040020` | `jw.brif` | `brif` |
| `0x20_000000_01040021` | `jw.brcmp` | `brcmp.*` (predicate word as first operand) |
| `0x20_000000_01040022` | `jw.invoke` | `invoke`, `invoke.ind` |
| `0x20_000000_01040023` | `jw.resume` | `resume` |
| `0x20_000000_01040030` | `jw.frt.enter` | `frt.enter` (VBF `FE 1F0`) |
| `0x20_000000_01040031` | `jw.frt.leave` | `frt.leave` (`FE 1F1`) |
| `0x20_000000_01040032` | `jw.frt.poll` | `frt.poll` (`FE 1F4`) |
| `0x20_000000_01040033` | `jw.exc.class` | `exc.class` (`FE 1F3`) |
| `0x20_000000_01040034` | `jw.pay_run` | `pay.run` (VBF `FE 1F2`), only in `vm_bridge` mode |

Sibling sets read on 2026-12-03 propose, for the same missing operations: JavaScript and TypeScript sub-domains `0x0107` and `0x0108` with the payload mirroring the VBF opcode number; Python sub-domain `0x0C00`; C and C++ both a `0x20` sub-domain `0x0101`/`0x0102` and ranges under the dynamic classifier `0xE0`. None of them uses `0x0104`. This folder does not use `0xE0` (it is bound dynamically). Recommendation: one shared static sub-domain whose payload mirrors the VBF opcode number.

These operations are **not specific to Java**. They are proposed inside the Java sub-range only so that parallel language documents cannot collide; the owner is asked to merge them with the corresponding proposals of the other language folders into one shared range before any allocation (OQ-J20).

## 6. Instruction words and operand words

**JP-W2.** The sources define the word frame, the `CONT` bit, the scope delimiters and the payload range of identifiers (`0x00000001` to `0xFFFFFFFD`); they define **no word for a variable, block or constant operand**. Proposal:

| Rule | Statement |
| :--- | :--- |
| instruction | one head word (an operation identity word with its occurrence header) followed by the operand words its template fixes, in the order `type(s), destination, sources, blocks` |
| type operand | a `0x21` word for primitives and `void`; a `0x84` word (`SEC` = 1 `TYPS`) for class, array and layout types |
| value operand | a `0x20` word whose payload is the SSA value number plus 1 |
| block operand | a `0x20` word whose payload is the block index plus 1 |
| constant operand | a `0x20` word whose payload is the `CNST` row plus 1; **immediates are never written raw**, so a payload can never collide with `0xFFFFFFFE` or `0xFFFFFFFF` |
| field operand | a `0x20` word whose payload is the field index plus 1 |
| count operand | a raw `0x20` payload (case counts) |
| entity operand | a `0x84` word; an import is a `0x83` word |
| predicate operand | the identity payload of the comparison word |
| arity | fixed by the template and, for calls, by the signature of the callee type. `CONT` on `0x20` and `0x21` words must agree with the template; `0x83` and `0x84` words have no `CONT` bit |
| block parameters | derived, as in compact VBF; branches carry no argument words |
| position | an operand word is recognised only by its position in a template; a scanner without the templates cannot skip it |

The sibling sets propose different operand words (the operand word repeats the lead classifier and header and carries the raw value, so 0 is a value number). This folder keeps the offset by 1 so that no operand payload leaves the allocatable range of VBF 5 Section 11, and types operands by classifier. One framing must be chosen for all translators (OQ-J20).

| Template | Operand words |
| :--- | :--- |
| `const` | type, dst, constant |
| `zero` | type, dst |
| unary, binary, `select` | type, dst, sources |
| comparison | operand type, dst, a, b |
| conversion | destination type, source type, dst, a |
| `addr` | dst, entity |
| `ptrcast` | dst, pointee type, a |
| `gep.field` | dst, struct type, base, field |
| `gep.elem` | dst, element type, base, index |
| `load`, `atomic.load` | type, dst, address |
| `store`, `atomic.store` | type, address, value |
| `cmpxchg` | type, dst old, dst success, address, expected, new |
| `call` | result type, dst (absent for `void`), callee, arguments |
| `invoke` | result type, dst (absent for `void`), callee, arguments, normal block, unwind block |
| `resume` | value |
| `br` | block |
| `brif` | condition, true block, false block |
| `brcmp` | predicate, type, a, b, true block, false block |
| `switch` | scrutinee, count `n`, default block, then `n` pairs of constant and block |
| `ret` | value, or no operand |
| `unreachable`, `frt.poll`, `fence` | none |
| `frt.enter` | constant (unit uid) |
| `exc.class` | dst, exception value |
| `label` | block |

## 7. Functions, classes and scopes

A function in a word run is its `0x84` owner word, `$start`, its blocks (each opened by `label`) and `$end`. A class is its `0x84` class word, `$start`, the words of its layout, class record and methods, and `$end`.

```text
0x84_381000_00100001            owner: Java function, entity uid 1, module slot 1
0x20_000001_FFFFFFFE            $start  (header [kind:2 | scope_idx:22]: kind 0, scope 1)
  ... labelled blocks ...
0x20_000001_FFFFFFFF            $end    (same kind and scope)
```

The sources use `$start` and `$end` for loops, conditionals and `0x84` containers but give **no values for `kind`**. Default: `0` container, `1` loop, `2` conditional, `3` reserved. The Java lowering emits container scopes only: its control flow is a graph of labelled blocks (irreducible graphs are legal in class files), so no loop or conditional scope is written.

## 8. Entity, import, package, translation, `$vmem` and error words

| Item | Example word | Decoding |
| :--- | :--- | :--- |
| Java class (layout) uid 1 | `0x84_281010_00100001` | `KIND` 2, `SEC` `TYPS` |
| Java struct layout uid 2 (array) | `0x84_181010_00100002` | `KIND` 1 |
| local method uid 1 | `0x84_381000_00100001` | `KIND` 3, `SEC` `ENTY` |
| exported method uid 1 | `0x84_3A1000_00100001` | `VIS` exported |
| data global (class record, statics) uid 3 | `0x84_B81000_00100003` | `KIND` 11 |
| foreign block 1 | `0x84_D810B0_00100001` | `KIND` 13, `SEC` `RFBL` |
| runtime import, `FRIT` row 0 | `0x83_CA1318_80000000` | bit 31 set: dense row index |
| vendored archive, package slot 1 | `0x82_921021_00010000` | `[pkg_slot:15 \| version index:16]` |
| language block, source input | `0x04_031000_00010001` | `[block:16 \| unit:16]` |
| language block, class input | `0x04_001000_00010001` | |
| language block, DCVBF output from source | `0x04_131000_00010001` | |
| arena extent 1: allocate | `0x02_002000_00100001` | `[tenant:12 \| extent:20]`, host owned |
| arena extent 1: pin (SYNC-GATE) | `0x02_052800_00100001` | policy `pinned` |
| arena extent 1: unpin | `0x02_072000_00100001` | |
| arena extent 1: free | `0x02_022000_00100001` | |
| diagnostic `E1-1018` | `0x00_000001_000003FA` | namespace 1 (`E1-`), local 1018 |
| proposed `E1-1060` to `E1-1079` | `0x00_000001_00000424` to `0x00_000001_00000437` | file 15 |

Module slot 1 is used in examples; the slot is assigned per unit by the canonical traversal. Entity uids follow VBF 4 Section 7.

## 9. DCVBF records and source maps as words

Each DCVBF record is announced by one `0x81` word whose payload has bit 31 set and the dense row index in bits 30..0; the record bytes are those of [`../../../dcvbf/24-foreign-recovery-records.md`](../../../dcvbf/24-foreign-recovery-records.md), carried in the section (bulk runs as UVCF segments). `0x81` words are strippable and never enter `core_hash`.

| Record | Row 0 word | Header | Status of the section code |
| :--- | :--- | :--- | :--- |
| `RFBL` foreign block | `0x81_AFA07B_80000000` | foreign trivia, detached, tier 2, `SEC` 7, segment `S11` | existing |
| `RFMP` span map (**source map**) | `0x81_AF6080_80000000` | tier 1, `SEC` 8 | **proposed JP-W3** |
| `RFRC` foreign constructs | `0x81_AFA09D_80000000` | tier 2, `SEC` 9, segment `S13` | **proposed JP-W3** |
| `RFNM` foreign names | `0x81_AF60A9_80000000` | tier 1, `SEC` 10, segment `S9` | **proposed JP-W3** |
| `RTRV` line comment | `0x81_01A004_80000000` | tier 2, `SEC` `RTRV` | existing |
| `RTRV` documentation comment, Markdown | `0x81_21A104_80000000` | | existing |

**JP-W3**: values 8, 9 and 10 of the `0x81` section field (its range 8 to 15 is marked extension) for `RFMP`, `RFRC` and `RFNM`. The field is shared by all languages; the C and C++, JavaScript and Python sets propose the same three values, and the record words above use the same headers as theirs. (`0x83` already has a section code 6 for `RFNM` rows that name imports; it is used for runtime imports only.)

Plain source maps (`DBGL`, `SRCH`) stay section payloads: they are keyed by function uid, block and instruction ordinal. An instruction ordinal counts **head words** within a block; operand words are not counted, so the ordinals of the word run and of the compact `FLOW` bytes are equal.

## 10. Word run, compact bytes and hashes

[`../../../vbf/5-function-bodies-ssa-and-control-flow.md`](../../../vbf/5-function-bodies-ssa-and-control-flow.md) Section 11 places the word stream **alongside** the compact byte encoding of `FLOW`, and no VBF section kind holds a word run. Default: the lowering first builds the word run (its normative output in this folder), the writer encodes the same instructions into `FLOW`, and a differential check decodes `FLOW` back into words and requires equality. `core_hash` is computed over the container sections as VBF defines; the word run is a transport form inside UVCF. Whether the word run should instead be the stored form is OQ-J21.

## 11. Where documents, registry and workbook disagree or are silent

| Id | Finding | Default here |
| :--- | :--- | :--- |
| WD-1 | `vbf/6` Section 17 defines `0x25` as a keyword registry and `0x26–0x7F` as 90 free slots; `operational-bytecodes.vcf`, the workbook, `vbf/3` and `vbf/9` mark `0x25–0x7F` (91 slots) reserved and not to be emitted | never emit `0x25` |
| WD-2 | the registry file lists 108 dunders, the workbook 70 (noted in the `.vcf` header) | not relevant: no `0x03` word is emitted |
| WD-3 | `$start`/`$end` use a `0x20` header `[kind:2 \| scope_idx:22]`, which is not the generic header layout; they are not rows of `words.vcf`; `kind` values are undefined | Section 7 |
| WD-4 | no document defines operand words | JP-W2 |
| WD-5 | the registry is a table of source constructs; several VBF operations of `vbf/6` (load, store, address computation, atomics, conditional branch, invoke, resume, foreign runtime operations) have no word, and several similar words differ in meaning | Sections 4.1 and 5 |
| WD-6 | the `0x81` section field has a code for `RFBL` only among the foreign records | JP-W3 |
| WD-7 | `dcvbf/24` and `dcvbf/25` say the foreign records map to classifiers `0x04`, `0x81`, `0x83`, `0x84` and `0x85–0xFF` without assigning which record uses which | Sections 8 and 9 |
| WD-8 | registry words and workbook examples carry a zero header (`CANON` = 0, raw), while canonical emission requires `CANON` = 1 | identity ignores the header; emitted words set `CANON` |
| WD-9 | `operational-bytecodes.vcf` declares VBF and DCVBF version 2.2, while the polyglot sections and operations are revisions 2.4 and 2.5 | follow the VBF documents |
| WD-10 | `PolyglotError` offsets are said to encode in the `0x00` band, but the members are claimed in documents only, not in `err.vrg` | words of Section 8 are the encoding to use once registered |

## 12. Verification of this file

The identity words of Sections 4 and 5 and the example words of this folder were generated by a script that loads `words.vcf`, asserts that each reused word has the stated registry name, and asserts that each proposed word is absent. The implementation must carry the same two checks as tests (file 16).
