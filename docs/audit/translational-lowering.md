# Translation lowering audit, 2026-12-03

Lowering of the languages designed under [`docs/platform/vdk/translational`](../platform/vdk/translational/) into VBF and DCVBF. Code: [`vetra/vdk/tools/vetrac/translational`](../../vetra/vdk/tools/vetrac/translational/). Shared word, id and error allocation (all pending): [`shared-lowering-scheme.md`](../platform/vdk/translational/shared-lowering-scheme.md).

## What runs

| Part | State |
| :--- | :--- |
| `_from/base` | bounded reader (size limit, UTF-8, no NUL), diagnostics with line and column, bridge to the compiler's writer, recovery and core verifier, word form of function bodies |
| `_from/llvm_ir` | LLVM IR text front end, subset below |
| `_from/c_tree` | C and C++ front end over the JSON syntax tree of clang, subsets below |
| `_from/java_class` | Java front end over one class file, subset below |
| `_from/rust_mir` | Rust front end over the textual MIR dump, subset below |
| `_from/go_source` | Go front end over the source itself (own reader and type checker), subset below |
| `_from/command` | the program `vtra_lower <language> <input> -o <out.vbf> [--words <file>] [--recipient <hex>] [--tree <tree.json>]` (`--tree` for C and C++) |
| `core.vtra`, `vpi.vtra` | fail closed router library: it never reports success; the earlier imitation (success for any non empty input, one word, its own language numbering) is removed |
| `_to/c_source` | reverse direction: a verified container to one C translation unit (`vtra_lower emit-c <module.vbf> -o <unit.c>`), subset below |

Build: `translational/_from/build_lowering.sh <output> [compiler]`. The program is the compiler sources, with the compiler's entry function renamed in a scratch copy, followed by the `_from` modules. Nothing under `compl` was edited. The front end writes no container byte itself: it builds the compiler's intermediate form and calls `vir_verify`, `vbf_add_function`, `vbf_finish` and `core_verify` (safe and canonical). An output is written only after both verifier levels pass.

## Languages

| Language | State | Note |
| :--- | :--- | :--- |
| LLVM IR | **lowered (subset)** | textual, x86-64 Linux |
| C | **lowered (subset)** | source plus the JSON tree of the installed clang (`c_tree/provide_tree.sh`), x86-64 Linux, one translation unit |
| C++ | **lowered (small subset)** | the same tree front end, read as C++20 |
| Rust | **lowered (base profile, small subset)** | textual MIR of the installed `rustc` (`rust_mir/provide_mir.sh`) |
| Java | **lowered (small subset)** | one class file made by the installed `javac` (`java_class/provide_class.sh`) |
| Go | **lowered (small part of the base profile)** | one source file of package `main`, read and checked by the front end; judged here against the installed `go` 1.26.8 |
| JavaScript, TypeScript | not started | need a Vetra reader and a runtime model; `node` is present, `tsc` is not installed |
| Python | not started | needs the provider and a runtime model |
| Ruby | not started | needs a Vetra reader and a runtime model; no `ruby` is installed on this machine, so there is no provider or judge |

## C coverage

The input is the C source and the syntax tree that `c_tree/provide_tree.sh` makes from it. The tree carries every implicit conversion; types are read from their spellings and laid out for x86-64 Linux. A function name must stand in the source at the offset the tree gives. The front end cannot prove that the rest of a tree belongs to the source: the tree must come from the provider.

| Construct | State |
| :--- | :--- |
| `void`, `_Bool`, character, `short`, `int`, `long`, `long long` (signed and unsigned), `float`, `double`, object pointers, pointers to arrays, constant arrays | supported |
| Structures and unions, nested, unnamed member types, type names, whole structure assignment | supported; bit fields, packed or aligned declarations refused |
| Enumeration constants and objects of enumeration types | supported |
| File scope and static variables with constant initialisers (integers, floating literals, null, lists, string arrays, addresses of objects and functions) | supported (addresses become data relocations); computed floating values refused |
| Locals with initialisers, initialiser lists and compound literals (objects without one start cleared) | supported; variable length arrays refused |
| Arithmetic, bit, shift, comparison, logical, conditional, comma operators; assignment and compound assignment; increment and decrement; pointer arithmetic and difference; subscripts, member access, address and dereference; casts; `sizeof` | supported; floating to integer saturates |
| String literals (narrow) | supported; wide and Unicode literals refused |
| `if`, `while`, `do`, `for`, `break`, `continue`, `return`, `switch` with labels at any depth, `goto` and labels | supported; case ranges, computed `goto`, inline assembly refused |
| Functions defined in the source, direct and indirect calls, function pointers, recursion; scalar, structure and union parameters and results | supported (structures travel as addresses inside the module; this is not the platform ABI); variadic and unprototyped functions refused |
| `memcpy`, `memmove`, `memset`, `__builtin_expect`, `__builtin_unreachable` | supported; every other call or address of something the unit does not define is refused |
| Functions defined by macros or in headers | refused |
| `volatile`, `_Atomic`, `long double`, `__int128`, vector types, thread local storage | refused |
| Preprocessor | runs inside the provider; nothing of it is seen here |

Limits: source 4 MiB, tree 32 MiB, 2097152 tree nodes, tree nesting 512, 16 MiB per object, 262144 bytes per local object.

The design set asks for more than this: its own diagnostics band is only begun, and source maps and foreign records are not there. A second definition of a structure tag or type name (shadowing) is refused, because types are bound by name.

## C++ coverage

| Construct | State |
| :--- | :--- |
| The C subset, namespaces, linkage blocks, overloading (by mangled name), references, classes that are plain data, named casts except `dynamic_cast`, `bool` and `nullptr`, braced values, trivial copy and default construction | supported |
| Methods, written constructors and destructors, base classes, member initialisers, templates, lambdas, range loops, `new`, `delete`, exceptions, dynamic initialisation of globals, the standard library | refused by node name |

## Java coverage

| Construct | State |
| :--- | :--- |
| One plain class extending `Object`, class file versions 52 to 71 | supported; interfaces and superclasses refused |
| Static methods and static fields of primitive type, `ConstantValue`, the class initialiser (run before `main`) | supported |
| Constants, locals, operand stack instructions, integer, long, float and double arithmetic with the Java rules (shift masks, division by minus one, saturating conversions, `NaN` comparisons), branches, `tableswitch`, `lookupswitch`, `invokestatic` of the class, `System.exit(int)` | supported |
| Integer division by zero | the uncaught `ArithmeticException`: first line on standard error, status 1 |
| Objects, arrays, strings, instance members, virtual and interface calls, `invokedynamic`, exception handlers, `frem`, monitors, members of other classes, `jsr` | refused by name |
| Stack maps | not read; the front end checks that stacks agree where paths meet, which is not the JVM verifier |
| Recovery (`--recipient`) | refused: the compiler records text only |

## Rust coverage

The input is the textual MIR that `rustc` prints with `-C panic=abort`; the compiler states no promise for that format, so every line must match a recorded form. Read with `rustc` 1.98.1 only.

| Construct | State |
| :--- | :--- |
| `i8` to `i64`, `u8` to `u64`, `isize`, `usize`, `bool`, `f32`, `f64`, unit, never; tuples of these as locals | supported; tuple parameters and results, every other type refused |
| Free functions without generics, recursion; constants with a literal value | supported; methods, generics, closures, statics, constants with bodies refused |
| Arithmetic, bit, shift, comparison operations, checked forms, `IntToInt`, `IntToFloat`, `FloatToInt`, `FloatToFloat` | supported; floating remainder refused |
| `goto`, `switchInt`, `return`, `unreachable`, `assert` | supported; a failed check writes `panicked: <message>` and aborts (status as native; the text differs) |
| `wrapping_add`, `wrapping_sub`, `wrapping_mul`, `wrapping_neg`, `overflowing_add`, `overflowing_sub`, `overflowing_mul`, `std::process::exit` | supported; `exit` is recognised by the shortened path in the dump, a diverging call with one `i32` that the dump does not define |
| Arrays of machine values (one dimension, 1 to 32768 members): locals, lists and repeated values, element reads and writes through an index local, whole copies, parameters by value, `len` (through the unsize reference the dump makes) | supported; every index is checked again before use and traps; array results, nested arrays, slices and every other use of a reference refused |
| References, pointers, structures, enumerations, drops, unwinding, formatting, every other library item (`assert!` brings in a data item and is refused) | refused |

## Go coverage

| Construct | State |
| :--- | :--- |
| `package main` in one file; `import "os"` for `os.Exit` | supported; other packages, other imports, package variables, `init`, compiler directives and build constraints refused |
| `int`, `int8` to `int64`, `uint`, `uint8` to `uint64`, `byte`, `rune`, `bool`, arrays of these (also nested, up to 262144 bytes) | supported; floating, maps, pointers, channels, interfaces refused |
| Slices of any lowered type with a size: `nil` and comparison with it, `make`, literals, `append` (values, a spread slice, a string onto bytes), `copy`, `len`, `cap`, indexing, cuts with two and three bounds, `for range`, in fields, arrays, parameters and results | supported over the heap described below; cutting an array, keyed elements, comparison of slices refused; something that can write elements (a call given a slice, `append`, `copy`) after an element was read in the same statement is refused, since `gc` may read afterwards |
| Strings: constants, escaped and raw literals, variables, arrays and fields of strings, comparisons, `len`, bytes, cuts, `for range` over runes, `switch`, joining, `[]byte(s)`, `string(b)` | supported; writes into a string and conversions to or from runes refused |
| Structure types of the file (nested with arrays, slices and strings), composite literals, fields, assignment, parameters and results by value, `range` over an array of them | supported; types are declared before use; other type declarations, embedded fields, tags and structure comparison refused |
| Constants of the file, typed and untyped | supported as signed 64 bit numbers; a larger constant (also in between) is refused; `iota`, repeated lines and constants inside functions refused |
| Functions with named parameters and at most one result, recursion; arrays, structures and strings passed and returned by value | supported; methods, generics, function values and literals, variadic and several results refused |
| `var`, `:=`, assignment of lists, update operators, `++`, `--`, blocks, scopes | supported; an assignment with calls on both sides refused; a declaration that hides a predeclared name refused |
| Integer, bit, shift, comparison and logical operators, integer conversions, array literals, indexing, `len` of an array variable | supported; comparison of arrays refused |
| `if`, the three forms of `for`, `for range` over integers and arrays, `switch` with and without a value, `break`, `continue`, `return` | supported; labels, `goto`, `fallthrough`, type switches, `go`, `defer`, `select` refused |
| Checks of the language: types, constant ranges, unused variables and imports, missing return | refused as invalid; the checker is this front end's own and covers only the subset |
| Division by zero, index out of range, negative shift count, `panic` of a constant string, index and cut bounds of strings and slices, lengths of `make` | message on standard error, status 2; only the start of the runtime's text (no index values, no stack trace) |

The heap is collected by mark and sweep and nothing moves. Its runtime is written in the Go of this front end, with operations (`gc_...`) that only it can name, and is lowered into a module that allocates. 1 GiB is reserved; slots are powers of two from 16 to 4096 bytes in pages of 8192, larger objects take whole pages; a collection starts when the bytes given since the last one exceed what survived it (at least 4 MiB). Memory that holds no address is not read. **Departure from the design set:** there are no shadow frames. The roots are the words of the stack between the collector and the entry of the program: every value that holds an address lies in a stack region or in the heap whenever memory is asked for. A word that only looks like an address keeps its object alive. More than 1 GiB alive (or fragmented) ends with `fatal error: runtime: out of memory` and status 2; `GOGC` and `GOMEMLIMIT` are not read. The roots rule was exercised in scratch with a build that collects at every allocation (Go samples, `development` and `release` back end, and emitted C at `-O0` and `-O2`); it is not proved for every program, and it rests on both back ends keeping stack regions in memory.

The capacity of a grown slice and of `[]byte(s)` follows the heap path of the 1.26.8 runtime (compared with a build without optimisation; an optimised `gc` build keeps some slices on the stack and gives them other capacities, which the language allows).

Known differences: the stack is the process's, so a recursion deep enough to need a growing goroutine stack ends by a signal; where an expression holds both a check that can panic and a call that ends the process, the order is the textual one (the language leaves it open, `gc` may run the call first). The design set asks for more: the `go` provider is not probed or run, the unit word names no provider tool, and refusals carry the shared translation codes, not the Go band.

## LLVM IR coverage

| Construct | State |
| :--- | :--- |
| Module: `source_filename`, x86-64 Linux triple, the one data layout string | supported; any other target or layout refused |
| Integer types `i1 i8 i16 i32 i64`, `float`, `double`, `ptr` (address space 0) | supported |
| Other integer widths from 2 to 63 bits | supported as values (held sign extended in the next machine type) and in memory (laid out in the next machine width; a load or store moves the fewest bytes that hold the width, with zeros above it); refused in the signature of a function visible outside the module and as the result of a floating conversion |
| Integer widths above 64 bits, other floating formats, vectors, other address spaces | refused |
| Arrays, structures, packed structures, named types | supported in memory, in address computation and as values |
| Aggregate values: `load`, `store`, `extractvalue`, `insertvalue`, constants, `phi`, `select`, parameters and results of direct and indirect calls | supported: a value is an object of the frame, an argument is copied by the callee, a result is written into an object of the caller; refused as parameter or result of a function visible outside the module, and as the result of an intrinsic other than the overflow checks |
| Global variables with integer, floating, `null`, byte string, array, structure, zero initialisers; alignment up to 16 | supported |
| Addresses of variables and functions in initialisers (also through a constant `getelementptr`) | supported as data relocations; external symbols and addresses outside the variable refused |
| Thread local, comdat, alias, ifunc, sections, `llvm.global_ctors` | refused |
| Function definitions up to 24 parameters; direct calls and calls through pointers inside the module; function addresses; recursion | supported |
| Calls of functions the module does not define; variadic functions; operand bundles; inline and module assembly | refused |
| `main()` and `main(i32, ptr)` returning `i32` or `i64` | program entry through a made function; other shapes refused; no `main` gives a library |
| `add sub mul udiv sdiv urem srem and or xor shl lshr ashr`; `fadd fsub fmul fdiv fneg` | supported; poison adding flags and fast math flags dropped |
| `frem` | refused |
| `icmp` (all predicates), `fcmp` (all sixteen) | supported |
| `trunc zext sext bitcast ptrtoint inttoptr fpext fptrunc sitofp uitofp fptosi fptoui` | supported; floating to integer saturates, not-a-number gives zero (poison must not trap) |
| `load`, `store` | supported; an under aligned access goes through an aligned object, byte for byte; volatile refused |
| `load atomic`, `store atomic`, `atomicrmw` (integer updates, pointer exchange), `cmpxchg`, `fence` on 32 and 64 bit integers and pointers | supported, every ordering as sequentially consistent; `nand`, `max`, `min` and the unsigned forms as compare and exchange loops; other widths, floating updates and under aligned accesses refused |
| `alloca` in the entry block, constant size up to 262144 bytes, alignment up to 16 | supported (cleared); others refused |
| `getelementptr`, also as a constant expression; constant `ptrtoint`, `inttoptr`, `bitcast` | supported; other constant expressions refused |
| `br`, `switch` (up to 1024 cases), `ret`, `unreachable`, `phi`, `select`, `freeze` | supported; unreachable blocks omitted |
| `invoke`, `landingpad`, `resume`, funclets, `indirectbr`, `callbr`, `va_arg`, `addrspacecast` | refused |
| Intrinsics: `lifetime.*`, `dbg.*`, `assume`, `donothing`, noalias scope (dropped); `expect*`, `smax smin umax umin abs`, `sqrt` f32/f64, `fmuladd` f32/f64 (not fused), `memcpy`, `memmove` and `memset` with any 32 or 64 bit length (a short constant length is written out or uses the block operation of the intermediate form, every other one is a byte loop; a move runs downwards when the destination lies above the source) | supported; volatile refused |
| `llvm.trap` | the program sends itself the signal of an illegal instruction (status 132 as native) |
| `{s,u}{add,sub,mul}.with.overflow`, `{s,u}{add,sub,shl}.sat`, `ctpop`, `ctlz`, `cttz`, `bitreverse`, `bswap` (16, 32, 64), `fshl`, `fshr`, on integers of 2 to 64 bits | supported, built from ordinary operations (`llvm_ir/intrinsics.vtra`); `{s,u}mul.fix`, `{s,u}div.fix` and their `.sat` forms up to 32 bits (rounded towards minus infinity); wider fixed point and the vector forms refused |
| Every other intrinsic, `llvm.debugtrap` and `llvm.fma` included | refused |
| `byval` arguments | supported: the caller copies the object (up to 262144 bytes) into its frame; a direct call must agree with the definition; `byref`, `preallocated`, `inalloca` refused |
| Parameter and function attributes | closed list of ignorable ones; `strictfp`, `naked`, `returns_twice`, unknown ones refused |
| Metadata, debug records, attribute group bodies | passed over without validation (only the behaviour changing words are looked for in groups) |
| Bitcode | refused; `llvm_ir/provide_module.sh` prints it first |

Limits: input 8 MiB (4 MiB with recovery), 2097152 tokens, 4096 functions, 16384 global symbols, 16 MiB per object, 16384 blocks and 16384 merges per function, type nesting 32.

Known differences from the LLVM set: no distinction between unknown and unsupported intrinsics; no source map from LLVM debug locations; the foreign sections are not written; a refused construct stops at the first one.

## VBF to C (reverse direction)

The container is verified by the compiler's core verifier, every function is brought back to the intermediate form by the compiler's own step (`lw_function`), and each operation is written as C that has the meaning the x86-64 back end gives it: values are 64-bit patterns, traps end with the same status, division, shifts, floating comparisons and conversions go through stated support functions. The unit is for x86-64 Linux (system calls are written inline) and is built with `-ffp-contract=off`.

| Construct | State |
| :--- | :--- |
| Integer, floating, memory, branch, call (direct and through pointers) and system call operations; pool, data image and their relocations; the program entry | emitted |
| Containers without the portable core sections | refused |
| Atomic load, store, add, exchange, compare and exchange of 32 and 64 bits, full barrier, time stamp counter, spin hint | emitted as the compiler built-ins of C, sequentially consistent; checked in one thread only (the emitter refuses thread creation) |
| 128 bit atomics, vector operations, exception handling (which `defer`, drops and routines of the compiler use) | refused (the programs with 128 bit atomics have no core sections) |
| Foreign functions and assembly bodies; system calls that create a process or thread or change state of the C runtime | refused by name |
| Other target languages; structured control flow, names, DCVBF aided forms and the emission tables of engine Part 25 | not started: the output is `goto` code over numbered temporaries |

## Output forms

* **VBF**: portable core sections (a module without a core form is refused).
* **DCVBF**: with `--recipient`, the compiler's recovery records the exact input bytes; `compl --dcv-recover` gave the input back byte for byte. For C reached through a provider this records the LLVM IR, not the C source.
* **Word form** (`--words`): little endian 64-bit words for the function bodies, derived from the verified `FLOW` bytes. **Not emitted:** section heads, type, constant, data, entity and name rows, recovery records, source maps. Aggregate and function type operands are raw row indices (the scheme wants `0x84` words), data entity references are raw row indices. There is no reader of the word form, so it has **not** been checked by decoding it back.

## What was checked

Compiler used: a private copy of the stable build of 2026-12-05 04:27 UTC (it refuses the VF-60 shape), with the sources of `HEAD` as install tree; it compiled the lowering program. The tests are Vetra programs in [`tests/vdk/tools/translational`](../../tests/vdk/tools/translational/) (not committed), run by `.github/workflows/testing.yml` against `$VETRA_ROOT/bin/vtra_lower`; they were run here with the same steps, in the release profile (`.prof` files). The folder `fixtures` holds the samples, the output of the installed providers (clang syntax trees and modules, class files, MIR dumps) and the exit status of the native builds, recorded on this machine: the tests need no foreign toolchain except `clang` for the emitted C, and they do not exercise the provider scripts or compare with a native toolchain anew. The earlier shell runners are replaced.

| Tests | Result | Content |
| :--- | :--- | :--- |
| `c_accepted`, `c_refused` | 14 and 25 checks passed | C samples: status as native, recovery byte for byte; refused sources, damaged and foreign trees |
| `cpp_accepted`, `cpp_refused` | 2 and 11 passed | two C++ samples, eleven refused sources |
| `go_accepted`, `go_refused` | 40 and 23 passed | twenty programs (eight end in a panic): status and first panic line as native `go`, recovery byte for byte; nineteen refused or invalid sources, 1200 damaged sources without a crash. Further small programs, valid and invalid, were compared with `go` in scratch only |
| `llvm_accepted`, `llvm_refused` | 43 and 32 passed | modules at `-O0`, `-Os`, `-O3` from the C samples plus hand written modules (odd widths as values and in memory, `llvm.trap`, aggregate values and their parameters, merges and selections, under aligned accesses, integer intrinsics, fixed point products and quotients, atomics, the last two also compared with `lli`), recovery, refused languages; refused modules. Every recorded sample is lowered. Modules printed by clang from samples of the integer built-ins and of bit fields at three levels were also lowered and matched the native status, in scratch only (not recorded) |
| `java_accepted`, `java_refused` | 6 and 11 passed | three classes against the recorded behaviour of `java`, recovery refused; ten refused classes, 300 damaged class files without a crash |
| `rust_accepted`, `rust_refused` | 12 and 10 passed | six programs (three abort on a failed check), recovery; eight refused dumps, 600 damaged dumps without a crash |
| `emit_samples` | 77 passed | emitted C of the accepted C, C++, Java, Rust and Go samples at `-O0` and `-O2` against the back end; 200 damaged modules without a crash |
| `emit_programs_*` (seven files) | 466 passed, 20 refused by name (printed, not failures; the set of programs is the compiler's and changes) | the same over the compiler's language programs (`tests/vetrac/compl/lang`); `-O2` only below 400 kB of C |

The router library names the Go front end again (it still answered "not lowered" for Go). A copy of it outside any toolchain tree, so that the rules for program sources apply, compiles and its smoke test returns true in the `dev` and `release` profiles, also with `--integer-slash`. The tests are outside the tree of the prelude in the runs above, so they pass under the same rules. The `_from` and `_to` sources are first stage dialect, built only with `--seed-dialect`, to which those rules do not apply: their memory safety has had no such check. VF-60 shape: no function of the router or of the tests returns a reference or slice, no record holds one and no static holds one; the lowered Go copies objects into the caller's and keeps slice and string data in the heap or the constant pool.

**Integer `/`:** the sources of this folder write `//`; every operand pair is non-negative, and the first stage dialect in which the lowering program is built reads `//` between integers as it read `/`. `--integer-slash` could not be run over these files one by one (they are fragments of one program and do not check alone), so the places were found by a text search that skips comments and strings; none is left.

Damaged inputs that were still accepted were not judged for meaning.

**Not checked:** `build_vcf.sh` over `allocation.vcf`; a build with a compiler other than the private copy; programs above a few hundred lines; other versions of clang, `javac` and `rustc`; any machine other than x86-64 Linux; the word form for C++, Java and Rust units.

## Compiler matters

| Matter | State |
| :--- | :--- |
| Data relocations, saturating conversions, truncating remainder, library options | landed and used |
| Pool blob written although nothing names it | fixed in the compiler; the work-around of the front ends is removed |
| Foreign records, external imports, writer of the word form | pending |
| Recovery records for binary inputs (class files) | not offered |

## Resume list

1. Go: shadow frames in place of the stack scan, cuts of arrays (with escape to the heap), pointers, maps, methods, several results, package variables, other packages and the runtime they need; the provider probe and the Go diagnostics band. JavaScript and TypeScript (Vetra reader and runtime model), Python (provider and runtime model), Ruby (reader; no toolchain here): refused by the program today.
2. VBF to source: C only. Open: exception handling, vectors, 128 bit atomics, foreign functions in the C emitter; other targets; structured output; the emission tables of engine Part 25.
3. Rust: structures and tuples across calls, array results and nested arrays, slices and references, enumerations and `match` on them; generics need either substitution or the exporter of the full profile.
4. Java: arrays, objects and fields, virtual calls, exceptions, strings; a collector decision comes first.
5. C and C++: methods, constructors and destructors, base classes, templates (the tree holds instantiations), variadic functions, `new` and `delete`; the rest of the C diagnostics band; source maps; external calls after the compiler writes foreign imports.
6. LLVM IR: widths above 64 bits, the remaining intrinsics (fixed point above 32 bits, `fma`), atomics of other widths, source maps.
7. Word form: section, type, constant, data and entity words; a decoder that rebuilds the byte form and compares.
8. Registry rows and compiler changes: Sections 8 and 9 of the scheme page.
