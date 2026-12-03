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
| E, ARM64 and RISC-V 64 back ends | **not started** |
| Borrow check (owner decision, added after the plan) | see the end of this page |

## Types

Sized names and the short forms `i8..i64`, `u8..u64`, `f32`, `f64` only. C names (`char`, `int`, `long`, `double`, ...) are refused with a message
that names the replacement. Layouts are those of the x86-64 System V ABI; ARM64 and RISC-V 64 are not generated yet.

| C type | mvc spelling | size / alignment, x86-64 | ARM64, RISC-V 64 (when built) |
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

`float128` and `f128` are refused on every target. mvc computes nothing in floating point at compile time except the conversion of a literal to its
IEEE bits (with big integers); runtime operations use SSE and, for `float80`, x87.

Where the dtype references (`.dmp/.fmt`, `.dmp/.si`) and the rest differ:

* `float80` is defined in `.dmp/.si` and absent from `docs/conventions`.
* `.dmp/.fmt` describes `char*` and `int*` widths as ceilings of elastic storage; mvc has fixed C layouts only.
* `usize` and `isize` come from the requirements file; `.dmp/.fmt` does not define them.
* Of the aliases in the references only the `i8` style short forms are accepted.

Choices for the owner: `char8` unsigned (chosen); `float80` on x86-64 only (chosen); `float128` refused (chosen).

## Spellings added

`@naked` and `@interrupt` (accepted by the owner with the plan; `docs/conventions` was not edited).

## Behaviour worth knowing

* A trap in a program of the user profile prints a message and ends with status 101; freestanding code executes `ud2`. compl ends with 132 plus the kind.
* The smallest integer `% -1` is 0 and does not trap; `// -1` traps.
* With `--checks=off` a shift by the width or more answers 0 (the sign bits for a signed right shift) and sums wrap.
* The sign and payload of a NaN result are not specified.
* Local objects of 16 bytes or more start on a 16 byte boundary; no larger alignment is given to locals.
* `--seed-dialect` is the relaxed dialect the compl core is written in (loose conversions, checks off, calls of undefined functions become a
  warning and a stop at run time; compiler intrinsics and `assert` are refused even there).

## Limitations

* One flat namespace for all modules; a source file named like an imported module resolves to itself.
* No `$bypass` manifest file (`--bypass=permit` or `refuse` only).
* Structures are not passed or returned by value and there are no structure literals.
* No floating constant folding. Floating operations are refused inside an `@interrupt` function, but functions it calls are not checked.
* Clobber lists of `$asm` save registers on x86-64 only, and the text of an assembly block is opaque to mvc: its errors come from the assembler.
* `~` of a literal in an unsigned context is refused (`x & ~15` with `uint64 x`): write the mask (stricter than compl).
* There is no `+%=` (the wrapping operators have no compound form).

## Limits (each is an error, none truncates)

16384 modules; 256 MiB per source file; 2,097,152 distinct names; a 16 GiB arena reserved without commitment; 200,000 temporaries in one
statement; 1 MiB of locals per function; arrays of at most 268,435,456 bytes of elements; 1,048,576 elements in a repeated non-zero initialiser;
8 nested sync or bypass regions. The token array of a file stays mapped for the whole compilation.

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

### mvc forms compl rejects

`_base/pipe`, `_base/re` and the math self test import the engines (`engines-importers.md`), so a rewritten engine should also build with compl.

Probed on 2026-12-03 with one small program per form against compl built by the seed route from commit `a1fae0e9a`.

| Form mvc accepts | compl | What a file that must build with both does |
| :--- | :--- | :--- |
| `@repr(packed)`, `@repr(C, align(N))` | **accepted and ignored**: sizes are those of the plain structure, with no message | must not depend on them |
| `$sizeof(T)`, `$alignof(T)` (the documented spelling) | refused; compl spells `$sizeof[T]`, which mvc refuses | no common spelling |
| `offset_of(S, field)` | refused | write the offset as a constant |
| `$union` | refused | overlay by explicit loads and stores |
| field access through `*S` (`p.field`, `(*p).field`) | refused (compl reaches fields through references only) | use references |
| `read_volatile`, `write_volatile`, `atomic_*` | refused | keep in files only mvc builds |
| `float80` | refused | `float64` |
| `[value; count]` | refused | write the list, or fill in a loop |
| `<&s=` and the other compound shift | refused | `x <- x <&s n` |
| `fn main()` without parameters | refused | `main(int64 argc, ptr argv)` |
| `$import: user`, `core`, `kernel` | refused (the libraries are mvc's) | none |
| `$asm` with AT&T instructions | refused (compl assembles its own instruction set) | keep in files only mvc builds |
| `--profile=firmware` or `kernel` | no such option | |

Accepted by both: structures and arrays of structures, nested arrays, enums with an underlying type, `* *T`, `char8`, short type names, function
pointers and arrays of them, `$match`, wrapping operators, compound arithmetic, `$extern` functions and variables, `$unsafe`, sync tags.

The first row is a fault of compl worth fixing: a layout silently differs.

## Verification

On 2026-12-03, x86-64 Linux, with mvc built by itself.

| Check | Result |
| :--- | :--- |
| `bootstrap.sh` from a `git archive` of commit `a1fae0e9a` | chain from the assembly seed run twice (60 s, 63 s, 75 MB) and chain through a published compl (5.8 s): identical binaries |
| first stage and self built mvc | emit identical assembly |
| mvc builds the compl core (4.3 s, 208 MB), which builds full compl | that compiler rebuilds itself byte for byte and is identical to the seed route of the same commit |
| compl's test layer on both | 272 pass, 15 fail, the same list (the tests are untracked working files, partly ahead of the committed compl) |
| `run_tests.sh` (run, refuse, compare, link) | 197 passed, 0 failed |
| `differential.py`, checks on | 1500 programs, 72,000 compared calls, 0 differences from clang (calls where both sides give a NaN are not compared) |
| `differential.py`, checks off | 200 programs, 9,600 calls, 0 differences |
| `traps.py` | 23,533 cases, 0 failed |
| `fuzz.py` | seed 7: 1500 cases, 0 failed; seed 1234: 5000 cases (260 accepted, 4740 refused), 0 failed |
| `subset.sh` (compl's test programs) | 206 runnable, 46 built by both (6 in the relaxed dialect), 45 agree; `shifts` differs by design: mvc traps on a shift by the width or more while checks are on |

Faults found by the tests and fixed, each with a test: `$extern` variables were not parsed; wrapping operators on typed constants reported
"constant overflows"; a failed assembler or linker left a partial output; enum variants separated by `;` were refused; `--sync=honor` was not the
default; attributes on constants were lost; with checks off a shift by the width took the count modulo the width; a large local that is not an
array was not aligned to 16; compiler intrinsics and `assert` became run time stops in the relaxed dialect.

One fuzz case once hung and did not reproduce; the likely cause, a child assembler reading the harness's input, was closed off.

## Not tested on this host

* No image was ever booted (no emulator): firmware and kernel images are linked and inspected with `readelf`, `nm` and `objdump` only.
* Interrupt entry on hardware, port input and output, activation of page tables, loading of the interrupt table, the change of privilege level,
  the system call entry and timer hardware have never run. The data structures behind them are tested as ordinary programs.
* Nothing for ARM64 or RISC-V exists.

## Resume list

1. Back ends for ARM64 and RISC-V 64 (assemble with clang, check by disassembly; this host has no linker or emulator for them).
2. A `$bypass` manifest; structures by value, if the owner wants them.
3. Run the firmware and kernel libraries under an emulator on a machine that has one.
4. The checks that are not Vetra tests (below) need a place in the test workflow.

## Checks that are not Vetra tests

The workflow runner reads `run/`, and `refuse/cases.txt`. These need other tools and stay as scripts under `tests/vdk/tools/mvc`:
`compare/` (the same computations in C, built by clang, and calls both ways), `link/` (linker scripts and image inspection), `differential.py`
(random programs against clang), `fuzz.py` (damaged input), `traps.py` (every trap in generated programs; `run/trap_edges.vtra` covers the edges
in Vetra), `subset.sh` (the compl test programs against compl), `bootstrap.sh` and `run_tests.sh`.
