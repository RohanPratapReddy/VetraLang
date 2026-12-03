# 2. VALUES, TYPES AND MEMORY

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). The representation of Sections 2.2 to 2.8 applies to the managed profile; the typed profile keeps the static mapping of engine Sections 26.7.3 and 26.8.3.

# 2.1 Language types

| ECMAScript type | Unboxed VBF form (when proven) | Boxed `jsv` form |
| :--- | :--- | :--- |
| Undefined, Null | none (a constant) | special tag |
| Boolean | `i1` | special tag, payload 2 (`false`) or 3 (`true`) |
| Number | `f64`; `i32` when every value is proven an int32 and no `-0` can arise | the IEEE bits themselves, or the int32 tag |
| BigInt | none (arbitrary precision) | reference to a heap bignum |
| String | `struct { ptr<i16>, i32 length }` for constant and borrowed strings | reference to a heap string |
| Symbol | none | reference |
| Object | `ptr` to a fixed-shape `struct` only for objects proven non-escaping (scalar replacement) | reference |

# 2.2 The `jsv` word

A `jsv` is an `i64` value in VBF (`TYPS` `int` 64). Let `tag = v >> 48` (logical).

| `tag` | Meaning | Payload (low 48 bits) |
| :-: | :--- | :--- |
| below `0xFFF9` | a double: the word is its IEEE 754 bit pattern; every NaN is canonicalised to `0x7FF8000000000000` when boxed | |
| `0xFFF9` | special | 0 `undefined`, 1 `null`, 2 `false`, 3 `true`, 4 hole (internal), 5 uninitialised binding (internal) |
| `0xFFFA` | int32 number (representation only: it is the Number type) | low 32 bits, two's complement |
| `0xFFFB` | object reference | `handle` |
| `0xFFFC` | string reference | `handle` |
| `0xFFFD` | symbol reference | `handle` |
| `0xFFFE` | bigint reference | `handle` |
| `0xFFFF` | reserved; reading one is `trap` reason `type` (8) | |

A `handle` is `index` (bits 0 to 31) and `generation` (bits 32 to 47). The handle table is runtime-support memory: entries `struct { ptr<i8> body; i32 generation; i32 gcword }`. Dereference is: bounds check of the index, load of the entry, comparison of the generation (`trap.if` on mismatch), load of `body`. A stale or forged word therefore traps; it can never address foreign memory (memory-safety invariant: no pointer is built from data). No `inttoptr` appears in lowered code.

Number tests lower to existing operations, for example "is double":

```text
  (%v0, #48) -> %v1 : lshr.i
  (%v1, #65529, bb_double(), bb_boxed()) -> ctl : brcmp.ult.i
```

As 64-bit words (file 11), with `%v0`, `%v1` and blocks 1 (double) and 2 (boxed); an `i64` immediate takes two fields, low first:

```text
0x20_03E040_010700CA   # lshr.i (mirror)
0x20_03E040_00000000
0x20_03E040_00000030   # 48
0x20_02E040_00000000
0x20_03E040_010700F4   # brcmp.ult.i
0x20_03E040_00000001
0x20_03E040_0000FFF9   # 65529
0x20_03E040_00000000
0x20_03E040_00000001   # bb1, 0 arguments
0x20_03E040_00000000
0x20_03E040_00000002   # bb2, 0 arguments
0x20_02E040_00000000
```

# 2.3 Objects and shapes

| Part | Layout |
| :--- | :--- |
| header | `struct { i32 shape; i32 kind; i64 proto; ptr<i64> slots; i32 nslots; i32 flags }` |
| `shape` | index of a shape: ordered list of `(property key, attributes, slot or accessor pair)`; shapes form a transition tree owned by the runtime support |
| `kind` | closed object kind: ordinary, array, function, bound function, boolean/number/string/symbol/bigint wrapper, error, date, regexp, map, set, weak map, weak set, weak ref, finalization registry, array buffer, shared array buffer, typed array (per element type), data view, promise, generator, async generator, proxy, module namespace, arguments (mapped or not), iterator helper, global |
| dictionary mode | an object with deleted or very many properties uses a hash table with an insertion log instead of a shape |
| arrays | dense `ptr<i64>` element store with `length`, `capacity`; holes are the hole tag; sparse beyond a density limit |
| internal methods | `[[Get]]`, `[[Set]]`, `[[DefineOwnProperty]]`, `[[Delete]]`, `[[OwnKeys]]`, `[[GetPrototypeOf]]`, `[[HasProperty]]`, `[[Call]]`, `[[Construct]]` and the rest are runtime-support functions that switch on `kind`; exotic behaviour (array `length`, string index, typed array index, arguments, module namespace, proxy) lives there |
| property order | integer index keys ascending, then string keys in creation order, then symbol keys in creation order (real: `JSON.stringify({b:1,2:0,a:3,1:5})` prints `{"1":5,"2":0,"b":1,"a":3}`) |
| inline caches | allowed as per-site mutable cells in the module's data image; they must not change results (equivalence rule of VVM 37 Section 6) |

A property key supplied at run time only searches the property tables of **guest objects**. It never selects a host function, type, module or file. Keys such as `__proto__`, `constructor` or `then` get exactly the meaning ECMA-262 gives them and no host meaning. This lifts the typed-profile refusal of runtime-named access (engine 26.7.7, PGX-2) for guest objects only: **PROPOSED**, JSQ-02.

# 2.4 Strings, numbers, BigInt

| Topic | Rule |
| :--- | :--- |
| strings | immutable sequences of UTF-16 code units; stored as one-byte (Latin-1) or two-byte bodies; ropes allowed inside the runtime support; equality is by code units; constants live in `DATA` and are interned at module initialisation |
| Number | binary64, round to nearest even, no contraction (`f` byte 0 on every `fadd`, `fmul`) |
| number to string | `Number::toString`: shortest round-trip digits with the ECMAScript layout thresholds (`1e21`, `1e-7`) |
| `-0`, NaN | preserved in `f64`; the int32 representation is never used for `-0` |
| BigInt | arbitrary precision signed integers in the runtime support; `int1k` of the typed profile is not used in the managed profile because it is bounded |

# 2.5 Bindings and environments

| Binding | Lowering |
| :--- | :--- |
| local not captured, function without suspension | SSA value of type `jsv` or unboxed |
| captured by a closure | slot of a heap environment record, one record per scope instance that has captures |
| `let`/`const` read before initialisation | slot holds the uninitialised tag; a use that the reader cannot prove safe compares and throws `ReferenceError` (a language exception, not a trap) |
| `const` assignment | throws `TypeError` at run time as the language requires |
| per-iteration `let` | a fresh environment record per iteration, copied forward before the increment expression |
| script `var` and function declarations | properties of the global object |
| module bindings | slots of the module environment; imports are indirect loads of the exporting slot (live bindings) |

# 2.6 The foreign heap on Vetra memory safety

| Topic | Rule |
| :--- | :--- |
| policy | Vetra reclaims by ownership first and has an opt-in precise collector for `$shared` arenas (VVM 6 Section 7). JavaScript has unrestricted cycles and no ownership, so the whole guest heap of a realm is one collected arena owned by the realm. |
| allocation | `frt_js_gc_alloc` from `$vmem` tier 2 pages; fallible: exhaustion of the realm limit throws `RangeError` once, then traps `abort` class if raised again while handling |
| algorithm (default) | non-moving mark and sweep, precise, stop-the-realm. Handles make later compaction possible without changing lowered code. |
| tracing | each heap kind has a trace function in the runtime support; generator and async frames carry a slot map constant |
| roots | the realm's intrinsics and global object, module environments, the job queues, pending host operations, handles pinned for Vetra, and the **shadow frames** of Section 2.7 |
| Vetra side | a guest object lent to Vetra is an `FTYP` `fhandle` (tier 2) retained with `frt_js_handle_retain`; it is never placed in tiers 1 to 5 by itself |
| typed arrays | backing stores are ordinary `$vmem` extents outside the guest arena, reference counted by the buffer objects; every element access is `bounds` plus `gep.elem.pu`; detached or resized buffers update the length that `bounds` reads; marshaling to Vetra slices is a pinned view (`vmem.pin`, `vmem.unpin`) |
| never | no conservative scanning; no guest finaliser runs during marking |

# 2.7 Shadow frames and safepoints

VBF has no stack map and no reference type, so a collector cannot find `jsv` values held in registers. The lowered code therefore publishes its roots itself, with existing operations only.

1. A function that holds a reference across a safepoint allocates `alloca [N x i64]` plus a frame header in its entry block (`alloca` is entry-block only, VBF 6 Section 9.4), zero-fills it, and calls `frt_js_gc_frame_push(frame, N)`.
2. Before every safepoint it stores each live reference-capable value into its slot (`store.n`). Values proven unboxed numbers or booleans get no slot.
3. Safepoints are: every `call`, `call.ind`, `invoke`, and an explicit `frt_js_gc_poll` call on loop back edges that contain no call.
4. Before `ret`, `tailcall` is not used by this lowering; the function calls `frt_js_gc_frame_pop(frame)`.
5. A `try` records the frame chain top; its landing pad restores that top before running the handler, so unwound frames need no pads of their own.

Collections happen only inside allocation and poll calls, at points that depend only on the allocation sequence: collection points are deterministic. `WeakRef` targets stay alive until the end of the current job (as the standard requires); registry callbacks are enqueued as host jobs after a collection.

An optimiser must treat the frame as escaping memory (it is: its address is passed to a call), so it cannot delete the stores. A later VBF revision with safepoint reference maps would replace Section 2.7: proposal JSP-VBF-1 (file 8 Section 8.4).

# 2.8 Traps and language exceptions

A VBF trap (`oob`, `type`, `unreachable`, ...) is never the implementation of a JavaScript error. Every condition for which the language throws (`TypeError`, `RangeError`, `ReferenceError`, `SyntaxError` from `JSON.parse`, `URIError`) is tested and thrown as a guest exception. A trap in lowered guest code means a defect in the lowering or the runtime support.
