# Compiler and kernels

## Compiler (`vetra/vdk/tools/vetrac/compl`)
- Last published fixpoint: the commit "compl: one signature per system call": language layer 243/243, ssa and python layers green, fuzz 500/0. History: `notes/compiler-status.md`.
- Sync tags (docs/conventions/sync-regions.md): recognised, checked and generated for hosted x86-64 at wait scope task (`compl/common/_sync.vtra`); containers (VBF section 23, DCVBF tag items) and the held and stopped wait scopes are refused with E1-2449.
- The numeric kernels of the first stage dialect build as libraries with `--seed-dialect` and `--with=<the kernel they call>`.
- Linux x86_64 only (needs `as`, `ld`, `sha256sum`, `python3` for some test layers).

## Fixed and pending (running table)
| Item | State | Evidence or reason |
|---|---|---|
| One system call number with two argument lists (core form not written, `$throw` refused) | fixed | every system call carries six integer arguments; `lang/syscall_signatures` |
| Derived `==` errors pointing into generated text | fixed | reported at the derive |
| `fabric.vtra` undefined `PipelineKernel` | fixed by its owner | `--lib` of `kernels/priority/fabric.vtra` has no diagnostics |
| Six numeric kernels failing as libraries | fixed | `--lib --seed-dialect` (`--with=modular.vtra` for combin and crypto, `--with=elementary.vtra` for numerical and callback); elementary, numerical and callback kernel checks of the seed tests pass with compl builds |
| Library files compiling (rebaseline, compiler causes) | in progress | causes fixed so far are listed below this table |
| Certificate verification: revocation not enforced, anchor not checked (sealing audit) | fixed | fails closed: `--may-certify` is required, revocation is strict unless `--revocation soft`; `--vrl`, `--revoked-key`; name_permit, path_len and product_prefixes enforced; `tests/vetrac/compl/vc_check.py` 62/0 |
| Cryptography in the compiler: unaudited, constant time unchecked | partly | secret sharing multiplication made constant time; field, scalar, stream and authenticator code read for secret dependent branches and indices; still unaudited, timing never measured, commitment comparisons stop at the first difference |
| Crash on a constant generic argument given for a type parameter (found by fuzzing) | fixed | refused (`E1-1202`); `lang/err_constant_type_argument` |
| Crash when a deferred statement is followed by a `$match` whose arms all return (`vndi` providers, session and package) | fixed | `lang/defer_closed_match` |
| Children of a package facade declared with a plain `$module: name;` were unreachable (the whole `os/services` facade among them) | fixed | `lang/facade_children_use` |
| Text compared with or added to a byte slice | fixed | `lang/text_beside_bytes` |
| The complement of a literal in an unsigned type (`~0x7F` in `uint32`); bit operations on literals with the top bit | fixed | `lang/literal_complement`, `lang/err_literal_complement` |
| Function types written `fn(T) -> U`; `sqrt(x)` and `fabs(x)` of binary64; `__bitcast_f64__` of an unsigned word | fixed | `lang/float_roots`; hardware models of `vlib` compile |
| A literal shifted into the top bit in an unsigned context (`1 <&s 63`) | fixed | `lang/literal_top_bit` |
| State machine guards comparing two names, or a name with `Enum::Variant` | fixed | `lang/stmac_guard_names`; `algorithm/core` compiles |
| `$drop call;` meaning | open document conflict | compl runs it at the end of the scope like `$defer` (decision of the exception work); library code in `vndi`, the launcher and elsewhere writes `$drop f()?;` where an immediate discard seems intended; no page defines the statement |
| Compare and branch not fused after SSA conversion removed a store (translation audit) | fixed | the canonical form is written |
| Entry function and `META` language byte (translation audit) | fixed | `--entry=name`, `--source-language=n` |
| Data image relocations (translation audit) | fixed | globals hold text, `&global`, `&global[i]` and function addresses in all three containers; a global of a function type is callable; `lang/global_addresses` |
| Truncating signed remainder and saturating float to integer in the intermediate form (translation audit) | fixed | written as `srem` and `fptosi.sat`/`fptoui.sat` and read back; `saturating_cast[T](x)`; the trapping conversion to `uint64` now traps for negative values and not-a-number (it passed them through) |
| Importable compiler sources (translation audit) | fixed | `--compiler-library` with `--seed-dialect` and `--entry`; `tests/vetrac/compl/library_check.py` |
| Registry rows of the translation audit | fixed | pending rows recorded: `lang_id` 33, tool id 52, slot `E1-2600..2699`; no registry words minted |
| `x as int` for a float outside the range: [datatypes 14.1](../conventions/datatypes,buffers,registers-and-containers.md) says it saturates, the compiler traps (as VBF `fptosi`) | open document conflict | the compiler is unchanged; `saturating_cast[T](x)` saturates |
| Compile time of large library imports | partly | `$std::container` 20 s to 9.5 s (hashed function lookup, one walk per module in the re-export search, faster scanning, passes skip modules that never spell their word). Name lookups walk only the imports of the asking module and the constants of one name: 200 modules imported with `$export: $all;` 7.7 s to 1.1 s, 40000 constants 24 s to 3 s, the standard library facade check from about 1000 s (measured by the service libraries pass) to 63 s (measured here; the prelude's slice type is remembered); the back end has no inlining yet |
| A `$match` nested in an earlier arm made a later arm bind from the inner scrutinee: wild read or segmentation fault (memory safety; naming and directory report) | fixed | the scrutinee of the outer match is put back after each arm list; `lang/match_nested`. Binaries built by earlier compilers from such code are wrong and must be rebuilt; a text scan of `vetra/` found one candidate, `_base/algorithm/iterator/extras.vtra`; the compiler sources have none |
| Constant time (language level 4): `$const_time`, `$secret` on parameters and locals, `$declassify`, `ct_select`, `ct_mask_eq`, `ct_mask_lt`, `ct_mask_nonzero`, `secure_zero(p, n)` | fixed, with limits | `lang/const_time`, `lang/err_ct_*`. `$secret` struct fields are refused. Timing is not measured and the passes are not audited. All 94 units of `stdlib/crypto` compile once two library faults are removed: `aes/key_wrap.vtra` line 23 and `authentication/challenge_response.vtra` line 101 pass secrets to functions that are not `$const_time` |
| A module whose global initializers hold addresses while no instruction names pool data failed the canonical verifier ("a data blob is not referenced"; translation report) | fixed | the pool blob is written only when something names it, and a blob named by an earlier blob counts as used; the `trl_pool_anchor` work-around of `translational` can be removed by its owner |
| Recovery trees under `vfmt` after the formatter kept wrapping operators and `$asm` bodies as single units | fixed | `lang/wrapping_operators`, `lang/foreign` through `tree_check.py`; a line ending in `+%`, `-%` or `*%` continues |
| Foreign records, external imports as `IMPI` rows, word form writer (translation audit) | pending | `$extern` calls already survive the container as data image records |
| Module level `$static` and `$buf` storage with constant initial values | fixed | `lang/static_storage`; `sha256`, `sha512`, `xxhash` compile as libraries |
| Documentation code samples compiling (rebaseline) | pending | |
| Bypass: further code generation, VBF section 22 and recovery | pending | |
| Sync: VBF section 23, bit 21, revision 7, check 21, DCVBF items | pending | containers refused (E1-2449) |
| Sync: worker and process wait, budgets, other refused modes | pending | refused (E1-2449) |
| Sync: effect inference and lints | pending | |
| Optimization passes -O1..-O3 | pending | |
| Back ends ARM64, RISC-V, Windows PE, macOS Mach-O, BSD | pending | |
| Entry signatures: `main` with no parameters, with no result or an integer result, and `$main { }` | fixed | a wrapper is added; another signature is named (E1-1307 now has a text). A `Result` result of `main` is pending |
| Analysis limits (VF-06) | fixed | no limit on moved variables, borrow table grows, a full table or an unsettled secret fixed point is an error |
| Raw memory and null references (VF-04) | fixed for program sources | `$unsafe` required; a reference needs a value. The toolchain tree holding the prelude (and `--seed-dialect`) is trusted until its sources are annotated. Programs and tests outside it that use `load_*`, `store_*` or integer to pointer casts must now write `$unsafe` |
| Container size overflow (VF-08) | fixed | channel, list, dictionary and tensor sizes stop the program in both profiles |
| Moving a borrowed value, two `&mut` of one variable, second names of containers, growth under element references, outliving references (VF-05, VF-02, VF-03) | fixed for program sources | containers move, also into a field or an element (`lang/err_moved_into_field`); `*out <- *from` of a value holding containers is refused (`lang/err_deref_store_copy`); an element behind fields held by reference blocks growth and changing methods (`lang/err_held_element_*`). A reference a call or method gives back that may point at an element of a container (judged by types: a variable lent to the call, also as `&a.field`, or the receiver can hold the target type in a container) blocks the same (`lang/err_element_from_*`, `lang/err_element_through_field_held`, `lang/element_from_call_released`); it may refuse a returned reference to a plain field while a container of that type grows. A receiver reached through fields or elements (`a.b.method()`) holds the variable it is rooted at (`recv_root_note`; compiled and one refusal seen, nothing run). A spawn or asynchronous call statement that is not waited for and is lent a local is refused (`spawn_dropped_check`; two refusals seen; `lang/routines.vtra` line 85 now refused). Open: handles kept and never awaited, dropped asynchronous method calls, toolchain sources. `--library-copies` also refuses `<- *reference` in the libraries of the tree; existing library sources still do this (registry tool, `vndi`, `stmac`, `piecewise` and others), so it is not the default |
| Lists are not released (VF-19) | partly | `release()`; a list variable that starts empty or from a literal and that nothing else can name is released at the next turn of a loop and before every return (`lang/list_scope_release`); also lists from `::new`, `::clone` and functions of the module that return a new list, lists passed to functions of the module that keep them private, and refilled lists (`lang/list_release_calls`); lists that cross modules, are kept by anything else or live in constant time functions are not |
| Class constructors `$build`, `Type.$build()` (used by `_base/ucf`, `_base/uda`) | fixed | `lang/cls_build`; `_base/ucf` compiles. Generic classes with `$build` and a bare `$ret;` in one are refused. `uda` and `re` stop at missing library modules |
| Container ownership rules in the cryptographic libraries | fixed | 10 second names in `_base/crypto` found and corrected, the BLAKE3 round function trapped in the dev profile; `tests/vulnerability/crypto/base_list_ownership.vtra` |
| Writing through a shared reference (E0596) | fixed for program sources | `lang/err_shared_*`; fields, elements, changing methods and `&[T]` slices are followed (rows below); the libraries declare output parameters `&T` and are not held to it |
| `$impl: Trait for` a scalar type, methods on scalar values, inference through `&K` and `&[T]`, trait functions called by name in generic code | fixed | `lang/trait_scalar`; `concept_traits` compiles. No built in `Hash`: containers calling `key.hash()` need a library trait with impls |
| Certificate name and product constraints down a chain (VF-11) | fixed | `vc_check.py` (68 checks) |
| `authentication/challenge_response.vtra` constant time refusals | pending (library) | a secret password reaches PBKDF2, HMAC and SHA-256, which are not `$const_time`, and a printable check branches on it |
| Compiling programs that use large zeroed buffers (priority kernel tests took 75 to 95 s, 72 MB images) | fixed | large zeroed objects are placed above a 1 MiB low zone, so the image no longer stores their zeros; the container hash is faster; boot tests compile in 8 to 29 s and the image is 2.4 MB |
| A name bound to a `void` payload (`Result[void, E]`: pattern, `is_ok`, `unwrap`) | fixed | `lang/result_void` |
| Frames larger than the guard page of a thread or routine stack (VF-27) | fixed in `compl` | pages are read in order; `lang/frame_probe`, `lang/frame_guard` |
| Writes through shared references held in fields; methods that change their receiver (VF-29) | fixed for program sources | `lang/err_shared_through_field`, `err_shared_method`; results declared `&T` or `&[T]` of functions and methods are read only (`err_result_ref_*`, `err_result_view_written`, `result_ref_read`, `err_view_method_*`); a method called through `&dyn Trait` is judged against every type turned into such an object (`err_dyn_shared_changed`); `&[T]` struct fields stay read only (`err_view_field_*`); trait objects kept in fields or containers are not followed |
| A plain `[T]` variable or parameter given a reading view (VF-29) | fixed for program sources | `lang/err_view_copy_written`, `err_view_param_written`, `view_param_read`; through function values only parameters declared `&mut [T]` may be written (the function type carries it, and a function that writes a plain `[T]` parameter cannot be used as a value, `err_fn_value_*`); views put into plain `[T]` fields, closures that capture a view, and libraries are not followed |
| An element addressed before a call that may move it (assignment target, receiver, `&mut` argument) | fixed (was a crash) | the address is made after the call; `lang/assign_target_after_call` |
| `$dict` and `$set` hash seeds (VF-38) | fixed | each table starts from a number of its own (system random numbers); entry order is unchanged; tables of libraries that hash on their own are not covered |
| Release pass instruction bound (VF-36) | fixed | the exact number of copies and releases is compared with the buffer before rewriting; checked from scratch with functions of 60 thousand and 1.5 million releases (the latter keeps no releases); no committed test |
| Priority kernel error codes that stopped the error registry | fixed | `__vetragot__` keeps one name per code; its two budget codes use the numbers of the memory management unit; `assemble` runs into a scratch file (3200 rows); the 18 `vetragot` tests pass when placed inside the tree. As committed they sit outside it and no longer compile, before and after this change (raw memory without `$unsafe`, one moved value) |
| Integer `/` against the documented true division | first stage built | program sources refuse `/` and `/=` between integers (`lang/err_integer_slash*`), `div_trunc`/`rem_trunc` write truncation (`lang/div_rem_trunc`). migrated: the priority kernels (last sites in 696c75470), `vetrac/seal` and the seal command of `vetrac/encrypt`, `vfmt` (the controller's `muldiv` now floors its quotient to match its floored remainder). Open (owners migrate their own; `vlib/_base` is being migrated by its owner): `vlib`, engines, lookups, `translational`, `mvc`, the `vcmd` and development tools, the `vre` programs, `boot`, `others/virt` still use `/`; the virtual memory kernel was migrated in d64de62f7 (`compl --lib --check --integer-slash file` lists the places, a limited number per run); the float result follows their migration. See the note in `operations.md` 2.1 |
| Two callers of `boot_boot` | fixed | claim word, busy status; `tests/vdk/kernels/priority/boot_busy` |
| Methods added by `$impl` to a type of another module, also `$impl: Trait for str` | fixed | `lang/foreign_impl_use`, `lang/trait_str`; a second method of one name added by another module is refused (`lang/err_foreign_impl_twice`) |
| Writing through a `&[T]` slice, text or a shared reference passed as `&mut [T]` | fixed for program sources | `lang/err_shared_slice*`, `lang/mutable_slices`; `&[T]` struct fields and function value types keep the distinction (see VF-29 above) |
| `&x` where `&mut T` is taken | accepted in the toolchain tree only | so that library output parameters can move to `&mut` one signature at a time; program sources still refuse it |
| Language forms the system libraries met in `vlib/_base` | fixed except as noted | a line may begin with `+`; methods on values of plain enums and `$cslf` as their value; function values compared with 0 and cast to `uint64`; slices of different reference types in one unit; `&&T` types, `**p`, a reference to a slice variable; `$await` on a structure with a `poll` function; `$reexport` is accepted (re-export is automatic, renaming with `as` is not). `lang/library_forms`. Open: typed raw pointers (`*mut T` is an untyped address, so `*(p + n)` is refused); `$await` needs the `poll` to be a function, not a method |
| A second name for container storage through `clone()` of nested containers or through an `Option` or other enum payload | fixed; `clone()` in every source but the prelude, the move rules for program sources and the cryptographic libraries | enum payloads count for the second name and move rules (`lang/err_option_list_second_name`); `clone()` of a list, dictionary or set whose elements own storage is refused (`lang/err_clone_nested_*`, VF-54); `--library-copies` no longer flags a prelude copied elsewhere |
| `secure_zero` | stores 8 byte words, then bytes | not the `rep stosb` of the documented decision (needs a new operation); `lang/secure_wipe` |
| Closures in lists: a closure without captures lives in static data; one with captures that would leave its frame through `push`/`insert` | fixed (was a crash) | `lang/closure_list`, `lang/err_closure_list_escape`; a list of capturing closures cannot yet be built across functions |
| A named function where an `Fn(..)` type of the same signature is declared (E11202 `fn`) | fixed (compiler gap) | `lang/fn_as_closure`, `lang/err_fn_as_closure_sig`; `engines/network/crawl_frontier.vtra` and `_base/encoding/cache_policies.vtra` check clean |
| Unary operators before `as` (owner, 2026-12-04, in stages) | all three stages built | `compl` first refused the unparenthesised forms (57cf10aa9); no tracked source wrote one (one untracked compiler test was given parentheses; 904 units checked, no new refusal); `compl` now reads `-x as T`, `~x as T`, `!x as T`, `*r as T`, `&x as T` as the conventions table does, the operator first (`lang/unary_before_cast`, `lang/unary_with_parentheses`) |
| Large tables in `vlib/_base`: `E::name()` for a function of `$impl: E`, `$match` on a reference to a plain enum, more than 1024 variants, function names in constant arrays, more than 65536 functions or distinct strings | fixed | 16384 variants, 1048576 functions; the string table of the writer was fixed at 65536 entries without a check. `calculus/grad/ft1` checks in about 300 s and 2.8 GB. `lang/enum_associated_function`, `lang/enum_many_variants`, `lang/const_function_table`. Open: the list push costs about 80 ns |
| `uint128` and `int128` | fixed | two prelude structures of two words; `+ - * // %` (checked, with the wrapping forms `+% -% *%`), comparisons, `& \| ^ ~ <&s >&s`, unary `-`, `as` to and from integers and floats, integer literals up to 64 bits. Compiled into a program only when used. No 128 bit constants or literals above 64 bits. `lang/wide_integers`, `lang/wide_overflow_trap` |
| Bit reinterpretation (owner): `bitcast<T>(x)`, `a <*&> b`, `a <&*> b` | built | a copy between plain data of equal size ([operations](../conventions/operations.md), "Reinterpretation of bits"; the meaning of the two operators was proposed here, the owner gave none). Refused: unequal sizes, references, pointers, enumerations, containers, making a `bool`, constants; secrets stay secret. Rows `0x20000000000100F6`/`F7` in the operation table, the word registry and the workbook. `lang/bits_reinterpret` (the fast inverse square root, bit for bit) and `lang/err_bits_*` |
| `<*&>` took the target address before the value (VF-56) | fixed | the value is evaluated and copied first; `lang/bits_value_first` |
| `bitcast` into a type with a destructor (VF-57) | fixed | any method `drop` or `$drop`, nested included, makes a type not plain data; `lang/err_bits_destructor*` |
| `<*&>`, `<&*>` into a declared scalar dropped the secret mark (VF-58) | fixed | a scalar local named alone is written as a variable; `lang/err_bits_secret_assign`, `_mirror`. A write through `&mut` still loses the mark (the documented limit). A target in parentheses is refused (`lang/err_bits_paren_target*`) |
| A borrow of a local left its function through a call (VF-60, VP-LIB-43) | fixed for program sources | results and written arguments of a call count as holding what could be borrowed for them; each function records which parameters it stores in statics or into other parameters, settled over the whole program (function values by signature, overridable methods by name); `lang/err_borrow_*`, `lang/borrow_*`. The rule is conservative: a result that can hold a view of an argument counts as holding it even when the body builds it otherwise. Not followed: raw pointers, the trusted library tree, views of local lists (the list is kept) |
| A sliced local list was never released (VF-59) | fixed where the views are provably local | views are followed through the function: element access, `len`, sub-slices, copies into other variables, and functions that keep the slice (or `&$list`) parameter private; facts now hold across modules (dependencies are compiled first), so lists returned by library functions are released too: 20,000 `Sha256Hasher::oneshot` and `HmacSha256::compute` pairs peak at 0.4 MB (160 MB before). A list stays (leaks, safely) when a view is stored outside the frame, returned, captured, passed to a function judged later or not private, walked by `$for`, or when the list is filled more than once or a view variable is declared before the list. `lang/list_sliced_released`, `lang/list_view_escapes_kept`. **Found:** the borrow checker accepts a slice of a local list that is stored in a static, returned or boxed (the program is only safe because such a list is not released); refusing these is open |
| A module variable that owns storage could be copied whole (`$var: Held two <- one;`), giving a second name; growth through one then faulted the other | fixed for program sources | a module variable named whole counts as a place that owns its storage: copying, returning or passing it by value is refused (E11340), borrowing and `clone()` stay; `lang/err_module_value_*`, `lang/module_value_borrowed_and_cloned` |
| A constant changed through a field, element or `&mut`; an element of a constant array assigned (faulted at run time) | fixed | refused (E11207); what lies behind a pointer, reference or slice held by a constant is not part of it; `lang/err_const_*`, `lang/const_holds_pointer`. Methods that change their receiver are not judged against constants (open) |
| `at_exit` races and forked children | fixed | places are claimed and filled by compare and exchange; one thread runs the hooks and another one ending the process waits; a hook belongs to the process that registered it; `lang/at_exit_fork` |
| Feature switches and the kernel profile (owner, 2026-12-04) | built and applied to the tree's kernels | below; `lang/err_switch_*`, `lang/switch_kernel_allowed` |
| Work at the end of a process (library plan, phase B, layer 0): buffered output was lost | built | `at_exit(hook)` and `process_exit(code)` in the prelude; use below. `lang/at_exit_order`, `lang/at_exit_process_exit`, `lang/at_exit_not_after_panic`, `lang/err_at_exit_capturing_closure`. A program using neither is byte for byte unchanged in size |

Library causes fixed: float members `to_bits()`, `is_nan()`, `is_infinite()`, `is_finite()`, `abs()`; text and byte slices convert both ways (one type in the level one B rules); `$await call()?` waits before it tries; `&function`; `$slice(pointer, count)`; `$buf[T:n]` types; `$fence(...)`; the wrapping operators `+% -% *%` and their compound forms; arguments of the numbered system call builtins take any integer.

Library sources reported, not edited: `_base/ucf/ucf.vtra` imports standard library modules that do not exist (`core::value_container`, `core::hash::digest`, ...); `_base/stdio/direct/terminal.vtra` calls `io_is_tty` without importing `console`; `_base/stdio/scan.vtra` and `_base/crypto/os_entropy.vtra` use `-w`, which is no operator (`-%` is).

## What files of the toolchain tree are exempt from (report and proposal, 2026-12-05)

A file below the folder `vetra` that holds the prelude is trusted. The compiler's own sources, the prelude and seed builds are exempt as well. In a
trusted file, unless it belongs to the cryptographic libraries (`vlib/stdlib/crypto`, `vlib/_base/crypto`):

| Not checked in the tree | Refusal a program gets |
| :--- | :--- |
| a second name for storage a container owns: copying out of a field, element, reference or module variable (`<- *reference` is checked with `--library-copies`) | E11340 (E0507) |
| use of a container, or of a structure holding one, after it was moved | E11340 (E0382) |
| a container moved, grown or shrunk while an element of it is borrowed | E11340 (E0505 and the element rules) |
| a borrow of a local leaving through a call, a container or a static (VF-60); a closure with references put into a container | E11340 (E0597) |

Exempt for every trusted file, the cryptographic libraries included:

| Not checked in the tree | Refusal a program gets |
| :--- | :--- |
| writing or calling a changing method through `&T`, trait objects included; `&[T]` is read only; a function that writes a plain `[T]` parameter declares `&mut [T]` | E11340 (E0596) |
| `&x` where `&mut T` is taken | E11202 |
| raw loads, stores and atomic operations, a pointer made from a number, a reference or slice made from a pointer, outside `$unsafe` (foreign calls and `$asm` need `$unsafe` everywhere) | E11125 |
| a reference left without a value: unset variables, structure literals and constructor fields | E11125 |
| `/` between integers (checked with `--integer-slash`) | E11210 |

The command line feature switches do not restrict tree files either; that is by design. Checked everywhere: types, one level `clone()` of elements
that own storage, returning a reference to a local directly, closures that leave their frame, and every run time trap.

Measured: `--strict-tree` (new, off by default, for finding the work) applies the first table and the first two rows of the second (shared
references, `&x` for `&mut`) to tree files, the compiler's own sources aside; raw memory, null references and `/` are not part of it. `--lib --check --strict-tree` of `engines/math/calculus/grad/ag` stops at the limit of 100 errors (56 second names, 37
writes through shared references, 7 uses after a move); `grad/gst` gives 81 (42 shared writes, 15 second names, 13 uses after a move, 11 changing
methods on shared receivers). Each check takes about 95 s with or without the switch.

Proposed narrowing, in this order, nothing tightened yet (owner or main session to decide):

1. Each package owner clears its folder under `--strict-tree`; a cleared folder is added to a list of strict folders in the compiler (as the
   cryptographic libraries are listed today), so that it cannot fall back. Engines first (`gst`, `ag`), then service libraries, system libraries,
   tools, kernels.
2. Within a folder that is not clean yet, second names and uses after a move come first: that is where real shared storage faults were found.
3. When the list covers the tree, the default is reversed: strict everywhere, and the raw memory, null reference and `/` exemptions are removed one
   by one as the sources are annotated. The compiler's own sources stay exempt while the seed stage builds them.

## Work at the end of a process (`at_exit`, `process_exit`)

The return of the entry function and `process_exit(code)` end the whole process, every thread of it (`exit_group`); `$sys_exit` ends the calling
thread only (`lang/main_return_ends_threads`). A panic or trap in a thread ends that thread, as before.

**Assembly blocks (guarantee for code that relies on it, the thread start of the service libraries).** An `$asm` block is compiled as a function of
its own: push `rbx`, `r12`, `r13`, `r14`, `r15`; the block; pop them in reverse order; zero extend `rax` when the `$out` variable is narrow; `ret`.
Nothing is taken from or through `rbp` after the block, so a thread made inside it runs those pops and the return on its own stack (five words,
then the address it goes on at); it never reaches the statements of the function that holds the block.

For libraries that hold output back (stdio) and others that must finish work. No import is needed.

```vetra
$fn: flush_at_end() -> void { io_flush_all(); }     # a plain function: no parameters, no result
...
$if (!registered) { registered <- at_exit(flush_at_end); }   # for example on the first buffered write
```

| Point | Rule |
| :--- | :--- |
| `at_exit(hook) -> bool` | registers `hook`; false when 509 hooks are already held. A closure that captures variables is refused; a library that needs data keeps it in its own variables |
| Forked processes | a hook belongs to the process that registered it: a forked child runs none of the inherited hooks and holds only what it registers itself. A library that remembers "registered" in a variable must remember the process (`$sys_call(39)`) with it, or its child registers nothing |
| When hooks run | once each, the last registered first, when the entry function (`main` or `$main`) returns, or in `process_exit(code)`. A hook registered while they run runs next; `process_exit` inside a hook runs the remaining ones and ends with its code |
| When they do not run | after `panic`, a failed check or trap, a signal, or `$sys_exit` (the raw system call, as `_exit` in C). Nothing is known to be safe after a crash, so nothing runs then |
| Explicit exit in libraries | an `exit` function of a library must call `process_exit`, not `$sys_exit` |
| Threads | registration may come from any thread; the hooks run on the thread that ends the program, and another thread that ends the process meanwhile waits |
| Cost | none for a program that registers nothing and calls neither |

## Feature switches

Options of `compl` (for the command line pass to expose): `--disable=name,name`, `--enable=name`, `--preset=kernel`. They apply to the file named on the command
line and to every file outside the toolchain tree; the prelude is never restricted. A refusal names the switch (E11302). Borrow checking and memory safety are not
switches.

| Switch | Refuses | Default | Kernel preset |
| :--- | :--- | :--- | :--- |
| `exceptions` | `$try`, `$throw` | on | off |
| `classes` | `$cls`, `$class` | on | off |
| `inheritance` | a class with a parent | on | off |
| `dynamic_dispatch` | `&dyn Trait`, classes with overridden methods | on | off |
| `containers` | the types `$list`, `$dict`, `$set` | on | off |
| `generics` | generic declarations | on | only declarations with a size parameter (`const N: uint64`): vector, matrix and tensor code |
| `state_machines` | `$stmac` | on | on |
| `async` | `$async`, `$spawn`, `$await`, routines, `$chan` | on | on |
| `floats` | float types and literals | on | on |
| `simd` | vector types and `__simd_*__` | on | on |
| `tensors` | `$tensor` | on | on |
| `gpu` | nothing yet: `compl` has no GPU call construct | on | on |
| `python_layout` | the python style layout (not built) | off | off |
| `dynamic_values` | values without static type: interpreter only, refused by native compilation | off | off |

The kernel preset applies by itself to `vdk/tools/vetrac/kernels`. Limits: a container reached only through an inferred or imported result type is not refused.

Kernel inventory when the preset was switched on: of the switched off kinds the kernels used only `$list`, in the priority registry (the 109 entries, now a fixed
table of 128 slots inside the registry) and in twelve priority kernels (name lists, now fixed arrays; the tables of `__nete__`, `__autograd__`, `__comp__`,
`__exec__` and `__tc__`, now fixed arrays of 256 entries that refuse further entries with `E_DUNDER_NORMAL_USAGE_VIOLATION`; before they grew without bound).
Because a copy of a registry is now a registry of its own, the `bootstrap_singleton(s)` functions take `reg: &mut Phase0DunderRegistry`. Tests:
`tests/vdk/kernels/priority/boot*.vtra` (new `boot_tables`), `vmmu/registry_boot`, `vetragot/t_kernel`. Kept kinds in use: state machines, async routines, plain
methods on structures; generics only for sizes. Kept kinds `compl` does not offer in full: **GPU communication calls have no construct in `compl`** (the kernels hold
none that compile to device work). Not standalone before and after (`--lib --check`, errors unchanged): `callback`, `combin`, `crypto`, `elementary`, `modular`,
`numerical`, `reduce`, `sets`, `vpi` directly in `kernels`.

## Bypass and sync tags in `vetrac/kernels` (outside `vmem`)

No tag was added. Two facts, each checked on 2026-12-04, apply to every kernel:

* **Bypass.** The compiler gate is `refuse` by default, also for sources of the tree: a valid tag then stops the build (E1-2409), and `--bypass=permit` needs
  `--bypass-level` and `--bypass-manifest`. A tag in a kernel would therefore break every program and test that imports it until each of those builds passes the three
  options. Code generation inside a region drops only the index and slice bounds, overflow and container checks; raw loads and stores have no check to drop.
  **Waiting for the owner:** whether kernel consumers are to be built with a permit gate and a manifest.
* **Sync.** No kernel here uses `$spawn`, `$async`, `$await`, routines, `$yld`, `$select` or channels, so a region would be accepted and generate nothing.

| Kernel | Indexing sites (approximate; where a bounds bypass could apply) | Raw memory words | Tags |
| :--- | :--- | :--- | :--- |
| `callback`, `combin`, `crypto`, `elementary`, `isa_encode`, `modular`, `numerical`, `reduce`, `sets` | 0 | 1 to 144 each | none: nothing for a bypass to remove |
| `priority/__vctrl__` | about 2250 | 7 | none: gate (above) |
| `priority/__pipeline__` | about 1590 | 0 | none: gate (above) |
| `priority/__vetragot__`, `priority/__vmmu__` | 11 each | about 2650 and 940 | none: gate (above); the code works on raw memory |
| `priority/__tc__` and the files directly in `priority` | 2 each | 0 | none |
| the other `priority` kernels (`__agce__`, `__autograd__`, `__boot__`, `__cachee__`, `__comp__`, `__dbe__`, `__dbg__`, `__dsae__`, `__exec__`, `__hw__`, `__maoe__`, `__mesh__`, `__mk__`, `__nete__`, `__vm__`) | 0 | at most 1 | none |

## Why library compiling stopped
The compiler reserves a large virtual arena at start (`ARENA_VIRTUAL` is 8 GiB in `compl/common/base.vtra`, plus a further reservation reported at 4 GiB). Agents had been
limited to about 3 to 4 GB of virtual memory after an out of memory incident, so the compiler exited with "cannot map the arena". Reservations are not resident memory:
**do not use `ulimit -v` below about 16 GB**; limit resident memory instead if needed.

## Kernel move (commit `afd12046`)
`vetra/vdk/kernels` moved to `vetra/vdk/tools/vetrac/kernels`. Every `$import` resolves to the same target as before (4,564 checked, 4 were already missing). **Nothing was
compiled after the move.** Before the move the priority suite and the kernels facade already failed on `vlib/_base/errors/errors.vtra` (E11125, E11200) and E11200 at
`vpi.vtra` 22:43. Rerun the kernel suites first.
