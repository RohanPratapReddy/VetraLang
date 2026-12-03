# VBF EMISSION, DCVBF RECOVERY AND SOURCE MAPS

- **NOTE**: Status **DESIGN**. Section layouts: [`../../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md), [`../../../dcvbf/24-foreign-recovery-records.md`](../../../dcvbf/24-foreign-recovery-records.md). Word forms: [`19-unified-64-bit-words.md`](19-unified-64-bit-words.md). Only section kinds, feature bits, opcodes and record kinds that exist are used; everything else is a proposal.

## 1. Order of emission

1. Declarations of all reachable classes: layouts (`TYPS`), class records and statics (`ENTY`, `DATA` with relocations), literals (`DATA`).
2. Runtime imports (`IMPI`, `FRIT`).
3. Function bodies, one method at a time, as words, then as `FLOW` bytes.
4. Canonical uid assignment (VBF 4 Section 7): the writer builds the reference graph, numbers it, encodes. Virtual methods and other relocation-only targets carry `KEEP` (gap `JG-10`).
5. `PGLM`, `FTYP`, `FRIT`; exports (`EXPT`).
6. Optional debug sections, then DCVBF recovery.

## 2. Entities

| Java item | VBF entity | Word | Visibility |
| :--- | :--- | :--- | :--- |
| method, constructor, `<clinit>`, generated bridge or lambda body | `FUNC` | `0x84` `KIND` 3 | local, except exports |
| class or interface layout | `TYPS` struct, `NOMINAL` | `0x84` `KIND` 2 or 1 | - |
| class record, statics, tables, literal slots | `GLOBAL` / `DATA` | `0x84` `KIND` 11 | local |
| runtime support | `IMP_NATIVE` of namespace `0x46525404` | `0x83` | foreign |
| platform library code | ordinary local `FUNC` | `0x84` | local |
| native binding (L0) | `IMPI` foreign native | `0x83` | foreign |
| exports of blocks, C ABI exports | `EXPT` | `0x84` with `VIS` exported | exported |

Plain VBF holds **no names**. Java names appear only as program data where the program observes them (file 11 Section 4) and in DCVBF.

## 3. Polyglot sections

| Section | Java content |
| :--- | :--- |
| `PGLM` (17) | `version` 1; language row `lang_id` 4, `dialect` = feature release (21 to 27; proposed meaning of the field for Java), pins `javac` (role 0, `tool_id` 6) for source input and the runtime support (role 2); one block row per Java block, or per top-level class in whole-program mode: `kind`, `mode` 0 `native_transpile`, `level` 2, `isolation` 0, flags (`HAS_EXPORT`, `HAS_IMPORT`, `INIT_PHASE`), `first_uid`, `nent`, `text_sha256`, payload range |
| `FTYP` (18) | `fclass` (3) rows for every class used with `exc.class` or crossing a boundary (base, slots, destructor none, collector flag); `fstruct` (2) for records with `repr(C)` marshaling; `fstr` (7) encoding 1 `utf16le` for `String`; `fclosure` (10) for functional interface handles; `fhandle` (12) for opaque handles; `fcollection` (15) for primitive array views |
| `FRIT` (19) | one row per used runtime import: `rt_id`, `lang_id` 4, domain, execution class, capability, `abi` Vetra, signature |
| `FPAY` (20) | none in `native_transpile`; kind 6 (class bytes) only for `vm_bridge` |
| `EMHT` (45) | reverse emission hints, not used by lowering |

Required features: `POLY` (18), `EH`, `ATOMIC`, `VMEM`, `ASYNC` as used; the module revision is 2.4. Each language block also has one translational word (`0x04_031000_00010001` for source input of block 1) and each vendored archive one package word (`0x82_921021_00010000`).

## 4. Runtime-support imports

Existing in engine Section 26.4.4 (ordinals are the engine's closed `rt_id` table):

| Import | Class |
| :--- | :--- |
| `frt_java_new` | COMPUTE |
| `frt_java_gc_safepoint` | SYNC-GATE |
| `frt_java_handle_pin` | SYNC-GATE |
| `frt_java_handle_free` | COMPUTE |
| `frt_java_string_to_bytes` | COMPUTE |
| `frt_java_throw` | COMPUTE |
| `frt_java_monitor` | ASYNC |
| `frt_java_vm_call` | ASYNC |

Proposed (**JP-03**, no `rt_id` claimed): `root_push`, `root_pop`, `root_reset`, `gc_record_old`, `string_intern`, `identity_hash`, `monitor_wait`, `monitor_notify`, `class_wait`, `class_notify`, `thread_start_info`, `park`, `unpark`, `weak_new`, `weak_get`, `ref_enqueue_poll`, `heap_limit`, all prefixed `frt_java_`. Each call is `$call` with a `0x83` operand; the head word carries `EXEC` of the import class (`0x20_030000_0001009B`, `0x20_130000_0001009B`, `0x20_230000_0001009B`).

## 5. Canonical form

| Rule | Statement |
| :--- | :--- |
| block order and value numbering | VBF 5 rules; derived block parameters; no value or block order depends on the order of class files in an archive |
| compact forms | the mandatory compact and fused forms of VBF 6 Section 9.4 are applied by the writer (`load.n`, `gep.field.p`, `brcmp`, `.i` immediates); the word run names the base operation, and the writer's choice of compact byte form is canonical, so both are determined |
| struct and type order | post-order `TYPS`; Java layouts are `NOMINAL` |
| data | identical read-only blobs merged; relocations ascending |
| rows | `PGLM` blocks in source order (whole program: top-level class binary name order) |
| size limits | 4096 blocks and 4 MiB block text per module (gap `JG-11`) |

## 6. DCVBF recovery records

Written only when the unit builds with recovery; stripped without changing `core_hash`.

| Record | Java content | Word (row 0) |
| :--- | :--- | :--- |
| `RFBL` (68, tier 2) | per `PGLM` block: `lang_id` 4, form, file, `start`, `end`, `line_base`, `text_sha256`, pin tool lines (`javac` version and argument vector), flags | `0x81_AFA07B_80000000` |
| `RFMP` (69, tier 1) | per function and block: spans from line numbers (Section 7) | `0x81_AF6080_80000000` (section code proposed) |
| `RFNM` (70, tier 1) | per uid: simple spelling; mangled name `package.Class.method(descriptor)`; role; visibility; scope; flag "generated" for synthetic, bridge, lambda and library code | `0x81_AF60A9_80000000` (proposed) |
| `RFRC` (71, tier 2) | construct records (below); code `lang_id << 8 \| item`, so Java items are `0x04nn` | `0x81_AFA09D_80000000` (proposed) |
| `RTRV`, `RLIT` | comments and literal spellings, from source input only | `0x81_01A004_80000000` and `0x81_21A104_80000000` |

### 6.1 Construct records

| `RFRC` code | Item | Source in the class file |
| :--- | :--- | :--- |
| `0x0400` | loop shape | back edges (heuristic; from source when present) |
| `0x0401` | branch shape | `switch` forms |
| `0x0402` | error shape: try/catch, checked exception list | exception table |
| `0x0404` | attribute list | annotation attributes |
| `0x0405` | generic origin | `Signature` |
| `0x0408` | original visibility | access flags |
| `0x0409` | capture list | lambda sites |
| `0x040B` | exception specification | `Exceptions` |
| `0x040C` | async shape | not used (threads are library calls) |
| `0x040D` | numeric semantics: wrap, float strict | constant |
| `0x0420` to `0x0425` | annotation list; checked exception list; generic spelling and erasure; access modifiers; lambda form; try-with-resources | engine Section 23.4 (existing) |

**JP-02** proposes Java items `0x26` to `0x2D` (codes `0x0426` to `0x042D`): bytecode offset map; record components; `permits` list; module descriptor; nest membership; local variable table; enum constant order; class file version and flags. They are proposals under R15-POLY-04; an unknown item is kept opaque by readers.

### 6.2 Block text

| Input | `RFBL` block text |
| :--- | :--- |
| source (`decl`, `body`, `expr`, `host`) | the exact bytes of the block or file, LF normalized |
| class input only | **JP-04**: a canonical text listing of the class produced by the engine (declarations and instructions in constant-resolved form), NUL free; `flags` bit 0 zero; the recompile check re-assembles this listing instead of running `javac`. Until adopted, binary-only classes get **no** `RFBL` row of their own and recovery of a module containing them is refused when requested (`ERR_TRANSLATE_LOWERING_UNSUPPORTED`) |

One block per top-level class (nested classes inside it), so that `PGLM` and `RFBL` rows correspond.

### 6.3 Recovery fidelity

Semantic fidelity only: recompiling the recovered source with the pinned `javac` and lowering again must give the same semantic hashes. Byte identity of the source file is available through the layout records of source input; byte identity of an original class file is never claimed.

## 7. Source maps

| Map | Content | Source |
| :--- | :--- | :--- |
| bytecode offset to line | `LineNumberTable` | class file |
| line to VBF instruction | the lowering keeps, for every emitted head word, the bytecode offset it came from; instruction ordinals count head words per block | lowering state |
| `SRCH` | file hashes of the sources | build manifest |
| `DBGL` (32) | per function: block, instruction, file delta, line delta, column; Java has no columns in class files, so column is 0 for class input and the first non-blank column of the line for source input | lowering state |
| `DBGS` | local scopes: layout pending (`JG-14`) | - |
| `RFMP` | the same positions as byte spans inside the block text: `fn_start`, `fn_end`, then per instruction `inst_delta`, `start_delta`, `len`; a span is the whole line | line table |
| lambda and synthetic code | mapped to the lines `javac` gives them; code without a line maps to the method header | line table |
| library and generated helpers | no source rows | - |

Inlined or duplicated code (`finally` copies) keeps the original line. The bytecode offset map (`RFRC` item `0x26`, proposed) lets tools print `javap`-style positions.

## 8. Verification of the output

`vbf verify` checks 1 to 17, check 18 for DCVBF (`VR-20` to `VR-26`) and check 19 for polyglot content (`V19.01` to `V19.44`) must pass; the writer's round-trip (decode, re-encode, equal bytes) and the word/byte equality of file 19 Section 10 are part of every build.
