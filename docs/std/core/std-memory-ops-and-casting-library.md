# MEMORY OPERATIONS & SAFETY TYPE CASTINGS STANDARD LIBRARY ($std::memops)

- **NOTE**: This specification defines the complete, exhaustive, end-to-end **Memory Operations & Safety Type Castings Standard Library** (`$std::memops`, aliased as `$std::cast` / `$std::mem::ops`, `$default` scope). It covers all bulk/uninitialized/cryptographic memory operations, layout/alignment/endianness intrinsics, strict-provenance raw pointers, `Pin`, cross-tier `$vmem` DMA/protection/compaction, interior mutability & leak tracking, and all 14 categories of compile-time, runtime-checked, polymorphic, zero-copy `Pod`, bit-preserving, const, pointer, FFI, and `$unsafe`-gated type castings.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution model)**: Section 1.2 classifies every API as `COMPUTE`, `ASYNC` (DMA/migration/pinning/compaction/checkpoint data movement returns `$handle[Result[T, MemOpError]]`) or `SYNC-GATE` (`secure_zero`, `vmem_protect`, `persist_wb` flush and checkpoint slot commit only). Errors: `CastErrorKind` (`E13240..E13259`) for conversions and `MemOpErrorKind` (`E13350..E13364`, Section 14.4) for everything else. `$vmem` has six canonical tiers; the legacy `VmemTier` names map 1:1 to them and aliases (`$tier1_hbm`, `$tier3_nvme`, ...) resolve per [`containers-and-constants.md`](../../conventions/containers-and-constants.md). Sibling libraries: allocators and smart pointers in [`std-mem-library.md`](std-mem-library.md) / [`std-memory-resources-library.md`](std-memory-resources-library.md); slices in the conventions struct/array docs.

## Table of Contents

1. Architecture & safety contract (1.1 verification policy, 1.2 execution classes)
2. Bulk, uninitialized & cryptographic memory ops (2.1 lifetime/construction primitives, 2.2 bit manipulation)
3. Layout, alignment, offset & endianness
4. Raw pointers, strict provenance, `Pin`, `$tny-ptr`
5. `$vmem` cross-tier transfer, DMA, protection & compaction
6. Safety cells, lifetimes, sanitizers (6.1 full cell/guard/`Pin` surface, 6.2 `Any`/`TypeId`, 6.3 sanitizer hooks)
7. Casting matrix & compiler rules (7.1), conversion traits & numeric matrix (7.2)
8. Numeric, enum & lossless casts
9. RTTI, `Any` & `Pod` slice casts
10. Bit-preserving, const, pointer, FFI & `$unsafe` casts
11. State machines (11.1-11.3)
12. DMA/cast pipeline
13. Export
14. Extended reference: edge cases (14.1), thread-safety (14.2), parity (14.3), errors (14.4), migration (14.5), tests (14.6)

---

# 1. ARCHITECTURE & MEMORY/CAST SAFETY CONTRACT (`$std::memops`)

Every memory manipulation and type conversion inside `$vmem` is stratified across static borrow-checked guarantees, fallible runtime validation, and explicit audited `$unsafe` contracts:

| Sub-Namespace | Core Domain | Verification Tier | `$vmem` Tier Affinity |
| :--- | :--- | :--- | :--- |
| **`$std::memops::bulk`** | `mem_copy`, `mem_move`, `mem_set`, `mem_zero`, `secure_zero`, `mem_cmp`, `mem_chr`, `MaybeUninit`, `ManuallyDrop` | Static `$borrow_checker` + overlap/length guards | All Tiers (`$tier0_cache`–`$tier5_storage`) |
| **`$std::memops::layout`** | `size_of`, `align_of`, `stride_of`, `Layout`, `offset_of`, `container_of`, `launder`, `read_unaligned`, endianness | Compile-time `constexpr` + checked arithmetic | Registers / `.rodata` |
| **`$std::memops::ptr`** | `NonNull`, Strict Provenance (`addr`/`with_addr`/`map_addr`), `read_volatile`, `Pin[P]`, `Unpin`, `$tny-ptr` | Linear provenance + `!Pin` immovability | Stack / Registers / 64 KB Slab |
| **`$std::memops::vmem`** | `vmem_migrate`, `vmem_prefetch`, `vmem_dma_copy`, `vmem_protect`, Intel MPK, ARM MTE, `clflushopt`, `$dfrag` | Hardware MMU / MPK / MTE + `$tc` | `$tier0_cache`..`$tier5_storage` |
| **`$std::memops::safety`** | `Cell`, `RefCell`, `OnceCell`, `LazyCell`, `$move`/`$drop`/`forget`, `split_at_mut`, ASan poison, `LeakTracker` | Borrow-state flags + guard pages | `$tier0_cache` / `$tier2_dram` |
| **`$std::memops::cast`** | Master casting rules, `@error.deny(unsafe_pointer_cast)`, error types (`CastError`, `PodCastError`, `AlignmentError`) | Compiler pass + diagnostic engine | Compile-time / Registers |
| **`$std::memops::num_cast`** | `$static_cast`, `lossless_into`, `checked_cast`, `saturating_cast`, `wrapping_cast`, `in_range`, `try_enum_from_int` | Compile-time + overflow/discriminant traps | Registers |
| **`$std::memops::dyn_cast`** | `$upcast`, `$dyn_cast`, `Any::downcast_ref`, `$trait: Zeroable`, `$trait: Pod`, `cast_slice`, `bytes_of` | RTTI table + compile-time padding proof | `.rodata` / Zero-copy views |
| **`$std::memops::lowlevel_cast`** | `bit_cast`, `$const_cast`/`freeze_mut`, `ptr_cast` (align-checked), `$transmute` (`$unsafe`), FFI handle casts | Size/alignment checks + `$unsafe` boundary | Registers / FFI ABI |

## 1.1 Three-Tier Verification Policy & Compiler Directives
1. **`ZeroCostStatic`**: Compile-time size/alignment/type/lifetime proofs (`$static_cast`, `bit_cast`, `$upcast`, `lossless_into`, `freeze_mut`) emit **zero runtime check instructions**.
2. **`CheckedResult`**: Runtime boundary validations (`checked_cast`, `try_enum_from_int`, `$dyn_cast`, `cast_slice`, `ptr_cast`, `vmem_protect`) return `Result[Dst, Err]` cleanly without crashing or UB.
3. **`UnsafeContract`**: Operations bypassing aliasing or layout invariants (`$transmute`, `ptr_cast_unchecked`, `unsafe_cast_const_mut`, `MaybeUninit::assume_init`, `unwrap_unchecked`) require explicit `$unsafe { ... }` blocks and are flagged if `@error.deny(unsafe_pointer_cast)` is active.

## 1.2 Execution classes of the `$std::memops` surface

Hyper-Async contract: no function in this library parks a thread. A call is exactly one of `COMPUTE` (pure-local, returns a value), `ASYNC` (returns `$handle[T]`, completes via `$intr`/`$intr_cycle`) or `SYNC-GATE` (one of the minimal engine gates). The signatures in Sections 5 and 11 are authoritative for the return form; this table fixes the class per group.

| Group | Functions | Class | Reason |
| :--- | :--- | :--- | :--- |
| Bulk byte ops | `mem_copy`, `mem_move`, `mem_set`, `mem_fill`, `mem_zero`, `mem_cmp`, `mem_cmp_const_time`, `mem_chr`, `mem_search`, `mem_count_byte`, `copy_from_slice`, `copy_within`, `mem_swap*`, `uninitialized_*`, `destroy_range` | COMPUTE | in-cache or streaming SIMD; large copies (`> 1 MiB`) use non-temporal stores but remain a synchronous caller-side loop |
| Secure erase | `secure_zero` | SYNC-GATE (constant-time zeroization) | volatile wipe + fence must complete before the buffer can be reused or freed |
| Layout / bit / pointer arithmetic | `size_of`, `align_*`, `offset_of`, `container_of`, `launder`, `swap_bytes`, `to_be`..., `popcount`..., `addr`, `with_addr`, `ptr_*`, `tny_ptr_*`, `read_unaligned` | COMPUTE (most `$comptime`-evaluable) | |
| Volatile MMIO | `read_volatile`, `write_volatile` | COMPUTE | a single load/store the compiler may not elide or reorder against other volatile accesses; ordering fences are `$fence`, not this library |
| Cells / `Pin` / `Any` | `Cell`, `RefCell`, `OnceCell`, `LazyCell`, `Pin`, `Any` | COMPUTE | single-threaded interior mutability; conflicting borrow = `$panic` or `Err`, never a wait |
| Casts | `static_cast`, `lossless_into`, `checked_cast`, `saturating_cast`, `wrapping_cast`, `in_range`, `try_enum_from_int`, `bit_cast`, `ptr_cast`, `dyn_cast`, `from_bytes`, `cast_slice`, `transmute` | COMPUTE | `dyn_cast` is a table lookup (`O(1)` for single inheritance, `O(depth)` for multiple) |
| Tier query / prefetch / tags | `vmem_tier_of`, `vmem_mode`, `vmem_prefetch`, `pkey_set`, `mte_tag_set`, `vmem_stack_snapshot`, `vmem_translate_addr`, `vmem_verify_ref_epoch`, `vmem_oom_headroom_bytes`, `vmem_*_status`, `vmem_*_stats` | COMPUTE | read-only table lookups / single instructions |
| Tier movement | `vmem_migrate`, `vmem_pin_pages`, `vmem_unpin_pages`, `vmem_dma_copy`, `vmem_compact_arena`, `vmem_compact_contiguous`, `vmem_flush_completed_vars`, `vmem_route_compute_and_tier`, `vmem_cross_fetch_coherent` | ASYNC | DMA, page faults, kernel/driver round trips; logical addresses stay invariant while the data moves |
| Protection commit | `vmem_protect` | SYNC-GATE (TLB / page-table commit) | the permission change must be globally visible before it returns |
| Durability | `vmem_flush_cache(.., persist_wb: true)`, `vmem_trigger_hw_checkpoint`, `vmem_resume_hw_checkpoint` | `persist_wb` form and checkpoint slot flip: SYNC-GATE (strict durability fence / atomic commit); the surrounding data movement is ASYNC | |
| Policy setters | `vmem_set_elastic_policy`, `vmem_configure_*`, `vmem_set_async_perf_policy` | COMPUTE (publishes a policy record atomically; effect is applied by the background engine) | |
| Sanitizer hooks | `asan_*`, `guard_page_probe`, `LeakSnapshot::capture` | COMPUTE | no-ops unless the corresponding sanitizer profile is on |

Every `ASYNC` entry above returns `$handle[Result[T, MemOpError]]` (Sections 5, 11); `vmem_prefetch` is fire-and-forget (hint, never fails).


---

# 2. BULK, UNINITIALIZED & CRYPTOGRAPHIC MEMORY OPERATIONS (`$std::memops::bulk`)

High-throughput SIMD/non-temporal memory primitives plus safe uninitialized buffer construction (`MaybeUninit[T]`, `ManuallyDrop[T]`):

```vetra
# Core raw byte/typed bulk memory primitives
$fn:"mem_copy"(*mut void dst, *const void src, usize byte_len) -> Result[$void, AlignmentError];      # Asserts non-overlapping
$fn:"mem_move"(*mut void dst, *const void src, usize byte_len) -> void;                               # Overlap-safe bidirectional SIMD copy
$fn:"mem_set"(*mut uint8 dst, uint8 byte_val, usize byte_len) -> void;
$fn:"mem_fill"[T: Copy](mut &[T] dst, T value) -> void;
$fn:"mem_zero"(mut &[uint8] dst) -> void;
$fn:"secure_zero"(mut &[uint8] secret_buf) -> void;                                                   # Volatile wipe + compiler fence + clflushopt (DCE-immune)
$fn:"mem_cmp"(const &[uint8] lhs, const &[uint8] rhs) -> i32;                                         # <0, 0, >0 lexicographic byte order
$fn:"mem_cmp_const_time"(const &[uint8] lhs, const &[uint8] rhs) -> bool;                             # Timing-side-channel-free equality
$fn:"mem_chr"(const &[uint8] haystack, uint8 needle) -> Option[usize];                                # AVX-512 / SVE2 vectorized scan
$fn:"mem_search"(const &[uint8] haystack, const &[uint8] needle) -> Option[usize];
$fn:"mem_count_byte"(const &[uint8] haystack, uint8 target) -> usize;

# Safe overlapping/disjoint typed slice operations
$fn:"copy_from_slice"[T: Copy](mut &[T] dst, const &[T] src) -> Result[$void, MemOpError];
$fn:"copy_within"[T: Copy](mut &[T] buf, usize src_start, usize src_end, usize dst_start) -> Result[$void, MemOpError];
$fn:"mem_swap"[T](mut &T a, mut &T b) -> void;
$fn:"mem_swap_nonoverlapping"(*mut uint8 a, *mut uint8 b, usize byte_len) -> void;

# Uninitialized storage algorithms (<memory> parity)
$fn:"uninitialized_copy"[T](const &[T] src, mut &[MaybeUninit[T]] dst) -> Result[usize, MemOpError];
$fn:"uninitialized_move"[T](mut &[T] src, mut &[MaybeUninit[T]] dst) -> Result[usize, MemOpError];
$fn:"uninitialized_fill"[T: Clone](mut &[MaybeUninit[T]] dst, const &T val) -> void;
$fn:"uninitialized_default_construct"[T: Default](mut &[MaybeUninit[T]] dst) -> void;
$fn:"destroy_range"[T](mut &[T] slice) -> void;

# Zero-UB uninitialized memory wrapper (replaces uninitialized scalar arrays & placement scratch)
$struct: MaybeUninit[T] {
    $fn:"uninit"() -> MaybeUninit[T];
    $fn:"zeroed"() -> MaybeUninit[T];
    $fn:"new"(T val) -> MaybeUninit[T];
    $fn:"write"(T val) -> mut &T;
    $fn:"as_ptr"() -> *const T;
    $fn:"as_mut_ptr"() -> *mut T;
    $unsafe $fn:"assume_init"() -> T;
    $unsafe $fn:"assume_init_read"() -> T;
    $unsafe $fn:"assume_init_ref"() -> &T;
    $unsafe $fn:"assume_init_mut"() -> mut &T;
    $unsafe $fn:"assume_init_drop"() -> void;
}

# Prevents automatic $drop at scope exit when ownership moves into custom arena/union
$struct: ManuallyDrop[T] {
    $fn:"new"(T val) -> ManuallyDrop[T];
    $fn:"into_inner"(ManuallyDrop[T] slot) -> T;
    $unsafe $fn:"take"(mut &ManuallyDrop[T] slot) -> T;
    $unsafe $fn:"drop"(mut &ManuallyDrop[T] slot) -> void;
}
```

## 2.1 Additional bulk, lifetime and object-construction primitives

```vetra
# C <string.h> / C23 gaps and C++ <memory> / Rust core::ptr parity
$fn:"mem_copy_until"(mut &[uint8] dst, const &[uint8] src, uint8 stop) -> Option[usize];     # memccpy: copies up to and including `stop`, returns bytes copied if found
$fn:"mem_rchr"(const &[uint8] haystack, uint8 needle) -> Option[usize];                       # memrchr
$fn:"mem_set_explicit"(mut &[uint8] dst, uint8 byte_val) -> void;                               # C23 memset_explicit; same guarantee as secure_zero for non-zero fills
$fn:"mem_eq"(const &[uint8] lhs, const &[uint8] rhs) -> bool;                                   # length + content, short-circuits (non-secret data only)
$fn:"copy_nonoverlapping"[T: Copy](const &[T] src, mut &[T] dst) -> Result[$void, MemOpError];     # ptr::copy_nonoverlapping with checked disjointness (ERR_MEM_OVERLAP)
$fn:"write_bytes"[T](mut &[T] dst, uint8 byte_val) -> void;                                    # ptr::write_bytes: fills every byte of the elements (valid only if the pattern is a valid T: T: Zeroable for 0)

# Object lifetime control (std::construct_at / destroy_at / destroy_n, ptr::read / write / drop_in_place)
$unsafe $fn:"ptr_read"[T](*const T src) -> T;                                                   # bitwise move out; the source must not be dropped again
$unsafe $fn:"ptr_write"[T](*mut T dst, T val) -> void;                                          # moves in without dropping the old value
$unsafe $fn:"drop_in_place"[T](*mut T target) -> void;                                          # runs $drop once; target becomes uninitialized
$unsafe $fn:"construct_at"[T, Args](*mut T place, Args args) -> &mut T;                          # std::construct_at: placement construction
$fn:"destroy_at"[T](mut &T obj) -> void;                                                         # alias of drop_in_place for a live &mut T that is then forgotten by the caller
$fn:"destroy_n"[T](mut &[T] items, usize n) -> usize;                                           # destroys the first n elements, returns n
$fn:"uninitialized_copy_n"[T](const &[T] src, usize n, mut &[MaybeUninit[T]] dst) -> Result[usize, MemOpError];
$fn:"uninitialized_value_construct"[T: Default](mut &[MaybeUninit[T]] dst) -> void;
$fn:"uninitialized_fill_n"[T: Clone](mut &[MaybeUninit[T]] dst, usize n, const &T val) -> void;
$fn:"addr_of"[T](const &T place) -> *const T;                                                    # std::addressof, ptr::addr_of!: never calls an overloaded address operator
$fn:"to_address"[P](P ptr_like) -> *const void;                                                  # std::to_address for NonNull / Pin / smart pointers
$unsafe $fn:"start_lifetime_as"[T: Pod](*mut uint8 storage) -> &mut T;                           # C++23: implicit-lifetime object creation over raw bytes
$fn:"discriminant"[E: $enum](const &E value) -> DiscriminantValue[E];                           # mem::discriminant: Eq + Hash on the variant tag only
$fn:"type_name"[T]() -> str;                                                                     # any::type_name, stable per build
$fn:"zeroed"[T: Zeroable]() -> T;                                                                # mem::zeroed (safe because T: Zeroable)

$struct: DiscriminantValue[E] { $field: u64 raw; }

$struct: UnsafeCell[T] {                    # the only language-sanctioned way to mutate through &T; base of Cell/RefCell/Atomic
    $fn:"new"(T val) -> UnsafeCell[T];
    $fn:"get"() -> *mut T;
    $fn:"get_mut"() -> mut &T;
    $fn:"into_inner"() -> T;
}

$struct: PhantomData[T] {}                  # zero-sized marker: variance, drop-check and auto-trait (Send/Sync) influence without storage
```

Notes: `mem_copy` (Section 2 of the original API) debug-checks disjointness and returns `ERR_MEM_OVERLAP` (earlier text called this `CastErrorKind::OverlapFault`; the cast enum has no overlap member by design, it is a memory-op error). `copy_nonoverlapping` is the typed, checked form; `mem_move` is the overlap-safe one (`memmove`). `ptr_write` over an initialised location leaks the old value (never UB); `ptr_read` of the same location twice without `forget` double-drops (the contract that makes it `$unsafe`).

## 2.2 Bit manipulation (`<bit>` parity, `$std::memops::bits`)

All functions are `$comptime`-evaluable pure-local `COMPUTE`; they lower to `popcnt`/`lzcnt`/`tzcnt`/`bsr`/`bsf`/`bswap`/`rol`/`ror`/`pdep`/`pext` (x86-64 with the feature), `cnt`/`clz`/`rbit`+`clz`/`rev`/`ror` (AArch64), or portable branch-free sequences otherwise; results are identical on every target.

| Function | Signature | Defined for | Edge cases |
| :--- | :--- | :--- | :--- |
| `popcount` | `[T: UnsignedInt](T x) -> u32` | `u8..u128` | `popcount(0) == 0` |
| `countl_zero`, `countl_one`, `countr_zero`, `countr_one` | `[T: UnsignedInt](T x) -> u32` | | `countl_zero(0) == T::BITS`; `countr_zero(0) == T::BITS` |
| `bit_width` | `[T: UnsignedInt](T x) -> u32` | | `bit_width(0) == 0`, else `T::BITS - countl_zero(x)` |
| `has_single_bit` | `[T: UnsignedInt](T x) -> bool` | | `false` for `0` |
| `bit_ceil`, `bit_floor` | `[T: UnsignedInt](T x) -> Result[T, MemOpError]` / `T` | | `bit_ceil` overflows -> `ERR_MEM_INVALID_ARGUMENT` (C++: UB); `bit_floor(0) == 0`; `checked_next_power_of_two` alias |
| `rotl`, `rotr` | `[T: UnsignedInt](T x, i32 s) -> T` | | `s` taken modulo `T::BITS`, negative `s` rotates the other way |
| `byteswap` / `swap_bytes` | `[T: Integral](T x) -> T` | | identity for 1-byte types |
| `reverse_bits` | `[T: UnsignedInt](T x) -> T` | | |
| `parallel_deposit`, `parallel_extract` | `[T: UnsignedInt](T x, T mask) -> T` | | `pdep`/`pext`; portable fallback `O(popcount(mask))` |
| `Endian` | `$enum: Endian { Little, Big }`, `NATIVE: Endian` constant | | `NATIVE` is a `$comptime` constant of the compilation target |
| `isolate_lowest_bit`, `clear_lowest_bit` | `[T](T x) -> T` | | `x & -x`, `x & (x - 1)` |

```vetra
$fn:"round_up_pow2_capacity"(u64 want) -> Result[u64, MemOpError] {
    if (want == 0u) { $ret Ok(1u); }
    $ret bit_ceil(want);        # ERR_MEM_INVALID_ARGUMENT if want > 2^63
}

$test: "bit_edge_cases" {
    $assert(popcount(0u64) == 0u32 && countl_zero(0u32) == 32u32 && bit_width(0u8) == 0u32);
    $assert(rotl(0x81u8, 1) == 0x03u8 && rotl(0x81u8, -1) == 0xC0u8);
    $assert(bit_ceil(5u32) == Ok(8u32) && bit_ceil(0x8000_0001u32).is_err());
    $assert(byteswap(0x1122u16) == 0x2211u16);
}
```


---

# 3. LAYOUT, ALIGNMENT, PADDING, OFFSET & ENDIANNESS (`$std::memops::layout`)

Compile-time and runtime type layout reflection, strict power-of-2 alignment calculations, placement provenance laundering, intrusive struct member recovery (`offset_of` / `container_of`), and unaligned/endian-safe I/O:

```vetra
$struct: Layout {
    $field: usize size_bytes;
    $field: usize align_bytes;   # Strictly non-zero power of 2

    $fn:"from_size_align"(usize size, usize align) -> Result[Layout, MemOpError];
    $fn:"new"[T]() -> Layout;
    $fn:"for_value"[T](const &T val) -> Layout;
    $fn:"array"[T](usize count) -> Result[Layout, MemOpError];
    $fn:"size"() -> usize;
    $fn:"align"() -> usize;
    $fn:"extend"(Layout next) -> Result[(Layout, usize), MemOpError];
    $fn:"pad_to_align"() -> Layout;
    $fn:"dangling"() -> NonNull[uint8];
}

# Compile-time & dynamic layout queries
$fn:"size_of"[T]() -> usize;
$fn:"size_of_val"[T](const &T val) -> usize;
$fn:"align_of"[T]() -> usize;
$fn:"align_of_val"[T](const &T val) -> usize;
$fn:"stride_of"[T]() -> usize;                      # size_of rounded up to align_of
$fn:"needs_drop"[T]() -> bool;

# Power-of-2 alignment helpers & aliasing/provenance barriers
$fn:"align_up"(usize addr, usize align) -> Result[usize, AlignmentError];
$fn:"align_down"(usize addr, usize align) -> Result[usize, AlignmentError];
$fn:"is_aligned_to"(usize addr, usize align) -> bool;
$fn:"align_offset"[T](*const T ptr, usize target_align) -> usize;
$fn:"assume_aligned"[N: usize, T](*mut T ptr) -> Result[*mut T, AlignmentError];
$fn:"launder"[T](*mut T p) -> *mut T;             # Prevents speculative devirtualization / stale placement alias caching

# Intrusive structure offsets & endianness conversions
$fn:"offset_of"[StructT](str field_name) -> usize;
$fn:"container_of"[StructT, FieldT](*mut FieldT field_ptr, str field_name) -> *mut StructT;

$fn:"swap_bytes"[T](T val) -> T;
$fn:"to_be"[T](T val) -> T;
$fn:"to_le"[T](T val) -> T;
$fn:"from_be"[T](T val) -> T;
$fn:"from_le"[T](T val) -> T;

$unsafe $fn:"read_unaligned"[T: Copy](*const uint8 src) -> T;
$unsafe $fn:"write_unaligned"[T: Copy](*mut uint8 dst, T val) -> void;
```

---

# 4. RAW POINTERS, STRICT PROVENANCE, `Pin` & `$tny-ptr` (`$std::memops::ptr`)

Models pointer capability provenance cleanly across `compact_64`, `medium_128`, and `extended_256` `$vmem` widths so integer-to-pointer roundtrips never forge out-of-bounds capabilities or break MTE/CHERI hardware tags:

```vetra
$struct: NonNull[T] {
    $field: *mut T inner;

    $fn:"new"(*mut T ptr) -> Option[NonNull[T]];
    $unsafe $fn:"new_unchecked"(*mut T ptr) -> NonNull[T];
    $fn:"dangling"() -> NonNull[T];
    $fn:"as_ptr"() -> *mut T;
    $unsafe $fn:"as_ref"() -> &T;
    $unsafe $fn:"as_mut"() -> mut &T;
    $fn:"cast"[U]() -> NonNull[U];
}

# Strict Provenance pointer manipulation over logical $vmem ONLY (never exposes raw physical RAM/CPU/GPU/Storage addresses; E8307 if raw physical probed)
$fn:"addr"[T](*const T ptr) -> usize;
$fn:"with_addr"[T](*const T ptr, usize new_addr) -> *const T;
$fn:"map_addr"[T, F](*const T ptr, F addr_xform) -> *const T;
$fn:"expose_provenance"[T](*const T ptr) -> usize;
$unsafe $fn:"from_exposed_addr"[T](usize exposed) -> *const T; # Validates exposed fits logical $vmem & active got_epoch (E8307/E8308 otherwise)
$fn:"without_provenance"[T](usize raw_int_addr) -> *const T;
$fn:"dangling_ptr"[T]() -> *mut T;

# Checked vs unsafe pointer arithmetic
$fn:"ptr_offset"[T](*const T ptr, isize count, usize alloc_bound_bytes) -> Result[*const T, MemOpError];
$unsafe $fn:"ptr_add"[T](*mut T ptr, usize count) -> *mut T;
$unsafe $fn:"ptr_sub"[T](*mut T ptr, usize count) -> *mut T;
$unsafe $fn:"byte_offset"[T](*const T ptr, isize byte_delta) -> *const T;
$unsafe $fn:"ptr_diff"[T](*const T end, *const T start) -> isize;
$unsafe $fn:"read_volatile"[T](*const T mmio_src) -> T;
$unsafe $fn:"write_volatile"[T](*mut T mmio_dst, T val) -> void;

# Immovable memory guarantee (for self-referential $async frames & $rob latches)
$trait: Unpin {}

$struct: Pin[P] {
    $field: P pointer;

    $fn:"new"(P ptr) -> Pin[P];                    # Compile error unless *P : Unpin
    $unsafe $fn:"new_unchecked"(P ptr) -> Pin[P];
    $fn:"into_inner"(Pin[P] p) -> P;
    $fn:"as_ref"() -> Pin[&Target];
    $fn:"as_mut"() -> Pin[mut &Target];
    $fn:"get_ref"() -> &Target;
    $fn:"get_mut"() -> mut &Target;
    $unsafe $fn:"map_unchecked_mut"[U, F](F f) -> Pin[mut &U];
}

# 16-bit $tny-ptr slab-local pointer narrowing & checked widening
$fn:"tny_ptr_narrow"(uint64 full_addr, uint64 slab_base_64k) -> Result[uint16, MemOpError];
$fn:"tny_ptr_widen"(uint16 compact_offset, uint64 slab_base_64k) -> uint64;
```

---

# 5. `$vmem` CROSS-TIER TRANSFER, DMA, PROTECTION & COMPACTION (`$std::memops::vmem`)

Direct programmatic control over unified 256-bit `$vmem` memory tiers (`$tier0_cache` L1/L2/L3 -> `$tier1_vram` HBM3 -> `$tier2_dram` DDR5 -> `$tier3_cxl` -> `$tier4_zram` -> `$tier5_storage` NVMe):

| Function / Primitive | Hardware Mechanism | Security & Coherence Effect |
| :--- | :--- | :--- |
| **`vmem_tier_of(&ref)`** | Upper 64-bit tier descriptor lookup | Returns active `VmemTier` enum (`Tier0`..`Tier5`) |
| **`vmem_mode()`** | Control register inspect | Returns `compact_64`, `medium_128`, or `extended_256` |
| **`vmem_migrate(buf, from, to)`** (ASYNC) | Kernel-bypass DMA / HMM engine | Zero-stall hot-page promotion or cold compression |
| **`vmem_prefetch(slice, tier, hint)`** | `PREFETCHT0..NTA` / `PRFM` | Warms L1/L2 or VRAM cache lines without fault |
| **`vmem_pin_pages(slice)` / `vmem_mlock`** | OS page pin + hugepage lock | Guarantees static physical address for PCIe/NVMe DMA |
| **`vmem_dma_copy(dst, src, len)`** | PCIe P2P / NVLink / CXL 3.0 Type 3 | Transfers GPU <-> NIC <-> NVMe bypassing host DRAM |
| **`vmem_protect(region, perm)`** | MMU PTE (`PROT_NONE`/`R`/`W`/`X`) | Enforces red-zone guard pages or W^X JIT sealing |
| **`pkey_set(domain_key, access_bits)`** | Intel MPK (`WRPKRU`) / ARM MPAM | Hardware micro-isolation across worker threads |
| **`mte_tag_set(ptr, tag_4bit)`** | ARMv8.5-A MTE (`STG`) / x86 LAM | Hardware spatial & temporal use-after-free detection |
| **`vmem_flush_cache` / `stream_store_non_temporal`** | `CLFLUSHOPT`/`CLWB`/`MOVNTDQ` | Persistent NVRAM commit & cache-pollution-free streaming |
| **`vmem_compact_arena(&mut arena)`** | `$dfrag` defragmenter | Relocates live shared objects & updates forwarding tables |

```vetra
$enum: VmemAddressMode : uint8 { Compact64 = 0, Medium128 = 1, Extended256 = 2 }
$enum: VmemTier : uint8 { Tier0Cache = 0, Tier1Vram = 1, Tier2Dram = 2, Tier3Cxl = 3, Tier4Zram = 4, Tier5Storage = 5 }
$enum: PagePerm : uint8 { GuardNone = 0, Read = 1, Write = 2, ReadWrite = 3, ReadExec = 5 }

$fn:"vmem_tier_of"[T](const &T target) -> VmemTier;
$fn:"vmem_mode"() -> VmemAddressMode;
$fn:"vmem_migrate"(mut &[uint8] region, VmemTier from_tier, VmemTier to_tier) -> $handle[Result[$void, MemOpError]];     # ASYNC (DMA/HMM engine); logical addresses stay invariant
$fn:"vmem_prefetch"(const &[uint8] region, uint8 locality_hint_0_to_3) -> void;
$fn:"vmem_pin_pages"(mut &[uint8] region, bool prefer_hugepages) -> $handle[Result[uint64, MemOpError]];   # ASYNC (faults pages in); returns DMA bus addr
$fn:"vmem_unpin_pages"(mut &[uint8] region) -> Result[$void, MemOpError];
$fn:"vmem_dma_copy"(mut &[uint8] dst_tier, const &[uint8] src_tier) -> $handle[Result[usize, MemOpError]];   # ASYNC
$fn:"vmem_protect"(mut &[uint8] page_aligned_region, PagePerm perm) -> Result[$void, MemOpError];   # SYNC-GATE: TLB / page-table commit
$fn:"pkey_set"(uint8 protection_key, uint8 perms) -> Result[$void, MemOpError];
$fn:"mte_tag_set"(*mut uint8 gran16_ptr, usize bytes, uint8 tag_4bit) -> *mut uint8;
$fn:"vmem_flush_cache"(const &[uint8] region, bool persist_wb) -> void;
$fn:"stream_store_non_temporal"(mut &[uint64] aligned_dst, const &[uint64] src) -> Result[$void, AlignmentError];
$fn:"vmem_compact_arena"(VmemTier target_tier) -> usize;                                        # Returns reclaimed bytes

# Runtime Introspection Bridges Over Phase-0 __stackpointer__, __addr_trans_table__ & __addr_ref_table__
$enum: CompactionRelocState : uint8 { Active = 0, Sliding = 1, Backpatched = 2, FlushedTombstone = 3, ElasticRerouted = 4, AsyncShadowStaged = 5, CatastrophicFallback = 6 }
$enum: ComputeTarget        : uint8 { CpuCore = 0, GpuSmWarp = 1, NpuTile = 2, HeterogeneousSplit = 3, MpuAccelerator = 4, AllSiliconMesh = 5 }
$enum: BackendPressureKind  : uint8 { Nominal = 0, OomPressure = 1, CpuFullPressure = 2, GpuFullPressure = 3, DualSaturation = 4 }
$enum: DedupDeltaMode       : uint8 { StandaloneUnique = 0, ExactOriginRef = 1, SignedNumericDelta = 2, SparsePatchDelta = 3 }
$enum: CatastrophicFallbackStage : uint8 { HealthyNominal = 0, L1RingInlineDrain = 1, L2CowStandaloneBypass = 2, L3ShadowGotRollback = 3, L4AccelCpuFailover = 4, L5EmergencyWalContained = 5 }
$enum: CloneScaleState      : uint8 { SoloSingleton = 0, ExponentialScalingUp = 1, ShardedActive = 2, DrainingForDespawn = 3 }
$enum: EccFailoverMode      : uint8 { SecdedOnly = 0, ChipkillCrcParity = 1, TmrLockstepAndParity = 2 }
$enum: CheckpointTargetKind : uint8 { SameHostBootRevival = 0, CrossHardwarePortable = 1 }

$struct: StackPointerSnapshot {
    $field: VmemTier tier;
    $field: uint64   sp_top_addr;
    $field: uint64   live_bytes;
    $field: uint64   reclaimable_dead_bytes;
    $field: uint64   contiguous_headroom_bytes;
    $field: uint64   compaction_epoch;
}

$struct: AddrTransEntry {
    $field: uint64        handle_id;
    $field: uint64        old_vaddr;              # Remains invariant logical $vmem address to user code
    $field: uint64        new_vaddr;              # Live physical/mapped backend address across tiers
    $field: uint64        byte_len;
    $field: VmemTier      tier_id;
    $field: ComputeTarget compute_node;
    $field: uint64        epoch_gen;
    $field: CompactionRelocState state;
}

$struct: AddrRefEntry {
    $field: uint64        ref_slot_id;
    $field: uint64        referent_handle_id;
    $field: uint64        ref_site_addr;
    $field: uint64        epoch_gen;
    $field: ComputeTarget compute_affinity;
    $field: bool          is_mutable;
    $field: bool          valid_bit;
}

$struct: CompactionReport {
    $field: uint64   flushed_var_bytes;
    $field: uint64   moved_live_bytes;
    $field: uint32   refs_backpatched;
    $field: uint32   tombstoned_stale_refs;
    $field: uint64   reclaimed_hugepages;
    $field: uint64   post_oom_headroom_bytes;
}

$struct: ElasticRoutePolicy {
    $field: bool     keep_vmem_logical_invariant;
    $field: float64  cpu_high_watermark;
    $field: float64  gpu_high_watermark;
    $field: float64  mem_high_watermark;
    $field: bool     enable_cpu_gpu_compute_spill;
    $field: bool     enable_storage_tier_spill;
    $field: bool     never_halt_while_storage_avail;
}

$struct: ElasticRouteDecision {
    $field: uint64              logical_vmem_addr;
    $field: ComputeTarget       src_compute;
    $field: ComputeTarget       dst_compute;
    $field: VmemTier            src_tier;
    $field: VmemTier            dst_tier;
    $field: BackendPressureKind trigger;
    $field: uint64              bytes_moved;
    $field: uint64              new_epoch;
}

$struct: HeteroCoExecSpec {
    $field: bool   cpu_active;
    $field: bool   gpu_active;
    $field: bool   mpu_npu_active;
    $field: bool   zero_barrier_cross_fetch;
    $field: uint8  cpu_share_pct;
    $field: uint8  gpu_share_pct;
    $field: uint8  mpu_share_pct;
}

$struct: VmemGotRotationStatus {
    $field: uint64 current_got_epoch;
    $field: uint64 rotation_interval_ms;
    $field: uint64 total_rotations;
    $field: bool   vetragot_sealed;
    $field: bool   phys_addr_blocked;
}

$struct: VmemDedupDeltaStats {
    $field: uint64 logical_allocated_bytes;
    $field: uint64 physical_origin_bytes;
    $field: uint64 physical_delta_bytes;
    $field: uint64 saved_bytes;
    $field: uint64 shared_origin_count;
    $field: uint64 delta_linked_count;
    $field: uint64 cow_splits_total;
}

$struct: VmemAsyncPerfPolicy {
    $field: uint8  bg_bw_cap_pct;
    $field: uint32 anti_thrash_cooldown_us;
    $field: bool   zero_stw_ebr;
    $field: bool   hw_fastpath_no_syscall;
    $field: bool   shadow_cow_prestage;
    $field: bool   catastrophic_wal_enable;
    $field: CatastrophicFallbackStage active_fallback_stage;
}

$struct: HostVmemSingletonStatus {
    $field: uint64 host_ctrl_id;
    $field: uint64 task_namespace_id;
    $field: uint32 attached_tasks_count;
    $field: bool   singleton_lease_active;
    $field: bool   cross_file_dedup_enabled;
    $field: uint64 cross_task_saved_bytes;
}

$struct: SubsystemClonePolicy {
    $field: bool   async_exponential_spawn;
    $field: float64 spawn_high_wm;
    $field: float64 despawn_solo_wm;
    $field: uint32 despawn_cooldown_ms;
    $field: uint32 warm_pool_min;
    $field: uint32 max_clones_per_host;
}

$struct: HwExecutionCheckpointPolicy {
    $field: EccFailoverMode ecc_mode;
    $field: uint32 ecc_scrub_interval_ms;
    $field: uint32 ecc_retire_ce_threshold;
    $field: bool   tmr_control_tables;
    $field: bool   ckpt_enable;
    $field: uint32 ckpt_interval_ms;
    $field: bool   single_atomic_overwrite;
    $field: bool   lossless_hypercompress;
    $field: bool   aead_backend_only;
    $field: bool   boot_adjacent_hot_zone;
    $field: bool   delete_on_success;
    $field: uint32 fault_retention_sec;     # User-chosen [1800..604800] (30 min to 7 days)
    $field: bool   auto_reap_expired;
    $field: bool   portable_isa_neutral;
}

$struct: HwCheckpointManifest {
    $field: uint64 task_namespace_id;
    $field: uint8  active_ping_pong_slot;   # 0 = Slot A, 1 = Slot B (1 logical ckpt per task)
    $field: uint64 raw_logical_bytes;
    $field: uint64 hypercompressed_bytes;
    $field: bool   aead_verified;
    $field: uint64 expires_at_unix_sec;     # 0 while running; deleted immediately on clean exit
}

$fn:"vmem_stack_snapshot"(VmemTier tier) -> StackPointerSnapshot;
$fn:"vmem_flush_completed_vars"(VmemTier tier, bool scrub_zero <- true) -> uint64;
$fn:"vmem_compact_contiguous"(VmemTier tier, bool coalesce_hugepages <- true) -> $handle[Result[CompactionReport, MemOpError]];   # ASYNC
$fn:"vmem_translate_addr"(uint64 old_or_logical_vaddr) -> Result[AddrTransEntry, MemOpError];
$fn:"vmem_verify_ref_epoch"(uint64 ref_slot_id, uint64 expected_epoch) -> Result[AddrRefEntry, MemOpError];
$fn:"vmem_oom_headroom_bytes"(VmemTier tier) -> uint64;
$fn:"vmem_set_elastic_policy"(ElasticRoutePolicy policy) -> Result[$void, MemOpError];
$fn:"vmem_route_compute_and_tier"(uint64 logical_vmem_addr, uint64 bytes, ComputeTarget target_compute, VmemTier target_tier) -> $handle[Result[ElasticRouteDecision, MemOpError]];   # ASYNC
$fn:"vmem_sample_saturation"() -> $tuple[BackendPressureKind, float64, float64, float64];
$fn:"vmem_enable_hetero_mesh_coexec"(HeteroCoExecSpec spec) -> Result[$void, MemOpError];
$fn:"vmem_cross_fetch_coherent"(uint64 logical_vmem_addr, uint64 bytes, ComputeTarget requester, VmemTier resident_tier) -> $handle[Result[AddrTransEntry, MemOpError]];   # ASYNC
# Sanitized epoch health only; NEVER reveals sealed __vetragot__ linking offsets
$fn:"vmem_got_rotation_status"() -> VmemGotRotationStatus;
$fn:"vmem_dedup_delta_stats"(VmemTier tier) -> VmemDedupDeltaStats;
$fn:"vmem_configure_delta_dedup"(bool enable_exact_dedup <- true, bool enable_pm_delta <- true, float64 max_delta_ratio <- 0.25) -> Result[$void, MemOpError];
$fn:"vmem_set_async_perf_policy"(VmemAsyncPerfPolicy policy) -> Result[$void, MemOpError];
$fn:"vmem_catastrophic_fallback_status"() -> CatastrophicFallbackStage;
$fn:"vmem_host_singleton_status"() -> HostVmemSingletonStatus;
$fn:"vmem_configure_async_clones"(SubsystemClonePolicy policy) -> Result[$void, MemOpError];
$fn:"vmem_active_clone_counts"() -> $tuple[CloneScaleState, uint32, uint32, uint32];
$fn:"vmem_configure_ecc_and_checkpoint"(HwExecutionCheckpointPolicy policy) -> Result[$void, MemOpError];
$fn:"vmem_trigger_hw_checkpoint"(uint64 task_namespace_id) -> $handle[Result[HwCheckpointManifest, MemOpError]];   # ASYNC data movement; slot flip is the atomic commit gate
$fn:"vmem_resume_hw_checkpoint"(uint64 task_namespace_id, CheckpointTargetKind target) -> $handle[Result[HwCheckpointManifest, MemOpError]];   # ASYNC
$fn:"vmem_ecc_failover_stats"() -> $tuple[uint64, uint64, uint32, uint64];
```

> **Reconciled with the engine API (R2 audit, R2-B1-05)**: the authoritative public `$std::vmem` surface is [`memory-safety.md`](../../engines/memory-safety.md) Sections 17.2-17.4 (`vmem_migrate[T]($mut_ref Buffer[T], VmemTier target) -> Result[void, VmemFailure]`, `vmem_prefetch[T]($ref Buffer[T], VmemTier target, uint32 lookahead)`, `vmem_pin[T]($ref Buffer[T]) -> Result[PinGuard[T], VmemFailure]`). The `$std::memops::vmem` functions above are the *untyped byte-region* lowerings of the same operations: `vmem_migrate` (source tier is implied by the region; `from_tier` is a checked assertion, mismatch -> `ERR_MEM_INVALID_ARGUMENT`), `vmem_prefetch` (the `locality_hint_0_to_3` maps to `lookahead` / T0..NTA), and `vmem_pin_pages` (the region form of `vmem_pin`, returning the opaque DMA bus handle instead of a `PinGuard`, which is the recommended RAII form). Every `VmemFailure` raised by the engine surfaces here wrapped as `MemOpError` with kind `ERR_MEM_VMEM_SYSTEM` (or `ERR_MEM_PIN_LIMIT` / `ERR_MEM_TIER_UNAVAILABLE` for the matching engine errors; cause preserved); new code should prefer the typed `Buffer[T]` forms.

---

# 6. MEMORY SAFETY CELLS, LIFETIMES & SANITIZER INTRINSICS (`$std::memops::safety`)

Checked interior mutability primitives (`Cell`, `RefCell`, `OnceCell`, `LazyCell`), explicit move/swap/drop intrinsics, disjoint borrow splitters, ASan shadow memory poisoning, and leak auditing:

```vetra
# Interior mutability with compile/runtime aliasing checks
$struct: Cell[T: Copy] {
    $fn:"new"(T val) -> Cell[T];
    $fn:"get"() -> T;
    $fn:"set"(T val) -> void;
    $fn:"replace"(T val) -> T;
    $fn:"swap"(&Cell[T] other) -> void;
}

$struct: RefCell[T] {
    $fn:"new"(T val) -> RefCell[T];
    $fn:"borrow"() -> Ref[T];                     # $panic on active mutable borrow
    $fn:"try_borrow"() -> Result[Ref[T], BorrowError];
    $fn:"borrow_mut"() -> RefMut[T];              # $panic on any active borrow
    $fn:"try_borrow_mut"() -> Result[RefMut[T], BorrowMutError];
}

$struct: OnceCell[T] {
    $fn:"new"() -> OnceCell[T];
    $fn:"get"() -> Option[&T];
    $fn:"set"(T val) -> Result[$void, T];
    $fn:"get_or_init"[F](F init_fn) -> &T;
}

$struct: LazyCell[T, F] {
    $fn:"new"(F init_fn) -> LazyCell[T, F];
    $fn:"force"(cell: &LazyCell[T, F]) -> &T;
}

# Ownership, lifetime, and disjoint slice splitting intrinsics
$fn:"replace"[T](mut &T dest, T src) -> T;
$fn:"take"[T: Default](mut &T dest) -> T;
$fn:"swap"[T](mut &T a, mut &T b) -> void;
$fn:"forget"[T](T val) -> void;                        # Safely leaks ownership WITHOUT triggering destructor
$fn:"split_at_mut"[T](mut &[T] slice, usize mid) -> Result[(mut &[T], mut &[T]), MemOpError];
$fn:"split_disjoint_mut"[T](mut &[T] slice, usize idx_a, usize idx_b) -> Result[(mut &T, mut &T), MemOpError];
$fn:"as_chunks"[N: usize, T](const &[T] slice) -> (&[Arr[T:N]], &[T]);

# AddressSanitizer (ASan) shadow-byte poisoning & Guard Page / Leak auditing
$fn:"asan_poison_region"(const &[uint8] dead_region) -> void;
$fn:"asan_unpoison_region"(mut &[uint8] live_region) -> void;
$fn:"guard_page_probe"(usize stack_headroom_bytes) -> bool;

$struct: LeakSnapshot {
    $field: usize live_allocations;
    $field: usize live_bytes;
    $fn:"capture"() -> LeakSnapshot;
    $fn:"delta_bytes"(&LeakSnapshot baseline) -> isize;
}
```

## 6.1 Full cell, borrow-guard and `Pin` method surface

| Type | Additional methods | Panics / errors | Notes |
| :--- | :--- | :--- | :--- |
| `Cell[T: Copy]` | `take() -> T` (`T: Default`), `into_inner()`, `update(Fn(T) -> T) -> T`, `from(T)`, `as_ptr()` | none | `!Sync`; `Cell[T]` is `UnsafeCell[T]` + `T: Copy` get/set |
| `RefCell[T]` | `replace(T) -> T`, `replace_with(Fn(&mut T) -> T) -> T`, `swap(&RefCell[T])`, `take()`, `into_inner()`, `get_mut() -> mut &T` (static exclusivity: no runtime flag), `try_borrow*`; guards: `Ref::map`, `Ref::map_split`, `Ref::clone`, `RefMut::map`, `RefMut::map_split` | `borrow`/`borrow_mut` `$panic` with the first conflicting borrow site recorded (debug); `try_*` return `BorrowError`/`BorrowMutError` (`ERR_MEM_BORROW_CONFLICT`) | state word: `0` free, `n > 0` readers, `-1` writer; `isize` counter, overflow of readers is `$panic` |
| `OnceCell[T]` | `get_mut`, `take`, `into_inner`, `get_or_try_init[E](Fn() -> Result[T, E]) -> Result[&T, E]`, `set` returns `Err(val)` if already set | re-entrant `get_or_init` from inside its own initialiser `$panic`s (`ERR_MEM_ONCE_REENTRANT`) | thread-safe counterparts: `OnceLock`/`LazyLock` in [`std-sync-library.md`](std-sync-library.md) |
| `LazyCell[T, F]` | `get(&LazyCell) -> Option[&T]` (no forcing), `force_mut`, `into_inner() -> Result[T, F]` | init panic poisons the cell: later `force` `$panic`s with the original payload | `Deref` forces |
| `UnsafeCell[T]` | Section 2.1 | | |
| `Pin[P]` | `Pin::static_ref(&T)`, `set(Target)` (drops and replaces in place), `as_deref_mut`, `into_ref`, `Pin::new` requires `Target: Unpin` | `new_unchecked` contract: the pointee is never moved or invalidated before its `$drop` has run | self-referential `$async` frames are pinned by the scheduler; user code needs `Pin` only for manual state machines and intrusive lists |
| `PhantomPinned` | marker that makes a type `!Unpin` | | |

```vetra
# Worked example: lazily built, fallible, single-threaded lookup table (OnceCell::get_or_try_init).
$class: "RouteTable" {
    $field: OnceCell[HashMap[str, u16]] cache;

    $fn:"lookup"(str host) -> Result[Option[u16], MemOpError] {
        $var: &HashMap[str, u16] t <- $cslf.cache.get_or_try_init($lambda: load_routes_from_rodata())?;
        $ret Ok(t.get(&host).copied());
    }
}

# Worked example: splitting disjoint borrows of one slice (split_at_mut) to swap halves without copying.
$fn:"swap_halves"[T](mut &[T] xs) -> Result[$void, MemOpError] {
    $var: usize mid <- xs.len() / 2;
    $var: (mut &[T], mut &[T]) (a, b) <- split_at_mut(xs, mid)?;
    for (i in 0..mid) { mem_swap(&mut a[i], &mut b[i]); }
    $ret Ok(());
}
```

## 6.2 `Any`, `TypeId` and type-name reflection

```vetra
$struct: TypeId { $field: u128 hash; $fn:"of"[T]() -> TypeId; }                 # stable within one build; never persisted (use schema fingerprints for storage)

$trait: Any {                                                                    # implemented automatically by every 'static (lifetime-free) type
    $fn:"type_id"() -> TypeId;
}

$fn:"any_is"[T](const &dyn Any a) -> bool;
$fn:"any_cast_ref"[T](const &dyn Any a) -> Result[&T, MemOpError];                # ERR_MEM_BAD_CAST
$fn:"any_cast_mut"[T](mut &dyn Any a) -> Result[mut &T, MemOpError];
$fn:"any_cast_own"[T]($own dyn Any a) -> Result[$own T, $own dyn Any];          # returns the box back on mismatch (Box<dyn Any>::downcast)
```

`TypeId` equality is a 128-bit compare (collision probability `2^-128`, hash of the monomorphised type's canonical name plus crate/module fingerprint). A type holding non-`'static` borrows is not `Any`. Execution class: COMPUTE.

## 6.3 Sanitizer and diagnostics hooks (completion)

| Function | Purpose | Active when |
| :--- | :--- | :--- |
| `asan_poison_region`, `asan_unpoison_region` | shadow-byte control (existing) | `--sanitize=address` |
| `asan_region_is_poisoned(&[u8]) -> Option[usize]` | first poisoned offset | `--sanitize=address` |
| `msan_mark_initialized(&[u8])`, `msan_check_initialized(&[u8])` | MemorySanitizer-style uninitialised-read tracking over `MaybeUninit` | `--sanitize=memory` |
| `tsan_annotate_happens_before(addr)`, `tsan_annotate_happens_after(addr)` | teach the race detector about custom synchronisation | `--sanitize=thread` |
| `guard_page_probe` | stack headroom (existing) | always |
| `LeakSnapshot::{capture, delta_bytes, report}` | allocation accounting; `report()` lists top-N allocation sites | `--leak-check` |
| `mem_poison_pattern(&mut [u8], u8 pattern)` | fills freed/uninitialised memory with `0xDD`/`0xCD`-style patterns in `$dev` | `$dev` profile |

All are no-ops (compile to nothing) when the sanitizer is off; Valgrind client requests are N-A (Vetra's checkers are in-tree). Interaction with MTE/MPK: poisoning composes with `mte_tag_set` (a poisoned granule is retagged with the reserved tag `0xF`).


---

# 7. COMPLETE SAFETY TYPE CASTING MATRIX & COMPILER RULES (`$std::memops::cast`)

Every type conversion in Vetra maps to a distinct, explicit operator or standard library function—eliminating silent C-style `(Type)val` ambiguity:

| Cast Mechanism | Safety Tier | What It Converts | Failure Handling |
| :--- | :--- | :--- | :--- |
| **`lossless_into` / `From`** | `ZeroCostStatic` | Lossless numeric widening (`i16->i32`), subtype lifting | Compile-time guaranteed; never fails |
| **`$static_cast[Dst]`** | `ZeroCostStatic` | Compile-time scalar conversions, enum -> int, base upcast | Compile-time type check; `@warn` on narrowing |
| **`checked_cast[Dst]` / `try_into`** | `CheckedResult` | Signed/unsigned cross-casts, narrowing, float->int | Returns `Result[Dst, CastError]` on overflow/NaN |
| **`saturating_cast[Dst]`** | `ZeroCostStatic` | Out-of-range ints / floats clamped to `[Dst::MIN..Dst::MAX]` | Clamps deterministically (NaN -> `0`) |
| **`wrapping_cast[Dst]`** | `ZeroCostStatic` | Modular two's-complement bit truncation / wraparound | Explicit bitwise wrap; zero UB |
| **`in_range[Dst](val)`** | `ZeroCostStatic` | Checks if integer `val` fits cleanly inside `Dst` range | Returns `bool` (C++20 `std::in_range`) |
| **`try_enum_from_int[E]`** | `CheckedResult` | Raw integer discriminant -> safe `$enum` variant | Returns `Result[E, CastError]` on invalid tag |
| **`$upcast[Base]`** | `ZeroCostStatic` | `&Derived` -> `&Base` or `dyn BaseTrait` | Always succeeds; zero runtime cost |
| **`$dyn_cast[Dst]`** | `CheckedResult` | `&Base` / `&dyn Trait` -> `Result[&Dst, MemOpError]` | RTTI descriptor verification; safe fail |
| **`any_cast_ref[T]` / `any_cast_mut[T]`** | `CheckedResult` | `&Any` / `mut &Any` -> `Result[&T, MemOpError]` | TypeId match check |
| **`cast_slice[A, B]` (`Pod`)** | `CheckedResult` | `&[A]` -> `Result[&[B], PodCastError]` (`bytes_of`/`from_bytes`) | Alignment + exact size divisibility + `Pod` trait |
| **`bit_cast[Dst, Src]`** | `ZeroCostStatic` | Equal-sized value bit reinterpretation (`f32 <-> u32`) | Compile error if `size_of[Src] != size_of[Dst]` or non-`Pod` |
| **`freeze_mut` (`$const_cast`)** | `ZeroCostStatic` | `mut &T` -> `&T` safe mutability freeze (and `$unsafe` FFI reverse) | Safe freeze zero cost; `$unsafe` `.rodata` write traps |
| **`ptr_cast[Dst]`** | `CheckedResult` | `*mut Src` -> `Result[*mut Dst, AlignmentError]` | Runtime alignment + capability bounds verification |
| **`$transmute[Src, Dst]`** | `UnsafeContract` | Arbitrary equal-sized raw bit reinterpretation (`$unsafe` only) | Compile-time size check + `# SAFETY` audit required |

## 7.1 Compiler Safety Rules & Cross-Tier Prohibition
- **`@error.deny(unsafe_pointer_cast)`**: Rejects all `$unsafe` raw pointer casts, `ptr_cast_unchecked`, and `$transmute` at compile time across safety-critical modules.
- **No Unchecked Implicit Narrowing**: Assigning `i64` -> `i32` or `f64` -> `f32` without `checked_cast`, `saturating_cast`, or `wrapping_cast` produces compiler warning/error `[E1042: implicit narrowing conversion]`.
- **Cross-Tier `$vmem` Cast Prohibition**: Casting a CPU-local stack pointer into a Tier-1 VRAM GPU kernel or DMA descriptor without `vmem_pin_pages` + uniform capability verification is statically rejected.

```vetra
@error_band("E13240..E13259")
$enum: CastErrorKind : uint16 {
    Overflow          = 13241,
    Underflow         = 13242,
    SignLoss          = 13243,
    PrecisionLoss     = 13244,
    NanOrInfinity     = 13245,
    InvalidEnumTag    = 13246,
    AlignmentMismatch = 13247,
    SizeNotDivisible  = 13248,
    CapabilityDenied  = 13249
}

$struct: CastError {
    $field: CastErrorKind kind;
    $field: str src_type;
    $field: str dst_type;
    $field: String detail;
}

$struct: AlignmentError {
    $field: uint64 actual_addr;
    $field: usize required_align;
}

$struct: PodCastError {
    $field: CastErrorKind reason;
    $field: usize src_bytes;
    $field: usize dst_align;
}
```

## 7.2 Conversion traits and the standard `as` interplay

| Trait | Signature | Contract | Rust / C++ / Java / Python parity |
| :--- | :--- | :--- | :--- |
| `From[S]` / `Into[D]` | `from(S) -> Self`, `into() -> D` (blanket `Into` from `From`) | infallible, lossless, side-effect free, `O(size)` | `From`/`Into`; C++ converting constructor; Java `valueOf`/widening |
| `TryFrom[S]` / `TryInto[D]` | `try_from(S) -> Result[Self, E]` | fallible but pure; `E` is `CastError` for numerics | `TryFrom`; C++ `narrow` (GSL); Java `Math.toIntExact` |
| `AsRef[T]` / `AsMut[T]` | `as_ref() -> &T` | cheap reference-to-reference conversion | `AsRef`; C++ `operator const T&`; Python `__fspath__`-style |
| `Borrow[B]` / `ToOwned` | `borrow() -> &B`, `to_owned() -> Owned` | `Borrow` guarantees `Hash`/`Eq`/`Ord` agree with the owned type (used by `HashMap` lookups) | `Borrow`/`ToOwned`/`Cow` |
| `FromStr` | `from_str(&str) -> Result[Self, E]` | text parse, see strings library | `FromStr`, `std::from_chars`, `int()` |
| `Display` -> `ToString` | `to_string() -> String` | blanket impl | `ToString`, `std::to_string`, `str()` |
| `Default` | `default() -> Self` | | `Default`, value-initialisation |

Numeric casting matrix of the **library** functions (Section 8), complementing the language `as` operator (which truncates integers two's-complement and rounds int->float to nearest-even, see [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) narrowing row):

| From -> To | `lossless_into` | `checked_cast` | `saturating_cast` | `wrapping_cast` |
| :--- | :--- | :--- | :--- | :--- |
| `i8 -> i16/i32/i64/i128`, `u8 -> u16..u128`, `u8 -> i16..`, `f32 -> f64`, `bool -> int`, `char8 -> u32`/`char32` (scalar only) | yes | always `Ok` | identity | identity |
| `i64 -> i32`, `u64 -> u32` | no | `Err(Overflow)`/`Err(Underflow)` out of range | clamps to `Dst::MIN/MAX` | modulo `2^N` |
| `i32 -> u32`, `u32 -> i32` | no | `Err(SignLoss)` when negative / above `i32::MAX` | clamps to `0` / `i32::MAX` | reinterpret |
| `f64 -> i32` | no | `Err(NanOrInfinity)` for NaN/inf, `Err(Overflow)` out of range; **truncates toward zero** | clamps, `NaN -> 0` | not defined (compile error) |
| `i64 -> f64`, `u64 -> f32` | only when exactly representable (checked at `$comptime` for constants) | `Err(PrecisionLoss)` if `abs(x) > 2^53` (`2^24` for `f32`) | nearest, ties-to-even (never fails) | n/a |
| `f64 -> f32` | no | `Err(Overflow)` if finite -> inf; `Err(PrecisionLoss)` optional via `exact: true` | rounds to nearest, finite overflow clamps to `+-f32::MAX` | n/a |
| `usize/isize <-> u64/i64` | yes on 64-bit targets, `checked_cast` on 32-bit targets (`$comptime` selects) | | | |
| `char32 -> char8/char16` | no | `Err` if not encodable in one unit | n/a | n/a |
| `int -> $enum` | no | `try_enum_from_int` (`Err(InvalidEnumTag)`) | n/a | n/a |
| `$enum -> int` | `enum_to_int` | | | |

```vetra
$fn:"checked_index_from_wire"(u32 wire_idx, usize len) -> Result[usize, CastError] {
    $var: usize idx <- checked_cast[usize](wire_idx)?;      # lossless on 64-bit; Ok(...) always
    if (idx >= len) { $ret Err(CastError { kind: CastErrorKind::Overflow, src_type: "u32", dst_type: "index", detail: String::from_literal("index beyond slice") }); }
    $ret Ok(idx);
}

$test: "cast_matrix_corners" {
    $assert(checked_cast[i8](127I32) == Ok(127I8) && checked_cast[i8](128I32).is_err());
    $assert(saturating_cast[u8](-5I32) == 0u8 && saturating_cast[u8](300I32) == 255u8);
    $assert(wrapping_cast[u8](300I32) == 44u8);
    $assert(saturating_cast[i32](f64::NAN) == 0I32 && checked_cast[i32](f64::NAN).unwrap_err().kind == CastErrorKind::NanOrInfinity);
    $assert(checked_cast[u32](-1I32).unwrap_err().kind == CastErrorKind::SignLoss);
    $assert(in_range[u16](65535I64) && !in_range[u16](65536I64));
}
```


---

# 8. NUMERIC, ENUM & LOSSLESS VALUE CASTS (`$std::memops::num_cast`)

```vetra
$enum: RoundingMode : uint8 {
    TruncateZero = 0,
    NearestEven  = 1,
    FloorNegInf  = 2,
    CeilPosInf   = 3
}

# Lossless trait conversions (never fail at runtime)
$trait: IntoVal[Dst] { $fn:"into_val"() -> Dst; }
$trait: TryIntoVal[Dst, E] { $fn:"try_into_val"() -> Result[Dst, E]; }

$fn:"static_cast"[Dst, Src](Src val) -> Dst;
$fn:"lossless_into"[Dst, Src](Src val) -> Dst;

# Checked, Saturating, Wrapping & Range Verification
$fn:"checked_cast"[Dst, Src](Src val) -> Result[Dst, CastError];
$fn:"saturating_cast"[Dst, Src](Src val) -> Dst;
$fn:"wrapping_cast"[Dst, Src](Src val) -> Dst;
$fn:"in_range"[Dst, Src](Src val) -> bool;                               # C++20 std::in_range parity
$fn:"float_round_cast"[Dst, Flt](Flt val, RoundingMode mode) -> Result[Dst, CastError];

# Safe Enum <-> Integer discriminant validation
$fn:"enum_to_int"[IntT, EnumT](EnumT e) -> IntT;
$fn:"try_enum_from_int"[EnumT, IntT](IntT raw_discriminant) -> Result[EnumT, CastError];

# Practical Example:
$fn:"parse_port_checked"(i64 user_input) -> Result[uint16, CastError] {
    if (!in_range[uint16](user_input)) {
        $ret checked_cast[uint16](user_input);   # Produces CastError(Overflow / SignLoss)
    }
    $ret checked_cast[uint16](user_input);       # Guaranteed Ok(uint16)
}
```

---

# 9. POLYMORPHIC RTTI, `$typeid`, `Any` & ZERO-COPY `Pod` SLICE CASTS (`$std::memops::dyn_cast`)

Whereas C erases type identity after compilation (leaving raw `void*` pointers with zero knowledge of what object lies in memory), polymorphic `$cls` hierarchies and `dyn Trait` fat pointers embed immutable `.rodata` **`TypeInfo` RTTI descriptors** (`vtable[-1]`) alongside base-offset DAG tables. This enables runtime concrete-type inspection (`$typeid`), safe checked `$dyn_cast` / `$dyn_cast_mut` (including sibling and cross-casts across multiple parents), `is_instance[Dst]`, and zero-UB `Pod` / `Zeroable` byte slice reinterpretation:

```vetra
# Markers verified at compile time (compiler rejects structs containing padding bytes or bool/ref fields from Pod)
$trait: Zeroable {}       # All-zero bit pattern represents a valid instance of Self
$trait: Pod: Zeroable + Copy {}   # No uninitialized padding, valid for arbitrary bit pattern

# Checked Hierarchy Upcast & Downcast
$fn:"upcast"[Base, Derived](const &Derived d) -> &Base;
$fn:"dyn_cast"[Dst, Base](const &Base base_ref) -> Result[&Dst, MemOpError];
$fn:"dyn_cast_mut"[Dst, Base](mut &Base base_ref) -> Result[mut &Dst, MemOpError];
$fn:"is_instance"[Dst, Base](const &Base base_ref) -> bool;

# Safe Zero-Copy Slice & Struct Reinterpretation
$fn:"bytes_of"[T: Pod](const &T val) -> &[uint8];
$fn:"bytes_of_mut"[T: Pod](mut &T val) -> mut &[uint8];
$fn:"from_bytes"[T: Pod](const &[uint8] raw) -> Result[&T, PodCastError];
$fn:"from_bytes_mut"[T: Pod](mut &[uint8] raw) -> Result[mut &T, PodCastError];
$fn:"cast_slice"[A: Pod, B: Pod](const &[A] src) -> Result[&[B], PodCastError];
$fn:"cast_slice_mut"[A: Pod, B: Pod](mut &[A] src) -> Result[mut &[B], PodCastError];

# Practical Example: Zero-Copy Network Header Cast
$struct: NetPacketHdr {   # Compiler proves Pod: packed 8 bytes, zero padding
    $field: uint16 src_port_be;
    $field: uint16 dst_port_be;
    $field: uint32 seq_no_be;
}

$fn:"decode_hdr_zero_copy"(const &[uint8] rx_pkt) -> Result[(uint16, uint32), PodCastError] {
    $var: &NetPacketHdr hdr <- from_bytes[NetPacketHdr](rx_pkt)?;
    $ret Ok((from_be(hdr.dst_port_be), from_be(hdr.seq_no_be)));
}
```

---

# 10. BIT-PRESERVING, CONST, POINTER, FFI & `$unsafe` CASTS (`$std::memops::lowlevel_cast`)

```
                       +-------------------------------+
                       | Low-Level & Bit Reinterpret   |
                       +---------------+---------------+
                                       |
         +-----------------------------+-----------------------------+
         v                             v                             v
+-----------------+          +-------------------+         +--------------------+
| bit_cast[D, S]  |          | ptr_cast[D](ptr)  |         | $transmute[S, D]   |
| Safe value copy |          | Align+Bounds chk  |         | $unsafe block ONLY |
| size_of(D)==(S) |          | Result[*mut D]    |         | Audited by linter  |
+-----------------+          +-------------------+         +--------------------+
```

```vetra
# 1. Bit-preserving value reinterpretation (C++20 std::bit_cast: compile-time evaluable, zero aliasing UB)
$fn:"bit_cast"[Dst: Pod, Src: Pod](Src src_val) -> Dst;      # Compile error if size_of[Dst] != size_of[Src]

# 2. Mutability / Qualifier narrowing & guarded FFI escape
$fn:"freeze_mut"[T](mut &T r) -> &T;                         # Always safe (as_const)
$unsafe $fn:"unsafe_cast_const_mut"[T](const &T r) -> mut &T; # Documented C-FFI escape; hardware traps on .rodata

# 3. Alignment-checked vs Unchecked Pointer Casts
$fn:"ptr_cast"[Dst, Src](*mut Src ptr, usize alloc_bytes) -> Result[*mut Dst, AlignmentError];
$unsafe $fn:"ptr_cast_unchecked"[Dst, Src](*mut Src ptr) -> *mut Dst;

# 4. Raw Unsafe Transmute & TransmuteCopy (rejected when @error.deny(unsafe_pointer_cast) active)
$unsafe $fn:"transmute"[Src, Dst](Src value) -> Dst;         # Requires size_of[Src] == size_of[Dst]
$unsafe $fn:"transmute_copy"[Src, Dst](const &Src value) -> Dst;

# 5. Native <-> C FFI Handle Casts
$struct: OpaqueHandle { $field: *void raw_ptr; }
$fn:"into_raw_handle"[T]($own T boxed_obj) -> *mut void;
$unsafe $fn:"from_raw_handle"[T](*mut void handle) -> $own T;
```

---

# 11. FORMAL STATE MACHINES (`$stmac`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## 11.1 `$vmem` Memory Region & Protection Lifecycle FSM (`vmem_region_lifecycle_fsm`)
```vetra
$struct: $state_mem_uninit           { $id: 0; $name: "MEM_UNINITIALIZED"; $byte_size: usize; }
$struct: $state_mem_initialized      { $id: 1; $name: "MEM_INITIALIZED_OWNED"; }
$struct: $state_mem_borrowed_shared  { $id: 2; $name: "MEM_BORROWED_SHARED"; $reader_cnt: uint32; }
$struct: $state_mem_borrowed_excl    { $id: 3; $name: "MEM_BORROWED_EXCLUSIVE"; }
$struct: $state_mem_pinned_dma       { $id: 4; $name: "MEM_PINNED_DMA_LOCKED"; $bus_addr: uint64; }
$struct: $state_mem_scrubbed_zero    { $id: 5; $name: "MEM_SECURE_SCRUBBED"; }
$struct: $state_mem_released         { $id: 6; $name: "MEM_RELEASED_TO_VMEM"; }

$stmac: ($name <- "vmem_region_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_mem_uninit;

    $transition: ($from <- &$state_mem_uninit, $to <- &$state_mem_initialized, $guard <- (all_bytes_written == true)) {
        $current_state <- &$state_mem_initialized;
    }
    $transition: ($from <- &$state_mem_initialized, $to <- &$state_mem_borrowed_shared, $guard <- (shared_borrow_req == true)) {
        $current_state <- &$state_mem_borrowed_shared;
    }
    $transition: ($from <- &$state_mem_initialized, $to <- &$state_mem_borrowed_excl, $guard <- (mut_borrow_req == true)) {
        $current_state <- &$state_mem_borrowed_excl;
    }
    $transition: ($from <- &$state_mem_borrowed_excl, $to <- &$state_mem_pinned_dma, $guard <- (dma_pin_requested == true)) {
        $current_state <- &$state_mem_pinned_dma;
    }
    $transition: ($from <- &$state_mem_pinned_dma, $to <- &$state_mem_initialized, $guard <- (dma_unpinned == true)) {
        $current_state <- &$state_mem_initialized;
    }
    $transition: ($from <- &$state_mem_initialized, $to <- &$state_mem_scrubbed_zero, $guard <- (secure_wipe_req == true)) {
        $current_state <- &$state_mem_scrubbed_zero;
    }
    $transition: ($from <- &$state_mem_scrubbed_zero, $to <- &$state_mem_released, $guard <- (drop_scope_exit == true)) {
        $current_state <- &$state_mem_released;
    }
}
```

## 11.2 Safe Type Cast Verification FSM (`safe_cast_verification_fsm`)
```vetra
$struct: $state_cast_requested      { $id: 0; $name: "CAST_REQUESTED"; }
$struct: $state_cast_layout_checked { $id: 1; $name: "CAST_LAYOUT_AND_BOUNDS_OK"; }
$struct: $state_cast_prov_verified  { $id: 2; $name: "CAST_PROVENANCE_AND_RTTI_OK"; }
$struct: $state_cast_succeeded      { $id: 3; $name: "CAST_SUCCEEDED"; }
$struct: $state_cast_rejected_fault { $id: 4; $name: "CAST_REJECTED_ERR"; $err_kind: CastErrorKind; }

$stmac: ($name <- "safe_cast_verification_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cast_requested;

    $transition: ($from <- &$state_cast_requested, $to <- &$state_cast_layout_checked, $guard <- (size_align_and_range_ok == true)) {
        $current_state <- &$state_cast_layout_checked;
    }
    $transition: ($from <- &$state_cast_requested, $to <- &$state_cast_rejected_fault, $guard <- (size_align_and_range_ok == false)) {
        $current_state <- &$state_cast_rejected_fault;
    }
    $transition: ($from <- &$state_cast_layout_checked, $to <- &$state_cast_prov_verified, $guard <- (rtti_or_pod_verified == true)) {
        $current_state <- &$state_cast_prov_verified;
    }
    $transition: ($from <- &$state_cast_layout_checked, $to <- &$state_cast_rejected_fault, $guard <- (rtti_or_pod_verified == false)) {
        $current_state <- &$state_cast_rejected_fault;
    }
    $transition: ($from <- &$state_cast_prov_verified, $to <- &$state_cast_succeeded, $guard <- (dest_constructed == true)) {
        $current_state <- &$state_cast_succeeded;
    }
}
```

## 11.3 Unsafe Borrow & Pointer Cast Audit FSM (`unsafe_borrow_escape_audit_fsm`)
```vetra
$struct: $state_audit_safe_scope    { $id: 0; $name: "AUDIT_SAFE_BORROW_SCOPE"; }
$struct: $state_audit_unsafe_enter  { $id: 1; $name: "AUDIT_UNSAFE_BLOCK_ENTERED"; }
$struct: $state_audit_align_alias   { $id: 2; $name: "AUDIT_ALIGN_AND_ALIAS_VERIFIED"; }
$struct: $state_audit_safe_restored { $id: 3; $name: "AUDIT_SAFE_SCOPE_RESTORED"; }
$struct: $state_audit_trap_violation { $id: 4; $name: "AUDIT_SAN_OR_MPK_TRAP"; }

$stmac: ($name <- "unsafe_borrow_escape_audit_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_audit_safe_scope;

    $transition: ($from <- &$state_audit_safe_scope, $to <- &$state_audit_unsafe_enter, $guard <- (unsafe_block_entered == true)) {
        $current_state <- &$state_audit_unsafe_enter;
    }
    $transition: ($from <- &$state_audit_unsafe_enter, $to <- &$state_audit_align_alias, $guard <- (align_and_provenance_valid == true)) {
        $current_state <- &$state_audit_align_alias;
    }
    $transition: ($from <- &$state_audit_unsafe_enter, $to <- &$state_audit_trap_violation, $guard <- (align_and_provenance_valid == false)) {
        $current_state <- &$state_audit_trap_violation;
    }
    $transition: ($from <- &$state_audit_align_alias, $to <- &$state_audit_safe_restored, $guard <- (safety_postcondition_met == true)) {
        $current_state <- &$state_audit_safe_restored;
    }
}
```

---

# 12. NON-TEMPORAL DMA & PROVENANCE-CHECKED CAST PIPELINE (`$pl`)

```vetra
$pl: ($name <- "vmem_dma_cast_pipeline"; $pipelining <- "parallel"; $parallelism <- "SIME") {
    $stage: "pod_layout_verify" { $nano_routine: "verify_alignment_and_provenance"() -> void {} }
    $stage: "nt_stream_copy"    { $pico_routine: "avx512_stream_non_temporal"() -> void {} }
}
```

---

# 13. COMPLETE EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $enum:   { MemOpErrorKind, Endian, VmemAddressMode, VmemTier, PagePerm, CastErrorKind, RoundingMode, CompactionRelocState, ComputeTarget, BackendPressureKind, DedupDeltaMode, CatastrophicFallbackStage, CloneScaleState, EccFailoverMode, CheckpointTargetKind },
    $trait:  { Unpin, IntoVal, TryIntoVal, Zeroable, Pod, Any, From, TryFrom, AsRef, AsMut, Borrow },
    $struct: { MemOpError, BorrowError, BorrowMutError, UnsafeCell, PhantomData, DiscriminantValue, TypeId, MaybeUninit, ManuallyDrop, Layout, NonNull, Pin, Cell, RefCell, OnceCell, LazyCell, LeakSnapshot, StackPointerSnapshot, AddrTransEntry, AddrRefEntry, CompactionReport, ElasticRoutePolicy, ElasticRouteDecision, HeteroCoExecSpec, VmemGotRotationStatus, VmemDedupDeltaStats, VmemAsyncPerfPolicy, HostVmemSingletonStatus, SubsystemClonePolicy, HwExecutionCheckpointPolicy, HwCheckpointManifest, CastError, AlignmentError, PodCastError, NetPacketHdr, OpaqueHandle, $state_mem_uninit, $state_mem_initialized, $state_mem_borrowed_shared, $state_mem_borrowed_excl, $state_mem_pinned_dma, $state_mem_scrubbed_zero, $state_mem_released, $state_cast_requested, $state_cast_layout_checked, $state_cast_prov_verified, $state_cast_succeeded, $state_cast_rejected_fault, $state_audit_safe_scope, $state_audit_unsafe_enter, $state_audit_align_alias, $state_audit_safe_restored, $state_audit_trap_violation },
    $fn:     { mem_copy_until, mem_rchr, mem_set_explicit, mem_eq, copy_nonoverlapping, write_bytes, ptr_read, ptr_write, drop_in_place, construct_at, destroy_at, destroy_n, uninitialized_copy_n, uninitialized_value_construct, uninitialized_fill_n, addr_of, to_address, start_lifetime_as, discriminant, type_name, zeroed, popcount, countl_zero, countl_one, countr_zero, countr_one, bit_width, has_single_bit, bit_ceil, bit_floor, rotl, rotr, byteswap, reverse_bits, parallel_deposit, parallel_extract, any_is, any_cast_ref, any_cast_mut, any_cast_own, asan_region_is_poisoned, msan_mark_initialized, msan_check_initialized, mem_poison_pattern, mem_copy, mem_move, mem_set, mem_fill, mem_zero, secure_zero, mem_cmp, mem_cmp_const_time, mem_chr, mem_search, mem_count_byte, copy_from_slice, copy_within, mem_swap, mem_swap_nonoverlapping, uninitialized_copy, uninitialized_move, uninitialized_fill, uninitialized_default_construct, destroy_range, size_of, size_of_val, align_of, align_of_val, stride_of, needs_drop, align_up, align_down, is_aligned_to, align_offset, assume_aligned, launder, offset_of, container_of, swap_bytes, to_be, to_le, from_be, from_le, read_unaligned, write_unaligned, addr, with_addr, map_addr, expose_provenance, from_exposed_addr, without_provenance, dangling_ptr, ptr_offset, ptr_add, ptr_sub, byte_offset, ptr_diff, read_volatile, write_volatile, tny_ptr_narrow, tny_ptr_widen, vmem_tier_of, vmem_mode, vmem_migrate, vmem_prefetch, vmem_pin_pages, vmem_unpin_pages, vmem_dma_copy, vmem_protect, pkey_set, mte_tag_set, vmem_flush_cache, stream_store_non_temporal, vmem_compact_arena, vmem_stack_snapshot, vmem_flush_completed_vars, vmem_compact_contiguous, vmem_translate_addr, vmem_verify_ref_epoch, vmem_oom_headroom_bytes, vmem_set_elastic_policy, vmem_route_compute_and_tier, vmem_sample_saturation, vmem_enable_hetero_mesh_coexec, vmem_cross_fetch_coherent, vmem_got_rotation_status, vmem_dedup_delta_stats, vmem_configure_delta_dedup, vmem_set_async_perf_policy, vmem_catastrophic_fallback_status, vmem_host_singleton_status, vmem_configure_async_clones, vmem_active_clone_counts, vmem_configure_ecc_and_checkpoint, vmem_trigger_hw_checkpoint, vmem_resume_hw_checkpoint, vmem_ecc_failover_stats, replace, take, swap, forget, split_at_mut, split_disjoint_mut, as_chunks, asan_poison_region, asan_unpoison_region, guard_page_probe, static_cast, lossless_into, checked_cast, saturating_cast, wrapping_cast, in_range, float_round_cast, enum_to_int, try_enum_from_int, upcast, dyn_cast, dyn_cast_mut, is_instance, bytes_of, bytes_of_mut, from_bytes, from_bytes_mut, cast_slice, cast_slice_mut, bit_cast, freeze_mut, unsafe_cast_const_mut, ptr_cast, ptr_cast_unchecked, transmute, transmute_copy, into_raw_handle, from_raw_handle },
    $stmac:  { vmem_region_lifecycle_fsm, safe_cast_verification_fsm, unsafe_borrow_escape_audit_fsm },
    $pl:     { vmem_dma_cast_pipeline }
}
```


---

# 14. EXTENDED API REFERENCE: EDGE CASES, THREAD-SAFETY, PARITY & TEST GUIDANCE

## 14.1 Edge Cases & Safety Invariants

- **Overlapping `mem_copy` vs `mem_move`**: `mem_copy` requires strictly disjoint source and destination ranges (`ERR_MEM_OVERLAP` in the `$dev` profile); `mem_move` handles arbitrary overlap safely.
- **Dead-store elimination immunity (`secure_zero`)**: `secure_zero` lowers to `explicit_bzero` / `memset_explicit` / volatile byte barrier so the optimizer never elides zeroing of key material before `$drop`.
- **Constant-time comparison (`mem_cmp_const_time`)**: executes in time independent of byte contents (no early exit on mismatch) for MAC/signature verification.
- **`Pod` & `bit_cast` constraints**: `Pod` is rejected at compile time for types containing padding bytes, `bool`, references, or niche-carrying enums; `bit_cast[Dst, Src]` requires `size_of[Src]() == size_of[Dst]()` and `$comptime` evaluability.
- **Strict Provenance**: `without_provenance` pointers cannot be dereferenced even if their integer address happens to match a live allocation; `expose_provenance` / `from_exposed_addr` is required for FFI integer-to-pointer round-trips.

## 14.2 Thread-Safety & Memory Ownership

- **`Cell` / `RefCell` / `OnceCell` / `LazyCell`**: `Send` when `T: Send`, strictly `!Sync` (single-thread interior mutability; `RefCell` panics/errors on simultaneous `&` + `&mut` borrows). Use `$std::concurrency::Mutex` or `OnceFlag` for cross-thread sharing.
- **`$vmem` & `__addr_trans_table__` bridges**: `vmem_translate_addr`, `vmem_verify_ref_epoch`, and `vmem_cross_fetch_coherent` are lock-free, EBR-synchronized, and `Send + Sync`.
- **`MaybeUninit[T]` & `ManuallyDrop[T]`**: neither runs `$drop` automatically; dropping uninitialized `MaybeUninit[T]` is safe, while dropping initialized `MaybeUninit[T]` without `assume_init_drop()` leaks `T`'s resources.

## 14.3 Parity with Other Standard Libraries & Test Guidance

| Feature | C | C++20 | Rust | Java | Vetra (`$std::memops`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Bulk copy / secure zero | `memcpy` / `memset_explicit` | `std::copy` / `bit_cast` | `ptr::copy` / `zeroize` | `MemorySegment.copy` | `mem_copy`, `mem_move`, `secure_zero` |
| Strict provenance | – | `std::launder` | Strict Provenance (`addr`/`with_addr`) | – | `addr`, `with_addr`, `expose_provenance` |
| Zero-copy POD cast | `memcpy` type-punning | `std::bit_cast` | `bytemuck::cast_slice` | `ByteBuffer.asIntBuffer` | `bit_cast`, `bytes_of`, `cast_slice` |
| Checked numeric cast | manual range check | `std::in_range` | `TryInto` | `Math.toIntExact` | `checked_cast`, `in_range`, `saturating_cast` |

- **Test guidance**: run `vetra test --miri` / ASan shadow-byte checks on `MaybeUninit`, `split_at_mut`, `Pod` slice casts, and overlapping `mem_move`; verify `secure_zero` emits actual store instructions in `release` assembly.

## 14.4 Error codes (`MemOpErrorKind`)

The cast errors of Section 7 keep their enum (`CastErrorKind`, `E13240..E13259`). All other fallible operations of this library return `MemOpError`, whose kind is the registered enum below (band `E13350..E13364`, core-std block; registry row logged as `R2-C3-01`). The earlier text used the unregistered, undefined types `LengthError`, `OutOfRange`, `LayoutError`, `BadCast`, `BadAnyCast`, `InvalidArgument`, `BorrowError`, `SystemError` and `AnyError`; they are now kinds of this one enum (`BorrowError`/`BorrowMutError` remain as thin payload structs for `RefCell`).

```vetra
@error_band("E13350..E13364")
$enum: MemOpErrorKind : u16 {
    ERR_MEM_ALIGNMENT            = 13350,   # pointer/address not aligned for the requested type or operation
    ERR_MEM_OUT_OF_RANGE         = 13351,   # index/offset outside the allocation or slice (split_at_mut, ptr_offset, copy_within)
    ERR_MEM_LAYOUT_INVALID       = 13352,   # Layout size/align violates invariants (align not power of two, size overflow)
    ERR_MEM_OVERLAP              = 13353,   # mem_copy / copy_nonoverlapping on overlapping ranges
    ERR_MEM_BORROW_CONFLICT      = 13354,   # RefCell try_borrow / try_borrow_mut conflict (BorrowError / BorrowMutError payload says which)
    ERR_MEM_BAD_CAST             = 13355,   # dyn_cast outside the hierarchy, or any_cast with a different TypeId
    ERR_MEM_INVALID_ARGUMENT     = 13356,   # disjointness violated, bit_ceil overflow, zero-size where forbidden, dynamic Pod/Zeroable validation failure
    ERR_MEM_VMEM_SYSTEM          = 13357,   # DMA / migration / mapping failure reported by the engine or OS (os_code carries errno-like detail)
    ERR_MEM_PROTECTION           = 13358,   # vmem_protect / pkey / MTE refused (W^X violation, region not page aligned)
    ERR_MEM_PIN_LIMIT            = 13359,   # vmem_pin_pages exceeds the pin budget (RLIMIT_MEMLOCK analogue)
    ERR_MEM_EPOCH_STALE          = 13360,   # vmem_verify_ref_epoch: reference epoch no longer current
    ERR_MEM_CHECKPOINT           = 13361,   # checkpoint trigger/resume failure (slot corrupt, AEAD mismatch, retention expired)
    ERR_MEM_ONCE_REENTRANT       = 13362,   # OnceCell/LazyCell initialiser re-entered
    ERR_MEM_TIER_UNAVAILABLE     = 13363,   # requested $vmem tier absent on this device
    ERR_MEM_LENGTH_MISMATCH      = 13364    # slice lengths differ (copy_from_slice, uninitialized_copy)
}

$struct: MemOpError {
    $field: MemOpErrorKind kind;
    $field: i32 os_code;          # 0 if not applicable
    $field: String detail;
    $field: u64 address;          # logical $vmem address involved, 0 if none (never a physical address)
}
$struct: BorrowError    { $field: u64 active_readers; }
$struct: BorrowMutError { $field: bool writer_active; $field: u64 active_readers; }
```

Raw physical-address probing and sealed-table access remain VMEM-band diagnostics (`E8307`, `E8308`, see the error document Section 8.6), not `MemOpErrorKind` members. `$panic`s: `RefCell::borrow*` conflicts, `mem_copy` overlap in `$dev`, `Pin::new` contract breaches caught by `$ubsan`.


## 14.5 Migration table: C / C++ / Java / Python / Rust to Vetra

| Upstream | Symbol | Vetra | Status |
| :--- | :--- | :--- | :--- |
| C `<string.h>` | `memcpy memmove memset memcmp memchr memccpy memrchr(GNU) memset_explicit(C23) explicit_bzero(POSIX) memcpy_s memset_s memmem(GNU)` | `mem_copy`, `mem_move`, `mem_set`, `mem_cmp`, `mem_chr`, `mem_copy_until`, `mem_rchr`, `mem_set_explicit`/`secure_zero`, `mem_search` (`_s` variants are the checked forms by construction: slices carry lengths) | covered |
| C `<stdlib.h>`, `<stdalign.h>`, `<stddef.h>` | `aligned_alloc`, `alignof`, `offsetof`, `max_align_t`, `ptrdiff_t`, `size_t` | allocation in [`std-mem-library.md`](std-mem-library.md); `align_of`, `offset_of`, `usize`/`isize` | covered |
| C `<stdbit.h>` (C23) | `stdc_count_ones`, `stdc_leading_zeros`, `stdc_bit_width`, `stdc_bit_ceil`, `stdc_first_leading_one` ... | Section 2.2 | added |
| C++ `<memory>` | `align`, `assume_aligned`, `addressof`, `to_address`, `construct_at`, `destroy_at`, `destroy`, `destroy_n`, `uninitialized_*` (all 12 incl. `_n`), `pointer_traits`, `start_lifetime_as` | Sections 2, 2.1, 3 (`align_up`, `assume_aligned`), pointers: `NonNull` | covered / added |
| C++ `<new>` | `launder`, `hardware_destructive_interference_size`, `align_val_t`, `nothrow` | `launder`; cache-line constants in conventions constants (`CACHE_LINE`); new/alloc in `$std::memory` | covered |
| C++ `<bit>` | `bit_cast`, `byteswap`, `popcount`, `countl_zero/one`, `countr_zero/one`, `rotl`, `rotr`, `bit_ceil`, `bit_floor`, `bit_width`, `has_single_bit`, `endian` | Section 2.2, `bit_cast` Section 10 | covered / added |
| C++ `<type_traits>` | `is_trivially_copyable`, `is_standard_layout`, `is_pod`, `is_layout_compatible`, `is_pointer_interconvertible_with_class`, `has_unique_object_representations`, `alignment_of`, `aligned_storage` | `Pod`/`Zeroable` marker traits (compile-time padding/niche proof), `size_of`/`align_of`; `aligned_storage` N-A (`MaybeUninit[$arr[u8, N]]` with `@align(N)`) | covered / N-A |
| C++ `<typeinfo>`, `<any>` | `typeid`, `type_info`, `any_cast`, `bad_any_cast` | `TypeId`, `Any`, `any_cast_*`, `$typeid` | covered |
| C++ `<utility>` | `std::move`, `forward`, `swap`, `exchange`, `as_const`, `to_underlying`, `cmp_equal/cmp_less`, `in_range`, `unreachable` | `$move`, `mem_swap`, `replace`, `freeze_mut`, `enum_to_int`, `in_range` (comparison helpers: `cmp_*` are N-A, Vetra integer comparison across signedness is a compile error) | covered |
| Java | `System.arraycopy`, `Arrays.fill/copyOf/copyOfRange/equals/mismatch`, `ByteBuffer` views, `MemorySegment`/`Arena`/`ValueLayout`/`VarHandle` (FFM), `sun.misc.Unsafe`, `Integer.bitCount/numberOfLeadingZeros/rotateLeft/reverse/highestOneBit`, `Objects.requireNonNull` | `copy_from_slice`/`mem_move`, `mem_fill`, slices; `from_bytes`/`cast_slice` for views; `Arena`+`Layout`; `Unsafe` N-A (the `$unsafe` primitives of this library are the audited subset); bit functions Section 2.2 | covered / N-A |
| Python | `memoryview`, `struct.pack/unpack`, `array`, `ctypes` (`cast`, `sizeof`, `byref`, `memmove`, `memset`), `copy.copy/deepcopy`, `sys.getsizeof`, `int.bit_count/bit_length` | `bytes_of`/`from_bytes`/`cast_slice`, `size_of`, `mem_move`, `mem_set`, `Clone`; `ctypes` FFI casts in Section 10; `popcount`/`bit_width` | covered |
| Rust | `core::mem::{size_of, size_of_val, align_of, swap, replace, take, forget, drop, transmute, transmute_copy, zeroed, needs_drop, discriminant, offset_of, MaybeUninit, ManuallyDrop}`, `core::ptr::{read, write, copy, copy_nonoverlapping, write_bytes, swap, drop_in_place, null, eq, NonNull, addr_of!, slice_from_raw_parts}`, strict provenance APIs, `core::cell::{Cell, RefCell, OnceCell, LazyCell, UnsafeCell, Ref, RefMut}`, `core::pin::Pin`, `core::any::{Any, TypeId, type_name}`, `core::convert::*`, `core::marker::{PhantomData, PhantomPinned, Unpin, Copy}`, `bytemuck`, `zerocopy`, `static_assertions` | Sections 2-10 and 2.1/6.1/6.2/7.2 (`slice_from_raw_parts` = `from_raw_parts` in slices doc; `null` = `dangling_ptr`/`Option[NonNull]`) | covered / added |

| Not provided | Reason |
| :--- | :--- |
| `alloca` / VLAs / `std::aligned_storage` | stack growth is runtime-checked by `$stackpointer`; use `$arr[T, N]` with a compile-time `N` or an arena |
| C `setjmp/longjmp`, `signal`-unsafe memory tricks | structured `$defer`/unwinding replaces non-local jumps |
| `mem::uninitialized` (deprecated Rust) | `MaybeUninit` only |
| Union type punning | `bit_cast`, `Pod` casts, or tagged `$enum` |
| Garbage-collector hooks (`Unsafe.allocateInstance`, `Cleaner`, `PhantomReference`) | deterministic `$drop` ownership; weak references are `$weak` |

## 14.6 Tests and benchmarks

```vetra
$test: "maybeuninit_scalar_init_exactly_once" {
    $var: MaybeUninit[u64] slot <- MaybeUninit[u64]::uninit();
    slot.write(41u64);
    $var: u64 v <- $unsafe { slot.assume_init() };
    $assert(v == 41u64);
}

$test: "mem_copy_detects_overlap_in_dev" {
    $var: $arr[u8, 8] b <- [0u8, 1u8, 2u8, 3u8, 4u8, 5u8, 6u8, 7u8];
    $var: Result[$void, AlignmentError] r <- $unsafe { mem_copy(&mut b[2] as *mut void, &b[0] as *const void, 4u) };
    $assert(r.is_err());        # overlap detection is on in the $dev profile used by vetra test
    $unsafe { mem_move(&mut b[2] as *mut void, &b[0] as *const void, 4u); }
    $assert(b == [0u8, 1u8, 0u8, 1u8, 2u8, 3u8, 6u8, 7u8]);
}

$test: "pod_cast_alignment_and_size_checks" {
    $var: $arr[u8, 8] raw <- [0u8; 8];
    $assert(from_bytes[u32](&raw[1..5]).is_err() || align_of[u32]() == 1u);   # misaligned view must be rejected on aligned targets
    $assert(cast_slice[u8, u32](&raw[0..7]).is_err());                        # 7 bytes not divisible by 4
    $assert(cast_slice[u8, u32](&raw[0..8]).unwrap().len() == 2u);
}

$test: "refcell_conflicts" {
    $var: RefCell[i32] c <- RefCell::new(1I32);
    $var: Ref[i32] r <- c.borrow();
    $assert(c.try_borrow_mut().is_err() && c.try_borrow().is_ok());
}

$test: "secure_zero_is_not_elided" {
    $var: $arr[u8, 32] key <- [0xAAu8; 32];
    secure_zero(&mut key);
    $assert(key == [0u8; 32]);      # and the release assembly test (vetra test --asm) asserts a store sequence remains
}

$bench: "mem_move_overlap_64kib"(iterations: 1000, warmup: 50) {
    $var: Vector[u8] v <- Vector[u8]::with_capacity(1u << 17); v.resize(1u << 17, 7u8);
    $unsafe { mem_move(&mut v[1] as *mut void, &v[0] as *const void, 65536u); }
    black_box(&v);
}

$bench: "mem_cmp_const_time_4kib"(iterations: 1000, warmup: 50) {
    $var: $arr[u8, 4096] a <- [1u8; 4096]; $var: $arr[u8, 4096] b <- [1u8; 4096];
    black_box(mem_cmp_const_time(&a, &b));
}
```

Platform notes: `mem_copy/mem_move` use `rep movsb` (ERMSB/FSRM) up to the crossover size measured at start-up, AVX-512/AVX2/SSE2 loops above it, non-temporal stores above `L3/2`; AArch64 uses `LDP/STP` + SVE2 `LD1B/ST1B` (or `CPYF*`/`CPYP*` FEAT_MOPS when present); `secure_zero` emits volatile stores plus a compiler fence on every target; `vmem_protect` maps to `mprotect`/`VirtualProtect`/`pkey_mprotect`; MTE tagging uses `STG/ST2G/STZG` (ARMv8.5-A) and LAM on x86 where available, otherwise `mte_tag_set` returns the pointer unchanged and the `mte` feature predicate is false. All of these are selected at start-up by CPU feature detection and never change observable semantics.

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype and container memory rules.** Per [`vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md) (§5 and §6, with the added rows for `$frac`, `$decimal`, `str16`/`str32` and `$stack`) and `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9: empty values never allocate (`capacity == 0`); owned growth is geometric (`str` from `16` bytes, `$list` from `8`, `$stack` `max(capacity * 2, top + additional)`); borrowed views and slices are zero-allocation `$vmem` descriptors; `$cmplx`, `$frac`, record collections store as SoA columns; `$secret` data is never compressed or deduplicated (`ERR_VMEM_POLICY_VIOLATION`).

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.
