# $std::memops at the concrete rung: interface conventions

Facade `std/core/src/memory_ops_casting.vtra`, parts in this folder; import with `$import: $stdlib::memory_ops_casting;` and `--root stdlib=<vetra/std/core/src>`. Language level 1c.

| Doc spelling | Concrete spelling | Removal condition |
| :--- | :--- | :--- |
| `popcount[T](x)`, `rotl[T]`, `byteswap[T]`, `to_be[T]`, `read_unaligned[T]`, `Cell[T]`, `MaybeUninit[T]`, `replace[T]`, `ptr_read[T]` ... | one function per integer width with the suffix of `stamp.list`: `popcount_u8 .. popcount_u64`, `byteswap_i16`, `Cell_u32_get`, `MaybeUninit_u64_write` ... generated from `bits.stamp`, `endian.stamp`, `scalars.stamp`, `casts.stamp` | generics (rung G3a): the templates become the generic source, the suffixed names stay as aliases |
| `checked_cast[Dst](src)`, `saturating_cast`, `wrapping_cast`, `in_range`, `lossless_into` | `checked_cast_<dst>(wide_<src>(v), &out)`; `Wide` carries sign, magnitude, source width and signedness; the checked out slot is `&int64` for signed destinations and `&uint64` for unsigned ones | generics |
| `Result[T, E]` | `int64` status, 0 on success, the registered code of `MemOpErrorKind` (13350..13364) or `CastErrorKind` (13241..13249) on failure; the value through an out parameter | `Result` (rung G3b) |
| out parameters of narrow integer type | always a 64 bit slot (`&uint64`): the bootstrap compiler cannot take the address of a variable narrower than 64 bits | none |
| `Option[T]` | `bool` found and an out parameter | `Option` (rung G3b) |
| typed slices `&[T]` | byte slices `&[uint8]` (or `str`), or (pointer, count, element size) | generics |
| `$class` / struct methods | `Type_method(&Type self, ...)` | classes (rung G5b) |
| `size_of[T]()`, `align_of[T]()`, `Layout::new[T]()` | `$sizeof(T)`, `$alignof(T)`, `Layout_of($sizeof(T), $alignof(T))` | none |
| `$drop` | a drop function `$fn(&uint8)` passed with the object | `$drop` (rung G5b) |
| error enums | real `$enum` types with `*_name`, `*_valid` and `*_from_int` helpers (an integer cannot be cast to an enum) | none |

Names that collide with level 0 intrinsics are not provided: `addr_of` (use `&place`). Names that the bootstrap library `bootstrap/lib/mem.vtra` also defines (`mem_copy`, `mem_move`, `mem_set`, `mem_eq`) have a different signature here: one unit must not import both.
Internal helpers have the prefix `opsi_` and are not part of the surface. `ENDIAN_NATIVE_IS_LITTLE` is 1 (x86-64).
