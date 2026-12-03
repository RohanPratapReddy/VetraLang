# 2. TYPES, VALUES, MEMORY AND COLLECTION

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 2.1 Types

| Go type | VBF representation | Notes |
| :--- | :--- | :--- |
| `bool` | `i1` in values, one byte in memory | |
| `int`, `uint`, `uintptr` | `int` 64 | 64-bit targets only |
| `int8..int64`, `uint8..uint64`, `byte`, `rune` | `int` of the width | signedness lives in the operation |
| `float32`, `float64` | `f32`, `f64` | the specification permits fusing; this lowering never fuses (`f = 0`) except for an explicit `math.FMA` |
| `complex64`, `complex128` | `struct {re; im}` | multiplication inline, division through runtime (infinity and NaN rules) |
| `string` | `struct {ptr<i8,2> data; i64 len}` | immutable bytes |
| `[N]T` | array | value semantics, copied by `memcpy` |
| `[]T` | `struct {ptr<T,2> data; i64 len; i64 cap}`; VBF has no slice type, so parameters are scalarised | |
| struct | struct in Go field order with padding of the target; embedded fields inline | |
| pointer | `ptr<T,2>`; may be interior | |
| function value | `ptr` to closure record `{code ptr; captured...}`; nil is null | |
| non-empty interface | `struct {ptr itab; ptr data}` | itab: interface type, concrete type, method code pointers |
| `any` and empty interface | `struct {ptr rtype; ptr data}` | |
| `map[K]V` | `ptr` to runtime map | nil map reads work, writes panic |
| `chan T` | `ptr` to runtime channel (target: VBF channel type once typed) | |
| `unsafe.Pointer` | `ptr<i8,2>` | restricted by file 1 |
| named types, aliases, generic aliases | no new representation; distinct runtime type descriptors for defined types | |

# 2.2 Constants and conversions

| Topic | Rule |
| :--- | :--- |
| untyped constants, `iota` | evaluated by the checker with arbitrary precision (integers to 4096 bits, floats as rationals up to a bound); overflow of a typed constant is a translation error, as in Go; limit exceeded: `ERR_GOL_CONSTANT_LIMIT` |
| integer conversions | `trunc`, `sext`, `zext` |
| integer to float, float to integer | `sitofp`/`uitofp`; float to integer out of range is implementation-specific in Go: the amd64 reference result is reproduced by guards and `fptosi` (for `float64` to `int64` out of range or NaN: the minimum value); `arm64` targets use the same defined result (documented difference from the arm64 reference) |
| string conversions | `[]byte`, `[]rune`, `string(rune)` copy; invalid UTF-8 decodes to U+FFFD |
| slice to array pointer or array | length check, panic on shortfall |
| interface conversion | boxing allocates unless the value is pointer-shaped or proven non-escaping |

# 2.3 Memory safety

| Hazard | Lowered form |
| :--- | :--- |
| index and slice bounds | explicit compare and call of the panic routine (a recoverable panic, so not the `bounds` trap); `bounds` is added only where the check is proven redundant and kept as an internal assertion |
| nil dereference | explicit null test and panic, merged with a dominating test; large field offsets are never left to a page fault |
| dangling pointer | impossible: escape analysis moves addressed variables that outlive the frame to the heap |
| type confusion | type assertions compare descriptors |
| torn multiword values (interfaces, slices, strings) | cannot occur in serial domains; parallel mode refuses unsynchronised sharing (file 4) |
| uninitialised memory | every variable and allocation is zeroed (`zero`, `memset`) |

# 2.4 Escape analysis

A variable stays in SSA values or `alloca` when no address of it, or of a part, reaches the heap, a longer-lived frame, a closure that escapes, an interface that escapes, or another goroutine. The analysis is the Vetra translator's own; the provider's `-m` output is used only in tests. `alloca` is entry-block only (VBF 6): variables declared in loops that need a fresh address per iteration and do not escape reuse one slot only when no pointer survives the iteration, else they are heap allocated.

# 2.5 The heap and the collector

| Topic | Rule |
| :--- | :--- |
| policy | Vetra's ownership reclamation cannot express Go's shared, cyclic graphs; the Go heap of a domain is one collected arena (VVM 6 collected arenas are the target home) |
| algorithm | precise mark and sweep, **non-moving**, size-classed spans so that an interior pointer finds its object; stop-the-domain |
| type maps | each type descriptor carries a pointer bitmap; globals have maps; the allocation records its descriptor |
| roots | globals, channel and timer queues, handles lent to Vetra, and shadow frames |
| shadow frames | as the JavaScript set (file 2 there): `alloca` frame in the entry block, `frt_go_gc_frame_push` and `_pop`, pointers stored before every safepoint; interior pointers are stored as they are |
| safepoints | calls, allocation, and `frt_go_gc_safepoint` on call-free back edges |
| collection points | functions of the allocation sequence in deterministic mode; `GOGC` and `GOMEMLIMIT` read as limits |
| finalisation | `runtime.SetFinalizer`, `runtime.AddCleanup`, `weak.Pointer`: run at deterministic collection points; excluded from differential comparison |
| Vetra interaction | values lent across the boundary are pinned `H` handles; no Go pointer is kept by Vetra without one |

# 2.6 Goroutine stacks

Go grows stacks by copying them. VBF has no stack maps, so stacks are not moved. Each goroutine gets a reserved virtual range from `$vmem` (default 1 MiB reserved, pages committed on use) with a guard; exhaustion is the fatal error "stack overflow" (also fatal in Go). The reservation limits the number of live goroutines to the address space budget; `ERR_GOL_STACK_LIMIT` is the run-time refusal when a configured count is exceeded. Open question GOQ-05.

# 2.7 Type descriptors

For every type that reaches an interface, `reflect`, `fmt` or the collector: kind, size, alignment, pointer map, name, package path, method table (exported methods, by index), field names and tags. They are constant data in canonical order. Names are program data here (Go can print them); they are separate from the DCVBF names.
