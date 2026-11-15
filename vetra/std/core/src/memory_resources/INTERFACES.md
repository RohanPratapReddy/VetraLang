# $std::memory at the concrete rung: interface conventions

Facade `std/core/src/memory_resources.vtra`, parts in this folder; import with `$import: $stdlib::memory_resources;` and `--root stdlib=<vetra/std/core/src>`. Language level 1c. Depends on `$std::mem` (Allocator, AllocStats, TLSF for the default resource) and, for the shared `<memory>` helpers, on `memory_ops_casting` (layout, bulk).

| Doc spelling | Concrete spelling | Removal condition |
| :--- | :--- | :--- |
| `$trait: MemoryResource`, `&dyn MemoryResource` | value struct `MemoryResource` of function pointers over a state pointer (`do_allocate`, `do_deallocate`, `do_is_equal`, `tier`); every resource has a `X_resource(&X)` accessor and keeps its address (it must not move after construction) | traits (rung G5a) |
| NVI `allocate`, `deallocate`, `is_equal` | `MemoryResource_allocate`, `MemoryResource_deallocate`, `MemoryResource_is_equal`: they check the alignment (14483), the size (14486) and handle zero sized requests before calling the hook | none |
| `Result[T, MemResError]` | `int64` status, 0 or the code 14480..14495; values through an out parameter | `Result` (rung G3b) |
| `$class` methods | `Type_method(&Type self, ...)` | classes (rung G5b) |
| typed allocation (`allocate[T](n)`, `make_unique[T]`, `make_shared[T]`) | explicit size and alignment (`allocate(n, elem_size, elem_align)`, `make_shared(res, size, align, deleter)`) | generics (rung G3a) |
| deleters and destructors | an optional `$fn(&uint8)` that runs on the object in place | `$drop`, closures (rungs G5b, G6) |
| `Option[SharedPtr]` from `lock()` | `bool` and an out parameter | `Option` (rung G3b) |
| `NewHandler` | `NewHandlerSlot { $fn() -> uint64 handler; bool installed }` returning the action value; `set_new_handler(h) -> bool` (a handler was installed before), `clear_new_handler`, `get_new_handler(&slot)` | generics, `Option` |
| `StdAllocator[T]`, `PolymorphicAllocator['r, T]` | `StdAllocator_*` functions taking `n, elem_size, elem_align`; `PolymorphicAllocator` holds a `&MemoryResource` | generics |
| `ScopedAllocatorAdaptor[Outer, Inner...]` | a linked chain of adaptors, `inner_allocator` peels one level and the last level repeats itself | variadic generics |

Shared with `memory_ops_casting` (defined once there, available through this module's imports): `launder`, `assume_aligned`, `construct_at`, `destroy_at`, `destroy_n`, `uninitialized_copy`, `uninitialized_copy_n`, `uninitialized_move`, `uninitialized_fill`, `uninitialized_fill_n`, `uninitialized_default_construct`, `uninitialized_value_construct`. Their signatures there are the byte level forms (pointer, count, element size).

The default resource `new_delete_resource()` is a TLSF heap over one lazily committed 64 MiB mapping (`new_delete_resource_init(bytes)` sizes it before first use); exhaustion is ERR_MEMRES_BAD_ALLOC. Counts of shared and weak pointers are plain integers: one thread (atomics are rung G8).
