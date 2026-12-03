# 7. STANDARD LIBRARY, HOST INTERFACES AND FOREIGN CALLS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 7.1 Three layers

| Layer | Content | How it is provided |
| :--- | :--- | :--- |
| language core (ECMA-262) | `Object`, `Function`, `Boolean`, `Symbol`, errors (`Error` family, `AggregateError`, `SuppressedError`, `Error.isError`), `Number`, `BigInt`, `Math` (incl. `sumPrecise`, `f16round`), `Date`, `String`, `RegExp` (incl. `escape`, modifiers, duplicate named groups, sets), `Array` (incl. `fromAsync`), typed arrays (incl. `Float16Array`, `Uint8Array` base64 and hex), `ArrayBuffer`, `SharedArrayBuffer`, `DataView`, `Atomics`, `JSON` (incl. source access in `parse`, `rawJSON`), `Map` and `Set` (incl. the set methods and upsert), weak collections, `WeakRef`, `FinalizationRegistry`, iterators and iterator helpers, generators, `Promise` (incl. `try`), `Reflect`, `Proxy`, global functions (`parseInt`, URI coding, ...) | runtime support, written in `.vtra`, one realm initialiser |
| internationalisation (ECMA-402) | `Intl.*`, locale-sensitive string and number methods | `ERR_JSL_INTL` until a pinned locale data package exists; locale-independent defaults are not substituted silently |
| host (`node` profile) | modules `fs`, `path`, `process`, `Buffer`, `events`, `stream`, `timers`, `url`, `util`, `crypto`, `net`, `http`, `worker_threads`, `child_process`, `os`, `zlib`, `assert`, `test`; web globals `console`, `fetch`, `URL`, `TextEncoder`, `AbortController`, streams | mapped onto Vetra standard modules behind capability checks; an unmapped member is `ERR_JSL_HOST_API` at translation time when the access is static, and a thrown `Error` when reached through a computed name |

`child_process` accepts only the argument-vector forms (PGX-6); shell forms are refused.

# 7.2 Numerics, dates, regular expressions

| Topic | Rule |
| :--- | :--- |
| `Math` | exact operations (`sqrt`, `abs`, rounding, `fround`, `imul`, `clz32`) as VBF operations or exact routines; implementation-approximated functions use the deterministic math library; tests allow one unit in the last place against the reference |
| `Date` | time from a clock capability; time zone data from a pinned database; default zone UTC unless the capability supplies one |
| `RegExp` | own engine with ECMAScript semantics (backtracking, captures, look-around, `u`, `v`, `d` flags) over UTF-16, with a step budget that throws `RangeError`; patterns are data and may be built at run time (this is not code evaluation) |
| `JSON` | exact grammar, `toJSON`, reviver and replacer (lifts typed-profile refusal), depth bounded |
| `console` | ASYNC writes to the stdout and stderr capabilities; formatting follows the reference for primitives and plain objects; deeper inspection formatting is best effort and excluded from differential comparison |

# 7.3 Runtime-support imports

Existing names of engine 26.7.4 keep `rt_id` 1 to 14 in table order, and 26.8.4 names `frt_ts_assert_shape` (1), `frt_ts_enum_name` (2), `frt_ts_tag_of` (3), `frt_ts_record_get` (4) (numbering is the default of file 11 Section 11.6). The managed profile needs more. **Proposed** ordinals in namespace `0x46525407` (all are COMPUTE unless marked):

| `rt_id` | Name | Purpose |
| :-: | :--- | :--- |
| `0x0100` | `frt_js_increment` | ToNumeric and add 1 |
| `0x0101` | `frt_js_exc_value` | value of an exception record |
| `0x0102` | `frt_js_exc_new` | exception record for a thrown value |
| `0x0103` | `frt_js_add` | `+` |
| `0x0104` | `frt_js_arith` | `- * / % **` with operator selector |
| `0x0105` | `frt_js_bitop` | bitwise and shift on bigint and mixed operands |
| `0x0106` | `frt_js_compare` | relational comparison |
| `0x0107` | `frt_js_equals` | strict and loose equality |
| `0x0108` | `frt_js_to_primitive` | conversion family (hint selector) |
| `0x0109` | `frt_js_get` | `[[Get]]` |
| `0x010A` | `frt_js_set` | PutValue |
| `0x010B` | `frt_js_define` | property definition |
| `0x010C` | `frt_js_delete` | `delete` |
| `0x010D` | `frt_js_own_keys` | key enumeration and `for in` |
| `0x010E` | `frt_js_new_object` | objects, arrays, functions by kind |
| `0x010F` | `frt_js_check_callable` | callable test and code pointer |
| `0x0110` | `frt_js_construct` | `new`, `super()` |
| `0x0111` | `frt_js_iterate` | iterator open, step, close |
| `0x0112` | `frt_js_gc_alloc` | allocation |
| `0x0113` | `frt_js_gc_frame_push` | publish shadow frame |
| `0x0114` | `frt_js_gc_frame_pop` | retract shadow frame |
| `0x0115` | `frt_js_gc_poll` | safepoint |
| `0x0116` | `frt_js_generator` | generator object operations |
| `0x0117` | `frt_js_await` (ASYNC) | subscribe a continuation |
| `0x0118` | `frt_js_loop_run` (ASYNC) | run the agent loop |
| `0x0119` | `frt_js_import` (ASYNC) | closed-set dynamic import |
| `0x011A` | `frt_js_builtin` | invoke a numbered built-in of the realm table |
| `0x011B` | `frt_js_atomics_wait` (SYNC-GATE) | wait and notify |

TypeScript output calls the `js` namespace for all of these; the `ts` namespace gains nothing new.

**Interim path.** The current compiler has no `FRIT`, `PGLM` or polyglot feature. Until it does, the runtime support is compiled as ordinary Vetra functions into the same module and the calls are local `call`s; the `0x83` import words are then absent and the `X` field of a `call` names the local function.

# 7.4 Foreign calls

| Direction | Rule |
| :--- | :--- |
| Vetra calls a JavaScript export | marshaling stub per `FTYP` signature: converts arguments (engine 26.7.5 classes), enters the realm, runs the loop if the result is a promise, converts the result; an exception becomes `ForeignError::Js` |
| JavaScript calls Vetra | only functions the unit imports statically from a Vetra module; the import binds a built-in function object whose stub validates and converts every argument (`TypeError` on mismatch) |
| C ABI | none from guest code: `node:ffi`, add-ons and WebAssembly instantiation from run-time bytes are refused; a static `.wasm` import is a separate translation unit of `lang_id` 11 |
| values across isolation | never raw heap handles: copies, or counted `H` handles (`frt_js_handle_retain`/`release`) |

# 7.5 Library coverage ledger

The standard-library ledgers under `docs/std/ledger/` list host and language surfaces per language. Counted on 2026-12-03:

| Ledger | Rows | unmapped | out of scope | subset | built | blocked |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `javascript.tsv` | 6043 | 5653 | 220 | 154 | 10 | 6 |
| `javascript_libraries.tsv` | 84 | 84 | 0 | 0 | 0 | 0 |
| `typescript.tsv` | 777 | 489 | 284 | 0 | 4 | 0 |
| `typescript_libraries.tsv` | 85 | 85 | 0 | 0 | 0 | 0 |

Largest JavaScript areas: operating system 1354, HTTP 658, streams 428, files 418, memory 382, asynchrony 356, compression 343, networking 306, testing 253, cryptography 247. Library coverage is therefore the largest remaining work. Rule: a translated program that statically reaches an `unmapped` or `blocked` member is refused with `ERR_JSL_HOST_API` naming the ledger id; coverage grows only by changing ledger status.
