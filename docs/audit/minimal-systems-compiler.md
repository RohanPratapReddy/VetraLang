# mvc, the minimal systems compiler: state and resume list

`vetra/vdk/tools/vetrac/mvc/` is a compiler and executor for firmware, operating system kernels and system software, written in the small dialect
of the compl core. Plan: `.dmp/.compl/mvc_plan.md`. Only feature source: `.dmp/.compl/systems_language_design_requirements.md`.
Tests: `tests/vdk/tools/mvc/`. Build: `sh vetra/vdk/tools/vetrac/mvc/build_mvc.sh <output> [compiler]` (without a compiler the chain starts at
the assembly seed).

## State

| Step of the plan | State |
| :--- | :--- |
| A, core and x86-64 | built; compiles itself and the compl core |
| B, structures, unions, arrays, volatile, atomics, assembly, attributes, tags, profiles | built |
| C, user library and `mvc run` | built |
| D, firmware and kernel libraries, x86-64 | built; the hardware parts have never run |
| E, ARM64 and RISC-V 64 back ends | built: assembled and inspected with clang and llvm; **no ARM64 or RISC-V instruction has ever run** (see below) |
| Borrow check (owner decision, added after the plan) | built; see below |

## Types

Sized names and the short forms `i8..i64`, `u8..u64`, `f32`, `f64` only. C names (`char`, `int`, `long`, `double`, ...) are refused with a message
that names the replacement. Layouts are those of the x86-64 System V ABI and are used on ARM64 and RISC-V 64 as well.

| C type | mvc spelling | size / alignment, x86-64 | ARM64, RISC-V 64 |
| :--- | :--- | :--- | :--- |
| `signed char`, `short`, `int`, `long` | `int8`, `int16`, `int32`, `int64` | 1, 2, 4, 8 (aligned to size) | the same |
| `unsigned char`, ... `unsigned long` | `uint8`, `uint16`, `uint32`, `uint64` | 1, 2, 4, 8 | the same |
| `char` (a text byte) | `char8`, unsigned | 1 / 1 | the same |
| `size_t`, `ssize_t` | `usize`, `isize` | 8 / 8 | the same |
| `float`, `double` | `float32`, `float64` | 4 / 4, 8 / 8 | the same |
| `long double` | `float80` | 16 / 16 | refused (their `long double` is a 128 bit format that mvc does not generate) |
| `_Bool` | `bool` | 1 / 1 | the same |
| `void *` | `ptr` (typed: `*T`) | 8 / 8 | the same |
| `void` | `void` | no size | the same |

Floating types and literals need `--float=scalar` (see "Requirements of the owner"); without it they are refused. `float128` and `f128` are
refused on every target. mvc computes nothing in floating point at compile time except the conversion of a literal to its IEEE bits (with big
integers); runtime operations use scalar SSE instructions and, for `float80`, x87.

Where the dtype references (`.dmp/.fmt`, `.dmp/.si`) and the rest differ:

* `float80` is defined in `.dmp/.si` and absent from `docs/conventions`.
* `.dmp/.fmt` describes `char*` and `int*` widths as ceilings of elastic storage; mvc has fixed C layouts only.
* `usize` and `isize` come from the requirements file; `.dmp/.fmt` does not define them.
* Of the aliases in the references only the `i8` style short forms are accepted.

Choices for the owner: `char8` unsigned (chosen); `float80` on x86-64 only (chosen); `float128` refused (chosen).

## Spellings added

`@naked` and `@interrupt` (accepted by the owner with the plan; `docs/conventions` was not edited). `offsetof(T, field)` beside `offset_of`.
`@cfg` is the conventions' attribute, in the part given under "Requirements of the owner". Options without a counterpart in the conventions:
`--float`, `--red-zone`, `--code-model`, `--pic`, `--format`, `--gc-sections`, `--stack-probe`, `-g`.

## Behaviour worth knowing

* The default build is the development build (`docs/platform/vdk/27-mvc-development-checks.md`): `--checks=off`, `--bypass=permit` and
  `--seed-dialect` need `--build=production`; user programs for x86-64 carry a runtime that reports traps and faults with source lines and
  holds stack, processor time and heap budgets, and the build warns of endless forms and dead code. The testing framework is
  `vetra/vdk/tools/mvc_testing/`.
* A trap in a program of the user profile prints a message and ends with status 101; freestanding code executes `ud2`. compl ends with 132 plus the kind.
* The smallest integer `% -1` is 0 and does not trap; `// -1` traps. `/` between integers is refused; `div_trunc` and `rem_trunc` cut
  toward zero (see "Closed in `mvc`").
* With `--checks=off` (production build) a shift by the width or more answers 0 (the sign bits for a signed right shift) and sums wrap.
* The sign and payload of a NaN result are not specified.
* Local objects of 16 bytes or more start on a 16 byte boundary; no larger alignment is given to locals.
* `--seed-dialect` is the relaxed dialect the compl core is written in (loose conversions, checks off, calls of undefined functions become a
  warning and a stop at run time; compiler intrinsics and `assert` are refused even there).

## Limitations

* One flat namespace for all modules; a source file named like an imported module resolves to itself.
* No `$bypass` manifest file (`--bypass=permit` or `refuse` only).
* Structures and unions are passed and returned by value in mvc's own convention (the caller copies an argument into its own frame and
  passes its address; a result is written through a hidden first pointer). They are still refused by value in `$extern`, `@abi`,
  `@naked`, `@interrupt` and `$async` functions, which are not that convention.
* No floating constant folding.
* Clobber lists of `$asm` save registers on x86-64 only (on the other targets a clobbered preserved register is refused), and the text of an
  assembly block is opaque to mvc: its errors come from the assembler.
* `~` of a literal in an unsigned context is refused (`x & ~15` with `uint64 x`): write the mask (stricter than compl).
* There is no `+%=` (the wrapping operators have no compound form).

## Limits (each is an error, none truncates)

16384 modules; 256 MiB per source file; 2,097,152 distinct names; a 16 GiB arena reserved without commitment; 200,000 temporaries in one
statement; 1 MiB of locals per function; arrays of at most 268,435,456 bytes of elements; 1,048,576 elements in a repeated non-zero initialiser;
8 nested sync or bypass regions; 64 selectors or values in one tag; bracketed nesting of about 400; expression trees of height 4,000;
6,000 nested expressions and structure layouts counted through the declarations they name (`nesting_too_deep`). The token array of a file stays mapped for the whole compilation.

## ARM64 and RISC-V 64

`--target=arm64` (or `aarch64`) and `--target=riscv64` (RV64IMAC, `lp64`; a user program built with `--float=scalar` is RV64GC, `lp64d`). mvc writes assembly;
`/usr/bin/clang` assembles it (`--clang=PATH`).
There is no default linker for these targets: `-S` and `-c` work, a linked program needs `--ld=PATH`, and `mvc run` refuses. Nothing produced for
either target has been executed: this host has no emulator. Treat both back ends as untested code until a machine or emulator has run them.

* Back ends: `back/arm64/`, `back/riscv64/`, of the same simple kind as x86-64 (temporaries in the frame). Traps, shifts, division, conversions
  and wrapping follow x86-64 when the guards are on. With a guard removed by a bypass tag or `--checks=off`, a division by zero does not fault
  (ARM64 answers 0, RISC-V -1) and an out of range conversion from floating saturates.
* Calls follow AAPCS64 and the RISC-V `lp64` or `lp64d` convention (floating values beyond `fa7` take integer registers; 32 bit values are sign
  extended, and narrow results are extended again after every call on RISC-V).
* `@interrupt` saves the caller saved integer registers and ends with `eret`, or with `mret` (firmware) or `sret` (kernel). The error code
  parameter is refused. Where the vector table points and how a cause is read is left to `$asm`.
* `$asm`: inputs in `x0..x5` or `a0..a5`, the output from `x0` or `a0`. Blocks for other targets are left out, but a function whose `$asm` blocks are
  all for other targets is refused (`unsupported_target`, on every target): give a block for the build target, an empty one when nothing is
  needed, or put `@cfg` on the function. A `@naked` function with no block for the target is refused the same way.
* A 2 byte atomic on RISC-V works on the aligned word around it; on an odd address it stops with an undefined instruction, since the value
  could cross the word.
* Named system calls use the Linux generic numbers (`$sys_open` and `$sys_mkdir` become the calls relative to the current folder); `$sys_time` is
  refused. A number written in `$sys_call` is the program's own.
* Libraries: `core/memory`, `registers`, `ring`, `bitmap`, `timer` and the plain parts of the kernel library build. `core/ports`,
  `core/interrupts`, `kernel/context`, `faults`, `paging`, `privilege` and the whole user library are written for x86-64: their functions are left
  out, a library function that needs one (the scheduler, `timer_start`) is left out with it, and a program that reaches one is refused by name.
  Global data of those files is still emitted.
* `float80` and `float128` are refused.

## Requirements of the owner (2026-12-04)

The lists of `build-queue.md`, with the later guidance: a compiler for firmware, kernels and basic system software has no vector support at all
(no vector types, no vectorisation, no wide operations); generated code uses the general registers; floating point stays off unless asked for,
for hosted code such as the math engines, and is then scalar only; no software floating point library; a programmer may still write vector
instructions in `$asm` and saves and restores that state.

| Requirement | State | Test (`tests/vdk/tools/mvc/`) |
| :--- | :--- | :--- |
| No vector instruction in compiler output, run time, startup or seed | Met on x86-64 by scanning disassembly: `mvc` itself, user programs with the user library and `_start`, the kernel library, scalar floating programs, and the assembly seed (which assembles with `-march=generic64+no87+nommx+nosse`, so it needed no change). The generated text tells the assembler to refuse them (`.arch .nosse` and the like; `.arch armv8-a+nofp+nosimd`; RISC-V by `-march`); a `$asm` block lifts that for its own text only. On ARM64 and RISC-V the evidence is that assembler check, not a scan. The one change in generated code: the sequentially consistent fence is `lock orq $0, (%rsp)`, because `mfence` belongs to SSE2 | `run/vectors_absent` |
| Floating point and SIMD off by default; explicit switch; scalar only | `--float=scalar`. Without it a floating type or literal is `floating_disabled`; x86-64 and ARM64 use general registers, RISC-V the integer calling convention, so C objects linked there must be built to match. Accepted in the user profile only (owner decision of 2026-12-04): firmware and kernel profiles refuse the switch (`profile_refused`), so they have no floating point, in `@interrupt` functions or anywhere else | `refuse/cases.txt` (`floating_off_*`, `float_switch_*`, `vector_*`), `run/vectors_absent` |
| Startup leaves vector units disabled | `mvc` emits no startup in the firmware and kernel profiles, so this is a library call the program's startup makes first: `core` `processor_units_off(keep_scalar)` (`processor_units_off_machine` for RISC-V machine mode). x86-64: `CR4.OSXSAVE`, and without scalar `CR0.EM`, `CR4.OSFXSR`, `CR4.OSXMMEXCPT`. ARM64: `CPACR_EL1` `ZEN` and `FPEN`; scalar floating point and Advanced SIMD share `FPEN`, so keeping one keeps the other; EL2 and EL3 are not touched. RISC-V: the `VS` and `FS` fields. Never executed | `run/systems_requirements` (the instructions are in the image or assembly) |
| `$sizeof`, `$alignof`, `offsetof` at compile time | `$sizeof` and `$alignof` existed; `offsetof` added beside `offset_of` | `run/layout_bytes` |
| Unmangled `$extern` symbols | existed | `run/systems_requirements` (assembly routines both ways, a linker script address) |
| Byte level reinterpretation | existed: casts between pointer types (there is no by value `bitcast` word) | `run/layout_bytes` |
| No red zone | `mvc` never addresses memory below the stack pointer; `--red-zone=off` is accepted, `on` refused. C objects linked into a kernel need `-mno-red-zone` of their own | `run/systems_requirements` |
| `memcpy`, `memset`, `memcmp` supplied by the program, never calls to themselves | existed: `mvc` turns nothing into a call | `run/systems_requirements` |
| Conditional compilation | added: `@cfg` before a declaration (also inside `$extern`), `$import` or `$module`; `target_arch`, `target_os` (`linux` for the user profile, `none` otherwise), `all`, `any`, `not`. Unknown keys and values are errors (the conventions warn). The conventions' `profile` and `feature` predicates and statement level use are not there; `$asm` keeps its `$target` | `run/conditional`, `run/systems_requirements`, `refuse/cases.txt` (`cfg_*`) |
| Code model and position independence | Generated code addresses everything relative to the program counter, so one code serves low and higher half images. `--code-model=low` or `high` places an x86-64 image linked without a script at 1 MiB or in the highest 2 GiB (other targets need a script). `--pic` links `-pie`; addresses held in data become relative relocations that a freestanding program must apply itself; a user program with such data is refused (`position_dependent_data`). Boot code that runs before paging must not use addresses held in data of a higher half image | `run/systems_requirements` |
| Absent: garbage collection, reference counting, exceptions, unwinding tables, implicit allocation, forced startup, C library, `main(argc, argv)`, classes, inheritance, run time type information | held already: an image has no undefined symbol, no `.eh_frame`, no interpreter, no library; `main` may take nothing; the words are refused | `run/systems_requirements`, `refuse/cases.txt` |

Limits: the text of a `$asm` block is not inspected, and `.byte` can encode anything; linked C objects and libraries are the programmer's;
`-S` text for RISC-V carries no restriction of its own (the assembler's `-march` does). The compilers built on the way to mvc by the seed chain
before mvc builds itself are compl's output and are not covered.

What switching floating point off breaks: nothing in `mvc` itself or in the `compl` core. Programs with floating code need the switch and are
user programs: the plain math packages (`mvc/plain_kernels.vtra` and `plain_linear.vtra` carry the flag and pass; `plain_catalog.vtra` needs
none) and the generated row kernels of `tools/adv_math_gen/gen_plain.py`. Nothing found needs floating point in firmware or kernel code.

## Bootloader requirements of the owner (2026-12-04)

No new language features for a bootloader: calling convention and link output only. Design of the boot chain: `docs/platform/boot/`.

| Requirement | State | Test (`tests/vdk/tools/mvc/`) |
| :--- | :--- | :--- |
| Microsoft x64 convention (`ms_abi`) on function pointers, declarations and the entry | Spelled as in the conventions: `@abi("win64")` before a function, a function pointer type or a function pointer field, and `$extern: "win64"`; `"C"` and `"sysv64"` name the default. The convention is part of the type: pointers of the two do not convert. A function with a body keeps `rdi` and `rsi` (`rbx`, `r12` to `r15` are kept as elsewhere). x86-64 only; no floating values; a win64 body is not built with `--float=scalar` (`xmm6` to `xmm15` would have to be kept); not for `@interrupt` or the `main` of a user program; no variadic calls and no structures by value, as elsewhere | `compare/win64` through `run/compare_c` (C on the other side, both directions, the caller's 32 bytes, `rdi` and `rsi`), `refuse/cases.txt` (`abi_*`) |
| PE32+ `.efi` output | `--format=efi` with `--profile=firmware` or `kernel`: the PE emulation of GNU `ld` (`-m i386pep --subsystem 10`, no time stamp) links the ELF object and writes `.reloc` for addresses held in data. The entry is `efi_main` or `--entry=NAME` and must be a `@abi("win64")` function of the program. Other objects, linker scripts, `--pic` and `--code-model` are refused: that emulation resolves some ELF relocation kinds wrongly (a `GOTPCREL` load was seen to read the value in place of the address); the kinds mvc emits resolve correctly | `run/boot_formats` (headers, entry, relocation, same bytes twice, entry disassembly) |
| Flat binary at a fixed address | `--format=binary -T SCRIPT`: `ld --oformat=binary`. The script fixes the address, puts the entry section first and should assert it; the zeroed memory at the end is not in the file and the program clears it; no headers or symbols (build the ELF image from the same script for them: the bytes are the same) | `run/boot_formats` (equal to `objcopy -O binary` of the ELF image, first instruction, a pointer at its fixed address), `refuse/cases.txt` (`binary_*`) |
| 16 bit code | not generated: the 512 byte first stage of a legacy BIOS boot is written in assembly outside mvc. mvc compiles 64 bit code only on x86, so that assembly has to reach 64 bit mode before it jumps into the second stage | none |
| Pointers, structures, volatile, `$asm`, linker scripts, freestanding mode | as present; no change | the earlier tests |

Not run: no firmware, no BIOS, no emulator has loaded any of these images.

## Tool chain requirements of the owner (2026-12-04)

| Requirement | State | Test (`tests/vdk/tools/mvc/`) |
| :--- | :--- | :--- |
| No stack protector and no stack probe by default in freestanding output | A protector never existed: `mvc` reads no thread local storage and calls no handler. The large frame probe (VF-27) is now made for the user profile only; `--stack-probe` adds the same inline loop to firmware and kernel code (it calls nothing). Unprotected by default there: a frame or an argument block of any size can step over a guard page, and no stack overflow is detected at all; the program chooses its stack sizes and guards. With the switch, `@naked` functions and `$asm` blocks stay unprobed, and a probe only helps where an unmapped guard lies below the stack and the fault has a stack of its own | `run/toolchain` (three targets) |
| No hidden call into `libgcc` or `compiler-rt` | existed: every operation `mvc` offers on its three targets is emitted inline, and an operation a target cannot do is refused by name. `memcpy`, `memset`, `memcmp` are never called by the compiler | `run/toolchain` (no undefined symbol in firmware and kernel objects of three targets, with divisions, a large frame, copy loops and, in the kernel profile, narrow atomics) |
| Any entry symbol, no forced `main` | `--entry=NAME` (or `ENTRY` in a script) existed and freestanding code needs no `main`. New: an `--entry` that is defined nowhere ends the build (`ld` alone only warns and picks an address). `--format=efi` defaults to `efi_main` | `run/toolchain`, `run/boot_formats` |
| Unused functions and data can be dropped | `--gc-sections`: one section for each function, variable and string, and the link drops the unreferenced ones. `@used` names and what a script keeps stay (vector tables belong there). `ld` cannot do this while writing PE or raw bytes, so for `--format=efi` a relocatable ELF link drops first (a script is not involved there), and for `--format=binary` the ELF image is linked and `/usr/bin/objcopy` takes the bytes (x86-64 only; refused for the other targets). With `-c` the object only has the sections. Without the switch the output is as before | `run/toolchain` |
| Debug information by switch, code unchanged | `-g`: line table (the assembler's `.loc`) and one DWARF 4 compilation unit with each function's name, line and address range; symbols with sizes exist without it. No types, variables, parameters or call frame tables: a debugger can break at functions and lines and name the frame it is in (frames are chained through the frame pointer), but shows no variables. `$asm` blocks carry the line of their statement. With `--gc-sections` dropped functions remain as entries at address 0, which `llvm-dwarfdump --verify` reports. `.efi` images carry the debug sections; a flat binary carries none (build the ELF image from the same script with `-g`: same bytes) | `run/toolchain` (same code with and without `-g` on three targets and `.efi`, lines and functions read by `objdump`) |

No debugger was attached to anything: none is installed here; the sections were read with `readelf`, `objdump` and `llvm-dwarfdump`.

## Boot code written with `mvc`

A UEFI loader, verification and a first kernel were written in `vetra/vdk/boot/` and removed on the owner's instruction on 2026-12-04 (history up to 7c9b28f16); the reusable helpers are in `vetra/vdk/vre/vlib/mvc/`. No change of the compiler was needed. Met while writing it: `a[i] as int64 < b` is read as the start of a generic type and needs parentheses; a `@naked` function takes `$asm` without `$unsafe` around it; a `$const` cannot hold a `ptr` to a text; a hosted test in the `kernel` profile linked with `--link` has to supply its own `_start`; the UEFI application is large for its source (about 150 KiB of code), as expected from checked arithmetic without optimisation. A user profile program links at `0x00007F8000000000` with a script of its own and needs nothing beyond argument words on its stack. Tests then: `tests/vdk/tools/mvc/boot/` (11, removed with the software; those of the helpers are in `tests/vdk/vre/vlib/mvc/`), `tests/vdk/tools/boot/library_agreement.vtra` (`compl`, both profiles). Checked on 2026-12-04 after the boot work: the mvc suite (323 passed, 0 failed) and the bootstrap with fixed point from the seed and from the published `compl`; the `compl` test layer showed the same seven failures with the seed built `compl` and with the one grown from `mvc` (`assign_target_after_call` and six `err_` diagnostics), which belong to `compl`.

## Large frames (VF-27)

In the user profile, and elsewhere with `--stack-probe`, on all three targets a block of more than 4080 bytes taken from the stack (a function's frame, or the area for the arguments of a call that go on
the stack) is taken 4096 bytes at a time and each step is read, then the remainder. The frame record above it is the write that keeps the distance
between two touched words under a page. The counter is `r11`, `x16`, or `t6` with `t5`: no argument travels in them and interrupt entries have
saved them before. `@naked` functions and the text of `$asm` blocks are not probed.

## Engines and lookups: what mvc lacks

Counted by name matches over `vetra/vdk/engines` (342 files, 43,987 lines) and `vetra/vdk/lookups` (531 files, 560,596 lines, 60 MB) on 2026-12-03.
The figures are files that use the construct. The limits above are large enough for the size; the features are the obstacle. mvc gained nothing
for these folders.

| Construct | engines | lookups | Plain mvc replacement |
| :--- | ---: | ---: | :--- |
| `str` | 230 | 372 | `*char8` with a length, or a `$struct` of the two |
| `$struct` (as used there, with the items below) | 176 | | plain `$struct` is supported |
| `$list` | 175 | | array with a count, or the array module of the user library |
| `$impl`, `self.`, `$cslf` | 161, 161, | `self` 1 | free functions that take a typed pointer |
| `$match` | 84 | | supported for integers and enums; patterns that bind values need an `$if` chain |
| `Option` | 79 | | a `bool` result and an out pointer |
| `Result` | 33 | | an integer error code and an out pointer |
| `$enum` | 29 | | supported without payloads; a payload needs a tag field and a `$union` |
| `Tensor` | 13 | 34 | needs a new feature or a library design (owner decides) |
| `&mut`, `$ref` | 10 | | references with the borrow check, or typed pointers |
| `f16`, `bf16` | 4 | 10 | needs new types (owner decides); storage as `uint16` with conversion functions |
| `$trait` | 2 | | a `$struct` of function values |
| `$cls` | 2 | 1 | `$struct` and functions |
| `$for` | 2 | | `$while` |
| `async`, `await` | 2 | `async` 1 | threads and channels of the user library, or a state machine |
| `$comptime` | 2 | | `$const`, or generated tables |
| formatted strings `f"..."` | 1 | 133 | explicit print calls |
| dictionary or map | 1 | | the hash table of the user library |
| `$try` | 1 | | explicit error checks |
| `$lambda` | 1 | 1 | a named function |
| `$move`, `$own` | 1 | `$move` 1 | `$move` with the borrow check; there is no owning type |
| `$defer` | 1 | | write the release on every path |

Needing a new feature if the code is to keep its present shape (none added): generics, methods, traits, sum types with payloads, a string type with
formatting, containers, tensors, 16 bit floats, closures, async.

### Engine gaps (probed, pass 1 of the rewrite)

Probed with one small program per form against mvc built from compl and the compl of the same day. For each gap: what mvc
does not accept, the files that need it, and what the rewrite does instead. mvc was not edited.

| Gap | Files under `vetra/vdk` that need it | Without it |
| :--- | :--- | :--- |
| `str`: length, `byte_at`, concatenation, comparison | 230 engine files; `engines/pipe/parser.vtra`, `engines/re/parser.vtra`, all of `engines/math` | `ptr` to bytes with a length |
| `$list`, `$impl`, `$cslf`, methods | 175 engine files | arrays with a count or `user/array`, free functions |
| `Result`, `Option`, payload enums | 98 engine files | status integer and an out reference |
| generics | `engines/cache`, `engines/database`, `engines/network`, `engines/distributed` and others through `vlib` containers (`BPlusTree`, `CuckooFilter`) | monomorphic copies or `user/table`; a shared generic container cannot be imported |
| `vlib` imports: every `_base` unit the engines import uses `str`, `$list`, `Result` or generics | all engine packages outside `math` (see their `$import` lines) | the dependency must exist in a form mvc reads: either `vlib` gains an mvc subset or mvc gains the features. **This blocks the non-math engines that were deduplicated into `vlib`** (rewriting them on `user` alone would bring the copies back) |
| `$import: $stdlib::...` (unicode, SHA-256, regex) | `engines/pipe/parser.vtra`, `engines/re/parser.vtra` | `core` and `user` libraries only; compl refuses these two imports too ("no module of the standard library has this name") |
| `$export`, `$pub $module`, selective `$import: x::{ ... }` | every facade (`vpi.vtra`) | plain `$module` and `$import`; compl accepts the plain forms |
| `$arr[T, N]` | all of `lookups` (generators fixed), `engines/math` catalogs | `Arr[T:N]`, accepted by both |
| constant arrays of strings | `lookups` (generators fixed), engine registries | mvc accepts `Arr[ptr:N]`, compl refuses it: a text blob and an offset array, accepted by both |
| one namespace for all modules | `lookups` (generators fixed), `engines/math` (61 packages declare `config`, `shadow`, `engine` names with prefixes; shared names remain unchecked), `engines/*/types.vtra` | unique prefixes |
| `$stmac`, `$cls`, `$pl`, `$tc`, `$vmem`, `$vrm`, `$intr`, `$chan`, `$spawn`, `$comptime`, formatted strings | `engines/pipe/parser.vtra`, `engines/re/parser.vtra`, `engines/re/vpi.vtra` | explicit state integers and functions; no concurrency |
| `$trait`, `$for`, `$try`, `$lambda`, `$defer`, `$own` | `engines/pipe/parser.vtra` (`$trait` and `$for` also one math file) | plain functions and loops |
| function values with lists in their signature, `$fn(...) -> ...` | `engines/math` (68 files) | function pointers over a pointer and a count |
| `$result(T)`, tensors, 16 bit floats | `engines/math`, `lookups` text only for 16 bit floats | owner decision |

Forms both compilers accept and the rewrite uses: `$struct`, plain enums with an underlying type, `Arr[T:N]` constants, `&T` and
`&mut T` parameters and field access through them, `$match` on integers, `*%`, character literals, string literals returned as `ptr`
(with `\0` separators), `load_u8` and pointer arithmetic inside `$unsafe`.

State of the importers before this pass: `engines/pipe/vpi`, `engines/re/vpi`, `_base/pipe/vpi` and `_base/re/vpi` do **not**
compile under compl (unknown `$stdlib` modules, then `$pl`, `$cls` and parse errors; `_base/container/stmac` is also refused). The math
self test compiled only after one `str` parameter was changed to `ptr`; its program then stops at load with
`undefined symbol: gs_abs_2` (an extern of the generated derivative kernels).

After the lookups and regex pass:

* `lookups` build with both compilers (`tests/vdk/lookups/mvc/lookup_tables.vtra`, not committed). The three rows above that name
  `lookups` are closed for it. `calculus/grad` is regenerated from its own tables, and its accessors no longer read past the arrays.
* Cost of the large tables: `mvc` needs about 2.6 GB and 30 s for the derivative catalog with one small package (31 MB of source) and
  1.7 GB for the other 60 packages (22 MB); `compl` needs under 300 MB and about 110 s for the first. Memory per source byte in `mvc` is
  worth an owner's look.
* `engines/re/linear` is a new backend both build. Writing it met these `mvc` rules, which code shared with `compl` must follow: shifts are
  `<&s` and `>&s`; integer division is `//`; a structure lent with `&mut` cannot be named again in the same argument list, not even to pass a
  copy of a field; two fields of one structure cannot be lent at the same time, so they become separate variables.
* Not rewritten: `engines/pipe` (all of it), the old surface of `engines/re`, the math engines (`str`), the other engines.
* Math engines still use `str`. The ones tried with the new lookups compile under `compl` (`ntt`, `ode`, `integral`);
  `calculus/grad/cn.vtra` fails on `str` methods that `compl` does not know.

### Non-math engines in the form `mvc` builds (pass 6, 2026-12-04)

`distributed`, `swarm_dcompute`, `system_mesh`, `agent_orch`, `agent_graph`, `database` and `tensor` are rewritten in place: no
other tracked file imported them. Free functions over structures in storage of the caller, status values in place of `Result`
and `Option`, fixed capacities (stated in each `types.vtra` or beside the structure; what would pass one is refused). All seven
build into one program with `mvc` and with `compl`; `agent_graph` and `tensor` need `--float=scalar` under `mvc`. Tests:
`tests/vdk/engines/<package>/mvc/` (not committed).

Copies made because `mvc` cannot read the shared unit: the lease transition table (`stdlib/loom/sysdgn/dcompute` uses slices), a
CRC32C step (`_base/crypto/non_crypto_hash`) and a sorted key array in place of the generic `BPlusTree`. `tensor` uses the
elementary functions and the Jacobi solver of `engines/math/plain`, so its matrices are at most 4096 elements and eigenvalues
are of side 64 at most.

Pass 7 (2026-12-04) adds `dsa`, `network`, `testing`, `compilation` and `cache`, with slice parameters where a call works on
the caller's arrays. Each now holds its own copy of what it took from `vlib`: sort, select and search kernels; a cuckoo filter;
a heap sort, the U statistic, the splitmix64 draw and `erfc` (with `exp` and `sqrt` of `math/plain`); a linear scan register
assignment; a counted block table. All twelve rewritten packages and `re/linear` build into one program with both compilers.

Not rewritten: `compression` (needs the DEFLATE, LZ4 and CRC32C codecs of `_base/encoding/compression`, which `mvc` stops at on
`$switch` and `$static`) and `security` (needs the primitives of `_base/crypto`, `$pub` in its facade; they are not to be copied
into an engine), `pipe` and the old surface of `re`. `compl` builds every engine facade but `pipe` and `re` into one program.
(`$static:` and `$pub` are read since; what remains is under "Codec and crypto units" below.)

`pipe` and old `re`: the missing `$stdlib` modules are only the first failure. With those import lines removed and the
`$if:` and `$while:` forms parenthesized in a scratch copy, `compl` still refuses both parsers (`str` methods, `match` on other
than integers, `/` between integers, slices), and `re` also refuses through `_base/container/stmac` (borrow conflicts). Neither
becomes buildable without a replacement backend as `engines/re/linear` is for matching; the import lines are unchanged.

Pass 9 (2026-12-04): `pipe` and `re` were replaced in pass 8. `compression` is rewritten over the fixed form codecs and built by
`mvc` and `compl`. `security` is rewritten in the fixed form over `_base/crypto/fixed` (keys are arrays in structures of the
caller, results are status values) and built by `compl` only; the blockers are under "Codec and crypto units".

Gaps met, as minimal cases (`mvc` not edited):

| Case | `mvc` says | `compl` | Needed by |
| :--- | :--- | :--- | :--- |
| `$fn: first(b: &[uint8]) -> uint8 { $ret b[0]; }` | `expected_type` (no slices) | accepts | `stdlib/loom/sysdgn/dcompute` |
| `$import: ./other::{ helper };` | `unsupported_construct`: this import form | accepts | every `vlib` unit imported selectively |
| `$fn: set(a: &mut Arr[uint8:4]) -> void { a[0] <- 1; }` | `aggregate_value` (an array is not indexed through a reference; wrap it in a `$struct`) | accepts | code that passes a bare array |

The other way round: `&s.field[0] as ptr` is accepted by `mvc` and refused by `compl` ("pointers convert only to and from 64-bit
integers").

#### Closed in `mvc` (2026-12-04)

The three cases are built (`run/slices_and_imports`, `run/trap_slice_bounds`, `refuse/cases.txt` `slice_*`, `array_reference_*`,
`import_*`):

* **Slices** `&[T]` and `&mut [T]` as the type of a **parameter only**. A slice is an address and a count, passed as two words.
  `s[i]` is checked against the count at run time (a constant negative index at compile time); `s.len()` is a `uint64`. An argument is
  `&array`, `&mut array`, a reference to an array, or a slice handed on by its name. Writing and handing on follow the borrow check as
  for other references; `.len()` conflicts with no borrow, so `f(s, s.len())` is accepted. Refused: a slice as a variable, field, result,
  module variable or function pointer type (`slice_stored`, `borrow_stored`), in `$extern`, `@abi("win64")`, `@naked` or `@interrupt`
  functions, and as a value. **Not added**, to stay small: range forms (`a[i..j]`), slices of `str`, lists or raw pointers, `for` over a
  slice, `fill` and other methods. A part of an array is handed on as `a[lo:hi]` (next section but one).
* **References to arrays**: `r[i]` on a parameter or local declared as a reference is an element, bounds checked, also inside `$unsafe`
  (a raw `*Arr[T:N]` still steps over whole arrays; `(*r)[i]` still works). `.len()` on an array or a reference to one is its length.
* **Selective import** `$import: path::{ a, b };`: `mvc` has one namespace, so the list hides nothing. It is checked that the module
  declares each name or reaches the module that does through its own `$module` and `$import` lines (`unknown_name`). Renaming, `*` and
  lists after `$module` stay refused. A source that uses a name it did not list builds here; `compl` is the stricter one.

**Integer division** (decision, so shared sources mean the same): `/` and `/=` between integers are refused in program sources, as
`compl` has refused them since `c88184eeb`; `//` and `%` are floored; `div_trunc(a, b)` and `rem_trunc(a, b)` (added) cut toward zero,
integers only. Dividing by zero traps; the smallest value cut by `-1` traps in `div_trunc` and is 0 in `rem_trunc`. Only
`--seed-dialect` (the `compl` core) keeps the truncating `/`. A declaration named `div_trunc` or `rem_trunc` takes the place of the word.

**Casts after unary operators** (`mvc` left as it is): in the precedence table of `constants,notations-and-operators.md` 14.1, `&{var}`
and the other unary operators (level 2) bind tighter than `as` (level 3), so `&s.field[0] as ptr` is `(&s.field[0]) as ptr`, as `mvc`
reads it; the level of `as` is still marked proposed (R2-A4-05). `compl` applies `as` to the operand first, and not only after `&`:
probed with the published `compl`, `~x as uint64` of a zero `uint8` is all ones (255 under the table) and `-x as int64` of a `uint8`
200 builds and gives -200, while `*r as int64` of a reference `r` is refused. The first two differ **silently** between the
compilers. Owner decision of 2026-12-04: `compl` first refuses a unary operator before `as` without parentheses, the tree is migrated,
then the table is adopted. Shared sources write the parentheses: `(&x) as ptr`, `(~x) as uint64`, `(*r) as int64`; both read those alike.
The `mvc` compiler and library sources, `vlib/mvc`, `tests/vdk/tools/mvc/`, `tests/vdk/tools/boot/` and `tests/vdk/vre/vlib/mvc/` were
migrated with the `mvc` meaning kept; a copy of `mvc` that fails on a bare unary operand of `as` then parsed all 656 files and refusal
cases of those folders without a hit.

#### Codec and crypto units (2026-12-04)

`compression` imports `_base/encoding/compression` (`errors`, `support/checksum`, `flate/deflate`, `flate/inflate`, `block/lz_four`)
and `ct_bytes_eq` of `_base/crypto`; `security` imports `_base/crypto/vpi`. `vlib/_base` was not edited. What follows was found by
compiling **scratch copies** and rewriting each refused line until the next one showed.

**Added to `mvc`** (`run/sub_slices`, `run/trap_sub_slice`, `run/trap_sub_slice_reversed`, `refuse/cases.txt` `sub_slice*`,
`public_*`, `export_list`, `static_*`, `wrapping_*`):

* `$pub` before a declaration or `$module`, and `$export: $all;`. Names are one flat space, so visibility is not enforced. Refused:
  `$pub(pkg)`, `$pub(super)` (the published `compl` refuses `$pub(pkg)` too), export lists, `$reexport`.
* `$static: T name` (with or without `<- value`) at module level, the same as a module `$var`. This is the libraries' spelling; the
  conventions describe only `$static $var`, which is immutable, and `mvc` refuses that form (so does `compl`).
* **Sub-slices** `a[lo:hi]` as the argument of a slice parameter, written bare or after `&` or `&mut`, of an array, a reference to an
  array or a slice. `lo <= hi <= count` or the bounds trap; constant bounds are checked at compile time. The borrow check takes the
  whole of `a`. Not a value anywhere else; no `[:n]`, `[n:]` or `..` forms; not of raw pointers.
* `wrapping_add`, `wrapping_sub`, `wrapping_mul`: the operators `+%`, `-%`, `*%` under their names.

**What the codec units still need, and the recommended form** (a request to system libraries; each form is one `compl` accepts):

| Unit | Stops `mvc` | Write instead | Scratch result |
| :--- | :--- | :--- | :--- |
| `errors` | `compress_error_name` returns `str`, through `$switch` | move that function to its own file that the codecs do not import | constants build |
| `support/checksum` | `$for (x in d)`; output slices declared `&[uint64]`; `d.len` without `()` | `$while` with an index; `&mut [uint64]`; `d.len()` | builds; CRC-32, CRC-32C and `compress_crc32_combine` of "123456789" give the published values under `mvc` and `compl` |
| `block/lz_four` | the two above; outputs through `&` (about 20 parameters); `""` as an empty slice; `put32(dst, op, xxh32(0, dst[op - clen:op]))` | `&mut`; `src[0:0]`; the checksum in a local first | builds; a frame round trip of 4096 bytes with both checksums passes under `mvc` and `compl` |
| `flate/bitio` | slices **stored in structures** (`CompBits.data`, `CompBitOut.dst`, `CompBitsMsb.data`) | the structure keeps positions only; every call takes the slice as a parameter | compile probe only, with the stored slice faked |
| `flate/huffman`, `inflate`, `deflate` | outputs through `&` (about 40 signatures in the four flate files); a module table borrowed without `$unsafe` (3 lines of `inflate`); two fields of one structure in a call, one written (6 calls in `deflate`); a field read beside the exclusive reference (`drop(b, b.cnt % 8)`) | `&mut`; `$unsafe`; separate arrays or a local copy; a local first | the rewritten copies compile; **not run** |

Not added to `mvc` for these, as more than a minimal compiler should carry or because they would loosen its borrow check: stored
slices (lifetimes), `str`, `$switch`, `$for`, field-wise borrows, reading arguments before an exclusive borrow, writing through `&`
(`compl` allows it to the libraries of the toolchain tree only, as a transition), and a string literal as a slice. The `flate` change
is the large one; the CRC and LZ4 changes are mechanical.

**Crypto** is not a matter of small additions: the facade and the files behind it (over 4,500 lines) use `$list`, `$impl` with
`$cslf`, structure literals, `$stmac`, `str` constants and `@error_band`; `mvc` stops first at that attribute. The `security` engine
itself is also still written with lists. Recommendation to system libraries: put the primitives the engines use in files of their own
in fixed form over caller buffers, import them directly and not through `vpi`, and let the present classes wrap them, so there is one
copy of each: constant-time compare and wipe over `&[uint8]`; HMAC-SHA-256 and HKDF-SHA-256 (`hash/digest/sha256` is already in this
shape); XChaCha20-Poly1305 seal and open; X25519; random bytes from the system. **Owner decision needed**: such code carries `$secret`
and `$const_time` (`hash/bytes`, `sha256`), which `mvc` refuses. Accepting them in `mvc` as marks it does not check is little work, but
then a build by `mvc` alone proves nothing about timing; until decided they stay refused.

**Security engine on `mvc` (pass 9).** The fixed forms exist (`305bdbad0`) and the engine uses them. What `mvc` refuses is all in
`_base/crypto`, nothing in the engine:

| Unit | Stops `mvc` |
| :--- | :--- |
| `fixed/wipe_compare` | `$const_time`, `$secret`, `$declassify` (`crypto_bytes_equal`); `secure_zero` (`crypto_bytes_wipe`) |
| `hash/bytes`, `hash/digest/sha256` | `$const_time`, `$secret`; `secure_zero` in `sha256` |
| `fixed/mac_derive` | `$const_time`, `$secret` (`crypto_hmac_sha256_key`); `secure_zero` |
| `fixed/curve` | `$const_time`, `$secret` (`crypto_gf_cswap`, the ladder bit); `secure_zero` |
| `fixed/aead` | `secure_zero`, and `wipe_compare` |
| `os_entropy` | `wipe_compare` |

Checked in a scratch copy: with the marks removed and the wipes replaced or dropped, `mvc` builds the engine with its test, which
passes. Owner decision needed as above, and for `secure_zero` (a wipe the compiler may not remove).

### Math in the new form: measurement (2026-12-04, owner decision: rewrite without `str`, lists, `Result`, `Option`, `$impl`)

Written beside the old code, built by `mvc` and `compl`, which keeps the old engines working until they switch:

| Unit (under `vdk/engines/math`) | Rewritten from | Old lines | New lines |
| :--- | :--- | ---: | ---: |
| `plain/discrete.vtra` | all of `core/numeric_discrete` | 267 | 284 |
| `plain/transforms.vtra` | FFT, chirp-z, DFT, convolution, DCT-II, Walsh-Hadamard, Haar of `core/numeric_transforms` | about 220 | 240 |
| `plain/calculus.vtra` | guarded derivatives, G7/K15 adaptive and tanh-sinh quadrature of `core/numeric_calculus` | about 330 | 339 |
| `plain/text.vtra`, `discrete/math/number-theory/plain.vtra` | text normalising, catalog searches and shadow tree of the number theory engine | about 60 | 103 |
| `plain/elem.vtra` | the `vlib` elementary functions these need (repeated: `mvc` stops at an attribute in `stdlib/math/core`) | | 163 |

* Results: the kernels answer bit for bit what the old ones answer (`tests/vdk/engines/math/plain_matches_core.vtra`, `compl`); known
  answers pass under `mvc` and `compl` (`mvc/plain_kernels.vtra`, `mvc/plain_catalog.vtra`); the number theory head and symbol searches
  match the engine for every head name (`plain_catalog_matches.vtra`; no catalog expression text is at hand, so expression hits were
  not compared). Tests are not committed.
* `mvc` builds the kernel test in under 1 s with 12 MB, the number theory searches with their lookups in under 1 s with 30 MB.
* Form: a list becomes a structure of a fixed array and a count (`PlainSeq`, `PlainSignal`, 4096 elements; graphs 64 nodes, trees 256
  nodes, texts 4096 bytes). Longer input is refused; this is the change in behaviour. A returned structure or list becomes a `&mut`
  parameter, a refusal a `false`. There is no common form for views of any length: `mvc` has no slices and `compl` does not index
  typed pointers.
* Found on the way: `mvc` has `as` and not `$as`; neither compiler passes a bit pattern of a float in a shared form (the memo signature
  of `core/types` needs one).
* Evaluating catalog rows was not covered by this measurement; the list free row kernels and engine shells below do it.
* Estimate for the whole set (28,088 lines of math engines; guesses from this pass, in passes of this size): rest of `core` and
  `router`, about 2,000 lines, 2 to 3 passes (complex-valued callbacks change signature; matrices and polynomials need capacities);
  the 61 `engine` and `shadow` shells, one change of `gen_engines.py`, 1 pass once rows can be evaluated; row kernels and text
  carriers, generator change and regeneration, 1 to 2 passes, with `mvc` memory for the large catalogs unmeasured; the hand written
  `calculus/grad` packages `gst` and `ag`, about 10,300 lines using generics, lists, methods and async, 4 to 6 passes and a design of
  their own for trees without containers.
* Generator: yes for the shells and the row kernels, which are repeated text; first settle the row signature and the capacities. Emit
  beside the old form until the importers have moved, then remove the old form. `core` and `grad` are rewritten by hand.

**Row kernels and engine shells in the list free form (2026-12-04, later; owner decisions).** In the tree, beside the old form.

* `python3 -B tools/adv_math_gen/gen_adv_math.py --plain-root vetra/vdk/vre/vlib/_base/math` writes `plain/support.vtra` and one
  `plain_<slug>.vtra` per package (`gen_plain.py`) and nothing else: 61 new files, 19.7 MB (about 3 MB compressed; the folder held
  62 MB). Each is imported by its engine; the cell texts repeat those of the old `rd1` and `xd1` files until the old form goes.
* Interface: `<slug>_peval_r` and `_x` (row, part, variable, `&MpkArgs` of 32 values, `&MpkCalls` of 8 functions, `&mut` result) answer
  value, text, not implemented, too few arguments or no row; `_ptext_` gives a written cell. `p` and `fs` are in the order the row
  tables of `lookups/math` list (`pn`).
* Engine shells: `gen_engines.py` writes `plain.vtra` in each of the 60 generated engines (searches, shadow tree, row evaluation,
  `<slug>_plain_solve`; shared types in `math/plain/plan.vtra`). Not carried over: the memo, the numeric route after a table miss
  (`integral`, `limits`, `series`, the two inverse transforms) and the per domain method wrappers (call the kernels). The derivative
  catalog engine has none.
* Checked: all 60 packages and all 60 shells build with `mvc --float=scalar` (shells 1 to 15 s, at most 345 MB). Under `compl` the
  12,461 evaluated cells equal the old kernels bit for bit with arguments matched by name, and every rule and expression row of all 60
  old engines gives the same status, stamp, value and text as its shell, except 3 rows where a function name was read as a parameter
  (the shell answers the text) and 562 rows calling a function with no implementation (undetermined). A checksum over the rule rows of
  four packages was the same under both compilers; no program evaluates all rows under `mvc`.
* **Argument order fault of the old generated kernels, fixed by regeneration.** The row tables list one parameter order for both cells of
  a row, but each kernel numbered `p` and `fs` over its own cell and took its own variable. 292 rows had a result cell a caller following
  the list would compute wrongly (`calculus/differential-equations/ode` rule 211). `gen_adv_math.py` now numbers both cells against one
  layout (`unify_row`). Before regenerating, the three generators reproduced every committed file under `_base/math` (without
  `calculus/grad`, which they do not write), `lookups` and `engines/math` exactly, after one repair in `gen_lookups.py`: it recognised
  unimplemented helpers by an attribute that `3fb7b17a8` removed, so a rerun would have marked them implemented. After regenerating, the
  16,230 numeric cells equal the lowering of their cell by argument name (text and under `compl`), text cells are unchanged, and only
  the `pn`, `rfi`, `rdi`, `xfi`, `xdi` and `xpn` tables differ. The rows are listed in `tools/adv_math_gen/relayout_rows.csv`; in 189
  the listed layout itself changed. Signatures are unchanged and the engines pass `p` and `fs` through, so no caller needed a change; a
  caller that had adapted to the old numbering of a listed row has to follow `pn`.
* Linear kernels (`plain/linear.vtra`, from `core/numeric_algebra`): Aberth roots, dense solve, conjugate gradient, Jacobi eigenvalues,
  series acceleration; matrices to side 64. Bit for bit under `compl` (`plain_linear_matches_core.vtra`), known answers under `mvc`
  (`mvc/plain_linear.vtra`).
* Numeric routes (pass 8, later than the shells above): `plain/limit.vtra` (guarded limit) and `plain/route.vtra` (gradient,
  integral, limit, series, the two rational inverses, from `router/handoff`). The five shells with a route gained
  `<slug>_plain_solve_numeric`, which takes it when no row matches; `<slug>_plain_solve` answers as before. A series is refused from
  4096 terms and a packed rational above 32 values. `calculus/grad/plain.vtra` (hand written) holds the derivative catalog searches
  and the gradient route; its row kernels and texts are not emitted. Built by both compilers (`mvc/plain_routes.vtra`,
  `mvc/grad_plain_catalog.vtra`; the catalog one takes `mvc` 35 s and 2.7 GB).
* Real valued solvers (pass 9): `plain/solve.vtra` (Ridders and Brent, Romberg and Filon quadrature, Runge-Kutta, Dormand-Prince
  and backward differences, shooting, Crank-Nicolson heat, Gaver-Stehfest, divergence and curl). Bit for bit under `compl`
  (`solve_matches_core.vtra`), known answers under `mvc` and `compl` (`mvc/plain_solve.vtra`).
* Not in this form: what of `core` takes complex callbacks or lists beyond the above (complex functions and complex step, residues,
  Talbot and the other complex plane Laplace inversions, inverse z, Filon Fourier, partial fraction classes) and the pipelines of
  `router/handoff` that are not among the numeric routes above.
* Expression index of the derivative catalog (fixed 2026-12-04, a77558d58): the tables hash the variable, a bar and the
  expression; the searches hashed the expression alone. `grad_find_expr` takes the variable from a leading `d/dV`, otherwise
  `x`, which finds 150,656 of the 151,163 workbook rows by their expression text; for the others the caller names the variable
  (`grad_find_expr_in`, `grad_plain_find_in`). The table contents still have no generator.
* Owner decision (2026-12-04, later): engines are built by `compl` and kept minimal; `mvc` support is no longer required of them.
  The complex valued math and `router` pipelines named above are therefore not rewritten.

### mvc forms compl rejects

`_base/pipe`, `_base/re` and the math self test import the engines (`engines-importers.md`), so a rewritten engine should also build with compl.

Probed on 2026-12-03 with one small program per form against compl built by the seed route from commit `73e6f2883`.

| Form mvc accepts | compl | What a file that must build with both does |
| :--- | :--- | :--- |
| `@repr(packed)`, `@repr(C, align(N))` | refused by name (they were accepted and ignored; `@repr(C)` is the natural layout and is accepted) | must not depend on them |
| `$sizeof(T)`, `$alignof(T)` (the documented spelling) | accepted, as are `$sizeof[T]` and `$alignof[T]` | write the documented spelling |
| `offset_of(S, field)` | accepted | none |
| `$union` | refused | overlay by explicit loads and stores |
| field access through `*S` (`p.field`, `(*p).field`) | refused (compl reaches fields through references only) | use references |
| `read_volatile`, `write_volatile`, `atomic_*` | refused | keep in files only mvc builds |
| `float80` | refused | `float64` |
| `[value; count]` | accepted for arrays; the count must equal the length | none |
| `<&s=` and the other compound shifts | accepted | none |
| `$import: user`, `core`, `kernel` | refused (the libraries are mvc's) | none |
| `$asm` with AT&T instructions | refused (compl assembles its own instruction set) | keep in files only mvc builds |
| `--profile=firmware` or `kernel` | no such option | |

Accepted by both: structures and arrays of structures, nested arrays, enums with an underlying type, `* *T`, `char8`, short type names, function
pointers and arrays of them, `$match`, wrapping operators, compound arithmetic, `$extern` functions and variables, `$unsafe`, sync tags.

The silent layout difference of the first row was fixed on 2026-12-03 together with the size query spellings, `offset_of`, repeats and compound shifts.

## Verification

On 2026-12-03, x86-64 Linux, with mvc built by itself. Final commit with the borrow check: `73e6f2883`.

| Check | Result |
| :--- | :--- |
| `bootstrap.sh` from a `git archive` of commit `73e6f2883` (also run at `a1fae0e9a`) | chain from the assembly seed run twice (about 60 s, 83 MB) and chain through a published compl (6 s): identical binaries |
| first stage and self built mvc | emit identical assembly |
| mvc builds the compl core (4.3 s, 208 MB), which builds full compl | that compiler rebuilds itself byte for byte and is identical to the seed route of the same commit |
| compl's test layer on both | 287 pass, 0 fail with either (at the earlier commit, with older compl: 272 and 15, the same list) |
| `run_tests.sh` (run, refuse, compare, link) | 255 passed, 0 failed |
| `differential.py`, checks on | 1500 programs, 72,000 compared calls, and 300 more (14,400) with the final compiler: 0 differences from clang (calls where both sides give a NaN are not compared) |
| `differential.py`, checks off | 200 programs (9,600 calls), and 150 more (7,200) after the shift rule changed: 0 differences |
| `traps.py` | 23,533 cases, 0 failed |
| `fuzz.py` | seed 7: 1500 cases, 0 failed; seed 1234: 5000 cases (260 accepted, 4740 refused), 0 failed; borrow check seeds only, seed 5: 2500 cases, 0 failed |
| `subset.sh` (compl's test programs) | 208 runnable, 51 built by both (6 in the relaxed dialect), 50 agree; `shifts` differs by design: mvc traps on a shift by the width or more while checks are on |

Faults found by the tests and fixed, each with a test: `$extern` variables were not parsed; wrapping operators on typed constants reported
"constant overflows"; a failed assembler or linker left a partial output; enum variants separated by `;` were refused; `--sync=honor` was not the
default; attributes on constants were lost; with checks off a shift by the width took the count modulo the width; a large local that is not an
array was not aligned to 16; compiler intrinsics and `assert` became run time stops in the relaxed dialect.

One fuzz case once hung and did not reproduce; the likely cause, a child assembler reading the harness's input, was closed off.

### ARM64 and RISC-V pass

Same day, on top of `32856fc56`; mvc built by the published compl and then by itself (fixpoint).

| Check | Result |
| :--- | :--- |
| x86-64 assembly of mvc's own source and of the earlier run tests, checks on and off | byte identical before and after the change |
| mvc's own source (relaxed dialect) and the portable run tests, both new targets, checks on and off | assemble with clang; `llvm-jitlink --noexec` resolves every relocation of 58 objects without loading anything to run |
| argument places for 20 mixed arguments, including floating and 32 bit values on the stack | the same registers and stack offsets as clang 21 chooses, read from both listings, on both targets |
| `run_tests.sh` with the new tests | 271 passed, 0 failed |
| `run/cross_targets.vtra` | both targets, objects of the right machine, same bytes twice |
| `run/damaged_input.vtra` (400 damaged sources, all three targets) | passes |

Not checked: the behaviour of any emitted ARM64 or RISC-V instruction. Selection was reviewed by reading; assembling shows only that it is legal.
The differential, trap and fuzz scripts were not run again for x86-64 because its output did not change.

### Large frames and the emulator job

2026-12-04.

| Check | Result |
| :--- | :--- |
| mvc built by the published compl, then by itself; the whole chain from the assembly seed on a copy of the tree | both reach the fixpoint |
| `run_tests.sh` with the new tests | 276 passed, 0 failed |
| `compare/frame_guard.vtra` (four ways of running into the end of a 16 KiB stack with one guard page) | passes; built with mvc of the commit before the probes, three of the four write below the guard (45,080, 4,120 and 27,832 bytes) |
| `run/large_frames.vtra` (checks on and off), `run/wide_call.vtra` (700 arguments, more than a page of them on the stack) | pass on x86-64 |
| `compare/portable.vtra` (calls both ways, layouts, globals, atomics of every size, four processes sharing counters) | passes on x86-64 |
| `compare/traps.vtra` (the integer part of `traps.py`: 20,446 cases, 4,221 of them trapping) | passes on x86-64 |
| the script of the workflow's emulator job with `TARGETS=x86_64`, no emulator, `/usr/bin/ld` | 18 of 18 |
| the same programs for ARM64 and RISC-V 64: 15 run tests and 3 comparisons each, C halves built with clang | 36 of 36 assemble and `llvm-jitlink --noexec` resolves them; `-mcmodel=medany` is needed for the RISC-V C halves |

The job `cross` of `.github/workflows/testing.yml` installs `qemu-user`, `clang` and `lld` on the runner, builds those programs for both targets
and runs them. It has never run: this host has neither the emulator nor `ld.lld`, so no ARM64 or RISC-V program has been linked or executed, and
the workflow starts only for `main`, a pull request into it, or by hand. The Vetra tests under `tests/vdk/tools/mvc/` are committed (2026-12-04);
the shell and Python scripts there are not. Neither target has a user library: the programs end with a status, write through named `$sys_` calls or the C halves' own system
calls, and nothing that needs the x86-64 user library (threads, files, the scheduler) is run there. Interrupt entry, `$asm`, firmware and kernel
images are not part of the job.

### Requirements of the owner

2026-12-04, commit `33d23c827`.

| Check | Result |
| :--- | :--- |
| chain from the assembly seed on a `git archive` of the commit, and chain through a published compl | identical binaries; the disassembly of that mvc has no vector or floating point register |
| mvc builds the compl core, which builds full compl and rebuilds itself | byte identical, also to the seed route of the same commit; compl's own test layer was not run again |
| `run_tests.sh` | 301 passed, 0 failed |
| the test step of `testing.yml` restricted to `tests/vdk/tools/mvc/` | 293 passed, 0 failed, 9 helper files, 9 files under `compare` and `link` left to their own tests |
| the script of the emulator job with `TARGETS=x86_64`, no emulator | 19 of 19 |
| the same programs for ARM64 and RISC-V 64, C halves built to the calling convention in use | 38 of 38 assemble and `llvm-jitlink --noexec` resolves them |

Not run: anything for ARM64 or RISC-V, any freestanding image (so `processor_units_off` has never executed), `differential.py`, `traps.py` and
`fuzz.py` (the last three were run later, below).

### Scripts run again after the boot work

2026-12-04, x86-64, `mvc` as committed in `74d42aaaa` and built by the stable compiler. `traps.py` and `differential.py` write floating point and
do not pass `--float=scalar`, so as they stand every case is refused with `floating_disabled`; they and `subset.sh` were run through a wrapper
that adds the switch to `build`.

| Check | Result |
| :--- | :--- |
| the test step of `testing.yml` restricted to `tests/vdk/tools/mvc/` and `tests/vdk/tools/boot/` | 327 passed, 0 failed, 22 helper files, 10 files under `compare` and `link` left to their own tests |
| `traps.py` | 23,533 cases, 0 failed |
| `differential.py`, checks on | 1500 programs, 72,000 compared calls: 0 differences |
| `differential.py`, checks off | 200 programs, 9,600 compared calls: 0 differences |
| `fuzz.py` (without the wrapper) | seed 7: 1500 cases (76 accepted), 0 failed; seed 1234: 5000 cases (262 accepted), 0 failed |
| `subset.sh` | 227 runnable, 53 built by both (6 in the relaxed dialect), 52 agree; `shifts` differs by design, as before |

### Tags, source limits and profiles

2026-12-04, commit `01bbb6961`: requirements VP-MVC-02 to VP-MVC-04 of `docs/vulnerability-prevention/mvc.md`.

What failed and was fixed:

* Tags: a bracket word with Cyrillic, Greek, full width or zero width characters was read as prose; an exact tag in a file with hidden
  characters was accepted, as were `$kernels:$none` alone and `$order:[$program, $relaxed]`, and a tag after a block comment on its line;
  a tag in a `$lang` line or in an item removed by `@cfg` did not meet the gate.
* Source limits: long chains of casts, indexes, calls or fields, `$match` nested in arms, and long chains of constants, enums or structures
  that need each other ended the compiler with a segmentation fault; a line with very many selectors took more than a minute.
* Profiles: the firmware profile imported the kernel library (heap, frames, scheduler). Imports now follow the layer: the kernel library is
  refused in firmware, the user library outside the user profile (`user::bytes` included).

Fixed later the same day (ce9520be9): the time of the checks for duplicate locals, parameters, fields and match arms grew with the square
of their number (10,000 about 3 to 12 s, 100,000 not finished in 60 s). Names are now found through maps: 100,000 locals build in 4.4 s,
parameters in 1.5 s, fields in 0.7 s, match arms in 7.6 s, and 10,000 of each in 0.1 to 1.2 s. A borrow checked function still holds at most
1024 variables.

**The user profile** (owner decisions of 2026-12-04):

| | firmware | kernel | user |
| :--- | :--- | :--- | :--- |
| Core language, constants, static data | yes | yes | yes |
| Inline assembly, volatile, sections, interrupts | yes | yes | refused |
| Linker script (`-T`, `--entry`) | yes | yes | yes |
| Privileged instructions of the core and kernel library (ports, interrupts, control registers) | yes | yes | refused |
| Function pointers, atomics, barriers, bypass and sync tags | pointers only | yes | yes |
| Dynamic memory, standard streams, handles, threads | refused | kernel heap only | yes |

* `-T` is accepted in the user profile (`run/toolchain`, `placed_user`, links and runs a program with `run/fixtures/user_placed.ld`).
* Refused with `profile_refused`, naming the function: every function of `core/ports`, `interrupt_load` of `core/interrupts`,
  `processor_units_off` and `processor_units_off_machine` of `core/units` (on x86-64, ARM64 and RISC-V 64), `page_fault_address` of
  `kernel/faults` and `enter_user` of `kernel/privilege`, when a user program calls it, takes its address, stores its address in static
  data, or reaches it through another library function. Importing `core/ports`, `core/interrupts`, `core/units` or `kernel/faults`
  without reaching such a function stays allowed (the interrupt table and fault table helpers build and run). `$import: core;` and
  `$import: kernel;` as a whole, and every toolkit file with `$asm`, were refused before and are.
  Cases `*_user` of `refuse/cases.txt`, `run/privileged_files_in_user_programs`.
* The other privileged functions of the library cannot be imported by a user program at all, also not by name: `space_activate` and
  `page_forget` of `kernel/paging` (the file imports `core`, which has volatile access), `msr_read`, `msr_write` and `system_install` of
  `kernel/privilege` (the file has naked functions). Cases `paging_user`, `privilege_user`. Found by reading every library file with
  `$asm`; the remaining blocks (`kernel/spinlock`, `kernel/context`, `user/signal`, `user/thread`) hold nothing privileged.
* **Cannot be refused**: what an `$asm` text does. The compiler does not read it. A user program's own `$asm` is refused, but the `$asm`
  of files under the library folder is trusted, and `--library=DIR` chooses that folder; objects and archives given to the linker are not
  inspected, and bytes written as data in trusted `$asm` can encode any instruction. The processor, not the compiler, keeps a user
  program out of ring 0 instructions.

| Check | Result |
| :--- | :--- |
| comment lines built by `mvc` and the stable `compl`, 784 with the gate closed | none accepted by one and refused by the other; with the gate open `mvc` needs the flag only, `compl` also a level and a manifest |
| the test step of `testing.yml` restricted to `tests/vdk/tools/mvc/` and `tests/vdk/tools/boot/`, with `run/tag_recognition.vtra`, `run/source_limits.vtra` and 12 new refusal cases | 341 passed, 0 failed, 23 helper files, 10 files under `compare` and `link` left to their own tests |
| `bootstrap.sh` of commit `01bbb6961` without its `compl` test layer: seed chain twice, chain from the stable `compl`, first stage and self built assembly, `mvc` builds the `compl` core which rebuilds itself and equals the seed route | all identical |
| `fuzz.py` | seed 7: 1500 cases (71 accepted), 0 failed; seed 1234: 5000 cases (231 accepted), 0 failed |

Not run again: `compl`'s test layer, `differential.py`, `traps.py` and `subset.sh`.

## Not tested on this host

* No image was ever booted (no emulator): firmware and kernel images are linked and inspected with `readelf`, `nm` and `objdump` only.
* Interrupt entry on hardware, port input and output, activation of page tables, loading of the interrupt table, the change of privilege level,
  the system call entry and timer hardware have never run. The data structures behind them are tested as ordinary programs.
* No ARM64 or RISC-V output has run, hosted or freestanding.

## Resume list

1. Let the workflow's emulator job run and fix what it finds; interrupt entry and the unit switch off still need a system emulator or a
   machine.
2. A user library for ARM64 and RISC-V 64, if the owner wants hosted programs there.
3. A `$bypass` manifest.
4. Run the firmware and kernel libraries under an emulator on a machine that has one.

## Checks that are not Vetra tests

The workflow runner reads `run/` and `refuse/cases.txt`. The comparison with C, the linked images and the damaged input are now Vetra tests there
(`run/compare_c.vtra` with C halves in `run/fixtures/`, `run/link_images.vtra`, `run/cross_targets.vtra`, `run/damaged_input.vtra`; they need
clang, `ld` and `objdump`). The integer cases of `traps.py` are `compare/traps.vtra` with their exact arithmetic in C; its `float80` cases are
not ported. Not rewritten in Vetra: `differential.py` (random programs against clang), `subset.sh` (the compl test programs against compl),
`bootstrap.sh` (the workflow has its own bootstrap steps). These, `traps.py`, the `link/*.sh` scripts, `fuzz.py` and `run_tests.sh` are kept;
being shell and Python they cannot be committed under `tests/`.

## Borrow check

Decided by the owner after the plan (finding VF-09). `middle/borrow.vtra`. It is an analysis only: it runs after lowering when a program writes a
reference type, `&mut` or `$move`, changes no instruction and needs no run time support.

What is checked:

* `&T` (shared) and `&mut T` (exclusive) as the types of parameters, local variables and results; `&mut x` borrows exclusively; `$move x` moves.
* A use of a moved value, on any path and around loops (`E0382`); a second exclusive borrow (`E2001`); an assignment (`E2002`) or a move
  (`E2003`) of a borrowed value; shared and exclusive use at once, writing through a shared reference, and using a reference while another made
  from it needs it (`E0502`); a reference that would outlive what it points into, including a returned local (`E2004`); a result reference needs
  exactly one reference parameter, from which it borrows (`E2005`).
* A reference lives until the last statement of its block that names it.
* Refused as not analysable: a reference in a structure, union, array, module variable, function type or cast, a reference to a reference
  (`borrow_stored`); a reference without a value (`borrow_unassigned`); a reference from a pointer or number (`borrow_pointer`) or from a module
  variable (`borrow_static`) outside `$unsafe`; indexing a reference to a single object outside `$unsafe` (slices and references to
  arrays index their elements); a function with references used as a value
  (`borrow_function_value`).
* Limits are errors (`borrow_limit`): 1024 variables in a function of such a program, 64 reference arguments in flight, 512 MiB of analysis state
  for one function.

What it does **not** do:

* Raw pointers (`ptr`, `*T`) are unchecked. Turning a reference or an address into a raw pointer leaves the check silently, and storing it in
  memory is not followed. `$var: p <- &x` with no written type is a raw pointer.
* Inside `$unsafe` a reference made from a pointer or a module variable has no known source: nothing about it is checked against that source.
* A borrow covers the whole variable (two fields of one structure cannot be borrowed exclusively at the same time), and some programs that a
  finer analysis would accept are refused.
* Nothing is checked between threads, and there is no owning type, so use after release of heap memory is **not** caught.

Cases of the findings against compl, as refusal tests in `refuse/cases.txt`: VF-02 (element reference while the array is written), VF-03 (stored
from an inner block, returned through a helper, inside a structure), VF-04 (reference without a value, from a number, from a pointer), VF-05
(move of a borrowed value, one variable twice as exclusive argument), VF-06 (moves and borrows beyond the 64th variable, limits as errors).
Suspended `$async` routines do not exist in mvc. `docs/vulnerability-prevention/mvc.md` and `docs/audit/vulnerability-fixes.md` were not edited.

Measured: 689 lines of checker and about 40 lines elsewhere (mvc is about 8,000 lines before and 8,700 with it). A program of 6,000 small
functions written with references built in 2.7 to 2.9 s and 190 MB against 2.3 to 2.6 s and 126 MB written with raw pointers; the two binaries are
identical. Programs without references do not run the check.

## Pass of 2026-12-05: nano-debug, struct and function forms, runtime on further targets

Reference: [27-mvc-development-checks.md](../platform/vdk/27-mvc-development-checks.md) and
[28-mvc-target-matrix.md](../platform/vdk/28-mvc-target-matrix.md).

| Work | State | Evidence |
| :--- | :--- | :--- |
| `mvc nano-debug`: source patterns; instrumented run of x86-64 user programs | built and run | `run/nano_debug` |
| `mvc run` leaves no scratch folder after a failed build | built and run | `run/nano_debug` |
| `@struct` and `@fn` change forms, versions, `$fslf` | built and run | `run/struct_function_forms`, `refuse/cases.txt` (`change_*`, `fself_*`) |
| development runtime for AArch64 and RV64 user programs | built, assembled only; never linked or executed | objects assembled with `clang` without undefined symbols; job `cross` not run |
| testing framework `--target`, `--run-with` | built; run with a stand in on x86-64 | `run/testing_framework` |
| budgets without a runtime | refused (`no_budget`) | `refuse/cases.txt` |
| pointer width as a target property, RV32, Cortex-M, AVR, Xtensa | not built | |

The 32 bit work has not begun. What it has to change first: `usize` and `isize` are aliases of the 64 bit integer types and pointers, function
pointers and slices are laid out with 8 byte words in `front/types.vtra`; the middle end computes addresses, lengths and `$sizeof` as 64 bit values
and keeps every temporary in an 8 byte frame slot, which all three back ends assume. No 32 bit target name is accepted.

Compared with the compiler as it was before this pass, `--build=production -S` output of the `run`, `compare` and `link` test sources for the three
targets is byte identical wherever both accept the source (119 outputs; `run/library_user` and `run/library_signals` were left out).

### An owning heap type (described, not added)

To catch use after release of heap memory, mvc would need a type that owns an allocation, for example `$own *T`: obtained only from an
allocator function declared to return it; moved, never copied; lending `&T` and `&mut T` that the present check already follows; released by a
function that takes it by `$move`, so that later use is `E0382` and release while lent is `E2003`. A value that goes out of scope still owning
would be a compile error (no hidden release, so no change to the code), which also needs a flow check that every path moves it, and a rule for
owning fields inside structures. This is a type system extension and an owner decision.

## Pass of 2026-12-05: 32 bit targets

Reference: [28-mvc-target-matrix.md](../platform/vdk/28-mvc-target-matrix.md), Sections 4, 6 and 7.

| Work | State | Evidence |
| :--- | :--- | :--- |
| pointer width a property of the target (d9a9a3370) | built | 649 compilations for the 64 bit targets byte identical before and after |
| RV32IMAC back end; Cortex-M back end for ARMv6-M, v7-M, v7E-M, v8-M Baseline and Mainline (384219676) | built, checked as bytes only | `run/narrow_targets`: objects assemble with `clang`, are 32 bit ELF of the target and the same twice; refusal cases `narrow_*`. Nothing executed or linked |
| 64 bit helper functions, `library/core/wide.vtra` | built and run on x86-64 | `run/wide_arithmetic`: 324 pairs of edge values and 60,000 generated pairs against the processor |
| bare metal development run time: trap reports to `mvc_trap_report`, stack limit at every entry, fault entry | built, checked as bytes only | `run/narrow_targets` |
| AVR, Xtensa, other processors | not built; refused by name (ed5f65236) | `refuse/cases.txt` (`target_*_not_built`) |
| other operating systems | not built | Section 7 of page 28 |

Run at ed5f65236: all 413 refusal cases pass; `run/narrow_targets`, `run/cross_targets` and `run/wide_arithmetic` pass; the bootstrap from the
assembly seed (with `compl` of the committed sources) reaches the same bytes as the build by the previous `mvc`. **Not** run in this pass: the rest of
`run/`, `compare/` and `link/`, the toolkit tests, the compiler test layer, `fuzz.py`, `differential.py`, `traps.py`, `subset.sh`, and no workflow.
`run/library_user` and `run/library_signals` were neither compared nor run (a safety check refusal of an earlier pass; waits for the owner).

Open, in order of use:

1. Execute the 32 bit output on an emulator or boards a runner or the owner provides, and fix what it shows. Until then neither back end is to be
   trusted for a device.
2. Link an image for each 32 bit target (needs a linker for it), with a sample linker script that defines the two stack symbols.
3. A 32 bit form of the toolkit files `hardware/mmio.vtra` and `kernel/deferred.vtra`; `$asm` forms of `library/kernel` for the new targets.
4. Smaller code and frames: temporaries of 4 bytes where the value needs no more.
5. AVR (16 bit pointers, separate program memory) and Xtensa (register windows), from their manuals; neither is on this host.

Items 3 and 5 are done by the next pass.

## Pass of 2026-12-05: platforms, WebAssembly, Xtensa, AVR, 32 bit forms

Reference: [28-mvc-target-matrix.md](../platform/vdk/28-mvc-target-matrix.md), Sections 1, 7 and 8. Nothing outside x86-64 was executed on this host.

| Work | State | Evidence |
| :--- | :--- | :--- |
| user programs for FreeBSD, NetBSD, OpenBSD (37da67458), macOS and Windows (42720d1ef) | built, checked as bytes only | `run/system_targets` |
| WebAssembly (4227aa707), Xtensa (88cc36d41, bcffa7604), AVR (d9dedad1b) back ends | built, assembled only | `run/wasm_target`, `run/xtensa_target`, `run/avr_target`; refusal cases `wasm_*`, `xtensa_*`, `avr_*` |
| failures of the first GitHub run in `mvc` (fdb7681ea) | repaired | run 47493280338: ARM64 and RV64 job passed, no `mvc` failure on x86-64 (as reported by the coordinating pass; not read here) |
| 32 bit forms: register bus and deferred work of the toolkit, stack switching of `library/kernel` on RV32 and Cortex-M, 64 bit atomics on `wasm32` | built; the new instructions assembled only | `every_module_builds`, `run/wasm_target`; `register_bus`, `kernel_interrupts`, `run/library_kernel` run on x86-64 |
| development checks missing off x86-64 | **not extended** | see below |
| chip descriptions, linker scripts, start up code: AVR (7f00f8437), Cortex-M (b843a9b0d), RISC-V (83b5a5698) | images linked once; nothing run; regression tests repeated after the AVR chips only (458 passed) | [29-mvc-chips.md](../platform/vdk/29-mvc-chips.md) |
| Xtensa chips and the CALL0 convention (9822e960e) | **written, untested** | page 29 |
| firmware null pointer test; exercised record and time and memory budgets over the program's hooks (13a42a98a) | **written, untested** | `run/firmware_checks`, `run/chips` (17246f2f9, never run) |
| `$async $fn`, `$handle`, `$await`, `$yield`; wakers, cancellation and a polling executor beside synchronous code | **written, untested**: `mvc` has not been built since | [30-mvc-async.md](../platform/vdk/30-mvc-async.md); `run/async_tasks` (never run) |

Not built, and what each needs:

1. Can be coded without hardware, not done: a user library for AArch64 and RV64 and with it their memory budget and leak report.
2. Needs an emulator or boards: running any output of the non x86 back ends; linking checks for `wasm32`, Xtensa and AVR need their linkers.
3. Needs documents: signal and fault layouts of the BSDs, macOS and Windows for their reports; direct system calls of NetBSD on AArch64 and of
   OpenBSD; interfaces of real time operating systems; the layout of AVR arguments on the stack and of avr-gcc structures; device data sheets for
   AVR vector tables and I/O addresses.
4. Needs an owner decision on a configuration: Xtensa `@interrupt` functions and exchanging atomics; the original and reduced AVR cores.
5. Families without a back end: page 29, Section 8.

Later on 2026-12-05, all **written and syntax compiled only, nothing run** (`mvc` rebuilds itself with the stable compiler): generators, time types
and literals, further asynchronous words, rendezvous channels (79a2fad0b, page 30); a work stealing pool for several cores, queue and sequence locks,
a reservation for the lower scheduling bands, source lines in lock reports, a kernel task adapter (e1f1a9745, page 33); CMSIS-RTOS2 and FreeRTOS
bindings, AVR program memory reads, nine more AVR chips (0eb069e1c) and `--format=esp` (7318e5c46, page 29).

Last pass of 2026-12-05, again **written and compiled only, nothing linked or run**: the reported hazards closed or refused by name (aed553ef9:
dropping a shielded task, a `$select` handing a value to itself, plain reads of `.progmem.data` on AVR, files left by a failed `--format=esp`, short
AVR calls beyond 8 KiB); `armv7a` and `armv7r` targets with Thumb code (2da9cc547, page 28); the ESP8266 image header and i.MX RT1062 boot from
serial flash (b19ad2e94), four AVR-Dx chips (0f051f81a) and the start of the second core of `rp2040` (7164b7021, page 29).

Still not built after it: the original AVR core and AVRrc, XMEGA extended addressing, AVR constant data above 64 KiB and a check of function
addresses beyond 128 KiB, RV32 floating registers, tracked locks across cores, read copy update, further real time systems, null and wild pointer
reports on other operating systems, chip clocks, watchdogs and peripherals, and the families of page 29, Section 8.

Back end pass of 2026-12-05, **written, compiled and assembled only, nothing linked or run**: 32 bit x86 (6c1fecda6, page 28, Section 9) and ARM
instruction set code for ARMv4T, ARMv5TE, ARMv6K, ARMv7-A and ARMv7-R (51011eee1, page 28, Section 10), with the predicate
`target_feature = "thumb-mode"`. The next family by popularity is MSP430, then MIPS and PIC32; page 29, Section 12 says which families wait for
the owner. The other items of the paragraph above are unchanged.

Next back end pass of 2026-12-05, **written, compiled and assembled only, nothing linked or run**: the run set (76 sources, the two refused files
left out) and the test parts compiled after the families above with nothing broken; MSP430 (2c6a9a6de, page 28, Section 11) and little endian MIPS32
release 2 for PIC32 (b002eb9b4, page 28, Section 12). Not started: PowerPC, SPARC and m68k, which are big endian, and LoongArch and Hexagon. For
the big endian families the known places that assume little endian order are the bytes of static data (`data_put` in `middle/program.vtra`), the
two word tick counter of `library/core/timer` and the place of a narrow atomic inside its word in a back end; the middle end and the library have
not been audited for others.

Following back end pass of 2026-12-05, **written, compiled and assembled only, nothing linked or run**: LoongArch64 (fcfaa02f1, page 28, Section 13),
Hexagon scalar integer code (d2f1f61b4, Section 14) and the byte order of the target (14b649a1c, Section 15): static data, `@cfg(target_endian)`,
the two word tick counter, and the little endian rings of virtio and NVM Express left out of a big endian build. No target is big endian yet, so
those paths have not been compiled as big endian. A search of the middle end and the libraries for numbers viewed as narrower parts found no other
place; it was a search, not a proof. A new big endian back end still has to put the high word of a 64 bit value first (arguments, results, memory)
and to place a narrow atomic inside its word itself. Afterwards 79 run set sources were compiled to objects for the host: 74 compiled and five were
refused for flags the script did not give (`--float=scalar`, the bypass permit). Not started: PowerPC, SPARC, m68k, and the other items listed above.

Big endian back end pass of 2026-12-05, **written, compiled and assembled only, nothing linked or run**: 32 bit PowerPC (page 28, Section 16), the
first big endian target. Wanted from the owner: the base System V PowerPC Processor Supplement from a source of its owners or makers; none was
found, and the calling sequence rests on the maker's e500 and embedded ABI documents. 32 bit SPARC Version 8 followed (page 28, Section 17):
atomic read and write operations and `@interrupt` are refused, and window traps are the program's trap table. m68k and ColdFire are **not
built**: wanted from the owner is a document of a standard owner or maker that states their whole calling convention (page 29, Section 12).
Then `vlib/mvc/hardware/barriers` got forms for 32 bit RISC-V, ARM, x86, LoongArch, Hexagon, MIPS and PowerPC (what each rests on is in its
header; MIPS and PowerPC are unconfirmed for device registers), and the kernel library's spinlock its MIPS wait. Still not building there: the
barriers on SPARC, MSP430, AVR, Xtensa, WebAssembly and, refused by the assembler, ARMv4T, ARMv5TE and ARMv6K; `hardware/mmio` and
`kernel/deferred` on MSP430 (32 bit accesses); the `library/kernel` facade where compare and swap or 32 bit atomics are missing. The
firmware facade stays x86_64 only by design.

Following pass of 2026-12-05, **written, compiled and assembled only, nothing run**: the original AVR instruction set, far AVR program memory,
XMEGA (0a2d8a715; the reduced AVRrc core is **not built** and stays refused by name); RV32 with floating registers (bd8090a23); tracked mutexes
across cores and read copy update (60a6a55f6, page 33, Sections 6.3, 6.4); bindings for ThreadX and RT-Thread (c737c0177, page 29, Section 10);
fault reports of Windows development programs (b7fb69a87, page 28); device barriers on SPARC, Xtensa, AVR and MSP430 (526febf1f); the memory
mapped bus and deferred work on MSP430 and a refusal by name for the `library/kernel` facade without 32 bit compare and swap (1872fccea).
Still open of the ordered list: null and wild access reports on macOS and the BSD systems (their signal records have to be established from their
headers); Zephyr, NuttX and other systems, and interrupt forms, event flags, timers and memory pools of the bound ones; chip descriptions, start
up code and linker scripts for x86, ARM state, MSP430, MIPS, LoongArch, Hexagon, PowerPC and SPARC (none written in this pass; TI's MSP430x2xx
guide is at hand, a part's memory map from its data sheet is still to be fetched); chip clocks, watchdogs, peripherals and second cores; lock free
structures with several writers; whatever else pages 28 and 29 list as not written. Not possible as things stand: device barriers on WebAssembly
(no device) and on ARMv4T, ARMv5TE and ARMv6K (no maker document for the coprocessor operation was read).

Pass of 2026-12-05 over that list, **written, compiled and assembled only, nothing linked or run** (`mvc` rebuilds itself with the stable
compiler): chip descriptions, start up code and scripts for MSP430, PIC32MX, ARM state, Multiboot x86, SPARC V8, PowerPC and LoongArch64
(940e764d1, page 29, Section 4.1); device libraries for watchdogs, pins, clocks and second cores (b01ed1e94, Section 13); event flags, timers,
pools and handler forms of the bound systems (e73ef55d1), Zephyr and NuttX (34e94035e, Section 10); a bounded queue for several writers and a lock
free slot stack (bd96acfa6, page 33, Section 6.5); null and wild access reports on FreeBSD, macOS, OpenBSD and NetBSD on AArch64 (cf8deb1a6,
page 28, Section 7).

Resume list after it. Codable, not written: a stack limit for each thread of a real time system (the stack test of every back end compares with
one linker symbol); device libraries for `ch32v003`, `gd32vf103cb`, `fe310`, `samd21g18a`, `samd51j19a`, `imxrt1062`, the other ESP parts and
the AVR watchdog, each after its maker's register documents are fetched; the second core of `esp32` and `esp32s3` likewise; source lines in
OpenBSD and NetBSD fault reports after their state records are read. Refused by name and not written: the reduced AVR core (an instruction
selection and convention of its own). Waits for the owner: Section 8 of page 29 (Hexagon system documents, LoongArch boards, other PowerPC
manuals, m68k calling convention, assemblers for further families), the base PowerPC supplement, linkers, and any emulator or board run.

## Pass of 2026-12-05 over that resume list

**Written, compiled and assembled only, nothing linked or run** (`mvc` rebuilds itself with the stable compiler):

| Work | Commit | Reference |
| :--- | :--- | :--- |
| a stack limit for each thread of a real time system (`--thread-stack-limit`, `library/rtos/stack_limit`, a hook for RT-Thread) | b1cb822dd | page 29, Section 10 |
| device libraries: AVR watchdog, SAM D21 and D51, CH32V003, GD32VF103, FE310, i.MX RT1062, ESP watchdogs, second processor of ESP32 and S3, the long network core release of the nRF5340 | ad39e4af7 | page 29, Section 13 |
| line and callers in OpenBSD and NetBSD fault reports; reports for NetBSD x86-64 with direct calls | 46530dd7b | page 28, Section 7 |

Review of the back ends and libraries written since the testing stop (a targeted reading, not a line by line audit). The run sources were
compiled to assembly with their flags, linking left out, and all were accepted (`library_user.vtra` and `library_signals.vtra` not compiled: a
safety check refused them, final). The places from which a function of the C convention takes twelve integer parameters of mixed widths agree
with `clang` 21 on `riscv32`, `mipsel`, `powerpc`, `sparc`, `hexagon`, `i386`, `loongarch64`, `xtensa`, `armv7m` and `msp430`. The number of
`$asm` inputs stays within the registers of each back end (limit or refusal). `@interrupt` is either built with the return instruction of the
target or refused by name. The narrow atomics of PowerPC and MIPS and the libraries `core/crosslocks`, `core/many` and `core/rcu` were read. No
defect was found that called for a change. Not looked at this way: floating point and structure parameters and results, 64 bit arithmetic
sequences, AVR parameter places, and most of the remaining code. None of this shows behaviour.

Codable, **not written**:

| Item | What it takes |
| :--- | :--- |
| window, early warning and always-on modes of the watchdogs; window watchdogs; pins, clocks and second cores marked not written in page 29, Section 13 | the maker documents of each |
| the second processor of `esp32s3` for programs that run from flash; a chip description and loader for an `esp32` image in flash | code placed both in flash and in internal memory, which no description of mvc does |
| thread stack limit on several cores, and installed hooks for systems other than RT-Thread | per core storage of the limit (owner choice, see the last section); the switch hooks of each system |

Needs the owner: the data sheets of ATmega4808/4809 and AVR128DA (the maker's server refused them) for those watchdogs; the open questions
(`$race` semantics, interrupt masked atomics on ARMv6-M, channel alignment, the default limit of shield drop, page 30 word meanings, page 33,
Section 11); assemblers and linkers; the m68k calling convention; the base PowerPC supplement; documents and boards for Hexagon, LoongArch,
other PowerPC parts and `sama5d27`; any emulator or board run; and the test round itself: nothing written since the testing stop has been run.

## Pass of 2026-12-05: reduced AVR core and a review file by file

**Written, compiled and assembled only, nothing linked or run.** The reduced AVR core is built (2eb371867; page 28, Section 8, and page 29,
Section 11): `--target=avrrc` and the chips `attiny4`, `5`, `9`, `10`, `20`, `40`, `102` and `104`. The row for it in the list above is
therefore gone.

Review of the back ends written since the testing stop, each file below read whole for 64 bit arithmetic, shifts, division, comparisons,
signed and unsigned conversions, argument and parameter places, atomics, interrupt entries and stack tests. Structures and unions by value
reach the back ends only as the caller's copy and the hidden result pointer (scalars and addresses), and floating point reaches only the
back ends of `x86_64`, `arm64` and `riscv64`, so neither occurs in the files below. Six defects were found and fixed (ca14b1d7d and the
commit of this note).

| Files under `vetra/vdk/tools/vetrac/mvc/` | Result |
| :--- | :--- |
| `back/bare.vtra` (argument places, choice of helper functions) | no defect |
| `back/thumb/code.vtra`, `function.vtra` | no defect |
| `back/msp430/code.vtra`, `function.vtra` | no defect |
| `back/riscv32/code.vtra`, `features.vtra`, `function.vtra` | **fixed**: the parameter of an `@interrupt` function on a core with floating registers pointed into their save area, not at the saved integer registers; the stack test left out what the multiply and divide routines of a core without M take |
| `back/x86/code.vtra`, `function.vtra` | no defect |
| `back/mips/code.vtra`, `function.vtra` | **fixed**: calls of the 64 bit helper functions gave no argument home area, which a replacement of these weak functions from another compiler may write |
| `back/powerpc/code.vtra`, `function.vtra` | no defect |
| `back/sparc/code.vtra`, `function.vtra` | no defect |
| `back/loongarch64/code.vtra`, `function.vtra` | no defect (narrow results of calls are extended again by the middle end) |
| `back/hexagon/code.vtra`, `function.vtra` | no defect |
| `back/wasm/code.vtra`, `function.vtra` | no defect |
| `back/xtensa/code.vtra`, `function.vtra` | **fixed**: an argument register loaded from a slot above 1020 bytes got an `add` without its third operand; the stack test of the windowed convention left out the frame of the multiplication routine |
| `back/avr/code.vtra`, `function.vtra` | no defect; parameter and result places agree with the avr-gcc ABI page; volatile accesses wider than one byte are refused, so no byte order of a 16 bit register arises |
| `back/avr/reduced.vtra` | **fixed**: a signed comparison of an unsigned value widened without an instruction (`uint8` as `int16`) compared it as signed in its own size; it now takes the next size, and a `uint32` so compared is refused by name |
| `library/core/wide.vtra`, `library/core/flash.vtra`, `library/rtos/stack_limit.vtra` | no defect |

Not reviewed file by file: `back/x86_64`, `back/arm64` and `back/riscv64` (their development and nano-debug files included),
`back/system.vtra`, `back/threads.vtra`, `back/debug.vtra`, `back/layout.vtra`, `chip/`, and the libraries other than those named here and in
the targeted reading above. A reading finds some defects, not all: none of this shows behaviour.

Still not written at the end of that pass were the remaining rows of the last table above and the review of the files named as not reviewed;
the next section takes both further.

## Pass of 2026-12-05: the review continued, `esp32` from flash, stack limits, the user library off x86-64

**Written, compiled and assembled only, nothing linked or run.**

Written:

* `library/devices/esp_second`: `esp32_second_start_from_flash` gives the second processor of an `esp32` program that already runs from flash
  its flash map, buses and cache by the steps of the maker's start up sources (d6613cd5e; page 29). mvc still writes no chip description or
  loader for such an image.
* `--thread-stack-limit` on `x86_64`, `arm64` and `riscv64` firmware and kernel builds: a development build tests every function entry and
  executes an undefined instruction, without a report (7e4016522; page 29).
* The user library on Linux AArch64 and RV64: written earlier (3c16833e1) but never reachable, fixed here (see below).

Defects found and fixed:

| Where | Defect |
| :--- | :--- |
| `front/syntax.vtra` | other spellings of preserved registers passed the clobber test: narrow x86-64 forms were not saved; ARM64 and RISC-V names were accepted (f78ba34fe) |
| `middle/foreign.vtra` | `library/user` was still left out as x86-64 code on AArch64 and RV64, so no function of it could be reached there (0c38c434f) |
| `back/arm64/development.vtra`, `back/riscv64/development.vtra` | the heap part of the development runtime was never started or finished: no memory budget and no leak report (0c38c434f) |
| `command/main.vtra` | help text and layout of `--thread-stack-limit` (79b068af8). A refusal of `--budget-memory` off x86-64 added in f78ba34fe rested on the first defect of the library above and is taken back (0c38c434f) |

After the last two fixes `development_leak`, `development_memory`, `library_models`, `library_clock_and_directories`, `many_writers`,
`many_names` and `threads_joined_once` of `tests/vdk/tools/mvc/run/` were compiled for `arm64` and `riscv64` (the first two for `x86_64` too)
and assembled with the host's `clang`; the AArch64 and RV64 objects checked have no undefined symbol. The thread start in assembly was read
against the argument order of `clone`. None of this shows behaviour.

Further files read, with no other defect found:

| Files under `vetra/vdk/tools/vetrac/mvc/` | How |
| :--- | :--- |
| `back/x86_64` (`code`, `function`, `development`, `nano`), `back/arm64` and `back/riscv64` (`code`, `function`, `development`), `back/system`, `threads`, `debug`, `layout` | read |
| `chip/description`, `families`, `script`, `startup` | read |
| `middle/marks`, `tasks`, `channels`, `defers`, `generators`, `words`, `pointer_test`, `flash`, `hooks`, `times` | read |
| other files of `middle/` changed since 13224fc7f (`findings`, `nano`, `borrow`, `call`, `expression`, `statement`, `program`, `foreign`, `intermediate`, `real`, `system`, `vpi`) | the changes read |
| `back/avr/reduced.vtra`, the whole file again | no further defect |
| `library/core/task`, `async`, `channel`, `permits`, `pace`, `ticks`, `selecttime`, `spawn`, `executor`, `fairness`, `deadlock`, `synctypes`, `locks`, `sched`, `queuelocks`, `cores`, `pico_second`, `timer`, `farmemory`, `flashfar`, `flags`; changes of `core/ports`, `kernel/context`, `kernel/spinlock` | read |
| `library/kernel/adapter`, every file of `library/development/`, `library/rtos/` and `library/devices/` | read |
| the changes of 3c16833e1 to `library/user/thread`, `signal`, `ready`, `process`, `handle`, `memory` | read |

Not reviewed file by file: the other files of `library/user/`, the files of `library/core/` and `library/kernel/` not named in any table of
this note, and the parts of `front/`, `common/` and `command/` that no pass named.

Not written, and why:

* The thread stack limit on several cores. `mvc_stack_limit` is one word, so it serves one processor. A word for each processor must be found
  through a register or an address that differs between targets and that the system also uses (`gs`, `TPIDR_EL1`, `tp`, a processor number
  register): which one, and who sets it, is an owner decision.
* The second processor of `esp32s3` for programs run from flash: the maker's steps change caches that both processors share while those are
  suspended, from code in internal memory.
* The reduced AVR core refuses `--thread-stack-limit` (`unsupported_target`).
* The watchdog modes and the other items that wait for maker documents, and everything listed above as needing the owner.

The user library for AArch64 and RV64 has not been linked or run; the signal record, the folder flag of AArch64 and the thread start remain
unconfirmed on a system of these targets.

## Pass of 2026-12-05: `esp32` and `esp32s3` run from flash, the review finished

**Written and compiled only; no test program was run, nothing was linked for a chip.** This section replaces the lists "Not reviewed" and
"Not written" of the section above.

Written (e269603be; page 29, Section 4.2): the descriptions `esp32-flash` and `esp32s3-flash`, which place code and constants in flash beside
internal memory, the application image of the maker's second stage boot loader under `--format=esp`, and
`esp32s3_second_start_from_flash`. mvc was rebuilt by itself, objects and start up text for the two chips were assembled with the host's
`clang`, and the new refusals were compiled. No linker for Xtensa is on the development host: that a linker keeps the literal blocks before
their functions, that the loader accepts the image and all behaviour are unconfirmed.

Defects found and fixed (the rebuilt compiler and probes compiled; the changed and new tests were not run):

| Where | Defect |
| :--- | :--- |
| `library/kernel/context` | a new context of x86-64 reached its entry with the stack 8 bytes off the alignment of the calling convention (c1edbdb1a) |
| `library/kernel/privilege` | a system call could return with `SYSRET` to a non canonical address, which faults while privileged on the user's stack; the comment promised a sixth argument that is not handed on (c1edbdb1a) |
| `library/user/array`, `queue`, `table`, `tree` | count times width could wrap in a production build and give a block too small (c1edbdb1a) |
| `library/user/stream` | a base outside 2 to 16 could write below the room of the digits or divide by zero; a line of capacity 0 got a byte (c1edbdb1a) |
| `library/user/ready` | every interrupting signal started the time of a wait again; a time above 32 bits was cut by the system to another one (c1edbdb1a) |
| `library/user/lock` | not said that a `Mutex` in shared memory does not work between processes: the comment says it now (c1edbdb1a) |
| `front/changes` | a second change of one version started from the base again: it dropped the first change, and `$fslf` skipped it (b5884ecf0) |
| `front/types` | an enum variant after the largest value wrapped; on 16 bit targets rounding could take a channel or a structure past the size limit (b5884ecf0) |
| `front/syntax` | narrow spellings of the stack and frame pointers passed as clobbers on 32 bit x86 (b16f31d00); `x28` and `x29`, temporaries on RISC-V, were refused as preserved (465d55126) |
| `command/main` | an output could replace a source under another spelling of its name or an imported one: an output ending `.vtra` is refused (3f1f3258e) |

Further files read, with no other defect found:

| Files under `vetra/vdk/tools/vetrac/mvc/` | How |
| :--- | :--- |
| `library/kernel/list`, `redblack`, `hashing`, `frames`, `paging`, `heap`, `spinlock`, `context`, `scheduler`, `waiting`, `faults`, `vpi` | read |
| `library/core/memory`, `registers`, `ring`, `bitmap`, `ports`, `interrupts`, `units`, `signal_numbers`, `vpi` | read |
| every file of `library/user/`; its system call numbers, flags and record layouts were compared from memory of the Linux headers, not against the files | read |
| `front/lexer`, `tags`, `predicate`, `types`, `changes`; `front/syntax` from the parser state to its end and its constant tables | read |
| `common/base`, `common/platform`, `command/main` | read |

No file of `library/user/`, `library/core/`, `library/kernel/`, `front/`, `common/` or `command/` is left that neither this nor an earlier
pass has named. A reading finds some defects, not all.

Many older cases of `refuse/cases.txt` leave their functions unmarked. The testing workflow puts the file tag `# [$sync]: [$all]` before each
case; a runner that does not would see `unmarked_function` before the intended refusal.

Not written:

| Item | What it waits for |
| :--- | :--- |
| the thread stack limit on several cores | an owner decision: through what each processor finds its limit word, and who sets it |
| code in flash for `esp32s2`, `esp32c3`, `esp32c6` and the ESP8266 | nothing but work for the first three (the maker's repository holds the loader's form); not ordered. The ESP8266 loader's form was not read |
| an image that the ROM boot loader starts from flash without the maker's second stage loader | the set up of the flash interface was not established |
| the appended digest and other flash settings of `--format=esp` | not written; codable |
| `--thread-stack-limit` on the reduced AVR core | refused by name; no owner input needed, not written |
| watchdog modes and the other rows of page 29, Section 13, "Not written" | maker documents, or not ordered |
| the open questions of the owner (`$race`, interrupt masked atomics on ARMv6-M, channel alignment, the shield drop limit, page 30 word meanings, page 33 Section 11, assemblers, linkers, the m68k convention, the base PowerPC supplement) | the owner |

All tests written in this and the earlier passes since the testing stop wait for the final test round.

## Pass of 2026-12-05: system values compared, Espressif flash forms, device libraries

**Written and compiled only; no test program was run, nothing was linked for a chip.** This section replaces the list "Not written" of the
section above.

System values of `library/user/` and the development runtime, compared with files this time; no difference was found and nothing changed:

| Targets | Compared with | How |
| :--- | :--- | :--- |
| Linux `x86_64`, `arm64`, `riscv64` | the host's installed system and kernel headers | system call numbers, flags, signal and error numbers and record layouts by static assertions under `clang -fsyntax-only`; the directory record and the argument order of `clone` read |
| FreeBSD, NetBSD, OpenBSD, macOS | maker headers in the private folder | system call numbers, signal flags and numbers, record offsets read |
| Windows `x86_64`, `arm64` | the host's MinGW headers | exception and context record offsets, status codes read |

Not compared with a file: the version numbers of the BSD ELF notes and the names of the NetBSD `arm64` C library functions. A comparison of
headers is not a run: the unconfirmed items of the sections above stay unconfirmed on a system.

Written:

| Commit | What |
| :--- | :--- |
| 7019b645a | `esp32s2-flash`, `esp32c3-flash`, `esp32c6-flash`, `esp8266-flash`; `--format=esp` appends the SHA-256 digest and takes the flash mode, speed and size from the description; the cache set up of the ESP32-S2 (page 29, Section 4.2) |
| c6f316ec9 | `--thread-stack-limit` on the reduced AVR core, with `library/rtos/stack_word` |
| c18da0319 | `devices/avr_pins`, `devices/avr_clock`; watchdogs of ATmega8A, ATtiny26, ATtiny3216/3217, AVR DB and DD, XMEGA AU |
| 49eb0a52a | `devices/esp_pins` for six Espressif chips; window watchdogs of CH32V003 and GD32VF103 |
| 91c808d33 | crystal oscillator of the FE310 and the RP2350 |

Checked by compiling alone: mvc rebuilt by itself after the compiler changes; the probes and test parts of the new chips and libraries compiled
for their chips; the start up text of the six flash chips assembled with the host's `clang`; the new refusals compiled. The constants of the
digest were compared with computed values by static assertions; the digest itself was never computed by mvc. Every register value comes from the
maker documents listed on page 29; none was tried on a chip or a model of one.

Can still be written without a decision of the owner (so work that needs no owner input remains):

| Item | Where the facts are |
| :--- | :--- |
| window watchdogs of the STM32 chips and others, window and early warning modes of the independent, SAM D21 and SAM D51 watchdogs | maker headers, drivers and manuals |
| clocks of SAM D21 and D51, i.MX RT, MPC860, SAM9X60, SAMA5D2, PIC32MX and the ESP chips; pins of MPC860, SAM9X60 and SAMA5D2; pin multiplexing and clock gates of i.MX RT | maker documents, as far as the makers' sites give them; this pass did not read them for this |
| libraries for further AVR parts | their data sheets |

Waits for the owner, or for something only the owner can provide:

| Item | What it waits for |
| :--- | :--- |
| the thread stack limit on several cores | a decision: through what each processor finds its limit word, and who sets it |
| watchdog of ATmega4808/4809 and AVR128DA | their data sheets: the maker's server refused them |
| an Espressif image that the ROM boot loader starts from flash without the maker's second stage loader | the set up of the flash interface was not established |
| the open questions (`$race`, interrupt masked atomics on ARMv6-M, channel alignment, the shield drop limit, page 30 word meanings, page 33 Section 11, assemblers, linkers, the m68k convention, the base PowerPC supplement) | the owner |
| the families of page 29, Section 8 and Section 12, that name a missing document, assembler or linker | the owner |
| linking and running anything | linkers, boards or models, and the final test round |

## Pass of 2026-12-05: window watchdogs, clocks, pins and further AVR parts

**Written and compiled only; no test program was run, nothing was linked for a chip.** This section replaces the list "Can still be written
without a decision of the owner" of the section above; its owner table stays.

| Commit | What |
| :--- | :--- |
| 0c85793a7 | STM32 window watchdogs and the window of the independent watchdog; SAM9X60 watchdog window and interrupt; SAM D21 and D51 window and early warning; i.MX RT1062 early interrupts |
| 22ad5072a | clocks of SAM D21, SAM D51, i.MX RT1062, MPC860, SAM9X60, SAMA5D27; pins of MPC860, SAM9X60, SAMA5D27; pin multiplexing of the i.MX RT1062 |
| 72f460e78 | `devices/esp_clock` for six Espressif chips; oscillator control of the PIC32MX |
| eeefa9306 | `devices/avr_reduced` (ATtiny4/5/9/10, 20); the classic and tinyAVR libraries cover the further parts of page 29, Section 13, after their data sheets were read |

Checked by compiling alone: the device test parts compiled for their chips, development and production. The parts ATtiny13A, ATmega32A,
ATtiny212/214/412/414/416, ATmega8U2, ATmega32U2, ATtiny4313 and ATmega164A to 644A have no chip description, so nothing was compiled for them
by name; their addresses were compared with device files. Every register value comes from the sources of page 29; none was tried on a chip or
a model of one.

Left out, and why: the documents the makers' servers refused (SAM D21 data sheet, so its new functions follow the device file and headers;
SAMA5D2 data sheet, so no window of its watchdog; PIC32 family manual, watchdog section; data sheets of ATmega328PB, ATmega16A, ATtiny40,
ATtiny102/104, ATmega4808/4809, AVR128DA); the i.MX RT reference manual (no window of the `RTWDOG`).

Can still be written without a decision of the owner. None of it was part of this pass's list; all of it widens coverage:

| Item | Where the facts are |
| :--- | :--- |
| chip descriptions for the AVR parts above that lack one | device files |
| libraries for yet other AVR parts and the XMEGA families outside AU | their data sheets, where the maker gives them |
| always-on and fuse or option settings of watchdogs; interrupt stages of the Espressif timer group watchdogs | maker documents |
| further clock functions (i.MX RT root multiplexers and dividers, SAM9X60 and SAMA5D2 processor and bus clock selection, Espressif peripheral clock gates, PIC32MX module disable) | maker documents and headers |

## Chip descriptions for further AVR parts (2026-12-05)

**Untested.** Descriptions added for `attiny13a`, `attiny212`, `214`, `412`, `414`, `416`, `attiny4313`, `atmega8u2`, `atmega32u2`,
`atmega32a`, `atmega164a`, `324a` and `644a`; this closes the first row of the table above. Memories, vectors and stack pointer width follow
the maker's device files already held (ATtiny and ATmega packs); the `RJMP` vectors of the ATtiny212 to 416 follow their data sheet; stack
margins and least stacks are choices of `mvc`. No part was left out and nothing was downloaded.

Checked by compiling alone: for each new name, development and production, objects of `parts/chip_words`, `parts/device_avr_pins` and the
watchdog part of its family (`device_avr_watchdog` for the classic parts except `atmega32a`, whose reset only watchdog is called in
`device_avr_pins`; `device_attiny1614` for the tinyAVR parts). The parts use fixed addresses, so this says nothing about a chip's registers.
Nothing was linked or run; `run/chips` (which now names these chips) was not run. `mvc` was built from a snapshot of the last commit, because
the shared checkout held unfinished compiler changes with which the build stopped.

Fixed after that pass (untested): the device file of the ATtiny2313A lists a stack pointer of one byte (`SPL` alone), and
`attiny2313a.chip` now sets `avr.sp: 8`, so its start up code no longer writes a high byte register.

## Pass of 2026-12-05: the recommendations decided, the 68000 family, own assembler and linker

**Untested.** The owner decided to follow the recommendations to the earlier questions, and that `mvc` gets its own linker.

| Done | Where it is stated |
| :--- | :--- |
| `$race` cancels the losing tasks, as in `compl`; the proposed async meanings and lock defaults recorded as decided | pages 30, 31, 33 |
| ARMv6-M atomic read modify write by masking interrupts, only with `--armv6m-masked-atomics` | page 28, Section 18 |
| thread stack limit found through a per core register (`--thread-stack-limit=core`, `library/rtos/core_stack`) | page 29, Section 14 |
| back end for the 68000 family and ColdFire, following the calling convention of the host's `clang` | page 29, Section 15 |
| design of the own assembler and object writer (nothing built) | page 34 |
| design of the own linker; its first family, Arm 32 bit, written (`--ld=mvc`) | page 35, Section 7 |

Checked by building `mvc`, compiling and assembling with the host's tools, and linking chip programs with the own linker. Nothing was run, and
no image was compared with another linker. The new tests (`run/own_linker`, `run/m68k_target` and the others of this pass) were not run.

What remains:

| Item | Note |
| :--- | :--- |
| linker families after Arm | order of page 35, Section 5; RISC-V needs `RELA` and, for 64 bit, an ELF64 reader and writer |
| comparison of the own linker with LLD on runners | test to be written |
| own assembler, object writer and back ends: 8051, then PIC, STM8, PIC24 and dsPIC, SuperH, C2000 | page 34; nothing written |
| wider device coverage listed as codable above (watchdog fuse settings and interrupt stages, further clock functions, further AVR libraries) | not started in this pass |

For the owner:

| Question or need | Note |
| :--- | :--- |
| manuals for RX and TriCore (the addresses tried answered 404) and for ARC | page 34, Section 4 |
| the calling conventions, memory models and refusals proposed for the families without a read convention | page 34, Section 5 |
| relocation definitions for AVR, Xtensa and m68k: allow the published sources of LLD or GNU, or give documents | page 35, Section 5 |
| ABI documents for x86, MIPS, PowerPC, SPARC and Hexagon relocations are still to be retrieved (PowerPC's base supplement was not found before) | page 35, Section 5 |
| an independent check of the new encodings (packaged assemblers such as SDCC's and `gpasm` on runners) | page 34, Section 6 |
| thread stack limit per core: targets without a register for it are refused | page 29, Section 14 |
| the host's `clang` assembler for m68k refuses several instruction forms and assembles moves of `%sr` wrongly without a message; `mvc` writes those as data words | page 29, Section 15 |

## Pass of 2026-12-05: linker families, the comparison with LLD, the 8051 assembler

**Untested.** `mvc` rebuilds itself byte for byte; images were linked and read with the host's tools; nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| the conventions proposed for the families without a read convention recorded as accepted | page 34, Section 5 |
| own linker: RISC-V 32 and 64, AArch64, LoongArch64, x86 32 and 64, MIPS (PIC32), PowerPC, SPARC, Hexagon; top level symbol assignments and the start of output sections at the largest input alignment in scripts | page 35, Sections 5 and 7 |
| comparison of the own linker with LLD written as a test (`mvc/link/own_linker_lld.vtra`), with the runner job it needs | page 35, Section 8 |
| own assembler, object writer and own relocations, with the 8051 table; verbs `mvc assemble` and `mvc link` | page 34, Section 7 |

What remains:

| Item | Note |
| :--- | :--- |
| the comparison with LLD has not run | needs the job of page 35, Section 8 (`clang` and `lld` on an `ubuntu-latest` runner) |
| 8051 back end, start up code, chip descriptions, helper arithmetic | nothing written; `mvc build --target=8051` is refused |
| PIC, STM8, PIC24 and dsPIC, SuperH, C2000: tables, relocations, back ends | nothing written |
| wider device coverage (watchdog fuse settings and interrupt stages, further clock functions, further AVR libraries) | not started in this pass |
| `.ARM.exidx` is refused, not sorted; `clang` writes it into C objects for Arm | page 35, Section 7 |
| Hexagon: loads, stores and most arithmetic on extended constants are refused (their field positions depend on the instruction) | page 35, Section 7 |

For the owner (the ABI documents of x86, MIPS, PowerPC, SPARC and Hexagon asked for above were obtained):

| Question or need | Note |
| :--- | :--- |
| relocation definitions for MSP430: the host's `clang` objects are numbered as the GNU and LLVM tools number them, not as the maker's EABI (SLAA534); allow the published sources of LLD or GNU, or give a document | page 35, Section 7; with AVR, Xtensa and m68k |
| `MOV direct,direct` of the 8051: the revision read prints destination before source; a second maker source is needed to settle the byte order | page 34, Section 7 |
| manuals for RX, TriCore and ARC | page 34, Section 4 |

## Pass of 2026-12-05: the 8051 back end

**Untested.** `mvc` rebuilds itself byte for byte; firmware probes were built to images by `mvc`'s own assembler and linker; vectors, start up
code and a few routines were read as bytes against the opcode maps. Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc build --target=8051`: back end, arithmetic routines, development checks, interrupts, atomics, `$asm` | page 34, Section 8 |
| start up code, linker script, descriptions `msc1210y5`, `mcs51`, `mcs52` | page 29, Section 4.3 |
| `MOV direct,direct` assembled, source address first, following Texas Instruments SBAU077 against the printed order of the Atmel revision | page 34, Section 7 |
| MIPS: the global offset table LLD makes for every MIPS image is kept unloaded by the chip script (the one difference the comparison run reported) | page 35, Section 7 |
| tests written, not run: `mvc/run/mcs51_images.vtra`, `mvc/run/own_assembler.vtra` | |

What remains:

| Item | Note |
| :--- | :--- |
| checking the 8051 code against anything independent | no assembler, simulator or board of the family was used |
| 8051: `@progmem` constants read by `MOVC`, banked or extended memories, `--gc-sections`, `-g` | not built |
| PIC, STM8, PIC24 and dsPIC, SuperH, C2000: tables, relocations, back ends | nothing written |
| wider device coverage; `.ARM.exidx`; further Hexagon relocation forms | as listed above |

## Pass of 2026-12-05: the STM8 back end

**Untested.** `mvc` rebuilds itself byte for byte; firmware probes (production and development builds) were built into ELF and flat binary
images with `--chip=stm8s003f3` and via `mvc assemble --target=stm8` + `mvc link --target=stm8` (byte-identical to `mvc build`); the
32-entry vector table (`0x82` + 24-bit address) and startup sequence (`sim`, `ldw x,#__mvc_stack_top`, `decw x`, `ldw sp,x`, `.data` copy,
`.bss` clear, `call main`) were read as bytes against ST PM0044 Rev 3. Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=stm8`, `mvc link --target=stm8`, `mvc build --target=stm8`: assembler table (`assemble_stm8.vtra`), `EM_STM8` (186), back end (`back/stm8/`), arithmetic routines, development checks, interrupts, atomics, `$asm` | page 34, Section 9 |
| start up code, linker script, descriptions `stm8` and `stm8s003f3`, `stack.region` chip key | page 29, Section 4.4 |

What remains:

| Item | Note |
| :--- | :--- |
| checking STM8 encodings and routines against anything independent | no `sdasstm8`, simulator, or board was used |
| STM8: medium/large code models (>64 KiB), `--gc-sections`, `-g` | not built |
| PIC (mid-range, enhanced mid-range, PIC18), PIC24 and dsPIC, SuperH, C2000: tables, relocations, back ends | nothing written |
| wider device coverage; `.ARM.exidx`; further Hexagon relocation forms | as listed above |

## Pass of 2026-12-05: the PIC18 back end

**Untested.** `mvc` rebuilds itself byte for byte; firmware probes (production and development builds) were built into ELF and flat binary
images with `--chip=pic18f45k22` (and generic `--chip=pic18` with `--chip-set`) and via `mvc assemble --target=pic18` + `mvc link --target=pic18`
(byte-identical to `mvc build`); the ELF32 little-endian header (`EM_MCHP_PIC = 204`), 3-vector table (`0x0000` reset, `0x0008` high-priority
interrupt, `0x0018` low-priority interrupt), startup sequence (`bcf 0xf2,7,0`, `movlb 0`, `FSR1` init, `TBLRD*+` `.data`/`.rodata` copy, `.bss`
clear, `call main`), and little-endian `.data` bytes were read against Microchip DS40001412G. Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=pic18`, `mvc link --target=pic18`, `mvc build --target=pic18`: assembler table (`assemble_pic18.vtra`), `EM_MCHP_PIC` (204, little endian), `MVC_PIC_ADDR20`/`MVC_PIC_FILE`, endian-aware `lk_own_value`, back end (`back/pic18/`), arithmetic routines, development stack/return-stack checks, interrupts, atomics, `$asm` | page 34, Section 10 |
| start up code, linker script, descriptions `pic18` and `pic18f45k22` | page 29, Section 4.5 |

What remains:

| Item | Note |
| :--- | :--- |
| checking PIC18 encodings and routines against anything independent | no `gpasm`, simulator, or board was used |
| PIC18: extended instruction set, flash above 64 KiB, `--gc-sections`, `-g` | not built |
| PIC (baseline, mid-range, enhanced mid-range), PIC24 and dsPIC, SuperH, C2000: tables, relocations, back ends | nothing written |
| wider device coverage; `.ARM.exidx`; further Hexagon relocation forms | as listed above |

## Pass of 2026-12-05: the PIC24 / dsPIC back end

**Untested.** `mvc` rebuilds itself byte for byte; firmware (production and development) and kernel probes were built into ELF and flat binary
images with `--chip=pic24fj64ga002` (and generic `--chip=pic24` with `--chip-set`) and via `mvc assemble --target=pic24` + `mvc link --target=pic24`
(byte-identical to `mvc build`); the ELF32 little-endian header (`EM_DSPIC30F = 118`), reset vector (`GOTO mvc_reset` at PC `0x0000`), IVT
entries (`mvc_default_vector`, `mvc_stack_error`, `mvc_irq_0` via `pc24()`), 16-instruction startup sequence (`SR` IPL masking, upward `W15`
and `SPLIM` init, `TBLPAG = 0`, `TBLRDL.B` `.data`/`.rodata` copy, `.bss` clear, `CALL main`), and little-endian `.data` bytes were read
against Microchip DS70000157G. Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=pic24`, `mvc link --target=pic24`, `mvc build --target=pic24`: assembler table (`assemble_pic24.vtra`, 24-bit words packed as 4-byte LE with phantom `0x00`), `EM_DSPIC30F` (118, little endian), `MVC_PIC24_ADDR23`/`REL16`/`IMM16`/`PC24`, back end (`back/pic24/`), upward `W15`/`W14` (`LNK`/`ULNK`) frames, register-based 64-bit arithmetic routines, development stack checks (`W15` vs `__mvc_stack_limit` + `SPLIM`), interrupts (`push.d`/`pop.d`/`retfie`), atomics (`SR` IPL masking), 8/16-bit volatile, `$asm` | page 34, Section 11 |
| start up code, linker script, descriptions `pic24` and `pic24fj64ga002` | page 29, Section 4.6 |

What remains:

| Item | Note |
| :--- | :--- |
| checking PIC24 encodings and routines against anything independent | no `xc16-as`, simulator, or board was used |
| PIC24: DSP/accumulator instructions, EDS/PSV beyond 64 KiB ELF code window, `--gc-sections`, `-g` | not built |
| PIC (baseline, mid-range, enhanced mid-range), SuperH, C2000: tables, relocations, back ends | nothing written |
| wider device coverage; `.ARM.exidx`; further Hexagon relocation forms | as listed above |

## Pass of 2026-12-06: the TI C2000 (TMS320C28x) back end

**Untested.** `mvc` rebuilds itself byte for byte; firmware (production and development) and kernel probes were built into ELF and flat binary
images with `--chip=tms320f28379d` (and generic `--chip=c2000` with `--chip-set`) and via `mvc assemble --target=c2000` + `mvc link --target=c2000`
(byte-identical to `mvc build`); the ELF32 little-endian header (`EM_TI_C2000 = 141`), CPU vector table (`mvc_reset`, `mvc_irq_1`,
`mvc_default_vector` via `pc22()`), startup mode-switch sequence (`C28OBJ`, `C28ADDR`, `C28MAP`, `SETC INTM`, `CLRC SXM`, `CLRC OVM`, upward
`SP` setup, `.data`/`.rodata` copy, `.bss` clear, `LCR main`), and little-endian `.data` bytes were read against Texas Instruments SPRU430F.
Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=c2000`, `mvc link --target=c2000`, `mvc build --target=c2000`: assembler table (`assemble_c2000.vtra`, 16-bit and 32-bit LE C28x instruction words), `EM_TI_C2000` (141, little endian), `MVC_C2000_ADDR22`/`IMM22`/`REL16`/`REL8`/`VEC22`, back end (`back/c2000/`), 32-bit byte-pointer model over 16-bit addressable memory (`word = byte >> 1`, `lane = byte & 1`), upward `SP`/`XAR2` frames, native `ACC:P` 64-bit arithmetic routines, development stack checks (`SP` vs `__mvc_stack_limit >> 1`), interrupts (`IRET` with full context save), atomics (`PUSH ST1`/`SETC INTM`/`POP ST1`), 8/16/32-bit volatile, `$asm` | page 34, Section 12 |
| start up code, linker script, descriptions `c2000` and `tms320f28379d` | page 29, Section 4.7 |

What remains:

| Item | Note |
| :--- | :--- |
| checking C2000 encodings and routines against anything independent | no `cl2000`/`asm2000`, simulator, or board was used |
| C2000: FPU32/TMU/VCM/CLA instructions, PIE peripheral vector table setup, `--gc-sections`, `-g` | not built |
| PIC (baseline, mid-range, enhanced mid-range), SuperH: tables, relocations, back ends | nothing written |
| wider device coverage; `.ARM.exidx`; further Hexagon relocation forms | as listed above |

## Pass of 2026-12-06: the Renesas SuperH (SH-4) back end

**Untested.** `mvc` rebuilds itself byte for byte; firmware (production and development) and kernel probes were built into ELF and flat binary
images with `--chip=sh7750` (and generic `--chip=sh4` with `--chip-set`, plus `--target=superh` alias) and via `mvc assemble --target=sh4` +
`mvc link --target=sh4` (byte-identical to `mvc build`); the ELF32 little-endian header (`EM_SH = 42`), reset/`VBR` exception/interrupt vector
stubs (`+0x000`/`+0x100`/`+0x400`/`+0x600`), startup sequence (`LDC R0,VBR`, downward `R15` setup, `.data` copy, `.bss` clear, `JSR @R7` to
`main`), literal pools, `RTE; NOP`, and little-endian `.data` bytes were read against Renesas SH-4 Software Manual Rev. 6.00 (REJ09B0318-0600).
Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=sh4`, `mvc link --target=sh4`, `mvc build --target=sh4` (and `--target=superh` alias): assembler table (`assemble_sh4.vtra`, fixed 16-bit LE SH-4 instruction words), `EM_SH` (42, little endian), `MVC_SH_DISP12`/`DISP8`/`PCREL8L`/`PCREL8W`, back end (`back/sh4/`), downward `R15`/`R14` frames, automatic PC-relative literal pools, native `ADDC`/`SUBC`/`NEGC` and `DMULU.L`+`MUL.L` 64-bit arithmetic routines, development stack checks (`R15` vs `__mvc_stack_limit`), interrupts (`RTE; NOP` saving `PR`/`MACH`/`MACL`/`r0`..`r13`), atomics (`SR.IMASK=15`), 8/16/32-bit volatile, `$asm` (`"sh4"`/`"superh"`, `@cfg(target_arch = "sh4")`) | page 34, Section 13 |
| start up code, linker script, descriptions `sh4` and `sh7750` | page 29, Section 4.8 |

What remains:

| Item | Note |
| :--- | :--- |
| checking SH-4 encodings and routines against anything independent | no `sh-elf-as`, simulator, or board was used |
| SH-4: hardware FPU (`FR0`..`FR15`/`DR0`..`DR14`), MMU/cache setup, `--gc-sections`, `-g` | not built |
| PIC (baseline, mid-range, enhanced mid-range): tables, relocations, back ends | nothing written |
| wider device coverage; `.ARM.exidx`; further Hexagon relocation forms | as listed above |

## Pass of 2026-12-06: the PIC16 mid-range (14-bit core) back end

**Untested.** `mvc` rebuilds itself byte for byte; production and development firmware probes were built into ELF32 LE and flat binary images
with `--chip=pic16f877a` and via `mvc assemble --target=pic16` + `mvc link --target=pic16` (byte-identical to `mvc build`); static call-graph
refusals (recursion, indirect calls, shared `main`+`@interrupt` callee, depth > 6) and PIC18 (`--chip=pic18f45k22`) regression were verified;
the ELF32 little-endian header (`EM_MCHP_PIC = 204`), reset vector (`0x0000`: `goto mvc_reset`), IRQ vector (`0x0004`: `goto mvc_irq`),
startup sequence, and `.data` load bytes were read against Microchip DS39582C (PIC16F87XA Data Sheet). Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=pic16`, `mvc link --target=pic16`, `mvc build --target=pic16`: all 35 mid-range 14-bit instructions (`assemble_pic16.vtra`, 2-byte LE words), `EM_MCHP_PIC` (204, little endian), `MVC_PIC_ADDR11` (24, with 2K-word page check) and `MVC_PIC_FILE` (26, 7-bit file register), back end (`back/pic16/`), Common RAM `0x70..0x7F` scratch, static per-function frames with loop-safe liveness slot reuse (`.p16frame` Bank 1, `.p16irqframe` Bank 2), strict leaf 64-bit arithmetic routines, static call-graph checks (no recursion, no indirect calls, depth <= 6, disjoint `main`/`@interrupt`), `@interrupt` (`retfie`, DS39582C Example 14-1), `INTCON.GIE` atomics, 8-bit volatile only, `$asm` (`"pic16"`, `@cfg(target_arch = "pic16")`) | page 34, Section 14 |
| start up code, linker script, descriptions `pic16` and `pic16f877a` | page 29, Section 4.9 |

What remains:

| Item | Note |
| :--- | :--- |
| checking PIC16 encodings and routines against anything independent | no `gpasm`/`mpasm`, simulator, or board was used |
| PIC10/PIC12 baseline and PIC16 enhanced mid-range cores; cross-page `PCLATH` trampolines; `--gc-sections`, `-g` | not built |
| wider device coverage; `.ARM.exidx`; further Hexagon relocation forms | as listed above |

## Pass of 2026-12-06: `.ARM.exidx` placement, sorting, and `PT_ARM_EXIDX` in `mvc`'s linker

**Untested.** `mvc` rebuilds itself byte for byte; 32-bit Arm (`thumbv7m-none-eabi`) C objects from `clang` (covering `EXIDX_CANTUNWIND`, compact inline unwind entries with `R_ARM_NONE`, and `.ARM.extab` entries with `R_ARM_PREL31`, including deliberately scrambled `.text.*` vs `.ARM.exidx.*` order moving an `.ARM.extab` entry across slots) were linked with `--ld=mvc` (both auto-placed on `--chip=stm32f103c8` and explicitly placed with `__exidx_start`/`__exidx_end`, plus `/DISCARD/`), and inspected with `llvm-readelf-21 -h -l -S -s -u`. Non-`.ARM.exidx` Cortex-M and `/DISCARD/` links stayed byte-identical to the prior `mvc` binary. Nothing was run on hardware or an emulator, and no LLD comparison was run.

| Done | Where it is stated |
| :--- | :--- |
| `SHT_ARM_EXIDX` (`0x70000001`) acceptance, auto-placement when unmentioned in script, stable ascending sort by resolved function address with `prel31` recomputation of word0 and `.ARM.extab` word1, `SHT_ARM_EXIDX` section header (`sh_link` + `SHF_LINK_ORDER`), `PT_ARM_EXIDX` (`0x70000001`, `PF_R`) program header, and `__exidx_start`/`__exidx_end` preservation/synthesis (`link_arm.vtra`, `link_image.vtra`, `link_script.vtra`) | page 35, Section 7 |

What remains:

| Item | Note |
| :--- | :--- |
| comparing `.ARM.exidx` output with LLD on a runner | host has no LLD |
| wider device coverage; further Hexagon relocation forms | as listed above |

## Pass of 2026-12-06: the PIC10 baseline (12-bit core) back end

**Untested.** `mvc` rebuilds itself byte for byte; production and development firmware probes were built into ELF32 LE and flat binary images
with `--chip=pic10f200`, `--chip=pic10f202`, and `--chip=pic10 --chip-set=...`, and via `mvc assemble --target=pic10` + `mvc link --target=pic10`
(byte-identical to `mvc build`); clean refusals (`@interrupt`, recursion, indirect calls, call depth > 2, helper call depth > 2, >16-bit arithmetic,
16-bit volatile) and PIC16 (`--chip=pic16f877a`) / PIC18 (`--chip=pic18f45k22`) regressions were verified; the ELF32 little-endian header
(`EM_MCHP_PIC = 204`), all 33 12-bit opcodes, reset vector (`0x0000`), startup `FSR`/`INDF` clear loop (`andlw 0x1f`), `.mvc.data_init`, and
`CALL main` bytes were hand-verified against Microchip DS40001239F (PIC10F200/202/204/206 Data Sheet). Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=pic10`, `mvc link --target=pic10`, `mvc build --target=pic10`: all 33 baseline 12-bit instructions (`assemble_pic10.vtra`, 2-byte LE words), `EM_MCHP_PIC` (204, little endian), `MVC_PIC10_CALL8` (40), `MVC_PIC10_GOTO9` (41), `MVC_PIC10_FILE5` (42), lean 8/16-bit back end (`back/pic10/`) with 6-byte scratch (`0x1A..0x1F`), direct-addressed static frames (`.p10frame`) with 2-byte liveness-reused slots, inline basic ops (0 `CALL`s) + on-demand strict-leaf 16-bit mul/div/shift helpers (`retlw 0`), `.mvc.data_init` global initialization, static call-graph checks (no `@interrupt`, no recursion, no indirect calls, total depth <= 2), 8-bit volatile only, `$asm` (`"pic10"`, `@cfg(target_arch = "pic10")`) | page 34, Section 15 |
| start up code, linker script, descriptions `pic10`, `pic10f200`, and `pic10f202` (preserving factory OSCCAL word at top of flash) | page 29, Section 4.10 |

What remains:

| Item | Note |
| :--- | :--- |
| checking PIC10 encodings and routines against anything independent | no `gpasm`/`mpasm`, simulator, or board was used |
| enhanced mid-range PIC16; `--gc-sections`, `-g` | not built |
| wider device coverage; further Hexagon relocation forms | as listed above |

## Pass of 2026-12-06: MSP430, AVR, Xtensa, and m68k in `mvc`'s own linker

**Untested.** Using published LLVM/GNU ELF relocation definitions (`ELFRelocs/{MSP430,AVR,Xtensa,M68k}.def`) per owner approval, `mvc` rebuilds itself to a byte-identical fixpoint; firmware probes (calls, branches, globals in `.data`/`.bss`, and indirect calls) linked with `--ld=mvc` for `--chip=msp430g2553`, `--chip=atmega328p`, `--chip=esp32` (and bare `--target=xtensa -T`), and `--target=m68k -T` were inspected with `llvm-readelf-21 -h -l -S -s` and `llvm-objdump-21 -d`, confirming all resolved targets and literal pools match symbol addresses. Existing `--chip=stm32f103c8 --ld=mvc` output stayed byte-identical to the prior `mvc` binary. Nothing was run on hardware or an emulator, and no LLD comparison was run.

| Done | Where it is stated |
| :--- | :--- |
| own linker relocations and dispatch for MSP430 (`link_msp430.vtra`), AVR (`link_avr.vtra`), Xtensa (`link_xtensa.vtra`), and m68k (`link_m68k.vtra`), plus `--ld=mvc` CLI allowance for AVR and Xtensa without `--chip` (`command/main.vtra`) | page 35, Sections 5 and 7 |

## Pass of 2026-12-06: wider device `.chip` descriptions (21 parts across 7 families)

**Untested.** Added 21 datasheet-verified `.chip` descriptions in `library/chips/` across STM32 (`stm32f411ce`, `stm32f746ng`, `stm32g431cb`, `stm32l053r8`, `stm32u575zi`), nRF52 (`nrf52810`, `nrf52832`, `nrf52833`), RP2350 SRAM (`rp2350-sram`, `rp2350-riscv-sram`), PIC32MZ EF (`pic32mz2048efh144`, `pic32mz2048efm144`, reusing `startup: pic32mx` with caches/TLB left at reset state), Cortex-R (`rm48l952`, generic `cortex-r5` with `target: armv7r-arm`, `startup: arm`, `arm.vectors: origin`), AVR (`atmega128a`, `atmega1280`, `avr64da48`), and MSP430 (`msp430f149`, `msp430f2618`, `msp430fr2355`, `msp430fr6989`). A minimal firmware probe (`probe.vtra`) was compiled and linked with `--ld=mvc` for every single new chip (`cortex-r5` with `--chip-set` memory overrides), and all 21 ELF32 headers and section addresses were inspected with `llvm-readelf-21 -h -S`. No compiler `.vtra` files were modified; nothing was run on hardware or an emulator.

| Done | Where it is stated |
| :--- | :--- |
| 21 new `.chip` descriptions across STM32, nRF52, RP2350 SRAM, PIC32MZ EF, Cortex-R (`rm48l952`, `cortex-r5`), AVR, and MSP430 | page 29, Sections 4, 4.1, and 8 |

## Pass of 2026-12-06: the Renesas RX (RXv1 / RXv2) back end

**Untested.** `mvc` rebuilds itself byte for byte; production firmware, development firmware, and kernel probes were built into ELF32 LE and flat binary images with `--chip=rx62n` and `--chip=rx --chip-set=...`, and via `mvc assemble --target=rx` + `mvc link --target=rx --format=binary` (matching `mvc build --format=binary` byte-for-byte); refusals (`>32-bit` volatile `access_too_wide`, `$asm` clobber of `r0`/`sp`/`r14`/`fp`/`psw`, `--pic`, `--gc-sections`, `--thread-stack-limit`, `-g`) were verified; the ELF32 little-endian header (`EM_RX = 173`), Fixed Vector Table (`0xFFFFFFD0..0xFFFFFFFF`, reset `0xFFFFFFFC`), Relocatable Vector Table (`INTB`), startup sequence, `bsr.a main`, `pushm`/`popm`/`rte`, and `.data` load image (`0x12345678`) were hand-verified against Renesas R01US0032EJ0120 Rev. 1.20 and R01UH0033EJ0130 Rev. 1.30. Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=rx`, `mvc link --target=rx`, `mvc build --target=rx`: RXv1/RXv2 variable-length (1..8 byte) assembler (`assemble_rx.vtra`), `EM_RX` (173, ELF32 little endian), `MVC_RX_PCREL8` (43), `MVC_RX_PCREL16` (44), `MVC_RX_PCREL24` (45), back end (`back/rx/`) with downward `r0`/`r14` frames, `r2:r1`/`r4:r3` 64-bit arithmetic (`add`/`adc`, `sub`/`sbb`, `emulu`+`mul`, `shll`/`shlr`/`shar`+`rolc`/`rorc`, restoring 64-bit div), `@interrupt` (`pushm r1-r15`/`popm r1-r15`/`rte`), PSW-masked atomics (`mvfc`/`clrpsw i`/`mvtc`), 8/16/32-bit volatile, `$asm` (`"rx"`, `@cfg(target_arch = "rx")`, `r1..r4`), and development stack checks (`r0 >= __mvc_stack_limit + frame + outgoing + 64`) | page 34, Section 16 |
| start up code, linker script (`chip/rx.vtra`), and descriptions `rx` and `rx62n` (512 KiB ROM `0xFFF80000..0xFFFFFFFF` with Fixed Vector Table `0xFFFFFFD0..0xFFFFFFFF`, 96 KiB RAM `0x00000004..0x00017FFF`, 256-entry `INTB` table) | page 29, Section 4.11 |

What remains:

| Item | Note |
| :--- | :--- |
| checking RX encodings and routines against an independent assembler, simulator, or board | none on this host |
| `--gc-sections`, `-g`; TriCore and ARC back ends | not built |

## Pass of 2026-12-06: the Infineon TriCore (TC1.6.x / AURIX) back end

**Untested.** `mvc` rebuilds itself byte for byte; production firmware, development firmware, and kernel probes were built into ELF32 LE and flat binary images with `--chip=tc275` and `--chip=tricore --chip-set=...`, and via `mvc assemble --target=tricore` + `mvc link --target=tricore --format=binary` (matching `mvc build --format=binary` byte-for-byte); refusals (`>32-bit` volatile `access_too_wide`, `$asm` clobber of `a10`/`sp`/`a11`/`ra`/`a14`/`fp`/`psw`/`pcxi`, `@interrupt` with parameters, `--pic`, `--gc-sections`, `--thread-stack-limit`) were verified; the ELF32 little-endian header (`EM_TRICORE = 44`), reset entry (`0x80000000`), CSA free-list initialization (`FCX`/`LCX`/`PCXI`), `BTV` `.traps` (256-byte aligned), `BIV` `.vectors` (8192-byte aligned), `call main`, `svlcx`/`rslcx`/`rfe`, `disable d13`/`restore d13`, and `.data` load image (`0x12345678`, `-1234567890123`) were hand-verified against Infineon TriCore TC1.6.2 Core Architecture Manual Vol. 2 V1.2.2 (2020-01-15). Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=tricore`, `mvc link --target=tricore`, `mvc build --target=tricore`: TriCore TC1.6.x 32-bit LE assembler (`assemble_tricore.vtra`), `EM_TRICORE` (44, ELF32 little endian), `MVC_TC_DISP24` (46), `MVC_TC_DISP15` (47), `MVC_TC_HI16` (48), `MVC_TC_LO16_RLC` (49), `MVC_TC_LO16_BOL` (50), back end (`back/tricore/`) with downward `a10`/`a14` frames, hardware CSA upper/lower contexts, `d2:d3`/`d4:d5` 64-bit arithmetic (`addx`/`addc`, `subx`/`subc`, `mul.u e8`+`mul`, `sh`/`sha`, restoring 64-bit div), `@interrupt` (`svlcx`/`rslcx`/`rfe`), `disable d13`/`restore d13` atomics, 8/16/32-bit volatile, `$asm` (`"tricore"`, `@cfg(target_arch = "tricore")`, `d4..d7`), and development stack checks (`a10 >= __mvc_stack_limit + frame + outgoing + 64`) | page 34, Section 17 |
| start up code, linker script (`chip/tricore.vtra`), and descriptions `tricore` and `tc275` (4 MiB PFLASH0 `0x80000000..0x803FFFFF`, 112 KiB DSPR `0x70000000..0x7001BFFF`, 64-CSA pool in `.csa`, 256-byte-aligned `.traps` for `BTV`, 8192-byte-aligned `.vectors` for `BIV`) | page 29, Section 4.12 |

What remains:

| Item | Note |
| :--- | :--- |
| checking TriCore encodings and routines against an independent assembler, simulator, or board | none on this host |
| `--gc-sections`, `-g`; ARC back end | not built |

## Pass of 2026-12-06: the Synopsys ARC (ARCv2 HS / EM) back end

**Untested.** `mvc` rebuilds itself byte for byte; production firmware, development firmware, and kernel probes were built into ELF32 LE and flat binary images with `--chip=arc_hsdk`, `--chip=arc --chip-set=...`, and `--target=arcv2`, and via `mvc assemble --target=arc`/`--target=arcv2` + `mvc link --target=arc --format=binary` (matching `mvc build --format=binary` byte-for-byte); refusals (`>32-bit` volatile `access_too_wide`, `$asm` clobber of `sp`/`r28`/`fp`/`r27`/`blink`/`r31`/`ilink`/`r29`, `$asm` >4 inputs, `@interrupt` with parameters, `--pic`, `--gc-sections`, `--thread-stack-limit`) were verified; the ELF32 little-endian header (`EM_ARC_COMPACT2 = 195`), 1024-byte-aligned `.vectors` table (`0x80000000`, reset vector 0, `mvc_irq_16` vector 16), `INT_VECTOR_BASE` (`sr r0, [0x25]`), middle-endian `limm` words, `bl main` (`MVC_ARC_S25W_PCREL`), `rtie`, `clri r12`/`seti r12`, and `.data` load image (`0x12345678`) were hand-verified against Synopsys ARCv2 ISA PRM Ver. 6359-004, ARCv2 System V ABI Ver. 4092-006, and DesignWare ARC HSDK User Guide Ver. 5793-002. Nothing was run.

| Done | Where it is stated |
| :--- | :--- |
| `mvc assemble --target=arc` (`--target=arcv2`), `mvc link --target=arc`, `mvc build --target=arc`: ARCv2 32-bit middle-endian assembler (`assemble_arc.vtra`), `EM_ARC_COMPACT2` (195, ELF32 little endian), `MVC_ARC_ME32` (51), `MVC_ARC_S25W_PCREL` (52), `MVC_ARC_S25H_PCREL` (53), `MVC_ARC_S21H_PCREL` (54), back end (`back/arc/`) with downward `sp`/`fp` frames, `blink` save/restore (`st.aw`/`ld.ab`/`j [blink]`), `r0:r1`/`r2:r3` 64-bit arithmetic (`add.f`/`adc.f`, `sub.f`/`sbc.f`, `mpyu`+`mpymu`+`mpy`, `asl`/`lsr`/`asr`, restoring 64-bit div), `@interrupt` (`rtie`), `clri r12`/`seti r12` atomics, 8/16/32-bit volatile, `$asm` (`"arc"`/`"arcv2"`, `@cfg(target_arch = "arc")`, `r0..r3`), and development stack checks (`sp >= __mvc_stack_limit + frame + outgoing + 64`) | page 34, Section 18 |
| start up code, linker script (`chip/arc.vtra`), and descriptions `arc` and `arc_hsdk` (256 KiB code `0x80000000..0x8003FFFF` and 256 KiB data `0x80040000..0x8007FFFF` in HSDK DDR[0], 1024-byte-aligned `.vectors` for `INT_VECTOR_BASE` aux `0x25`) | page 29, Section 4.13 |

What remains:

| Item | Note |
| :--- | :--- |
| checking ARC encodings and routines against an independent assembler, simulator, or board | none on this host |
| `--gc-sections`, `-g` | not built |

## Pass of 2026-12-10: the five wrong accepts

Four programs that `mvc` accepted are now refused, each with a diagnostic that names the rule. `mvc` rebuilds itself byte for byte, the gap
check of the handoff passes 5/5, and the `-S` output of every run test that builds is unchanged.

| Refused | Where | Diagnostic |
| :--- | :--- | :--- |
| a name of the form `__x__` as a field, a function, a variable, a parameter or a variant | `front/syntax.vtra` `expect_name`, the funnel for every declared name (`reserved_name`) | `reserved_name` |
| `&` and `&mut` of a field of a `@repr(packed)` structure that stands where the field's own alignment does not hold | `middle/expression.vtra` `field_of` marks the field value, `unary` refuses it | `misaligned_field` |
| two variants of one enum with one discriminant (the spec's aliases need `@allow_alias`, which `mvc` does not have) | `front/types.vtra` `resolve_enum` | `duplicate_discriminant` |
| `integer as Enum`: an enum value names a variant, so a cast cannot invent one; enum to integer stays | `middle/expression.vtra` `cast` | `invalid_cast` |

The packed check is at the address, not at the layout: a program may read and write such a field by value, and `@repr(packed)` structures of
the core and user library (`interrupts.vtra`, `ready.vtra`) keep working. A packed field whose offset *does* satisfy its alignment is still
reachable by reference.

`run/trap_forged.vtra` forged an out-of-range enum with `(argc + 6) as Side`, which the enum cast rule now refuses. It forges the value
through `$unsafe` raw memory instead (`store_u8` through `&s` cast to `ptr`), so it still builds cleanly and still traps with status 101 on the
exhaustive `$match`.

## 2026-12-10: the alternative spellings (Stage 1)

Twenty-one spellings of the conventions now compile, and each lowers to a node that was already there: the parser and the lexer changed,
the middle end only where a group must materialise temporaries. `mvc` rebuilds itself byte for byte, the gap check passes 21/21 for this
stage and 5/5 for the refusals of the pass before, the `-S` output of 88 run tests is byte identical to the binary before it, and the test
suite gains `run/spellings.vtra` and eleven refusal cases.

| Form | Written | Lowered to |
| :--- | :--- | :--- |
| a type first, `=` declaring a new name | `int32 count = 42;`, `float64 rate <- 0.05;`, `$struct: P p <- ...` | `ND_VAR` with its type; `parse_type_first` |
| a bare declaration, type taken from the value | `out = 42;` | `ND_VAR` with no type (`inferred_type` takes the value's type) |
| a value on the left of the arrow | `42 -> a;` | `NS_ASSIGN` with the sides swapped |
| a group assignment | `(a, b) <-- (1, 2);`, `(1, 2) --> (a, b);`, `((a, b), (c, d)) <--- ((1, 2), (3, 4));` | `NS_PAIR_ASSIGN`: every right side lowered into a temporary first, then every target stored (`lower_pair_assign`) |
| a constant named in quotes | `$const: $name <- "N" <- 42;` | `ND_CONST` whose name is the interned text |
| a colon between the type and the name | `$const: int32:N <- 42;` | `parse_binding` takes the optional `:` |
| a constant read by its quoted name | `$const:"N"`, `"N"` | `NE_NAME` of the interned text; a text that names a module constant at lowering is that constant |
| a field named first | `a: int32;` | `ND_PARAM` with the same field record |
| an array type in brackets or braces | `int32[4] v;`, `int32{4} v;` | `NT_ARRAY`, the spelling of `Arr[int32:4]` |
| a structure named in a type position | `$struct: I i;` | `NT_NAME` of the structure |
| `$`-prefixed type and field names | `$struct: $state_a { $type_id: uint32; $tier: uint8; }` | the `$` stays part of the symbol; `s.$type_id` reads it back |
| a zero sized structure | `$struct: $state_empty {}` | size 0, `size_of[T]()` and `align_of[T]()` answer 0 and 1 |
| a `$`-prefixed type in a type position | `$var: $state_empty e;` | `NT_NAME`, only for a type the program declared |
| a result of `$void` | `$fn: nothing() -> $void` | the same node `void` produces |
| a docstring | `"""doc"""` or `"doc"` as the first statement of a body | nothing; the lexer reads the triple quoted text and `parse_block` drops it |
| a quoted enum path | `"E"::M3`, `$enum:"E"::M3` | `NE_PATH` of the interned text |

Two details worth their own note. `text_alone` decides whether a text at the head of a body is documentation or a value: a text that a
call, a path, a field or an index follows is a value (`"f"()`, `"E"::M3`), anything else is documentation. And `at_type_word` accepts a
`$word` as a type only when a `$struct`, `$union` or `$enum` declaration of that name has already been read, so a keyword that reaches
`parse_type` keeps the diagnostic it had (`$list[int64]` is still refused as a generic type, not read as a structure).

Groups are the one form with real lowering: all values of one level are lowered into temporaries, left to right and before any store, so
that `(a, b) <-- (b, a)` swaps without a temporary of the program's own, and a nested level recurses with the same rule. A count
mismatch, a nested level on one side only, a target that is no place and a target that is a constant are refused (`bad_group`,
`not_assignable`, `assign_to_constant`).

The refusal cases are `group_count_mismatch`, `group_nested_unbalanced`, `group_target_not_place`, `group_constant_target`,
`named_constant_no_value`, `generic_type_square`, `generic_type_brace`, `quoted_enum_unknown`, `quoted_path_not_enum`,
`size_of_with_argument` and `dollar_void_returns_value`.

## 2026-12-11: structures as values (Stage 2)

Thirteen forms make a structure or a union usable as a value. No back end changed: a copy is `IR_COPY` (the copy the back ends already
emit for an aggregate assignment, not a `memcpy` call), an argument by value is a pointer to a copy in the caller's frame, and a result by
value is written through a hidden first pointer parameter. `mvc` rebuilds itself byte for byte, the gap check passes 13/13 for this stage,
21/21 and 5/5 for the two stages before, and the test suite gains `run/struct_values.vtra`.

| Form | Written | Lowered to |
| :--- | :--- | :--- |
| a copy | `$var: P q <- p;`, `q <- p;` | `fill_construction` for a construction, `IR_COPY` of `$sizeof(P)` bytes for a value of the same type, `fill_defaults` for no initial value |
| a construction by position | `P(40, 2)`, `$struct: "P"(40, 2)` | `NE_NEW`: a store of every field in declared order (`fill_construction`) |
| a construction by name | `P(a <- 40, b <- 2)`, `$struct: "P"(a <- 40, b <- 2)` | `NE_NEW` with the field symbol on every item; a field given twice or an unknown field is refused |
| a brace literal | `P { a: 40, b: 2 }` | `NE_NEW`, the same items with `:` instead of `<-` |
| a construction with no declared type | `out = $struct: "P"(40, 2);` | `construction_type` reads the type from the name before the variable is declared |
| field defaults | `$struct: P { int32 a <- 40; int32 b <- 2; }` | kept in the field record (`FD_DEFAULT`) and stored at every construction, and for `$var: P p;`; a nested structure field starts from the defaults of its own type |
| passed by value | `$fn: sum(P p) -> int32` | the caller copies the argument into its frame and passes the address; the parameter holds one pointer (`LC_BY_VALUE`) |
| returned by value | `$fn: make() -> P` | hidden first pointer parameter (`X_RESULT_POINTER`); the result is written through it and returned in the result register |
| passed and returned through a function pointer | `$fn(P) -> int32`, `$fn(int32, int32) -> P` | the same, since the rule is part of the type |
| a whole structure update, call style | `p <- p.a(40);` | a copy of `p` in a fresh frame slot with `a` stored, as the value (`structure_update`) |
| a whole structure update in place | `p.chg({a: 40});` | a store of each named field into `p` (`structure_change`) |

A structure by value is refused where mvc is not the convention: `$extern`, `@abi`, `@naked` and `@interrupt` functions (not the C ABI) and
`$async` functions (their parameters and result travel in a task, which holds scalars and pointers). Arrays and slices stay refused by value.
The borrow check needed no change: a copy is a read of the source, which is how `look` already walks a value, and `q <- p` is an ordinary
assignment; an exclusive borrow of `p` still refuses the copy, and a move still refuses the use of the moved place.

The refusal cases are `array_value`, `struct_into_array`, `struct_extern_value`, `struct_extern_return`, `struct_interrupt_value`,
`struct_async_value` and `struct_async_return`.
