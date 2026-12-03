# VBF EMISSION, SOURCE MAPS AND DCVBF RECOVERY

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md). Containers: [`../../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md), [`../../../dcvbf/24-foreign-recovery-records.md`](../../../dcvbf/24-foreign-recovery-records.md).
- **NOTE**: every record is produced as 64-bit words (D-PY-13). The section names below say which VBF or DCVBF section the same record occupies in bytes. Sections of VBF 2.4 and DCVBF 2.5 are themselves pending convention.

## 1. Module layout

| Content | Section | Word form |
| :--- | :--- | :--- |
| profile, entry | `META` | bulk (UVCF) |
| imports | `IMPI` | one `0x83` word per used import |
| types | `TYPS` | bulk; dtype operands use `0x21` words |
| constants, strings, tables | `CNST`, `DATA` | bulk; fixed constants may appear as `0x24` operands |
| entities, exports | `ENTY`, `EXPT` | one `0x84` word per lowered function, class, generator |
| function bodies | `FLOW` | `0x04` unit word, `0x84` word, `$start`, instruction records, `$end` |
| state machine graphs | `GRPH` | bulk, only as doc 7 Section 1.1 says |
| generic instances | `INST` | bulk |
| polyglot manifest | `PGLM` (17) | bulk, summarised by the `0x04` words |
| foreign types | `FTYP` (18) | bulk |
| runtime imports | `FRIT` (19) | `0x83` word per row plus bulk row bytes |
| payloads | `FPAY` (20) | `0x82` word per distribution, bulk bytes |
| hints | `EMHT` (45) | bulk, optional |

Required features: `POLY` (18) always; `EH` (2) when any unwind edge exists; `ASYNC` (3) for coroutines, spawn, await, `print`; `WIDEINT` (0) for `int1k`; `FLOATX` never; `ATOMIC` (9) for shared globals; `VECTOR` (10) for `complex`; `VMEM` (4) only for non-default tiers; `GRAPH` (13) with `GRPH`; `DCV` (12) for DCVBF.

## 2. PGLM

| Field | Value |
| :--- | :--- |
| language row | `lang_id` 12; dialect 312, 313, 314 (315 proposed); pins roles 0 front end, 2 runtime, 5 standard library; `tool_id` 9 |
| flags | `HAS_RUNTIME` when `FRIT` rows exist; `HAS_PAYLOAD` with `FPAY`; `PIVOT_DIRECT_FORBIDDEN` for any payload |
| block rows | one per fused block or lowered module: kind (`decl`, `body`, `expr`, `host`), mode (0 `native_transpile` or 3 `vm_bridge`), level 1 to 3, isolation (0 in domain for L1/L2; 2 VM runtime or 3 process for payloads), flags `HAS_EXPORT`, `HAS_IMPORT`, `INIT_PHASE`, `ASYNC`, `first_uid`, `nent`, `text_sha256` of the LF-normalised block text |

Entities of one block are contiguous in uid order: init function, then functions, methods, instances and lifted functions in canonical traversal order.

## 3. Type rows (FTYP)

| Python type | `fkind` | Marshal | VBF type |
| :--- | :--- | :-: | :--- |
| `int64`, `int32`, `float`, `bool` | 1 `fscalar` | C (`bool`: Z) | scalar |
| big integer | 1 `fscalar` repr 6 | H | pointer |
| dataclass, `NamedTuple`, `TypedDict` | 2 `fstruct` | C | struct |
| class | 3 `fclass` (base, slots, destructor, gc flag) | H | pointer |
| enum | 4 `fenum` | C | integer |
| closed union | 5 `funion` | C | struct with tag |
| `Slice`, `bytes` view | 6 `fslice` | V | `(ptr,len)` |
| `str`, `bytes` | 7 `fstr` (utf-8; bytes) | V or C | `(ptr,len)` |
| `Optional[T]` | 8 `foption` | as `T` | niche or tag |
| boundary result | 9 `fresult` | C | tagged |
| callable | 10 `fclosure` | H | `{fn, env}` |
| protocol object | 11 `fdyn` | H | `{data, vtable}` |
| interpreter object | 12 `fhandle` | H | pointer |
| array | 13 `farray_f` | Z (DLPack) | descriptor |
| `complex` | 14 `fcomplex` | C | vector |
| `list`, `dict`, `set`, `tuple`, `deque` | 15 `fcollection` 0 to 4 | C | handle |

The Python rule for marshaling is TE 26.12.5. `frozendict` has no collection code: it is marshalled as a map with an immutability flag (proposal P-PY-10).

## 4. Function records

| Rule | Statement |
| :--- | :--- |
| names | none in plain VBF; entity order fixes identity |
| signature | static types; receiver first; `*args`/`**kwargs` as explicit parameters |
| blocks | reverse post order, block parameters pruned, no block headers |
| raise paths | local blocks; unwind edges by `invoke` |
| exceptions | runtime `frt_py_raise` family (+) constructs and throws; `exc.class` (`0x20_02E040_010C01F3`) reads the class id |
| foreign domain | `frt.enter u` / `frt.leave u` balanced on all paths (check V19.20) |
| forbidden | reflection operations (V19.32), runtime lookup by name |
| canonical form | all vbf/9 rules; compact opcodes and immediates mandatory |

## 5. Runtime imports (FRIT, namespace `0x4652540C`)

Each import entity is `IMP_NATIVE` of namespace `0x4652540C`; the ordinal is `rt_id`. TE 26.12.4 lists names but no numbers, so the numbering is **P-PY-09** (table order):

| `rt_id` | Name | Class | First `0x83` word if it is `FRIT` row r |
| --: | :--- | :-: | :--- |
| 0 | `frt_py_int_pow` | COMPUTE | `0x83_CA3318_80000000 + r` |
| 1 | `frt_py_round` | COMPUTE | same form |
| 2 | `frt_py_divmod` | COMPUTE | |
| 3 | `frt_py_str_index` | COMPUTE | |
| 4 | `frt_py_list_grow` | COMPUTE | |
| 5 | `frt_py_dict_op` | COMPUTE | |
| 6 | `frt_py_sort_stable` | COMPUTE | |
| 7 | `frt_py_repr_float` | COMPUTE | |
| 8 | `frt_py_print_write` | ASYNC | |
| 9 | `frt_py_wrap_signed` | COMPUTE (reverse emitter only) | |
| 10 | `frt_py_trunc_div` | COMPUTE (reverse emitter only) | |
| 11 | `frt_py_gil_gate` | SYNC-GATE | |
| 12 | `frt_py_payload_enter` | ASYNC | |
| 13, 14 | `frt_py_handle_retain`, `frt_py_handle_release` | COMPUTE | |

The `0x83` word is classifier, header of doc 18 Section 3.3 and the dense row; the execution class is in the `FRIT` row and in the header of the `call` word.

## 6. New runtime names introduced by this set (proposed, P-PY-11)

| `rt_id` | Name | Class | Use |
| --: | :--- | :-: | :--- |
| 15 | `frt_py_int_truediv` | COMPUTE | correctly rounded `int / int` |
| 16 | `frt_py_int_to_float` | COMPUTE | wide integer conversion |
| 17 | `frt_py_int_parse` | COMPUTE | `int(str)` |
| 18 | `frt_py_int_powmod` | COMPUTE | three argument `pow` (until then TE `int_pow` row does not state it in lowering) |
| 19 | `frt_py_float_pow` | COMPUTE | `float` power rules |
| 20 | `frt_py_cmp_int_float` | COMPUTE | exact mixed comparison |
| 21 | `frt_py_complex_div` | COMPUTE | |
| 22 to 27 | `frt_py_str_concat`, `_repeat`, `_cmp`, `_eq`, `_find`, `_slice` | COMPUTE | |
| 28 to 31 | `frt_py_list_new`, `_extend`, `_slice`, `_splice` | COMPUTE | |
| 32 to 34 | `frt_py_dict_new`, `frt_py_set_new`, `frt_py_set_op` | COMPUTE | |
| 35, 36 | `frt_py_eg_split`, `frt_py_eg_combine` | COMPUTE | `except*` |
| 37 to 39 | `frt_py_obj_new`, `frt_py_obj_store_ref`, `frt_py_gc_safepoint` | COMPUTE; safepoint SYNC-GATE | managed arena |
| 40 | `frt_py_literal_eval` | COMPUTE | data parser |
| 41 to 47 | `frt_py_raise`, `_exc_message`, `_exc_context`, `_traceback`, `_warn`, `_exit`, `_input` | COMPUTE; `_input` ASYNC | exceptions and streams |
| 64 to 95 | `frt_py_big_*` | COMPUTE | big integers |
| 96 to 127 | `frt_py_fmt_*` | COMPUTE | formatting per type |
| 128 to 143 | `frt_py_random_*` | COMPUTE | Mersenne Twister |
| 256 to 511 | `frt_py_tensor_*` | COMPUTE or ASYNC | array subset |

Members of the families get individual ordinals when each is specified; unused ordinals are refused (V19.17). `routine`, channel and file operations use the shared Vetra library imports, not `frt_py_*`.

## 7. Payloads (FPAY kind 2)

| Rule | Statement |
| :--- | :--- |
| content | `marshal` of one code object compiled by the pinned interpreter with `-I`, fixed `PYTHONHASHSEED`, no `.pyc` header, file name replaced by a neutral string (a path would be a name in the core) |
| row | kind 2, `lang_id` 12, target (version and ABI tag), tool pin, length, SHA-256 |
| limits | 1024 rows, 2^26 bytes each, 2^28 total |
| names | a marshalled code object **contains names**. Plain VBF "holds no names"; this tension is open (Q-PY-11). Default: payloads are allowed, marked, and `vbf` tooling reports that the module carries foreign names |
| run | `pay.run u L` only, by index |

## 8. Hints (EMHT)

| Tag | Use for Python |
| :-: | :--- |
| 1 loop shape | `for`/`while` and `else` |
| 2 branch shape | `match`, `if` chains |
| 3 error shape | `try`/`except`/`finally`, `with` |
| 4 name class | not used in plain VBF |
| 5 idiom | 1 list comprehension (further idioms proposed P-PY-12: set, dict comprehension, f-string) |
| 6 origin language | 12 |
| 7, 8 | inline, unroll: never required |

Hints are advisory and never change meaning; the header optional bit is set on their words.

## 9. Source maps

### 9.1 What is recorded

| Need | Record |
| :--- | :--- |
| which file and block | `RFBL`: language, form, file, byte range, line base, `text_sha256`, pin lines |
| instruction to source | `RFMP` per function: block row, function byte range, spans `(instruction index, start, length)`; the instruction index counts instruction records, not words |
| columns and carets | byte offsets; columns are computed from `RSRC` text; the reference reports UTF-8 byte offsets in `col_offset`, which are stored unchanged |
| generated code | instructions of generated members (dataclass methods, cleanup copies of `finally`) map to the span of the construct that caused them |
| duplication | all copies of a `finally` body map to the same span |
| inlining and fusion | the span of the original expression; the inlining chain is `DBGS`/`RRNG` material and optional |
| word offset | a reader finds the words of instruction `i` by walking continuation chains from `$start`; no word offsets are stored |

Without recovery data nothing relates the module to source.

### 9.2 Words

`RFMP` for one function with two spans:

```text
0x81_AF6080_80000000      reference: RFMP row 0, tier 1
0x20_43C054_010C2001      py.rec RFMP, continuation
0x20_43C054_00000001      function uid 1
0x20_43C054_00000000      block row 0
0x20_43C054_00000000      function start byte 0
0x20_43C054_00000041      function end byte 65
0x20_43C054_00000002      two spans
0x20_43C054_00000000      span 0: instruction 0
0x20_43C054_00000013      span 0: start offset 19
0x20_43C054_00000005      span 0: length 5
0x20_43C054_00000001      span 1: instruction 1
0x20_43C054_0000001D      span 1: start offset 29
0x20_42C054_00000008      span 1: length 8, last
```

## 10. Names (RFNM)

One row per entity or source-only name: role (function, type, field, parameter, local, global, enum constant, method, module), visibility, scope, written name and the mangled name (private name mangling, instance suffixes) as two `S9` strings. Word `0x81_AF60A9_8rrrrrrr` plus the `0x010C2002` record; imported symbols may use the `0x83` form (doc 18 Section 7.1).

## 11. Construct records (RFRC) and text segments

| Item | Code | Python use |
| :--- | :--- | :--- |
| 0x00 loop shape | `0x0C00` | `for`, `while`, `else`; form 5 comprehension |
| 0x01 branch shape | `0x0C01` | `match` |
| 0x02 error shape | `0x0C02` | `try`, `except*`, `finally` |
| 0x04 attribute list | `0x0C04` | decorators |
| 0x05 generic origin | `0x0C05` | PEP 695 instance |
| 0x06 import origin | `0x0C06` | `import`, `lazy`, aliases |
| 0x07 original type | `0x0C07` | annotation text |
| 0x08 visibility | `0x0C08` | `_` and `__` conventions, `__all__` |
| 0x09 capture list | `0x0C09` | closures |
| 0x0C async shape | `0x0C0C` | generator, coroutine, async generator |
| 0x0D numeric semantics | `0x0C0D` | `1` trap (checked) for `int`; `4` float strict |
| 0x20 decorator list | `0x0C20` | |
| 0x21 comprehension form | `0x0C21` | |
| 0x22 string prefix and quote form | `0x0C22` | including t-strings |
| 0x23 docstring | `0x0C23` | |
| 0x24 parameter kinds and default texts | `0x0C24` | proposed P-PY-13 |
| 0x25 class header (bases, keywords, metaclass) | `0x0C25` | proposed |
| 0x26 f-string and t-string field layout | `0x0C26` | proposed |
| 0x27 type parameter list | `0x0C27` | proposed |
| 0x28 pattern form | `0x0C28` | proposed |

Text segments: `S9` names, `S10` tool lines, `S11` block texts, `S12` headers, tags and names, `S13` construct texts.

## 12. Comments, layout and fidelity

| Fidelity | Content | Check |
| :-: | :--- | :--- |
| 0 semantic | spans, names, construct records | recompiling the recovered source with the pinned provider gives the same `core_hash` |
| 1 canonical | plus normalised text | formatter identity |
| 2 byte identical | plus `RSRC` layout, `S11` block text | recovered bytes equal the original |

For Python, fidelity 1 uses the standard `ast.unparse` form of the pinned provider only as a **comparison aid**: it loses comments, so fidelity 1 and 2 both keep the block text. Recovery never regenerates Python from VBF; generating Python from VBF is the reverse direction (TE 25, 26.12.6).

Comments are `RTRV` trivia (`0x81_01A004_8rrrrrrr`), docstring copies `0x81_65A04D_8rrrrrrr`. A docstring that the program can read at run time (`__doc__`) is **also** core data in `DATA`, and removing recovery data does not remove it.

## 13. Stripping and sealing

`strip-recovery` drops all `0x81` words, the `py.rec` records and sections 48 to 71; `core_hash` is unchanged. Seals, keys and audit follow the DCVBF documents without change.
