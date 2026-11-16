# Language level 3: semantics

Normative. Typing, evaluation and lowering of the constructs of `level_three_grammar.md`. Every instruction sequence below is a composition of rows of `primitive_templates.table` and of the rows of `ladder_templates_e.table`; the fixed point of the chain, the `unchanged_*` baselines and the differential layers prove that a program that uses no construct of this level compiles to the same bytes as at level 2. Target: Linux x86-64 (the only target of the bootstrap compiler).

## 1. Operands

An operand of any intrinsic of this level is a scalar: an integer of any width and signedness, `bool`, an integer literal, a `ptr` or a typed pointer `&T`. A struct, array, slice, string, array literal, function pointer, enum or `void` operand is `intrinsic.operand` at the first token of the operand. Operands are evaluated in source order, each exactly once, left to right; a nested intrinsic in an operand is evaluated at its place. An integer operand wider than the width of the operation is truncated to that width by the instruction (the low bytes are used); no run-time check exists. A pointer operand carries no alignment check: an atomic operation on an address that is not a multiple of its width is a hardware event for the program (x86-64 performs it, but not atomically across a cache line).

## 2. The raw system call form (F3.01)

`$sys_call(n, a1, .. ak)` with `0 <= k <= 6` has the type `int64` and the value that the kernel returns in `rax`. The number `n` goes to `rax`, the arguments to `rdi, rsi, rdx, r10, r8, r9` in that order (the Linux x86-64 convention; `r10`, not `rcx`, is the fourth argument), and the instruction `syscall` runs; the registers `rcx` and `r11` are clobbered by the kernel and are scratch for the compiler. A count outside 1 .. 7 is `rawsys.arity` at the `$sys_call` token. There is no pad, no check of the number and no interpretation of the result.

**Error convention.** The result is the raw value of the kernel: a value in `-4095 .. -1` is a failure and is the negated `errno` (`-2` `ENOENT`, `-9` `EBADF`, `-11` `EAGAIN`, `-38` `ENOSYS`); every other value, including a large unsigned address returned by `mmap` (which as an `int64` is negative above `2^63`), is a success value. A caller tests `result < 0 && result >= -4095`, or `result as uint64 > 0xFFFFFFFFFFFFF000` for address results. There is no `errno` variable and no retry on `EINTR`.

The six forms `$sys_open`, `$sys_read`, `$sys_write`, `$sys_close`, `$sys_mmap`, `$sys_exit` keep their meaning and bytes (`$sys_open` is `openat` with `AT_FDCWD`, `$sys_mmap` maps anonymous private memory, `$sys_exit` is `exit_group`). A system call that does not return (`exit_group`, 231) leaves the code after it unreachable; one that creates a thread or a process (`clone`, 56, `fork`, 57) continues in the child with the registers of the parent and, for `clone` with a stack argument, with that stack: the child shares the function frame of the parent (`rbp` is copied), so it must leave the function by a call, an exit or a jump before it changes a local variable or returns. The lowering is `xf_system_call` (section 9).

## 3. Atomic operations (F3.02)

For a width `w` (`u8`, `u16`, `u32`, `u64`: 1, 2, 4, 8 bytes) the result types are the unsigned integers `uint8`, `uint16`, `uint32`, `uint64`; a value is returned zero extended to its type. `p` is the address, `v`, `e`, `d` values.

| Name (`atomic_` prefix) | Arguments | Result | Meaning | Ordering |
| :--- | :--- | :--- | :--- | :--- |
| `load_<w>` | `p` | the value | read | sequentially consistent (a plain load is sequentially consistent on x86-64) |
| `load_acquire_<w>`, `load_relaxed_<w>` | `p` | the value | read | acquire, relaxed (the same instruction) |
| `store_<w>` | `p, v` | `void` | write `v` | sequentially consistent (`xchg`) |
| `store_release_<w>`, `store_relaxed_<w>` | `p, v` | `void` | write `v` | release, relaxed (a plain store) |
| `exchange_<w>` | `p, v` | the old value | write `v`, return what was there | sequentially consistent |
| `compare_exchange_<w>` | `p, e, d` | the old value | if the value at `p` equals `e` (low `w` bytes) write `d`; return the value that was there | sequentially consistent |
| `compare_exchange_ok_<w>` | `p, e, d` | `bool` | as above, 1 when the write happened, 0 otherwise | sequentially consistent |
| `fetch_add_<w>`, `fetch_sub_<w>` | `p, v` | the old value | write old `+` `v`, old `-` `v` (modulo `2^(8w)`) | sequentially consistent |
| `fetch_and_<w>`, `fetch_or_<w>`, `fetch_xor_<w>` | `p, v` | the old value | write old `&`, `\|`, `^` `v` | sequentially consistent |

Every read-modify-write instruction carries the `lock` prefix (or is the implicitly locked `xchg`); `fetch_and`, `fetch_or` and `fetch_xor` are a compare-exchange loop that retries until no other writer intervened, so the old value returned is the value the final exchange replaced. The ordering names of `load` and `store` are the only ones: on x86-64 every other ordering collapses to the sequentially consistent one and no `_acquire` or `_relaxed` form exists for them. The success flag of a compare-exchange is the zero flag of the instruction; the old value is returned in the same operation, so `compare_exchange_ok` costs one more instruction (`sete`), not a second memory access.

## 4. Processor operations (F3.03)

`fence_full()` is `mfence`, `fence_store()` is `sfence`, `fence_load()` is `lfence`, `cpu_pause()` is `pause`; all four are `void` and take no operand (`wrong number of arguments for an intrinsic` otherwise). `cpu_rdtsc()` is `uint64`: `rdtsc` combines `edx:eax` into `rdx << 32 | rax`. The counter is the processor's time stamp counter: it is not serialised (pair it with `fence_load` for a measurement) and its unit is not a time unit.

## 5. Narrow memory access (F3.04)

`load_u16(p)`, `load_u32(p)` return `uint16`, `uint32` zero extended; `load_i8(p)`, `load_i16(p)`, `load_i32(p)` return `int8`, `int16`, `int32` sign extended to 64 bits, which is the canonical form of those types (`level_one_a_semantics.md` section 3). `store_u16(p, v)`, `store_u32(p, v)` write the low 2 or 4 bytes of `v` and are `void`. Together with the level 0 intrinsics `load_u8`, `load_i64`, `store_u8`, `store_i64` they cover every width; a signed store is the unsigned one. Addresses are unaligned-safe (x86-64).

## 6. The address of a narrow local (F3.05)

A local variable or a parameter of a type narrower than 64 bits (`bool`, `uint8`, `int8`, `int16`, `uint16`, `int32`, `uint32`) already lives in an 8 byte frame slot; with `narrowaddress` on `&x` (typed pointer to the type of `x`, with `pointers`) and `addr_of(x)` (`ptr`) are accepted for such a variable and are the address of the low byte of that slot (little endian: the same address as the 1, 2 or 4 byte object). The old message `cannot take the address of a variable or field narrower than 64 bits` stays for a **struct field** (in the record pointer meaning every field slot is 8 bytes and other code owns it) and for every other operand that is not a local or parameter, and for the operator `&x` of every program with the feature off; `addr_of(x)` of a narrow local keeps its level 0 meaning with the feature off (accepted, the address of the slot, no re-read narrowing).

A write through the address may change only the low bytes of the slot. To keep the canonical-form invariant, the compiler remembers the frame slots whose address was taken in the function (the mark set of `intrinsic_expressions`, cleared when the function has been walked) and **every read of such a variable in that function re-establishes the canonical form** (`movzx`/`movsx` of its width after the load), also a read that appears before the address operator in the text (a loop). A variable whose address is never taken compiles as before. Stores through the address with a width larger than the variable are the program's overflow of its own variable and have no meaning.

## 7. The root `$std` (F3.06)

`$import: $std::name;` and `$import: $std::a::b;` resolve like `$import: $stdlib::name;` with the root named `std` instead (`--root std=DIR`): the path is `DIR/name` or `DIR/a/b` followed by the extension rules of imports. Without a root named `std` the error is `unknown import root` at the line of the import. `$lib` stays an `unsupported import form`; with the feature off `$std` is as before an `unsupported import form`. A root named `stdlib` (the earlier workaround) keeps working.

## 8. Array literals as slice arguments (F3.07)

When the argument of a call meets a parameter of type `&[T]` and the argument is an array literal (`[a, b, c]` or `[v; n]`), the literal is converted as at any store site to `Arr[T:N]` where `N` is its length (every element converted to `T` by the implicit conversion rule; `literal.array.length` and `literal.repeat.element` as for arrays), it gets its hidden frame block of the function (the rule of `ae_temp`, `array.frame` above 65536 bytes), and the argument becomes the slice of that block with length `N`, exactly the value of `$slice(block, N)`. The block lives to the end of the function, so the callee may not keep the slice beyond the call. A literal that meets any other parameter type behaves as before (`Arr[T:N]` parameter: converted; anything else: `type.mismatch`). An array literal as the initialiser of a slice variable stays `type.mismatch` (the block would dangle by the time the variable is used).

## 9. Lowering

All sequences use the single pass conventions of the walker (operands pushed as temporaries counted in `SL_CG_DEPTH`).

| Construct | Sequence |
| :--- | :--- |
| `$sys_call` | operands in order, each followed by `push rax`; then `pop` into `r9`, `r8`, `r10`, `rdx`, `rsi`, `rdi` (as many as there are arguments, the last first), `pop rax`, `syscall` |
| `atomic_load_<w>` | operand; the zero extending load of the width (`movzx eax, byte [rax]`, `movzx eax, word [rax]`, `mov eax, [rax]`, `mov rax, [rax]`) |
| `atomic_store_<w>`, `exchange_<w>` | pointer, `push`, value; `pop rcx`; `xchg [rcx], al/ax/eax/rax`; for the exchange the zero extension of 8 and 16 bit results |
| `atomic_store_release_<w>`, `_relaxed_` | the same with `mov [rcx], al/ax/eax/rax` instead of `xchg` |
| `fetch_add_<w>` | pointer, `push`, value; `pop rcx`; `lock xadd [rcx], reg`; zero extension of 8 and 16 bit results |
| `fetch_sub_<w>` | as `fetch_add` with `neg rax` before the `pop rcx` |
| `fetch_and/or/xor_<w>` | pointer, `push`, value; `pop rcx`; `mov rdx, rax`; load the old value; the loop `mov rsi, rax ; op rsi, rdx ; lock cmpxchg [rcx], rsi ; jne` of the width |
| `compare_exchange_<w>`, `_ok_` | pointer, `push`, expected, `push`, desired; `mov rdx, rax ; pop rax ; pop rcx ; lock cmpxchg [rcx], rdx` (width); then the zero extension (value form) or `sete al ; movzx eax, al` (flag form) |
| `fence_*`, `cpu_pause`, `cpu_rdtsc` | `mfence`, `sfence`, `lfence`, `pause`; `rdtsc ; shl rdx, 32 ; or rax, rdx` |
| `load_u16 ..` | operand; `movzx eax, word [rax]`, `mov eax, [rax]`, `movsx rax, byte [rax]`, `movsx rax, word [rax]`, `movsxd rax, [rax]` |
| `store_u16`, `store_u32` | pointer, `push`, value; `mov rdx, rax ; pop rax ; mov [rax], dx` or `edx` |
| read of a marked narrow local | `mov rax, [rbp+d]` followed by the narrowing row of its type (`movzx eax, al`; `test`/`setne`/`movzx` for `bool`; the sized rows of level 1a) |

No byte of a program that uses none of these constructs changes: the hooks answer "not mine" below level 3 and with the features off, and the template rows are new rows (no row of an earlier table is changed).

## 10. Limits and what is not provided

At most seven operands per `$sys_call` (the number and six arguments: the kernel's limit). The mark set of the narrow locals covers frame slot numbers modulo 65536; a slot number above 65535 shares a bit with a lower one and only gets a re-read narrowing too many. Not provided (each is in `ladder_owner_decisions_e.md`): signed and 128 bit atomics, atomics on `bool` or pointers (use the 8 and 64 bit forms), weaker orderings for read-modify-write instructions, a restorer routine for `rt_sigaction` handlers (the call itself works; a handler cannot return without `SA_RESTORER` code that no Vetra function can be), `envp` as a third parameter of `main`, a type alias declaration, a thread or process intrinsic beyond the raw `clone`/`fork`.
