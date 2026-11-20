# Vetra `$stack` Container Specification & Exhaustive Operations Reference

This document defines the canonical low-level representation, `$struct` + `$impl` + `$cls` composition, operational modes, `$vmem` tier placement, Hyper-Async execution semantics, and complete method surface for Vetra's LIFO stack container **`$stack` (`$stack[T]` / `$stack($_dtype, $_mode = local)`)**.

> **Conventions Applied:**
> - **Explicit Memory Ownership:** Built directly over `$vmem` virtual memory regions (`&$vmem.$_dtype`) with configurable `$vmem` tier placement (`$tier0_cache` through `$tier5_storage`) rather than opaque runtime heap boxes.
> - **Rule `R3-1` (Implicit Receiver):** All methods declared inside `$impl: $stack` omit an explicit `self` parameter; instance state (`data_ptr`, `top`, `capacity`, `aba_epoch`, and mode/metadata) is accessed through the compiler-injected implicit `$cslf` receiver.
> - **Hyper-Async Execution Taxonomy:** Every operation explicitly declares its execution class — `COMPUTE` (zero-wait inline CPU/SIMD work), `ASYNC` (`*_async` returning `$handle[...]` resolved via `$intr` / `$intr_cycle`), or `SYNC-GATE` (engine-owned TLB/page-table commit on slab growth or atomic `__pipeline__` wakeup).
> - **Array & Type Binding Syntax:** Internal fixed buffers use Vetra square-bracket sizing `Arr[dtype:size]`; DCVBF container tag is `0x46` (category `0x4_` — Dynamic Sequences, Queues & Node-Based Containers).

---

## 1. Canonical Composition, Memory Layout & Operational Modes

### 1.1 `$struct` + `$impl` + `$cls` Composition

In Vetra, `$stack` separates data layout (`$struct`), behavioral methods (`$impl`), and class synthesis (`$cls`).

```vetra
$struct: $stack($_dtype, $_mode = local) {
    &$vmem.$_dtype data_ptr;      # contiguous slab or elimination-node backing region in $vmem
    uint64         top;           # current element count / LIFO cursor (0 == empty)
    uint64         capacity;      # total allocated element slots in $vmem
    uint64         aba_epoch;     # monotonic version counter for lock-free mpmc CAS / $vmem compaction
}

$impl: $stack {
    # All construction, capacity, LIFO push/pop/peek, batch, frame/mark-rollback,
    # monotonic-stack, iteration, slicing, and async methods (implicit `$cslf` receiver;
    # explicit `self` is forbidden under Rule R3-1).
}

$cls: $stack(*args, **kwargs) {
    $struct: $stack($_dtype, $_mode);
    $impl:   $stack;
}
```

### 1.2 Field Semantics & ABI Alignment

| Field | Type | Offset (64-bit ABI) | Description |
| :--- | :--- | :---: | :--- |
| `data_ptr` | `&$vmem.$_dtype` | `0x00` | Virtual memory handle/pointer to the backing element array of `capacity` slots aligned to `max(alignof($_dtype), 64)` when SIMD/cache-aligned. |
| `top` | `uint64` | `0x08` | Logical stack depth (index of the next free push slot; top element sits at `top - 1` when `top > 0`). |
| `capacity` | `uint64` | `0x10` | Allocated capacity in elements (not bytes). `0` on unallocated lazy init or after `close()`. |
| `aba_epoch` | `uint64` | `0x18` | Monotonic tag tracking CAS generations (`mpmc` mode, lowered by the compiler into a 16-byte-aligned `(top, aba_epoch)` descriptor for `cmpxchg16b`/`ldxp+stxp`) and `$vmem` slab compaction epochs via `__stackpointer__`. |

*Total fixed header footprint:* **32 bytes** (`4 x uint64`), fitting cleanly inside half of a single 64-byte L1 cache line (`$tier0_cache`), leaving room for inline small-buffer flags or frame metadata without cross-cache-line false sharing.

### 1.3 DCVBF Binary Container Tag

* **Format:** 1-byte (8-bit) 2-nibble DCVBF container tag (see `/root/projects/Vetra/.dmp/.fmt/vetra-containers.md`).
* **MSB (`0x4`):** Dynamic Sequences, Queues & Node-Based Containers.
* **LSB (`0x6`):** `$stack[T]`.
* **Assigned Tag Byte:** **`0x46`**.

When serialized into a DCVBF stream, `$stack` writes:
1. Container tag `0x46`
2. Mode nibble (`0x0` = `local`, `0x1` = `fixed`, `0x2` = `mpmc`, `0x3` = `arena_mark`)
3. Element DCVBF dtype tag (`$_dtype`)
4. Varint/u64 element count (`top`) followed by bottom-to-top or canonical serialized elements.

### 1.4 Operational Modes (`$_mode`)

| Mode | Identifier | Backing Strategy | Concurrency & Bounds | Primary Use Cases |
| :--- | :--- | :--- | :--- | :--- |
| **Local** *(default)* | `local` | Contiguous resizable `$vmem` array (`$tier2_dram` default) with optional compiler-promoted `Arr[$_dtype:K]` small-stack inline buffer in `$tier0_cache`. Geometric growth (`2x`, capped linear beyond page threshold). | Single-owner (`&mut` required for mutation). Unbounded up to `$vmem` budget / `uint64::MAX` overflow check. | General-purpose LIFO evaluation, expression evaluators, iterative DFS, undo stacks. |
| **Fixed** | `fixed` | Non-growing contiguous slab pre-allocated in target `$vmem` tier (or embedded fixed `Arr[$_dtype:N]`). | Capacity immutable after creation. Synchronous `push` returns `Err(ERR_COLL_FULL)` when `top == capacity`; `push_async` suspends via `$handle` until space frees. | Real-time control loops, bounded hardware register stacks, RTOS/kernel interrupt stacks, deterministic zero-reallocation kernels. |
| **Lock-Free MPMC** | `mpmc` | Treiber linked/slab-indexed descriptor paired with a cache-line-padded **elimination-backoff array** and 128-bit ABA-safe `(top_idx, aba_epoch)` CAS cursor (`__atomic_cas128__`). | Multi-producer, multi-consumer wait-free/lock-free LIFO. Matched concurrent `push` + `pop` pairs collide in the elimination array without hitting the central `top` cache line. | Work distribution, concurrent object/page free-lists (`$vmem` frame recycler), lock-free task pools. |
| **Arena Mark** | `arena_mark` | Contiguous monotonic bump stack tuned for frame/scope markers (`mark()` / `rollback_to(mark)` / `pop_frame()`). | Single-owner scoped execution. Zero per-element free tracking; `rollback_to(saved_mark)` drops top-to-mark items in LIFO order and restores `top = saved_mark` in $O(k)$ (or $O(1)$ for POD `$_dtype`). | Compiler AST/GST parsers, backtracking constraint solvers, recursive AD tape checkpoints, transactional state unwinds. |

### 1.5 `$vmem` Tier Placement & Spill Behavior

| Tier | Default Usage for `$stack` | Notes |
| :--- | :--- | :--- |
| **`$tier0_cache`** | Small inline stack (`SmallVec` optimization, e.g. `<= 64` bytes / L1-pinned scratch stacks) | Zero `$vmem` syscalls until inline capacity overflows; promotes seamlessly to `$tier2_dram` on spill. |
| **`$tier1_vram`** | GPU warp-local DFS, BVH traversal, and CUDA/Triton tensor-op stacks | Must use `fixed` or pre-reserved `local` mode (`capacity` fixed on device) to guarantee zero host page-faults inside shaders. Attempting dynamic host reallocation from device code returns `Err(ERR_COLL_TIER_PIN)`. |
| **`$tier2_dram`** *(default)* | Standard host `$stack[$_dtype, local]`, `mpmc`, and `arena_mark` | Backed by anonymous `$vmem` pages. Resizing re-maps/extends pages cleanly. |
| **`$tier3_cxl` / `$tier4_zram`** | Deep cold stack frames and compressed long-history undo/backtracking stacks | Bottom-of-stack cold pages (`0 .. cold_watermark`) may be compressed into `$tier4_zram` or spilled to `$tier3_cxl`, tracked and compacted by `__stackpointer__` while hot top frames remain resident in `$tier2_dram` / `$tier0_cache`. |
| **`$tier5_storage`** | Persistent / checkpointed stack images (memory-mapped swap or restartable workflow stacks) | Async DMA/NVMe page-in via `$handle` on deep `pop` or `rollback_to` into evicted frames. |

---

## 2. Construction, Capacity & Lifecycle Operations

All lifecycle methods run inside `$impl: $stack` using the implicit `$cslf` receiver.

### 2.1 Constructors

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `new() -> $stack[$_dtype, $_mode]` | `COMPUTE` | $O(1)$ | Creates an empty stack (`top = 0`, `capacity = 0`, lazy `$vmem` allocation in `local`/`arena_mark`; requires default cap or fails compile-time for `fixed` unless default specified). |
| `with_capacity(cap: uint64) -> Result[$stack[$_dtype, $_mode], Error]` | `SYNC-GATE` (alloc) | $O(1)$ | Pre-allocates `cap` slots in `$tier2_dram` without initializing elements. Fails with `ERR_COLL_CAPACITY_OVERFLOW` on arithmetic overflow or `ERR_COLL_ALLOC` on OOM. |
| `with_tier(cap: uint64, tier: $vmem_tier) -> Result[$stack[$_dtype, $_mode], Error]` | `SYNC-GATE` (alloc) | $O(1)$ | Binds backing slab to an explicit `$vmem` tier (`$tier0_cache`..`$tier5_storage`), respecting tier pinning rules (`ERR_COLL_TIER_PIN`). |
| `from_slice(s: &[$_dtype]) -> Result[$stack[$_dtype, $_mode], Error]` | `COMPUTE` + `SYNC-GATE` | $O(N)$ | Allocates `s.len()` slots and copies `s[0..N]` bottom-to-top so `s[N-1]` becomes the initial stack top. |
| `from_list(xs: $list[$_dtype]) -> Result[$stack[$_dtype, $_mode], Error]` | `COMPUTE` | $O(1)$ or $O(N)$ | Converts a `$list[$_dtype]` into a `$stack`. In `local` mode, transfers ownership of the underlying `$vmem` buffer in $O(1)$ when layout-compatible. |

### 2.2 Capacity & State Inspection

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `len() -> uint64` | `COMPUTE` | $O(1)$ | Returns active element count `top`. In `mpmc`, uses acquire load of `top`. |
| `is_empty() -> bool` | `COMPUTE` | $O(1)$ | Returns `true` iff `top == 0`. |
| `is_full() -> bool` | `COMPUTE` | $O(1)$ | Returns `true` iff `top == capacity` (most meaningful in `fixed` mode or pinned VRAM slabs). |
| `capacity() -> uint64` | `COMPUTE` | $O(1)$ | Returns currently allocated slot count (`$cslf.capacity`). |
| `remaining_capacity() -> uint64` | `COMPUTE` | $O(1)$ | Returns `capacity - top` (saturating at `0`). |

### 2.3 Growth, Shrink, Reset & Teardown

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `reserve(additional: uint64) -> Result[void, Error]` | `SYNC-GATE` (if grows) / `COMPUTE` | Amortized $O(N)$ on grow; $O(1)$ no-op | Ensures at least `additional` extra slots beyond `top` using geometric growth (`max(capacity * 2, top + additional)`). Returns `Err(ERR_COLL_TIER_PIN)` if called on `fixed` or pinned `$tier1_vram` stack when growth is needed. |
| `reserve_exact(additional: uint64) -> Result[void, Error]` | `SYNC-GATE` | $O(N)$ on grow | Grows capacity to exact `top + additional` without geometric over-allocation. |
| `try_reserve(additional: uint64) -> Result[void, Error]` | `SYNC-GATE` | $O(N)$ on grow | Non-panicking checked reservation returning `ERR_COLL_CAPACITY_OVERFLOW` or `ERR_COLL_ALLOC`. |
| `shrink_to_fit() -> Result[void, Error]` | `SYNC-GATE` | $O(N)$ or $O(1)$ (`$vmem` unmap) | Releases excess unused trailing `$vmem` pages down to `max(top, min_inline_cap)`. |
| `shrink_to(min_cap: uint64) -> Result[void, Error]` | `SYNC-GATE` | $O(N)$ | Shrinks allocated capacity down to `max(top, min_cap)`. |
| `clear()` | `COMPUTE` | $O(N)$ (drop) / $O(1)$ (POD) | Drops all active elements in **LIFO order** (`top - 1` down to `0`) and sets `top = 0`, preserving allocated `capacity` in `$vmem`. |
| `reset()` | `COMPUTE` | $O(N)$ / $O(1)$ | Same as `clear()` plus zeroes backing `$vmem` memory (security scrub) and advances `aba_epoch += 1`. |
| `truncate(new_len: uint64)` | `COMPUTE` | $O(N - \text{new\_len})$ / $O(1)$ (POD) | If `new_len < top`, drops elements `top - 1` down to `new_len` in LIFO order and sets `top = new_len`. No-op if `new_len >= top`. |
| `clone() -> Result[$stack[$_dtype, $_mode], Error]` | `COMPUTE` + `SYNC-GATE` | $O(N)$ | Deep-clones active elements `0..top` into a fresh `$stack` in the same tier (`local` / `fixed` / `arena_mark`). |
| `close()` | `SYNC-GATE` | $O(N)$ (drop) + $O(1)$ unmap | Drops remaining elements in LIFO order, wakes any suspended `pop_async` / `push_async` waiters with `Err(ERR_COLL_CLOSED)`, and releases `$vmem` backing pages. Subsequent operations return `ERR_COLL_CLOSED`. |

---

## 3. Core LIFO Operations (`COMPUTE` & `ASYNC`)

### 3.1 Push Family

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `push(val: $_dtype) -> Result[void, Error]` | `COMPUTE` (fast) / `SYNC-GATE` (slab grow) | Amortized $O(1)$ (`local`/`arena_mark`); exact $O(1)$ (`fixed`); CAS/elim $O(1)$ (`mpmc`) | Pushes `val` onto the top of the stack. In `local`/`arena_mark`, grows via `reserve(1)` if `top == capacity`. In `fixed`, returns `Err(ERR_COLL_FULL)` if full. In `mpmc`, attempts atomic CAS, falling back to elimination array or exponential backoff on contention. |
| `try_push(val: $_dtype) -> Result[void, Error]` | `COMPUTE` | $O(1)$ | Non-blocking, non-growing, non-waiting push attempt. Never suspends; fails immediately with `ERR_COLL_FULL` if `top == capacity` (or `ERR_COLL_CONTENDED` / bounded CAS retry exhaustion in non-blocking probe). |
| `push_within_capacity(val: $_dtype) -> Result[void, $_dtype]` | `COMPUTE` | $O(1)$ | Like `try_push`, but returns ownership of `val` directly inside `Err(val)` when `top == capacity` so zero-copy move semantics aren't lost. |
| `push_async(val: $_dtype) -> $handle[Result[void, Error]]` | `ASYNC` | $O(1)$ fast / `$intr` wakeup | Pushes asynchronously. On bounded (`fixed`) full stack, parks the coroutine via `__pipeline__` into `$handle` and resumes upon a `pop` freeing space, or wakes with `Err(ERR_COLL_CLOSED)` on `close()`. |
| `emplace(*args, **kwargs) -> Result[&mut $_dtype, Error]` | `COMPUTE` (or `SYNC-GATE` on grow) | Amortized $O(1)$ | Constructs `$_dtype` in-place directly inside `$vmem` slot `data_ptr[top]` without temporary stack copy/move, then increments `top` and returns mutable reference to the constructed top item. |

### 3.2 Pop Family

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `pop() -> Option[$_dtype]` | `COMPUTE` | $O(1)$ | Removes and moves out the top element (`data_ptr[top - 1]`), decrementing `top`. Returns `None` if `is_empty()`. (In `mpmc`, advances `aba_epoch += 1` inside atomic 128-bit CAS.) |
| `try_pop() -> Result[$_dtype, Error]` | `COMPUTE` | $O(1)$ | Non-blocking pop returning `Err(ERR_COLL_EMPTY)` when empty or `Err(ERR_COLL_CLOSED)` if closed. |
| `pop_async() -> $handle[Result[$_dtype, Error]]` | `ASYNC` | $O(1)$ fast / `$intr` wakeup | Immediately resolves if non-empty; otherwise suspends cleanly onto the Waiter Queue until an incoming `push`/`push_batch` wakes via `__pipeline__` -> `$intr` or `close()` signals `ERR_COLL_CLOSED`. |
| `pop_if(pred: fn(&$_dtype) -> bool) -> Option[$_dtype]` | `COMPUTE` | $O(1)$ | Inspects `peek()`. If `Some(ref)` satisfies `pred(ref) == true`, pops and returns `Some(val)`; otherwise leaves stack untouched and returns `None`. |

### 3.3 Inspection & Top-of-Stack Register Manipulation

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `peek() -> Option[&$_dtype]` *(alias `top()`)* | `COMPUTE` | $O(1)$ | Borrows an immutable reference `&data_ptr[top - 1]`, or `None` if empty. Invalid for concurrent raw borrow in `mpmc` (use `try_pop` or snapshot). |
| `peek_mut() -> Option[&mut $_dtype]` *(alias `top_mut()`)* | `COMPUTE` | $O(1)$ | Borrows a mutable reference `&mut data_ptr[top - 1]` allowing in-place update without pop+push overhead. |
| `peek_nth(depth: uint64) -> Option[&$_dtype]` | `COMPUTE` | $O(1)$ | Returns reference at depth `depth` from top (`depth == 0` is `top - 1`, i.e. `peek()`). Returns `None` if `depth >= top`. |
| `peek_nth_mut(depth: uint64) -> Option[&mut $_dtype]` | `COMPUTE` | $O(1)$ | Mutable variant of `peek_nth`. |
| `swap_top() -> Result[void, Error]` | `COMPUTE` | $O(1)$ | Swaps top two elements (`data_ptr[top - 1] <-> data_ptr[top - 2]`). Returns `Err(ERR_COLL_EMPTY)` if `len() < 2`. |
| `dup_top() -> Result[void, Error]` | `COMPUTE` / `SYNC-GATE` | Amortized $O(1)$ | Clones top element (`peek()`) and pushes copy onto top (`Require $_dtype: Clone`). |
| `rot_top() -> Result[void, Error]` | `COMPUTE` | $O(1)$ | Rotates top three elements `(a, b, c) -> (b, c, a)` where `c` was top and becomes middle, bringing bottom of triplet `a` to top. Returns `Err(ERR_COLL_EMPTY)` if `len() < 3`. |
| `over_top() -> Result[void, Error]` | `COMPUTE` / `SYNC-GATE` | Amortized $O(1)$ | Clones second-from-top element (`peek_nth(1)`) and pushes it onto top (`(a, b) -> (a, b, a)`). Returns `Err(ERR_COLL_EMPTY)` if `len() < 2`. |

---

## 4. Batch, Frame/Mark-Rollback & Monotonic Stack Operations

### 4.1 Batch Transfers & Splitting

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `push_batch(items: &[$_dtype]) -> Result[uint64, Error]` | `COMPUTE` + `SYNC-GATE` | $O(K)$ (`K = items.len()`) | Reserves space for `K` items once (checked) and pushes `items[0..K]` in order so `items[K-1]` becomes top (`memcpy` fast-path for `Pod`/`BitwiseCopy` dtypes). Returns count pushed (all-or-nothing on `fixed` unless partial variant requested). |
| `pop_batch(max_k: uint64) -> $list[$_dtype]` | `COMPUTE` | $O(\min(K, N))$ | Pops up to `max_k` items in LIFO order into a `$list[$_dtype]` (first element in returned list was top). |
| `pop_exact(k: uint64) -> Result[$list[$_dtype], Error]` | `COMPUTE` | $O(K)$ | Atomically verifies `len() >= k`; if satisfied pops `k` items in LIFO order, else leaves stack unchanged and returns `Err(ERR_COLL_EMPTY)`. |
| `drain() -> DrainIter[$_dtype]` | `COMPUTE` | $O(1)$ create / $O(N)$ consume | Removes and yields every element in LIFO order (`top - 1` down to `0`). If the iterator is dropped early before exhaustion, remaining unyielded elements in the drained range are deterministically dropped in LIFO order. |
| `drain_top(k: uint64) -> DrainIter[$_dtype]` | `COMPUTE` | $O(1)$ create / $O(K)$ consume | Bounded LIFO drain of at most `min(k, len())` top elements; lower frames stay intact. |
| `append(other: &mut $stack[$_dtype, $_mode]) -> Result[void, Error]` | `COMPUTE` + `SYNC-GATE` | $O(M)$ (`M = other.len()`) | Moves all items from `other` (bottom-to-top) onto `$cslf` top, leaving `other` empty (`other.top = 0`) without invoking per-item clones. |
| `split_off(at: uint64) -> Result[$stack[$_dtype, $_mode], Error]` | `COMPUTE` + `SYNC-GATE` | $O(N - \text{at})$ | Splits `$cslf` at bottom-indexed position `at`: keeps `[0..at)` in `$cslf` (`top = at`) and returns a new `$stack` owning `[at..old_top)`. Returns `Err(ERR_COLL_CAPACITY_OVERFLOW)` / out-of-bounds if `at > top`. |

### 4.2 Scoped Frame & Mark-Rollback Operations (`arena_mark` & `local`)

Essential for recursive GST tree traversals, compiler scope tables, backtracking search, and transactional AD tape unwinding without heap churn.

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `mark() -> uint64` | `COMPUTE` | $O(1)$ | Captures and returns current `top` as an opaque monotonic watermark handle (`saved_mark`). Valid across both `arena_mark` and `local` modes. |
| `rollback_to(saved_mark: uint64) -> Result[void, Error]` | `COMPUTE` | $O(top - \text{saved\_mark})$ / $O(1)$ (POD) | Validates `saved_mark <= $cslf.top` (else returns `Err(ERR_COLL_INVALID_MARK)`). Deterministically drops all elements in `[saved_mark .. top)` in LIFO order and restores `$cslf.top = saved_mark`. |
| `push_frame() -> uint64` | `COMPUTE` | $O(1)$ | Alias for `mark()` signaling entry into a lexical/execution stack frame (also emits optional debug/profiler frame marker when compiled with stack traces). |
| `pop_frame(frame_mark: uint64) -> Result[uint64, Error]` | `COMPUTE` | $O(top - \text{frame\_mark})$ / $O(1)$ (POD) | Unwinds the frame opened at `frame_mark` via `rollback_to(frame_mark)` and returns the number of elements unwound (`old_top - frame_mark`). |
| `frame_slice(frame_mark: uint64) -> Result[&[$_dtype], Error]` | `COMPUTE` | $O(1)$ | Returns an immutable contiguous view `&data_ptr[frame_mark .. top]` over only the current active frame without mutating the stack. Returns `Err(ERR_COLL_INVALID_MARK)` if `frame_mark > top`. |

### 4.3 Algorithmic Monotonic Stack Primitives

Built-in hardware/SIMD-friendly monotonic invariant maintenance for $O(N)$ amortized algorithms (Next Greater Element, Largest Rectangle in Histogram, Stock Span, Sliding Window Extrema, Dominator Trees):

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `push_monotonic_inc(val: $_dtype) -> Result[$list[$_dtype], Error]` | `COMPUTE` | Amortized $O(1)$ | Pops all top elements strictly greater than `val` (`*peek() > val`), collects popped elements in LIFO order into the returned `$list[$_dtype]`, then pushes `val` so the stack remains monotonically non-decreasing bottom-to-top. (`Require $_dtype: Ord`). |
| `push_monotonic_dec(val: $_dtype) -> Result[$list[$_dtype], Error]` | `COMPUTE` | Amortized $O(1)$ | Pops all top elements strictly less than `val` (`*peek() < val`), collects popped elements in LIFO order, then pushes `val` so the stack remains monotonically non-increasing bottom-to-top. (`Require $_dtype: Ord`). |
| `push_monotonic_by(val: $_dtype, cmp: fn(&$_dtype, &$_dtype) -> bool) -> Result[$list[$_dtype], Error]` | `COMPUTE` | Amortized $O(1)$ | Pops top while `cmp(peek(), &val)` evaluates `true`, collects popped values, and pushes `val`. Ideal for storing struct/index tuples `(idx, score)` while ordering purely by `score`. |

---

## 5. Iteration, Slicing, Conversion & Deterministic Drop Order

### 5.1 Iteration & Slice Views

| Method Signature | Execution Class | Complexity | Semantics |
| :--- | :---: | :---: | :--- |
| `iter() -> LifoIter[&$_dtype]` | `COMPUTE` | $O(1)$ create / $O(N)$ | Yields immutable references in **LIFO top-to-bottom order** (`top - 1` down to `0`) without removing elements. |
| `iter_bottom_up() -> SliceIter[&$_dtype]` | `COMPUTE` | $O(1)$ create / $O(N)$ | Yields immutable references in bottom-to-top insertion order (`0` up to `top - 1`), sequential ascending addresses for maximum hardware prefetcher bandwidth. |
| `iter_mut() -> LifoIterMut[&mut $_dtype]` | `COMPUTE` | $O(1)$ create / $O(N)$ | Mutable LIFO top-to-bottom iterator (`top - 1` down to `0`). |
| `into_iter() -> IntoLifoIter[$_dtype]` | `COMPUTE` | $O(1)$ create / $O(N)$ | Consumes the stack and yields owned values in LIFO top-to-bottom order (`pop()` semantics). |
| `as_slice() -> &[$_dtype]` | `COMPUTE` | $O(1)$ | Zero-copy contiguous slice `&data_ptr[0 .. top]` (bottom at index `0`, top at index `len() - 1`). Available on `local`, `fixed`, and `arena_mark` modes; disallowed (`compile-time error`) in `mpmc` mode. |
| `as_mut_slice() -> &mut [$_dtype]` | `COMPUTE` | $O(1)$ | Zero-copy mutable contiguous slice `&mut data_ptr[0 .. top]`. |
| `to_list() -> Result[$list[$_dtype], Error]` | `COMPUTE` + `SYNC-GATE` | $O(N)$ | Clones `[0 .. top)` into a new `$list[$_dtype]`. |
| `into_list() -> $list[$_dtype]` | `COMPUTE` | $O(1)$ | Zero-copy move of `$cslf`'s `$vmem` backing buffer into a `$list[$_dtype]` (`local` / `arena_mark` modes). |

### 5.2 Deterministic LIFO `$drop` Guarantee

When a `$stack` goes out of scope (or calls `clear()`, `truncate(new_len)`, `rollback_to(mark)`, or `close()`):
1. Elements are guaranteed to be dropped in **reverse insertion (LIFO) order**: slot `top - 1` first, stepping strictly down to `0` (or `new_len` / `mark`).
2. For trivially destructible (`Pod` / bitwise-copy) `$_dtype`, the compiler elides the per-element loop to a single $O(1)$ `top` store (`top = 0` or `top = mark`).
3. If an element's destructor panics/unwinds cleanly (in unwind-enabled builds), `$stack` still sets `top` consistently and releases the `$vmem` slab after remaining slots are cleaned up so no double-drop or leaked virtual pages occur.

---

## 6. Concurrency Architecture, Execution Classes & Error Codes

### 6.1 Lock-Free `mpmc` Architecture (Elimination-Backoff + 128-bit ABA Tag)

A naive Treiber linked stack suffers severe cache-line ping-pong on a single global `head`/`top` pointer under multi-core contention and fails on ABA reuse in manual memory regions. Vetra's `$stack[$_dtype, mpmc]` resolves both:
1. **128-bit ABA-Safe Atomic Descriptor (`__atomic_cas128__`):** Combines `(top, aba_epoch)` into a single double-word compare-and-swap (`cmpxchg16b` on x86_64, `ldxp`/`stxp` LL/SC loop on ARM64). Every mutation increments `aba_epoch += 1`, making stale pointer/slot reuse impossible even under `__stackpointer__` `$vmem` compaction.
2. **Cache-Padded Elimination-Backoff Array:** If an initial fast-path CAS on `top` detects contention, the caller inspects a thread-hashed slot in an internal `$tier0_cache`-aligned elimination array (`Arr[ElimSlot:W]`):
   - A concurrent `push` deposits its item and spins briefly/parks; an arriving `pop` on the same hashed slot exchanges the value **directly core-to-core** without ever touching the central `top` counter, turning contention into linear parallel throughput.
   - If no opposite operation collides within the adaptive backoff window, the operation retries the central 128-bit CAS.

### 6.2 Complexity & Hyper-Async Execution Class Matrix

| Operation Group | Methods | Time Complexity | Execution Class | Blocking Rule |
| :--- | :--- | :---: | :---: | :--- |
| **Non-Growing LIFO Core** | `pop`, `try_pop`, `try_push`, `push_within_capacity`, `peek`, `peek_mut`, `peek_nth`, `swap_top`, `rot_top`, `pop_if` | Exact $O(1)$ | `COMPUTE` | Zero waits; executes strictly inline on calling routine. |
| **Growing / Allocating Core** | `push`, `emplace`, `dup_top`, `over_top`, `push_batch`, `append` | Amortized $O(1)$ / $O(K)$ | `COMPUTE` (hit) / `SYNC-GATE` (slab grow) | Only enters `SYNC-GATE` when `top == capacity` requires a `$vmem` page-table extension. |
| **Scoped Frame & Monotonic** | `mark`, `rollback_to`, `push_frame`, `pop_frame`, `frame_slice`, `push_monotonic_*` | $O(1)$ / Amortized $O(1)$ | `COMPUTE` | Pure inline CPU stack/slice cursor updates and LIFO drops. |
| **Suspended Async I/O / Bounded Wait** | `push_async`, `pop_async` | $O(1)$ + `$intr` wakeup | `ASYNC` | Returns `$handle[...]`; suspends caller cooperatively on empty/full boundary and resumes on `$intr` signal from `__pipeline__`. |
| **Explicit Teardown / Remap** | `with_capacity`, `with_tier`, `reserve`, `shrink_to_fit`, `close` | $O(1)$ / $O(N)$ | `SYNC-GATE` | Engine-owned TLB/page-table mutation or waiter-queue drain fence. |

### 6.3 Standard Error Codes

`$stack` uses Vetra's unified collection error domain (`docs/conventions/collections-and-data-structures.md`):

| Error Code | Condition | Returned By |
| :--- | :--- | :--- |
| **`ERR_COLL_CAPACITY_OVERFLOW`** | Requested `capacity` or `top + additional` exceeds `uint64::MAX` / `isize::MAX` bytes in `$vmem`. | `with_capacity`, `reserve`, `reserve_exact`, `try_reserve`, `push`, `split_off` |
| **`ERR_COLL_ALLOC`** | `$vmem` slab allocation or page commit failed (OOM / quota exceeded). | `with_capacity`, `with_tier`, `reserve`, `push`, `from_slice`, `clone` |
| **`ERR_COLL_FULL`** | `push` / `try_push` / `push_batch` called when `top == capacity` on a `fixed` (or non-growing `try_*`) stack. | `push` (`fixed`), `try_push`, `push_batch` (`fixed`), `emplace` (`fixed`) |
| **`ERR_COLL_EMPTY`** | `try_pop`, `pop_exact(k)` (`len() < k`), `swap_top` (`len() < 2`), `rot_top` (`len() < 3`) attempted with insufficient elements. | `try_pop`, `pop_exact`, `swap_top`, `dup_top`, `rot_top`, `over_top` |
| **`ERR_COLL_CLOSED`** | Operation invoked after `close()` (including suspended `push_async` / `pop_async` waiters woken on shutdown). | All mutating / async / checked methods post-`close()` |
| **`ERR_COLL_TIER_PIN`** | Dynamic host reallocation requested on a tier-pinned buffer (e.g., `$tier1_vram` device kernel attempting dynamic `reserve`), or tier incompatible with `mpmc` atomics. | `with_tier`, `reserve`, `push`, `shrink_to_fit` |
| **`ERR_COLL_INVALID_MARK`** | `rollback_to(saved_mark)`, `pop_frame(frame_mark)`, or `frame_slice(frame_mark)` called with `mark > current top`. | `rollback_to`, `pop_frame`, `frame_slice` |


---

## Compressed `$vmem` Stacks (add-only, 2026-11-20)

The top segment of a `$stack` and its 32-byte header are pinned uncompressed; segments below the cold watermark may become `cl_scan`, `cl_packed` or `cl_swapped` and are promoted on a deep `pop` (a fault, `ASYNC`); `rollback_to` and `pop_frame` of a mark inside a compressed segment promote that segment first ([`../platform/vvm/18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) Section 4, [`../platform/vvm/21-compression-vmem-integration.md`](../platform/vvm/21-compression-vmem-integration.md) Sections 2 and 4).
