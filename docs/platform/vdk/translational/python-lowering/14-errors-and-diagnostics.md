# ERRORS AND DIAGNOSTICS

- **NOTE**: Status **DESIGN**; **nothing is registered**. Index: [`0-index.md`](0-index.md). Registry rules: [`../../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md) and TE Section 28.

## 1. Which enum

| Failure | Enum used |
| :--- | :--- |
| generic engine failures | `TranslateError`, `E9880` to `E9899` (TE 16.3) |
| provider, pins, blocks, marshaling, lowering, links, emission | `PolyglotError`, `E1-1000` to `E1-1039` in use (TE 28.4) |
| failures specific to Python lowering | **proposed** `PythonLoweringError`, sub-range `E1-2200` to `E1-2279` (P-PY-14) |
| VBF verification | `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) with check and rule |
| DCVBF | `DcvbfError` |

Existing codes are reused wherever their meaning fits: `ERR_TRANSLATE_FRONTEND_*`, `ERR_TRANSLATE_CAPABILITY_MISSING`, `ERR_TRANSLATE_LOWERING_UNSUPPORTED`, `ERR_TRANSLATE_LOWERING_FORBIDDEN`, `ERR_TRANSLATE_LOWERING_TOO_DYNAMIC`, `ERR_TRANSLATE_LOWERING_RUNTIME_IMPORT_UNKNOWN`, `ERR_TRN_UNREPRESENTABLE`, `ERR_TRN_HEADER_PARSE`, `ERR_TRN_DLPACK_MISMATCH`, `ERR_TRN_FOREIGN_CRASH`.

## 2. Proposed codes

Names carry the prefix `ERR_PYL_`. The range `E1-2200..E1-2279` was derived from `lang_id` 12 and checked on 2026-12-03 against the engine document and the sibling sets (their ranges lie at `E1-1040..E1-1079`, `E1-1600..E1-1699`, `E1-1700..E1-1759` and `E1-1800..E1-1859`). Codes `E1-2224` to `E1-2279` stay free.

| Code | Name | Area | Condition | Message | Error word |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `E1-2200` | `ERR_PYL_NODE_UNKNOWN` | front end | a syntax tree node outside the pinned grammar | python front end produced an unknown node `{node}`; update the engine or use an older provider | `0x00_000001_00000898` |
| `E1-2201` | `ERR_PYL_TYPE_UNRESOLVED` | typing | no single static type for a value that is used | no static type for `{name}`: defined as `{t1}` at {span1} and `{t2}` at {span2}; annotate it or use `$mode: vm_bridge` | `0x00_000001_00000899` |
| `E1-2202` | `ERR_PYL_ATTRIBUTE_UNKNOWN` | typing | attribute not in the closed shape | `{type}` has no declared attribute `{name}` | `0x00_000001_0000089A` |
| `E1-2203` | `ERR_PYL_CONSTANT_RANGE` | typing | literal outside the declared width | integer literal does not fit `{type}` | `0x00_000001_0000089B` |
| `E1-2204` | `ERR_PYL_CALL_BINDING` | binding | arguments cannot be bound statically | {cpython_message} | `0x00_000001_0000089C` |
| `E1-2205` | `ERR_PYL_GENERIC_DEPTH` | binding | instantiation depth above 32 | generic instantiation of `{name}` exceeds depth 32 | `0x00_000001_0000089D` |
| `E1-2206` | `ERR_PYL_CLASS_BODY_DYNAMIC` | classes | class body cannot be executed at translation time | class body of `{name}` needs run time execution: {construct} | `0x00_000001_0000089E` |
| `E1-2207` | `ERR_PYL_METACLASS_UNSUPPORTED` | classes | user metaclass or `type()` with three arguments | metaclass `{name}` cannot be applied at translation time; use `$mode: vm_bridge` | `0x00_000001_0000089F` |
| `E1-2208` | `ERR_PYL_DECORATOR_UNSUPPORTED` | classes | decorator outside the accepted shapes | decorator `{name}` is not statically typed | `0x00_000001_000008A0` |
| `E1-2209` | `ERR_PYL_IDENTITY_OF_VALUE` | semantics | `is` between value types | identity of `{type}` values depends on interning; use `==` | `0x00_000001_000008A1` |
| `E1-2210` | `ERR_PYL_IMPURE_HASH` | semantics | key type with effects in `__hash__` or `__eq__` | `{type}` cannot be a key: its hash or equality has effects | `0x00_000001_000008A2` |
| `E1-2211` | `ERR_PYL_DEPRECATED_OPERATION` | semantics | operation deprecated in the reference and not reproduced | `{op}` is deprecated; rewrite it | `0x00_000001_000008A3` |
| `E1-2212` | `ERR_PYL_SURROGATE` | strings | lone surrogate in a string | text with lone surrogates has no UTF-8 form | `0x00_000001_000008A4` |
| `E1-2213` | `ERR_PYL_FORMAT_SPEC` | strings | invalid constant format specification | {cpython_message} | `0x00_000001_000008A5` |
| `E1-2214` | `ERR_PYL_COROUTINE_NEVER_AWAITED` | async | coroutine object discarded | coroutine `{name}` is never awaited | `0x00_000001_000008A6` |
| `E1-2215` | `ERR_PYL_NONDETERMINISTIC_FINALIZATION` | memory | observable finaliser on a collected object | finalisation of `{type}` has no deterministic point; close it explicitly | `0x00_000001_000008A7` |
| `E1-2216` | `ERR_PYL_RECLAMATION_OBSERVED` | memory | program output depends on the moment of reclamation | this code observes when `{name}` is reclaimed | `0x00_000001_000008A8` |
| `E1-2217` | `ERR_PYL_MODULE_SHADOWS_STD` | imports | unit file shadows a standard module | module `{name}` shadows the standard library | `0x00_000001_000008A9` |
| `E1-2218` | `ERR_PYL_STD_UNMAPPED` | library | library symbol without a verified native mapping | `{symbol}` has no native lowering; use `$mode: vm_bridge` | `0x00_000001_000008AA` |
| `E1-2219` | `ERR_PYL_EXTENSION_NEEDS_GIL` | extensions | extension without free-threading support under `$gil: disable` | extension `{name}` requires the global lock | `0x00_000001_000008AB` |
| `E1-2220` | `ERR_PYL_ARRAYS_NOT_ENABLED` | extensions | array library imported natively without the opt-in | `{name}` needs `$arrays: tensor` or `$mode: vm_bridge` | `0x00_000001_000008AC` |
| `E1-2221` | `ERR_PYL_WORD_RANGE` | words | block, uid, slot or operand does not fit its word field | `{field}` value {value} does not fit the 64-bit word layout | `0x00_000001_000008AD` |
| `E1-2222` | `ERR_PYL_WORD_RESERVED` | words | a reserved payload would be written | reserved payload in operand position | `0x00_000001_000008AE` |
| `E1-2223` | `ERR_PYL_STREAM_INVALID` | front end | provider output fails revalidation | python front end output is inconsistent: {detail} | `0x00_000001_000008AF` |

## 3. Lints (warnings, no registry code)

| Name | Condition |
| :--- | :--- |
| `W_PYL_BIDI_LITERAL` | bidirectional control character inside a literal |
| `W_PYL_CONFUSABLE` | confusable identifiers in one scope |
| `W_PYL_RETURN_IN_FINALLY` | `return`, `break` or `continue` leaves a `finally` |
| `W_PYL_MATCH_NOT_EXHAUSTIVE` | closed subject type not covered |
| `W_PYL_CAPTURE_REBOUND` | captured name rebound in a body block but not in the out list |
| `W_PYL_ADDRESS_IN_OUTPUT` | per-object number or default `repr` reaches output |
| `W_PYL_RACY_UPDATE` | unsynchronised read-modify-write of shared state |

## 4. Diagnostic form

Every diagnostic has: code, name, severity, file, line, column (1 based, code points) and end position, the construct's node name, the message, and one **hint** (the smallest change that makes the construct lowerable, or `$mode: vm_bridge` where that works). Diagnostics are sorted by file, offset, code so output is deterministic. Translation continues after an error to collect up to 100 per file; no module is written when any error exists.

```text
ERR_PYL_TYPE_UNRESOLVED (E1-2201)  stats.py:14:9
  no static type for `total`: defined as `int` at 12:5 and `str` at 14:9
  node: Assign
  hint: give the two values different names
```

## 5. Run time failures

Python exceptions raised by lowered code are **not** engine errors: they are Python exceptions (doc 7). Engine traps that can only mean a defect (`unreachable`, `native`, `oob` after an elided test) are reported as `ERR_TRN_FOREIGN_CRASH` at the boundary with the trap reason and, with recovery data, the span.
