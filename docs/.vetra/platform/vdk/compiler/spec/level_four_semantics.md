# Language level 4: semantics

Normative. Typing, checking and lowering of the constructs of `level_four_grammar.md`. Every instruction sequence is a composition of rows of `primitive_templates.table` and of `ladder_templates_f.table`; the fixed point of the chain and the baseline `unchanged_four.sh` prove that a program that uses no construct of this level compiles to the same bytes as at level 3.

## 1. What is checked and what is promised

The compiler checks, at compile time and per function, that **no value derived from a secret reaches a place whose time or address depends on it**: a branch, a loop bound, a memory address, an array index, a variable time arithmetic instruction, or the argument of a function that is not itself checked. The promise is a statement about the source program and the instruction sequences this compiler emits for the checked constructs. It is **not** a proof about the machine: section 9 lists what remains unproved.

## 2. Secrets: where they come from and how they spread

A value is **secret** when it is (1) the value of a `$secret` parameter, local or struct field, (2) read from the elements of a `$secret` array or slice, (3) computed from a secret value by any operator, cast, call result (rule 4) or intrinsic of this level, or (4) assigned, stored through an index or member of a local, initialized into or iterated into a local variable. The **mark is a property of the local variable** (its frame slot), never of a type, so no conversion, overload or layout rule changes.

Flow rules (one forward pass per function, repeated until the set of marked slots stops growing, at most 16 times):

| Statement | Effect |
| :--- | :--- |
| `$var: name <- e;` and `name <- e;` | the local becomes secret when `e` is secret (a plain local that once received a secret stays secret for the whole function) |
| `a[i] <- e;`, `s.f <- e;`, `a[i] op= e;` | the local at the root of the target (`a`, `s`) becomes secret when `e` or the old value is secret (coarse: the whole local) |
| `$for (x in coll)` over a secret collection | the loop variable becomes secret |
| `$ret e;` | allowed with a secret `e` (the result of a call is secret when an argument is, rule 4) |
| a store through a pointer (`store_*`, `*p <- e`, `atomic_*`) | the value is allowed; the **mark is dropped**: memory behind a pointer is not tracked |
| a load through a pointer (`load_*`, `*p`, `atomic_*`) | the result is public, whatever was stored (not tracked); a secret loaded from memory is marked by assigning it to a `$secret` local: `$var: $secret uint64 k <- load_u8(p);` |

Secret arrays: indexing a `$secret` array or slice yields a secret value; `.len` and `.ptr` are public. A struct field marked `$secret` is secret in every read of it; a struct local is secret as a whole when it is marked or when a secret was stored into any of its fields.

`$declassify(x)` is the **only** way to turn a secret value into a public one: the node has the type of `x`, evaluates `x` (and checks it), and is public. It is the audit point (grep); it emits no code.

## 3. Branches and bounds

A secret value is never a condition of `$if`, `$while`, `$switch`, `$assert`, `$match`, nor the left operand of `&&` or `||` (short circuit is a branch): `ct.branch`. A secret value is never a start or end of `$for` (`ct.loop_bound`). Comparisons of secrets produce secret `bool` values: they are fine as data (`mask <- ct_mask_lt(a, b)`) and rejected the moment they reach a branch, which is the rule "a comparison used as a branch condition".

## 4. Calls

An argument that is secret (also inside an aggregate argument) requires the callee to be `$const_time` (`ct.call`). The attribute is a property of the function name: it is known before the definition is parsed (the pre-scan reads it), so a call may come before the definition. `$sys_*`, `$sys_call` and indirect calls (function pointers) never take a secret argument. The intrinsics of levels 3 and 4 are checked by their own rules (section 5), not by this one. A `$const_time` function is an ordinary function in every other respect: nothing is demanded of a `$const_time` function without secrets, and no secret is invented for it.

## 5. Addresses, indexes and variable time operations

| Construct | Rule |
| :--- | :--- |
| `*p`, `load_*(p)`, `store_*(p, v)`, `atomic_*(p, ..)`, `secure_zero(p, n)`, `$slice(p, n)` | `p` is never secret (`ct.address`); `secure_zero` and `$slice` counts are never secret (`ct.loop_bound`, `ct.index`) |
| `a[i]`, `a[lo:hi]` | `i`, `lo`, `hi` are never secret (`ct.index`) |
| `x // y`, `x % y`, `x //= y`, `x %= y` | neither operand is secret (`ct.division`; the hardware divider is data dependent) |
| `x <&s n`, `x >&s n` | `n` is never secret (`ct.shift`); a secret `x` shifted by a public amount is fine (the shift count is a constant of the program) |
| `+ - * & \| ^ ~ !` and comparisons | allowed on secrets (`*` is a fixed latency instruction on the targets of this compiler, see section 9) |

A pointer derived from a secret (`p + k` with secret `k`) is itself secret, so its use as an address is `ct.address`: "no secret dependent pointer offset" needs no extra rule.

## 6. Where the checks run

After a function was parsed and before it is emitted, only when the program has used a construct of this level (`$secret`, `$const_time` or `$declassify` anywhere). The pass reads the tree and emits nothing, so it cannot change a byte of the output. Node kinds the pass does not know yet are public leaves.

## 7. The constant time intrinsics (F4.02)

All operands and the result are 64 bit (`int64`, `uint64`, integer literal, pointer; narrower operands need `as uint64`, `ct.operand`). The result type is `uint64`. A **mask** is all ones (`0xFFFFFFFFFFFFFFFF`, also `-1` as `int64`) or zero.

| Name | Result | Lowering (straight line, no jump, no conditional move: `ladder_templates_f.table`) |
| :--- | :--- | :--- |
| `ct_mask_nonzero(a)` | all ones when `a != 0` | `neg rax ; sbb rax, rax` (the carry of the negation is set exactly for a nonzero value) |
| `ct_mask_eq(a, b)` | all ones when `a == b` | `xor rax, rcx ; neg rax ; sbb rax, rax ; not rax` |
| `ct_mask_lt(a, b)` | all ones when `a < b` **unsigned** | `cmp rcx, rax ; sbb rax, rax` (signed order: bias both with `^ 0x8000000000000000`) |
| `ct_select(mask, a, b)` | `a` when `mask` is all ones, `b` when it is zero; any other mask mixes the bits | `xor rcx, rax ; and rcx, rdx ; xor rax, rcx` (`rax = b ^ ((a ^ b) & mask)`) |

The operands are evaluated in source order and are all evaluated (no short circuit). The guarantee "branch free" is a property of the emitted bytes of the table and is tested with `objdump` (layer `ladder_secrets`: no `j*`, `call`, `ret`, `loop*`, `cmov*` in any row).

## 8. Secure zero and the compiler barrier (F4.03)

`secure_zero(p, n)` stores `n` zero bytes at `p` (`n` a 64 bit count, `p` a pointer; no result). Lowering: the pointer is pushed, the count goes to `rcx`, the pointer to `rdi`, `al` is cleared, then `rep stosb` (direction flag clear, as at process start and as every code of this compiler keeps it). `compiler_barrier()` has no result and emits **no instruction** (the bootstrap compiler has no reordering pass); it exists as the node `ND_BARRIER` in the tree.

**Volatile rule (normative, binds every pass present and future, including the `$opt` passes of the full compiler):** the nodes `ND_SECZERO` and `ND_BARRIER` are side effects on all memory. No pass may delete, merge, hoist, sink, split, vectorize into a different store set, or reorder a `secure_zero` against any load, store, call or barrier before or after it; no pass may treat the stored bytes as dead because they are not read later; a pass that moves a store across a `compiler_barrier` or removes a barrier is wrong. The count of `secure_zero` and `compiler_barrier` nodes of a function never decreases (the VBF rule for `mem.wipe`, `docs/platform/vbf/6-operation-set.md` section 14.3, applies; so does its `ct.select` rule for `ct_select`: never lowered to a branch, never turned into a compare and branch by a later pass). The bootstrap compiler performs no dead store elimination at all; the rule is for the compilers that will.

## 9. What is not proved (stated honestly)

1. **Microarchitecture.** The compiler promises the absence of secret dependent branches, addresses and divisions in the source and the emitted bytes of the checked constructs. It does not prove timing: multiplication latency on a given processor (assumed fixed for `*`), cache and TLB state, speculative execution and its side channels, port contention, frequency and power effects, the data dependence of `rep stosb` micro-code, and the operating system (page faults, scheduling) are outside the model. An `informational` timing test (`ladder_secrets/timing`) reports cycle counts and proves nothing.
2. **Memory is not tracked.** A secret stored through a pointer loses its mark; a secret loaded from memory is public unless assigned to a `$secret` local. Secret data held in a buffer reached by public pointers is the programmer's discipline.
3. **Whole local granularity.** One secret stored into one element of a local array marks the whole array.
4. **Callees.** `$const_time` is a promise of the callee's author, checked by the same rules inside the callee only for the values marked there; a `$const_time` function called with a secret argument but declaring the parameter without `$secret` is not checked on that parameter (the marks of a callee are its own declarations). The library functions of `std/crypto` declare their secret parameters.
5. **Spills and copies.** The stack machine of this compiler spills every temporary to the stack; secret values therefore also live in stack memory that `secure_zero` of the owner does not reach unless the owner wipes its locals. Registers and stack slots of dead frames are not wiped.
6. **Optimizing compilers.** Section 8 states the rule; a future pass that breaks it is not caught by this compiler.
