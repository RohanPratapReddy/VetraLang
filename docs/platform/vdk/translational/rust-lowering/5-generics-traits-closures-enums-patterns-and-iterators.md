# 5. GENERICS, TRAITS, CLOSURES, PATTERNS AND ITERATORS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 5.1 Monomorphisation

| Topic | Rule |
| :--- | :--- |
| instance set | closure of the roots over direct calls, `fn` pointer coercions, vtable construction, drop glue, constant references and statics |
| collector | `full`: the exporter's resolved instances; `base`: Vetra substitution within the block crate; an unresolved call is E1-2526 |
| identity | hash of (crate instance, definition path, canonical type, const and associated arguments); lifetimes excluded |
| entity | one function entity per instance; `INST` row with feature `GENI`; DCVBF `RINS` keeps provenance |
| deduplication | equal instances merge; identical bodies of different instances are **not** merged by default, because `fn` pointer identity is unspecified in Rust but recovery needs both |
| const generics | the value is part of the identity; array lengths become fixed `array` rows |
| associated types, `impl Trait` | resolved away |
| specialization | unstable: refused outside the sysroot |
| limits | recursion depth of instantiation 128, instances per module `2^20` (E1-2525); polymorphic recursion hits the first |
| open generic at a boundary | `ERR_TRANSLATE_LOWERING_UNSUPPORTED`: name an instance |

# 5.2 Traits and dispatch

| Case | Lowering |
| :--- | :--- |
| inherent and trait methods on a known type, UFCS, operator traits, `Deref` | direct `call` of the resolved instance |
| default methods, blanket impls | the instance chosen by `rustc` |
| supertraits, `where` bounds, auto traits, marker traits, coherence | compile time only |
| `Send`, `Sync`, `Unpin`, `Sized` | checked by `rustc`; no code |
| `dyn Trait` method | vtable pointer is the second word: `gep.field.p`, `load.n`, `call.ind` (or `invoke.ind`) with the data pointer as receiver |
| `Self: Sized` methods | not in the vtable |
| `dyn` compatibility | judged by `rustc` |
| `dyn A + Send` | same vtable as `dyn A` |
| upcasting `dyn Sub` to `dyn Super` (stable since 1.86) | either the same vtable (leading supertrait) or a load of the stored supertrait vtable pointer, as the facts say |
| `dyn Any`, `TypeId`, `downcast` | compare 128-bit identifiers taken from the pinned `rustc` as constants; no lookup by name. They are stable only within one pin set |
| `type_name` | a constant string from the facts; flagged as pin dependent |

**Vtable image** (a constant in `DATA` with relocations): slot 0 drop glue or null, slot 1 size, slot 2 alignment, then method and supertrait-pointer entries in exactly the order of the facts. The lowering never builds a vtable order of its own.

# 5.3 Closures and function values

| Case | Lowering |
| :--- | :--- |
| closure value | `struct` of captures (by shared reference, mutable reference or value, per field as `rustc` decided, including disjoint field capture) |
| body | one function entity; the environment is the first parameter: `&env`, `&mut env` or `env` for `Fn`, `FnMut`, `FnOnce` |
| call of a known closure | direct `call` |
| `impl Fn`, generic `F: Fn` | monomorphised |
| `&dyn Fn`, `Box<dyn FnMut>` | vtable method |
| non-capturing closure to `fn` pointer | a shim instance without environment; `faddr` |
| `fn` item to pointer, tuple-struct and variant constructors as functions | shim instance |
| returning closures | by value; size from the facts |
| async closures | the future of file 6 |
| boundary | `(fn, ctx)` pair with `fclosure` |
| recovery | `RFRC` common `0x09` capture list; proposed item `0x29` closure trait kind and capture modes |

# 5.4 Patterns and `match`

`rustc` compiles patterns to MIR tests; the lowering sees only these forms:

| MIR | VBF |
| :--- | :--- |
| `SwitchInt` on `bool` | `brif` |
| `SwitchInt` with one value | `brcmp.eq` or `brcmp.eq.i` |
| `SwitchInt` with many values | `switch`; cases sorted ascending by signed value of the selector type; `otherwise` is the default edge |
| `discriminant(place)` | the read of 3.4 |
| range patterns, guards | compares and branches |
| string and byte slice patterns | length compare and `PartialEq` call |
| slice patterns, bindings by value or reference, `@` | places of 4.1 |
| `?`, `let else`, `if let` chains | already branches |
| unreachable arm of an exhaustive match | `unreachable` |

Source shape (arm order, guard text, or-patterns) is not recoverable from core; see file 9.

# 5.5 Iterators and `for`

| Topic | Rule |
| :--- | :--- |
| `for x in it` | `IntoIterator::into_iter` call and a loop on `next` returning `Option` |
| adapters (`map`, `filter`, `zip`, ...) | generic structs and instances; no special lowering |
| fusion | **not guaranteed in MIR** at low optimisation: each adapter is a call. Removal of the calls is the work of the VBF back end inliner |
| `base` profile | slice and range iteration are recognised and lowered to index loops through a closed pattern table; other adapters come from the block crate or are refused (E1-2527) |
| arithmetic in `sum`, `product` | follows the overflow setting under which the **sysroot instance** is compiled with the block's profile |
| generators (`gen` blocks) | unstable: refused |

# 5.6 MIR rvalues and terminators: the complete table

| MIR | VBF |
| :--- | :--- |
| `Use`, `CopyForDeref` | value or `memcpy` |
| `Repeat` | loop of stores, `memset` for byte values |
| `Ref`, `RawPtr` | address |
| `ThreadLocalRef` | runtime row `frt_rust_tls_slot` (file 6) |
| `Cast` (numeric) | 3.6 |
| `Cast` (pointer to pointer) | `ptrcast`; unsizing builds the fat pair (length constant or vtable `gaddr`) |
| `Cast` (pointer and integer) | `ptrtoint`, `inttoptr` (file 7) |
| `Cast` (`fn` reify) | `faddr` of the shim |
| `Cast` (`Transmute`) | `bitcast` or `memcpy` through a slot |
| `BinaryOp`, `UnaryOp`, `Offset` | 3.6, `gep.elem` |
| `NullaryOp` (`size_of`, `align_of`, `offset_of`, UB checks) | constants from the facts |
| `Discriminant`, `SetDiscriminant`, `Aggregate` | 3.4; field stores or `insert` |
| `ShallowInitBox` | pointer value |
| `PtrMetadata` | `extract` of the metadata word |
| `CopyNonOverlapping` | `memcpy` |
| `Goto`, `SwitchInt`, `Return`, `Unreachable` | `br`, 5.4, `ret`/`ret.void`, `unreachable` |
| `Call` | `call`, `call.ind`, `invoke`, `invoke.ind` |
| `TailCall` (unstable `become`) | refused |
| `Drop`, `Assert`, `UnwindResume`, `UnwindTerminate` | file 4 |
| `InlineAsm` | file 7 |
| `Yield`, `CoroutineDrop` | absent after the coroutine transform; if present the facts are of the wrong phase: refuse |

An rvalue or terminator not in this table refuses the translation (E1-2524). The set grows with `rustc`, so the table is checked against each new pin.
