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
| Go | not started | needs a Vetra reader and checker |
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
| References, pointers, structures, enumerations, arrays, drops, unwinding, formatting, every other library item | refused |

## LLVM IR coverage

| Construct | State |
| :--- | :--- |
| Module: `source_filename`, x86-64 Linux triple, the one data layout string | supported; any other target or layout refused |
| Integer types `i1 i8 i16 i32 i64`, `float`, `double`, `ptr` (address space 0) | supported |
| Other integer widths, other floating formats, vectors, other address spaces | refused |
| Arrays, structures, packed structures, named types | supported in memory and address computation; refused as first class values (`extractvalue`, `insertvalue`, aggregate results and parameters) |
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
| `load`, `store`, naturally aligned | supported; under-aligned, volatile, atomic refused |
| `alloca` in the entry block, constant size up to 262144 bytes, alignment up to 16 | supported (cleared); others refused |
| `getelementptr`, also as a constant expression; constant `ptrtoint`, `inttoptr`, `bitcast` | supported; other constant expressions refused |
| `br`, `switch` (up to 1024 cases), `ret`, `unreachable`, `phi`, `select`, `freeze` | supported; unreachable blocks omitted |
| `invoke`, `landingpad`, `resume`, funclets, `indirectbr`, `callbr`, `va_arg`, `cmpxchg`, `atomicrmw`, `fence`, `addrspacecast` | refused |
| Intrinsics: `lifetime.*`, `dbg.*`, `assume`, `donothing`, noalias scope (dropped); `expect*`, `smax smin umax umin abs`, `sqrt` f32/f64, `fmuladd` f32/f64 (not fused), `memcpy` and `memmove` with constant length, `memset` with constant length (non zero byte up to 256) | supported |
| Every other intrinsic, `llvm.trap` and `llvm.fma` included | refused |
| Parameter and function attributes | closed list of ignorable ones; `byval` and relatives, `strictfp`, `naked`, `returns_twice`, unknown ones refused |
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
| Atomics, vector operations, exception handling (which `defer`, drops and routines of the compiler use) | refused by name |
| Foreign functions and assembly bodies; system calls that create a process or thread or change state of the C runtime | refused by name |
| Other target languages; structured control flow, names, DCVBF aided forms and the emission tables of engine Part 25 | not started: the output is `goto` code over numbered temporaries |

## Output forms

* **VBF**: portable core sections (a module without a core form is refused).
* **DCVBF**: with `--recipient`, the compiler's recovery records the exact input bytes; `compl --dcv-recover` gave the input back byte for byte. For C reached through a provider this records the LLVM IR, not the C source.
* **Word form** (`--words`): little endian 64-bit words for the function bodies, derived from the verified `FLOW` bytes. **Not emitted:** section heads, type, constant, data, entity and name rows, recovery records, source maps. Aggregate and function type operands are raw row indices (the scheme wants `0x84` words), data entity references are raw row indices. There is no reader of the word form, so it has **not** been checked by decoding it back.

## What was checked

Compiler used: a private copy of the stable build, which compiled the compiler sources of `HEAD` and then the lowering program. Every accepted sample is lowered, the container verified (canonical), run through the compiler's back end, and its exit status compared with the native build by the installed toolchain. Tests are untracked, under `tests/vetrac/translational`.

| Script | Result | Content |
| :--- | :--- | :--- |
| `run_c_tests.sh` | 39 passed | C differential against clang, recovery, refused sources, damaged and foreign trees |
| `run_cpp_tests.sh` | 13 passed | two C++ samples against clang++, eleven refused sources |
| `run_lowering_tests.sh` | 49 passed, 6 refused by name | LLVM IR at `-O0`, `-Os`, `-O3` from the C samples plus one hand written module, refused modules, refused languages. The six: odd integer widths (`jumps` at `-Os`, `-O3`), `memcpy` of variable length (`memory_builtins`, three levels), `byval` (`structure_values` at `-O0`) |
| `run_java_tests.sh` | 17 passed | three classes against the installed `java`, recovery refused, ten refused sources, 300 damaged class files without a crash |
| `run_rust_tests.sh` | 17 passed | four programs against the native build (two of them abort on a failed check), recovery byte for byte, eight refused sources, 300 damaged dumps without a crash |
| `run_emit_tests.sh` | 390 passed, 17 refused by name | the emitted C of every accepted C, C++, Java and Rust sample and of the compiler's language programs (`tests/vetrac/compl/lang`), built with clang at `-O0` and, below 400 kB of C, at `-O2`, against the back end on the same module (status and standard output); 200 damaged modules without a crash. Refused: exception handling (12), atomics (2), containers without core sections (2), foreign code (1) |

The router library was compiled with the same compiler and its smoke test returned true.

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

1. Go (Vetra reader and checker), JavaScript and TypeScript (Vetra reader and runtime model), Python (provider and runtime model), Ruby (reader; no toolchain here): all refused by the program today.
2. VBF to source: C only. Open: atomics, exception handling, vectors, foreign functions in the C emitter; other targets; structured output; the emission tables of engine Part 25.
3. Rust: structures and tuples across calls, arrays with bounds checks, references, enumerations and `match` on them; generics need either substitution or the exporter of the full profile.
4. Java: arrays, objects and fields, virtual calls, exceptions, strings; a collector decision comes first.
5. C and C++: methods, constructors and destructors, base classes, templates (the tree holds instantiations), variadic functions, `new` and `delete`; the rest of the C diagnostics band; source maps; external calls after the compiler writes foreign imports.
6. LLVM IR: `byval`, other integer widths, variable length memory intrinsics, `llvm.trap`, aggregate values, atomics, source maps.
7. Word form: section, type, constant, data and entity words; a decoder that rebuilds the byte form and compares.
8. Registry rows and compiler changes: Sections 8 and 9 of the scheme page.
