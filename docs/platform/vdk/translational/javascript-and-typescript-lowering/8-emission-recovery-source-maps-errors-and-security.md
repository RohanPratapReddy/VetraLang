# 8. EMISSION, RECOVERY RECORDS, SOURCE MAPS, ERRORS AND SECURITY

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Word encodings: [`11-word-format-64-bit.md`](11-word-format-64-bit.md).

# 8.1 Module contents

| Part | Content | Announced in the word run by |
| :--- | :--- | :--- |
| `META`, `IMPI` | module facts; one native import namespace `0x46525407` (`js`) or `0x46525408` (`ts`) | `0x83` words |
| `TYPS`, `CNST`, `DATA` | types; string, number and shape constants | `0x21`, `0x84` words |
| `ENTY`, `EXPT` | functions, global data image, exports | `0x84` words |
| `FLOW` | function bodies | `0x04` unit word, `0x84` container, `0x20` instruction records |
| `PGLM`, `FTYP`, `FRIT` | block rows (level L1 or L2), export signatures, runtime rows (VBF 32) | `0x84` kind 13; `0x83` |
| DCVBF 68 to 71 | `RFBL`, `RFMP`, `RFNM`, `RFRC` | `0x81` words |

No `FPAY`: the managed profile seals nothing. `GRPH` is not used: generators and async functions are ordinary state machines.

| Feature bit | Declared when |
| :--- | :--- |
| `POLY` (18) | always in the target form (`PGLM` present) |
| `EH` (2) | any handler or `resume` |
| `ATOMIC` (9) | shared buffers or `Atomics` |
| `ASYNC` (3) | boundary or host asynchrony (file 5) |
| `VMEM` (4) | typed-array extents pinned or moved |
| `DCV` (12) | DCVBF output |
| `WIDEINT` (0), `VECTOR` (10) | typed profile `bigint`; vectorised built-ins |

Operations used: constants; integer, bitwise, comparison, conversion and floating operations; `brcmp`; `br`, `brif`, `switch`, `ret`, `resume`, `invoke`, `invoke.ind`, `call`, `call.ind`, `trap`; `alloca`, `load`, `store`, `gep.*`, `memcpy`, `bounds`, `trap.if`, `extract`, `insert`; `atomic.*`; `async.spawn`, `async.await`. Not used: `inttoptr`, `tailcall` (the shadow frame discipline and the language give no guarantee), `chan.*`, `routine.*`, `stmac.step`, fused tensor or poly operations, `unreachable` as an optimisation hint.

# 8.2 Foreign block and type rows

One block per source file (`kind` body, host-file form, `level` L1 or L2, isolation in-isolate). `PGLM` language rows: `lang_id` 7 with dialect 2026, or 8 with dialect 700; pins are the SHA-256 of the provider and of the runtime support library. `FTYP`: exported functions only; unannotated JavaScript exports use the opaque dynamic handle (`fscalar`/`fcollection` do not describe a `jsv`: a handle row with marshal class `H`). `FRIT`: one row per used runtime function with its execution class.

# 8.3 Recovery records and source maps

| Record | Content |
| :--- | :--- |
| `RFBL` | the exact source file bytes (the TypeScript text, not emitted JavaScript), form 2 host-file; pins |
| `RFMP` | per function: uid, block, `fn_start`, `fn_end`, spans `(inst_delta, start_delta, len)`; every operation that can throw, trap or call has a span |
| `RFNM` | source names of functions, classes, bindings, properties used as names, and mangled module names |
| `RFRC` | construct records below |

Construct code = `lang_id << 8 | item`. Existing items are used where they fit (`0x20` declaration kind, `0x21` arrow or function, `0x22` TypeScript declared type text, `0x23` import or export form, `0x24` optional chaining or nullish; common items `0x00` to `0x0D`). **Proposed** items:

| Item | `js` (`0x07xx`) | `ts` (`0x08xx`) |
| :-: | :--- | :--- |
| `0x30` | function flavour (plain, method, accessor, generator, async) | type-only declaration text |
| `0x31` | class element form | enum form (const, declared, merged) |
| `0x32` | destructuring pattern | namespace form |
| `0x33` | automatically inserted semicolon | parameter property |
| `0x34` | strictness origin and goal symbol | decorator application |
| `0x35` | label and loop form | assertion, `satisfies`, non-null, suppression comment |
| `0x36` | resource declaration (`using`) | overload signatures |
| `0x37` | CommonJS wrapper facts | accessibility and `override` marks |

Source maps: `RFMP` is the authoritative map from operations to original byte ranges. A module without DCVBF may carry `DBGL` line rows (non-core). An input `.js` produced by another tool with a source map comment is lowered as itself; foreign source maps are not consumed. Stack traces use `DBGL` or, with recovery rights, `RFMP`; otherwise function numbers.

Word form of one `RFMP` row: the index word `0x81_AF6080_8rrrrrrr`, then the record `0x20_43C054_01072001` (`ts`: `01082001`) with the function uid, block row, `fn_start`, `fn_end`, span count and one triple of fields per span; every word but the last keeps header `0x43C054`, the last has `0x42C054` (file 11 Section 11.7).

# 8.4 What cannot be expressed today

| Need | Missing in | Consequence and default |
| :--- | :--- | :--- |
| polyglot sections, `FRIT`, feature `POLY`, ops `1F0..1F4` | current compiler (not written or read) | interim path of file 7; no `PGLM` |
| JavaScript or TypeScript input | current compiler accepts only Vetra source | the reader is new code |
| `ASYNC` and `VMEM` required features, `INST` | current compiler refuses modules requiring features outside SPEC, DCV, ATOMIC, EH, VECTOR | boundary asynchrony runs through the prelude's cooperative tasks |
| language exceptions with a value | the compiler's own `$throw` carries an integer kind | the guest exception record of file 3 uses `resume` with a pointer, which the current native path must support for this front end |
| `resume`, `invoke`, `tailcall` | VVM native lowering refuses them (VVM 37 Section 10, `E9345`) | translated code with handlers runs on the interpreter or the compiler's own native path only |
| stack maps, reference types | VBF | shadow frames (file 2). Proposal **JSP-VBF-1**: a safepoint root section, number not claimed |
| `select`, coroutine frame, deoptimisation, `throw` operation | VBF | state machines; guards with generic paths; `resume` |
| irreducible resume points | VBF structured emission | dispatch-loop rewrite |
| FRIT rows for dynamic dispatch targets | `rt_id` tables are closed | numbered built-in table inside the runtime (`frt_js_builtin`) |
| DCVBF 68 to 71 | not written by the current compiler | recovery is design only |
| 64-bit word run for operations | no registry word for most operations, no extension-word rule, no storage section or hash rule | file 11 proposals |
| non-x86-64 targets | current compiler is x86-64 Linux | other targets through VVM only |

# 8.5 Errors

Generic causes use `PolyglotError`. **Proposed** (registration is a documentation step; nothing is allocated):

`$enum: JsLoweringError @error_band("E1-1600..E1-1659")`

| Code | Variant |
| :--- | :--- |
| 1600 | `ERR_JSL_DYNAMIC_CODE` |
| 1601 | `ERR_JSL_OPEN_MODULE_SPECIFIER` |
| 1602 | `ERR_JSL_WITH_STATEMENT` |
| 1603 | `ERR_JSL_NATIVE_ADDON` |
| 1604 | `ERR_JSL_READER_DISAGREES` |
| 1605 | `ERR_JSL_FEATURE_NOT_YET` |
| 1606 | `ERR_JSL_EDITION_UNSUPPORTED` |
| 1607 | `ERR_JSL_PROVIDER_REJECTED` |
| 1608 | `ERR_JSL_PROFILE_MISMATCH` |
| 1609 | `ERR_JSL_MODULE_NOT_IN_CLOSED_SET` |
| 1610 | `ERR_JSL_LINK_BINDING` |
| 1611 | `ERR_JSL_PACKAGE_NOT_VENDORED` |
| 1612 | `ERR_JSL_HOST_API` |
| 1613 | `ERR_JSL_BUILTIN` |
| 1614 | `ERR_JSL_INTL` |
| 1615 | `ERR_JSL_REGEXP` |
| 1616 | `ERR_JSL_LIMIT` |
| 1617 | `ERR_JSL_BOUNDARY_UNSUPPORTED` |
| 1618 | `ERR_JSL_WORKER_SPECIFIER_OPEN` |
| 1619 | `ERR_JSL_CONTROL_FLOW` |
| 1620 | `ERR_JSL_ROOT_FRAME_LIMIT` |
| 1621 to 1659 | reserved |

`$enum: TsLoweringError @error_band("E1-1660..E1-1699")`

| Code | Variant |
| :--- | :--- |
| 1660 | `ERR_TSL_CHECK_FAILED` |
| 1661 | `ERR_TSL_CHECKER_VERSION` |
| 1662 | `ERR_TSL_REMOVED_FORM` |
| 1663 | `ERR_TSL_LEGACY_DECORATOR` |
| 1664 | `ERR_TSL_AMBIENT_WITHOUT_IMPL` |
| 1665 | `ERR_TSL_CONST_ENUM_ACROSS_BLOCK` |
| 1666 | `ERR_TSL_DECLARATION_EMIT` |
| 1667 | `ERR_TSL_EXPORT_UNMARSHALABLE` |
| 1668 | `ERR_TSL_JSX` |
| 1669 to 1699 | reserved |

Guest exceptions are values of the program, not error codes. Verifier refusals surface as `E9467`.

# 8.6 Determinism

| Source | Deterministic mode |
| :--- | :--- |
| clock, random, entropy | virtual clock and seeded generator capabilities |
| event ordering | file 5; completion order of host operations recorded and replayed |
| hash order | none visible: property and collection order are specified |
| collection points | functions of the allocation sequence |
| floating point | strict binary64, canonical NaN when boxed, deterministic math library |
| lowering | file 1 Section 1.7 |

# 8.7 Security

| Threat | Control |
| :--- | :--- |
| code from data | no evaluator exists; `Function` constructors throw; PGX-1, PGX-3 |
| prototype pollution | affects only the guest realm; host stubs read marshaled copies by fixed `FTYP` fields, never through guest prototype lookups |
| forged or stale references | handle generation checks |
| out of bounds | `bounds` before every element address; typed array detach updates the bound |
| resource exhaustion | realm heap, recursion, regular expression step, queue and string length limits; fuel in deterministic mode |
| supply chain | vendored, hash-listed packages; no install scripts; provider pins (PGX-5, PGX-7) |
| ambient authority | every host interface needs a capability of the unit |
| secrets | `$secret` values do not cross into the guest heap (collected memory cannot promise zeroisation): marshaling refuses them |
| timing side channels | no constant-time claim for guest code |
