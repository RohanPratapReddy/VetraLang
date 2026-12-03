# 14. VBF emission, 64-bit words and DCVBF recovery

## 14.1 Word format

```text
 63        56 55                        32 31                                    0
 ┌───────────┬────────────────────────────┬───────────────────────────────────────┐
 │ classifier│ header, 24 bits            │ index or payload, 32 bits             │
 └───────────┴────────────────────────────┴───────────────────────────────────────┘
 written 0xCC_HHHHHH_PPPPPPPP
```

Upper 32 bits: classifier and header. Lower 32 bits: payload or index. Payloads `0xFFFFFFFE` (`$start`) and `0xFFFFFFFF` (`$end`) are reserved.

This set follows the framing, header fields, operand templates and record shapes of the C and C++ set ([`../c-and-cpp-lowering/9-vbf-and-dcvbf-emission-and-source-maps.md`](../c-and-cpp-lowering/9-vbf-and-dcvbf-emission-and-source-maps.md) Sections 9.1 to 9.6 and 9.8) so that a later shared scheme renumbers both by replacing one half word. The disagreements between documents recorded there (D1 to D12) apply here unchanged. The byte form is what current tools read; the word form is derived from the same functions by the deterministic transcoding of that Section 9.8.

One further disagreement, also recorded as RSX-07 in the Rust set: `lower_foreign_0x04_word` in `vetra/vdk/tools/vetrac/translational/core.vtra` places the language at word bit 44, the header table at bits 47:42. This set follows the table.

## 14.2 Classifiers

| Classifier | Use here |
| :-: | :--- |
| `0x00` | error words |
| `0x03` | sealed payload kernel words (L3) |
| `0x04` | translation unit and block words |
| `0x20` | operations, operands and delimiters: registry words plus the **pending** sub-domain `0x0120` |
| `0x21` | dtype words |
| `0x81` | recovery index words |
| `0x83` | imports (`IMPI`, `FRIT`) |
| `0x84` | functions, globals, aggregate and function types |

No other classifier is emitted.

## 14.3 Header values

Generic `0x20` header (bits 55:32): `FMT` 55:54, `EXEC` 53:52, `COMP` 51:50, `CANON` 49, `CONT` 48, `VMEM` 47:45, `SECRET` 44, `ORD` 43:41, `OPT` 40, `REV` 39:36, `TIER` 35:34, `VIS` 33:32. A head with operands has header `0x030000`, the last operand word `0x020000`; raw operand words repeat the header of their head. `ORD` holds the order byte of atomics and fences (the success order of `cmpxchg`); `EXEC` is `10` for fences.

`LANG` is 33 (proposed) in `0x04`, `0x83` and `0x84` headers. `ARCH` is 1, 2 or 3 (chapter 3). `SECRET` is always 0.

| Word | Value (UNVERIFIED) | Fields |
| :--- | :--- | :--- |
| unit, x86-64, provider `llvm_dis` | `0x04_038410_00340000` | `FID` 11, `LANG` 33, `ARCH` 1; payload tool 52, unit 0 |
| local function entity, internal, uid 1, slot 1 | `0x84_388408_00100001` | `KIND` 3, `COMP` 10, `VIS` 00, `LANG` 33 |
| local function entity, exported, uid 0 | `0x84_3A8408_00100000` | `VIS` 10 |
| function type row 4 | `0x84_388410_80000004` | `SEC` 1 `TYPS` |
| error `E1-2700` | `0x00_000001_00000A8C` | namespace 1, local 2700 |

Dtype words (registry classifier `0x21`): `i1` `0x21_000000_30000000`; signed `i8`, `i16`, `i32`, `i64`, `i128` `0x21_000000_40000800`, `..40001000`, `..40002000`, `..40004000`, `..40008000`; unsigned forms `0x21_000000_5000....`; other widths `0x40000000 | N<<8` or `0x50000000 | N<<8`; `half`, `bfloat`, `float`, `double`, `x86_fp80`, `fp128` `..60001000`, `..60001001`, `..60002000`, `..60004000`, `..60005000`, `..60008000`. LLVM integers have no signedness: an operation that depends on it takes the unsigned form for the unsigned meaning, every other use takes the signed form.

## 14.4 Operation words

### 14.4.1 Registry words reused

All payloads are under classifier `0x20`; each registry head that depends on width or signedness takes the dtype word as its first operand.

| VBF operation | Payload | Registry name |
| :--- | :--- | :--- |
| `add.wrap`, `sub.wrap`, `mul.wrap` | `0x00000074`, `75`, `76` | `$add_wrap`, `$sub_wrap`, `$mul_wrap` |
| `add.sat.*`, `sub.sat.*` | `0x00000077`, `78` | `$add_sat`, `$sub_sat` |
| `neg.wrap` | `0x0000000F` | `$ainv` |
| `udiv`, `sdiv`; `urem`, `srem` | `0x00000004`; `0x00000005` | `$divint`, `$mod` |
| `fma`, `fsqrt`, `fabs` | `0x00000013`, `1E`, `11` | `$fma`, `$sqrt`, `$abs` |
| `popcnt`, `clz`, `ctz`, `bswap`, `bitrev` | `0x00000090`, `91`, `92`, `94`, `95` | same names |
| `rotl`, `rotr` | `0x0000008C`, `8D` | `$rol`, `$ror` |
| `bitcast` | `0x00000122` | `$bitcast` |
| `layout.size`, `layout.align`, `layout.offset`, `zero` | `0x00000123`, `124`, `125`, `128` | `$sizeof`, `$alignof`, `$offsetof`, `$zeroed` |
| `unreachable`, `trap` | `0x00000134`, `13B` | `$unreachable`, `$trap_op` |
| `and`, `or`, `xor`, `not` | `0x00010002`, `03`, `01`, `00` | `$band`, `$bor`, `$bxor`, `$bnot` |
| `shl.def`; `lshr.def`, `ashr.def` | `0x00010004`; `0x00010005` | `$blsft`; `$brlsft` |
| `icmp` eq, ne, lt, gt, le, ge | `0x00010013`, `10`, `11`, `12`, `14`, `15` | `$eq`, `$neq`, `$lt`, `$gt`, `$lte`, `$gte` |
| `select` | `0x00010040` | `$cmov` |
| `br`, `brif`, `switch`, `ret` | `0x00010049`, `42`, `26`, `4D` | `$jmp`, `$jnz`, `$switch`, `$ret` |
| `call` | `0x0001009B` | `$call` |
| `fence` | `0x0001005C` | `$fence` |

Words deliberately **not** reused: `$cast_int` and `$cast_uint` are checked (trapping) casts, while LLVM float to integer conversion needs the saturating operations; `$add_chk` and relatives trap; `$assume` states undefined behaviour on violation; floating arithmetic uses mirrored heads so that the `f` byte survives.

### 14.4.2 Pending operation words (LLV-P10 to P12)

Every other VBF operation is mirrored: head payload `0x0120oooo`, where `oooo` is the existing VBF opcode (`0x0000` to `0x01F4`). No new operation numbering is introduced.

| Operations | Payloads |
| :--- | :--- |
| terminators without registry word (`ret.void`, `ret.i`, `invoke`, `invoke.ind`, `call.ind`, `tailcall*`, `resume`) | `0x0120000B`, `0C`, `06`, `07`, `0x012000C1`, `0x01200005`, `0A`, `08` |
| constants and addresses | `0x01200010` to `0x0120001C` |
| carry, wide and high multiply | `0x01200034` to `3B` |
| `fcmp`, floating operations, conversions, `ptrcast` | `0x01200062`, `68` to `71`, `78` to `83`, `BF` |
| memory, addresses, aggregates | `0x01200088` to `97`, `AA` to `AF`, `BA` to `BE` |
| atomics and fences other than `fence` | `0x01200098` to `A5`, `A7` to `A9` |
| vectors | `0x012000B0` to `B9`, `0x01200100` to `57` |
| immediate and fused forms | `0x012000C3` to `CF`, `E8` to `FB` |
| prefetch | `0x012000D5` |
| `frt.enter`, `frt.leave`, `pay.run`, `exc.class`, `frt.poll` | `0x012001F0` to `F4` |

| Record or extension | Payloads | Id |
| :--- | :--- | :--- |
| section head of section kind `kkk` | `0x01203kkk` | LLV-P11 |
| type row head, `TYPS` tag `tt` | `0x012031tt` | LLV-P12 |
| `RFBL`, `RFMP`, `RFNM`, `RFRC`, `DBGL` record heads | `0x01202000` to `0x01202004` | LLV-P13 |
| `va.start`, `va.arg`, `va.copy`, `va.end` (not yet used: variadic definitions are refused) | `0x01200200` to `0x01200203` | LLV-P24 |
| signal fence | `0x01200205` | LLV-P25 |

## 14.5 One shared scheme, and the collision check

**These are proposals awaiting one shared cross language scheme.** The mirrored operations are a property of VBF, not of LLVM; every sibling set proposes the same mirror in its own sub-domain. The owner should allocate one shared sub-domain, after which this set is renumbered by replacing the upper half of the payload.

| User of classifier `0x20` | Sub-domain | Source |
| :--- | :--- | :--- |
| registry | `0x0000` to `0x0004` (bypass words), `0x0005` (sync regions, [`vbf/36`](../../../vbf/36-sync-region-lowering.md)) | `registry/words.vcf`, 5359 rows in the working tree, 1428 of them under `0x20`; the file carried uncommitted changes of other work, and sibling sets written earlier quote 5193 rows |
| C, C++ | `0x0101`, `0x0102` | sibling folder |
| Java, Rust | `0x0104`, `0x0105` | sibling folders |
| Go, JavaScript, TypeScript | `0x0106` to `0x0108` | sibling folders |
| Python, Ruby and others named in the sibling sets | `0x0109` to `0x010F`, `0x0C00` | sibling folders |
| **this set** | **`0x0120`** | |

Check performed 2026-12-03, read only: no `0x20` word with payload `0x012xxxxx` in `registry/words.vcf`, in `operational-bytecodes.vcf` or in the version 14 workbook (streamed cell by cell; its cells reading `0x0120` are opcode offsets inside sub-domain `0x0000`, such as `$cast_str`, or opcode block labels); no such sub-domain in any document under `docs/platform/` (including the Rust set, commit `448ecb37`). The numbers `0x0120..0x012F` that appear in an `adv-math-calc` transform document are 16 bit interpreter opcodes, a different number space. The check MUST be repeated before allocation (LLV-T01).

## 14.6 Sections

| Section | Content |
| :--- | :--- |
| `META` | profile; `ptr_width` 64 and endian under `SPEC`; entry uid for executables |
| `IMPI` | translated dependencies and native namespaces |
| `TYPS`, `CNST`, `DATA` | chapters 3 and 4 |
| `ENTY`, `EXPT`, `FLOW` | one `FUNC` row per defined function, canonical uid order |
| `PGLM` | one language row (`lang_id` 33, `dialect` 21, pins of `llvm_as`, `llvm_opt`, `llvm_dis`), one block row per input module: mode `native_transpile`, level 1, 2 or 3, text hash |
| `FTYP` | rows only for boundary types and catchable classes |
| `FRIT` | the closed `frt_llvm_*` imports, namespace `0x46525421` (LLV-P14) |
| `FPAY` | only for an explicit L3 request |
| `DBGL`, `SRCH` | chapter 12 |

Feature bits: `SPEC` always, `VMEM` (tier 2 pointers), `POLY`; `EH`, `FLOATX`, `ATOMIC`, `VECTOR`, `SVEC` (not used in this phase), `WIDEINT` as needed; `DCV` for recovery.

`frt_llvm_*` groups: `eh_*` (class test support, begin, end, rethrow, allocate, throw), `fp_*` (rounding and elementary functions per float type), `misc_cycle_counter`. Ordinals are assigned only with the engine table.

## 14.7 DCVBF recovery

Written only in a recoverable build. Records are those of [`dcvbf/24`](../../../dcvbf/24-foreign-recovery-records.md).

| Record | Content |
| :--- | :--- |
| `RFBL` | one row per module, form 3, block text = the user's textual IR if the input was text (line ends normalised to LF), otherwise the text of the pinned `llvm-dis`; pin tool lines |
| `RFMP` | per function: byte span in the block text; per instruction: span of the source line it came from |
| `RFNM` | symbol names, local value and block names, struct type names; split coroutine functions point to their origin |
| `RFRC` | LLVM items, code `0x21nn` (LLV-P15), table below |

| Item | Content |
| :--- | :--- |
| `0x20` | dropped flags per instruction (`nsw`, `nuw`, `exact`, `disjoint`, `nneg`, `samesign`, `inbounds`, fast math) |
| `0x21` | attribute lists as text |
| `0x22` | metadata attachments as text |
| `0x23` | linkage, visibility, storage class, comdat, alias names, section |
| `0x24` | module facts: triple, data layout, module flags, `llvm.ident` |
| `0x25` | provider argument vectors and request flags |
| `0x26` | original calling convention and ABI attributes |
| `0x27` | debug type and variable text |
| `0x28` | SHA-256 of the original input bytes and their form |

Common items used: `0x07` original type, `0x08` visibility, `0x0B` exception specification, `0x0C` async shape (split coroutine), `0x0D` numeric semantics (wrap).

Index words follow the C and C++ set: `RFBL` `0x81_AFA07B_8iiiiiii`; `RFMP`, `RFNM`, `RFRC` with its **pending** section values (its CCL-P49).

## 14.8 Limits of recovery

| Limit | Reason |
| :--- | :--- |
| the original source language (C, Rust, ...) cannot be recovered | it was never in the input. Embedded source in debug metadata is text inside the IR, not a verified source |
| original **bitcode bytes** cannot be recovered | text segments cannot hold NUL bytes; the bitstream is binary. OBSERVED: reassembling the printed text does not reproduce the compiler's bitcode. Only the hash is kept |
| a module whose text exceeds 4 MiB cannot be recorded | `RFBL` block limit; splitting IR text into blocks would yield blocks that cannot be re-lowered alone. Recovery is refused (`ERR_LLVM_RECOVERY_LIMIT`) while translation without recovery succeeds (gap LLV-G07) |
| recompile check needs the pinned tools | presence rule |
| recovery from the core alone gives VBF, not LLVM IR | flags, metadata and target shapes are gone; no IR emitter is designed here |
| stripped modules recover nothing | by design |

Fidelity ([`dcvbf/4`](../../../dcvbf/4-round-trip-fidelity-levels.md)): textual input reaches byte identity of the recorded text (after line end normalisation); bitcode input reaches semantic equality only.
