# 4. Pointers, memory and behaviour policy

## 4.1 The principle

VBF has **no undefined behaviour**: every operation is defined or traps. A translation MUST NOT introduce a way for C or C++ undefined behaviour to become silent corruption of anything outside the program's own foreign domain. Each source behaviour is therefore given one of: a **definition**, a **trap**, or a **refusal**.

## 4.2 Memory regions

| Source object | Home | Provenance |
| :--- | :--- | :--- |
| automatic object | `alloca` (declared with tier byte 2, so that its address has the same pointer type as other C pointers) | the frame slot |
| static and thread storage | `GLOBAL` entity | the global |
| string literal | read-only `DATA` blob | the blob |
| `malloc`, `calloc`, `realloc`, `aligned_alloc`, `operator new` | allocation in `$vmem` tier 2 by the translated allocator or an adopted foreign allocation | one handle per allocation |
| memory received from foreign code | adopted with an explicit length or treated as unbounded foreign memory under `$unsafe` | as adopted |
| `mmap`, device memory | explicit foreign calls; capability `memory` | the mapping |

Memory is freed by the allocator that produced it; a mismatched release (`free` of `new`, `delete[]` of `malloc`) traps in `$dev`.

In word form the `VMEM` field (bits 47:45) of a memory operation states the tier: 0 `tier2_dram` for C objects, 6 for read-only data, 7 for register or stack where no pointer is formed; `SECRET` is always 0.

## 4.3 Provenance and the memory-safety engine

A pointer's provenance (handle, epoch, tenant, permissions) is held by the runtime, not in the pointer bits ([`memory-safety.md`](../../../../engines/memory-safety.md) Section 2.5).

| Source operation | Translated behaviour |
| :--- | :--- |
| arithmetic within an object, one past the end | `gep.elem.*`, `gep.byte` |
| arithmetic leaving the object | the pointer becomes poisoned; a dereference is `ERR_VMEM_POISONED_POINTER`; forming it does not fail, so common idioms (`p - 1` as a sentinel) survive until dereferenced |
| dereference out of bounds | trap `oob`; use after free: epoch mismatch error |
| null dereference | trap |
| pointer to integer | `ptrtoint` yields the address; the translation records the exposure (`expose_provenance`) |
| integer to pointer | only inside the `$unsafe` domain of a C block, through `inttoptr` with `with_exposed_provenance`; a value that matches no exposed object gives a poisoned pointer |
| pointer tagging in low bits, XOR lists | work under the exposed-provenance rule; they are reported by a diagnostic |
| equality of pointers | address equality |
| relational order of pointers into different objects | unspecified or undefined in the source; the memory engine answers only equality across handles, so the translation compares **addresses** through `ptrtoint` when the provider cannot prove same-object order (keeps `memmove`-style code working, exposes both objects) |
| pointer difference across objects | the address difference, same rule |
| misaligned access | a load or store whose pointer is not provably aligned uses `m` with alignment 1 |

Memory-safety rules MSX-1 to MSX-6 of the C chapter of the engine document apply unchanged. C code is, as a whole, a `$unsafe` domain: safe Vetra callers see only the boundary types.

**Current state**: the implemented machine checks one arena and never frees; per-allocation provenance, epochs and tiers are design. Until they exist a translation MUST report its level of protection as "arena bounds only".

## 4.4 Aliasing

The translation performs **no type-based alias analysis** and sets no alias metadata. Consequences: a program that violates the effective-type rule behaves as a byte-level program (`-fno-strict-aliasing`), type punning through unions and pointer casts reads the representation, and the emitted listing reloads where the source reads again. `restrict` is not exploited (Section 2.1). Object lifetime still matters: reading a dead object is caught only to the extent of Section 4.3.

## 4.5 Behaviour table

| Source behaviour | Class | Policy |
| :--- | :-: | :--- |
| signed overflow, shift range, division | U | Section 3.5 |
| out-of-bounds, use after free, double free | U | trap or memory error |
| uninitialised read | U / indeterminate | defined: zero (automatic and `malloc` memory handed out by the translated allocator) |
| data race | U | not made safe: plain accesses stay non-atomic. A race is a program error confined by memory checks; `$dev` may enable race detection |
| modifying a string literal or `const` object | U | trap |
| unsequenced modifications | U | defined by the fixed left-to-right order |
| missing return value used | U (C), U (C++ at the end) | trap `unreachable` at the end of the function |
| infinite loop without side effects | U in C++ | preserved as a loop |
| null reference, misaligned reference binding | U | trap at use |
| calling through a wrong function type | U | refused or trapped (CCL-P09) |
| access after lifetime end of a local | U | slot remains valid until return; `$dev` poisons it at scope end (X) |
| overlapping `memcpy` | U | translated as `memmove` unless disjointness is proven |
| `longjmp` into a dead frame | U | refused with `setjmp` |
| ODR violation | U, no diagnostic required | detected where both definitions are translated: `LINK_SYMBOL_CONFLICT` |
| invalid `std::` preconditions (empty `front()`, iterator invalidation) | U | whatever the translated or bound library does, within memory checks; hardened library mode is the default for translated standard-library code |
| statically certain undefined behaviour (constant out-of-range index, constant division by zero in reachable code) | U | refused at translation with a location (proposal CCL-P31) |
| order of evaluation of operands and arguments | unspecified | left to right; C++17 mandated orders are a subset and are honoured (assignment right operand first, `<<` chain left to right, postfix before arguments) |
| order of dynamic initialisation across units | unspecified / indeterminately sequenced | unit order of the request, then declaration order |
| copy elision permitted but not required (NRVO) | unspecified | follow the provider's AST: mandatory elision always, NRVO when the provider marks it |
| identical string literals share storage | unspecified | merged by byte equality (canonical constant pool) |
| padding values | unspecified | zero |
| allocation of zero bytes | implementation-defined | a unique non-null pointer with length 0 |
| widths, `char` signedness, layout, bit-field order | implementation-defined | exactly the target compiler's, from the dumps |
| `exit` behaviour, signals set | implementation-defined | chapter 8 |
| conforming extensions | implementation-defined | accepted only if listed in this set |

Where chapter 2 says that `$release` wraps where `$dev` traps, a program that overflows has different observable results in the two profiles. That is deliberate and matches translational-engine Section 23.1.

Assignment in C++17 evaluates the right operand before the left; the left-to-right default never overrides a sequencing rule of the standard.
