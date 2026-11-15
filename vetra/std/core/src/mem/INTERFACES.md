# $std::mem at the concrete rung: interface conventions

Facade `std/core/src/mem.vtra`, parts in this folder. Import with `$import: $stdlib::mem;` and the driver option `--root stdlib=<vetra/std/core/src>` (the spelling `$std::` is rejected by the bootstrap compiler, see `tests/tools/compiler_requests.table`). Language level 1c (`$lang: 1;`).

## Spelling of the doc surface

| Doc spelling | Concrete spelling here | Removal condition |
| :--- | :--- | :--- |
| `$class: "X"` with methods `m` | `$struct:X` and functions `X_m(&X self, ...)` (first parameter the object) | classes (rung G5b) |
| `Result[T, MemError]` | return `int64`: 0 on success, the registered code (13960..13971) on failure; the value through a final out parameter `&T` / `&&uint8` | `Result` (rung G3b): the status functions stay as thin wrappers |
| `Option[T]` | return `bool` (found) and an out parameter | `Option` (rung G3b) |
| `NonNull[u8]`, `*mut u8` | `&uint8` | none (same type) |
| `u8 .. u64`, `usize` | `uint8 .. uint64` | `$alias` lines at the generic rung |
| `f64 fragmentation_index` | `uint64 fragmentation_permille` (1000 * (1 - largest_free / total_free)); function `fragmentation_index` returns the permille | floats (rung G2f) |
| `$trait: Allocator`, `&mut dyn Allocator` | value struct `Allocator` of function pointers over a state pointer; every allocator has `X_as_allocator(&X, &Allocator out)` | traits (rung G5a) |
| `Layout` argument | the two arguments `size, align` (`Layout` itself is in `memory_ops_casting`) | none |
| generic `alloc[T](count)` | `X_alloc_array(self, count, elem_size, align, out)` with checked multiplication | generics (rung G3a) |
| `$drop` of a value | an optional `$fn(&uint8)` drop function passed with the value description (size, align) | `$drop` (rung G5b) |
| RAII scopes | an explicit scope value and `X_end` (`StackScope_end`) | none |

Naming: `Type_method`, module level functions keep the doc name (`cache_line_size`, `alloc_stats_all`, `fragmentation_index`), constants `MEM_E_*` are the status codes as `int64`, the internal helpers have the prefix `memi_` and are not part of the surface.

## Allocator function table

`$struct:Allocator { &uint8 state; allocate(state, size, align, &&uint8 out) -> int64; deallocate(state, ptr, size, align) -> int64; owns(state, ptr) -> bool; stats(state, &AllocStats); AllocatorKind kind; }`. Dispatch helpers: `Allocator_allocate`, `Allocator_deallocate`, `Allocator_owns`, `Allocator_stats`, `Allocator_kind`, `Allocator_allocate_zeroed`, `Allocator_grow` (also the shrink), `Allocator_alloc_array`. A zero-sized request returns the dangling `align` address and consumes nothing; releasing it is a no-op. Allocators never trap on exhaustion: they return `13962`.

## Behaviour notes worth knowing

* The address, not the offset, is aligned (rule 1 of section 3.1.1); a request is checked for overflow before any addition (rule 2); a failed request changes nothing (rule 3).
* Pool and slab detect double frees and foreign pointers exactly (bitmaps), buddy by its order tags, TLSF by validating the boundary tags (a merged header is cleared, so a stale pointer is refused).
* TLSF results are 16-byte aligned at least; `reallocate` returns a 16-byte aligned block when it has to move.
* Shared and Weak count with plain integers: one thread only (atomics need the runtime intrinsic pack).
* Memory comes from `$sys_mmap(len)` (zero-filled, page rounded, never returned: there is no unmap call). Every constructor also has an `_over` form that adopts a caller region and never calls the system.
