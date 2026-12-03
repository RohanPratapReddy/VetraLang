# Translation lowering audit, 2026-12-03

Lowering of the languages designed under [`docs/platform/vdk/translational`](../platform/vdk/translational/) into VBF and DCVBF. Code: [`vetra/vdk/tools/vetrac/translational`](../../vetra/vdk/tools/vetrac/translational/). Shared word, id and error allocation (all pending): [`shared-lowering-scheme.md`](../platform/vdk/translational/shared-lowering-scheme.md).

## What runs

| Part | State |
| :--- | :--- |
| `_from/base` | bounded reader (size limit, UTF-8, no NUL), diagnostics with line and column, bridge to the compiler's writer, recovery and core verifier, word form of function bodies |
| `_from/llvm_ir` | LLVM IR text front end, subset below |
| `_from/c_tree` | C front end over the JSON syntax tree of clang, subset below |
| `_from/command` | the program `vtra_lower <language> <input> -o <out.vbf> [--words <file>] [--recipient <hex>] [--tree <tree.json>]` (`--tree` for C) |
| `core.vtra`, `vpi.vtra` | fail closed router library: it never reports success; the earlier imitation (success for any non empty input, one word, its own language numbering) is removed |
| `_to` (VBF to source) | not started |

Build: `translational/_from/build_lowering.sh <output> [compiler]`. The program is the compiler sources, with the compiler's entry function renamed in a scratch copy, followed by the `_from` modules. Nothing under `compl` was edited. The front end writes no container byte itself: it builds the compiler's intermediate form and calls `vir_verify`, `vbf_add_function`, `vbf_finish` and `core_verify` (safe and canonical). An output is written only after both verifier levels pass.

## Languages

| Language | State | Note |
| :--- | :--- | :--- |
| LLVM IR | **lowered (subset)** | textual, x86-64 Linux |
| C | **lowered (subset)** | source plus the JSON tree of the installed clang (`c_tree/provide_tree.sh`), x86-64 Linux, one translation unit |
| C++ | not started | refused the same way |
| Rust | not started | design input: MIR |
| Java | not started | design input: class files |
| Go | not started | needs a Vetra reader and checker |
| JavaScript, TypeScript | not started | need a Vetra reader and a runtime model |
| Python | not started | needs the provider and a runtime model |
| Ruby | not started | needs a Vetra reader and a runtime model; no ruby toolchain was seen on this machine |

## C coverage

The input is the C source and the syntax tree that `c_tree/provide_tree.sh` makes from it. The tree carries every implicit conversion; types are read from their spellings and laid out for x86-64 Linux. A function name must stand in the source at the offset the tree gives. The front end cannot prove that the rest of a tree belongs to the source: the tree must come from the provider.

| Construct | State |
| :--- | :--- |
| `void`, `_Bool`, character, `short`, `int`, `long`, `long long` (signed and unsigned), `float`, `double`, object pointers, pointers to arrays, constant arrays | supported |
| Structures and unions, nested, unnamed member types, type names, whole structure assignment | supported; bit fields, packed or aligned declarations refused |
| Enumeration constants | supported; objects of an enumeration type refused |
| File scope and static variables with constant initialisers (integers, floating literals, null, lists, string arrays) | supported; addresses and computed floating values in static initialisers refused |
| Locals with initialisers and initialiser lists (objects without one start cleared) | supported; variable length arrays, compound literals refused |
| Arithmetic, bit, shift, comparison, logical, conditional, comma operators; assignment and compound assignment; increment and decrement; pointer arithmetic and difference; subscripts, member access, address and dereference; casts; `sizeof` | supported; floating to integer saturates |
| String literals (narrow) | supported; wide and Unicode literals refused |
| `if`, `while`, `do`, `for`, `break`, `continue`, `return`, `switch` with labels directly in its block (fall through included) | supported; labels nested deeper, case ranges, `goto`, labels, inline assembly refused |
| Functions defined in the source, direct calls, recursion; scalar parameters and results | supported; structure parameters and results, variadic definitions, function pointers, indirect calls refused |
| Calls of anything the unit does not define (the C library and compiler builtins included) | refused |
| Functions defined by macros or in headers | refused |
| `volatile`, `_Atomic`, `long double`, `__int128`, vector types, thread local storage | refused |
| Preprocessor | runs inside the provider; nothing of it is seen here |

Limits: source 4 MiB, tree 32 MiB, 2097152 tree nodes, tree nesting 512, 16 MiB per object, 262144 bytes per local object.

The design set asks for more than this: its own diagnostics band, source maps, relocations, foreign records and C++ are not there.

## LLVM IR coverage

| Construct | State |
| :--- | :--- |
| Module: `source_filename`, x86-64 Linux triple, the one data layout string | supported; any other target or layout refused |
| Integer types `i1 i8 i16 i32 i64`, `float`, `double`, `ptr` (address space 0) | supported |
| Other integer widths, other floating formats, vectors, other address spaces | refused |
| Arrays, structures, packed structures, named types | supported in memory and address computation; refused as first class values (`extractvalue`, `insertvalue`, aggregate results and parameters) |
| Global variables with integer, floating, `null`, byte string, array, structure, zero initialisers; alignment up to 16 | supported |
| Addresses in initialisers, thread local, comdat, alias, ifunc, sections, `llvm.global_ctors` | refused |
| Function definitions up to 24 parameters; direct calls inside the module; recursion | supported |
| Calls of functions the module does not define; indirect calls; variadic functions; operand bundles; inline and module assembly; function addresses as values | refused |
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
| Intrinsics: `lifetime.*`, `dbg.*`, `assume`, `donothing`, noalias scope (dropped); `expect*`, `smax smin umax umin abs`, `sqrt` f32/f64, `fmuladd` f32/f64 (not fused), `memcpy` with constant length, `memset` with constant length (non zero byte up to 256) | supported |
| Every other intrinsic, `llvm.trap` and `llvm.fma` and `memmove` included | refused |
| Parameter and function attributes | closed list of ignorable ones; `byval` and relatives, `strictfp`, `naked`, `returns_twice`, unknown ones refused |
| Metadata, debug records, attribute group bodies | passed over without validation (only the behaviour changing words are looked for in groups) |
| Bitcode | refused; `llvm_ir/provide_module.sh` prints it first |

Limits: input 8 MiB (4 MiB with recovery), 2097152 tokens, 4096 functions, 16384 global symbols, 16 MiB per object, 16384 blocks and 16384 merges per function, type nesting 32.

Known differences from the LLVM set: no distinction between unknown and unsupported intrinsics; no source map from LLVM debug locations; the foreign sections are not written; a refused construct stops at the first one.

## Output forms

* **VBF**: portable core sections (a module without a core form is refused).
* **DCVBF**: with `--recipient`, the compiler's recovery records the exact input bytes; `compl --dcv-recover` gave the input back byte for byte. For C reached through a provider this records the LLVM IR, not the C source.
* **Word form** (`--words`): little endian 64-bit words for the function bodies, derived from the verified `FLOW` bytes. **Not emitted:** section heads, type, constant, data, entity and name rows, recovery records, source maps. Aggregate and function type operands are raw row indices (the scheme wants `0x84` words), data entity references are raw row indices. There is no reader of the word form, so it has **not** been checked by decoding it back.

## What was checked

Compiler used: a private copy of the stable build, which compiled the compiler sources of `HEAD` and then the lowering program (about 30 s, 75 MB resident). Tests (untracked): `tests/vetrac/translational/run_lowering_tests.sh`, 43 checks passed, and `run_c_tests.sh`, 28 checks passed.

C: two samples lowered from source, container verified (canonical), run, exit status equal to native clang; recovery gave the C source back byte for byte; 19 refused sources and 5 foreign, cut, over nested, missing or non-tree inputs. 400 damaged trees: no crash after two missing member crashes found this way were fixed; accepted damaged trees were not judged for meaning.

LLVM IR:

* two C samples compiled by the installed clang 21 at `-O0`, `-Os`, `-O3`, and one hand written module: container verified (canonical), run through the compiler's back end, exit status equal to the native clang build;
* DCVBF round trip byte identical (`--raw-key`, no certificate chain was exercised);
* 23 refused inputs with the expected cause and no output file; eight other languages refused;
* separately, 450 truncated, line deleted and line swapped modules: no crash; every refusal left no output; the accepted ones that `llvm-as` rejects differed only in metadata or attribute group lines.

The router library was compiled with the same compiler and its smoke test returned true.

**Not checked:** `build_vcf.sh` over `allocation.vcf`; a build with a compiler other than the private copy; programs above a few hundred lines; the front end on LLVM versions other than 21; any machine other than x86-64 Linux.

## Resume list

1. C front end: enumeration objects, function pointers and indirect calls, structure parameters and results, relocated static data, `goto`, nested case labels, `memcpy`, `memset` and other builtins, external calls; diagnostics of the C band (`E1-1040..1059`); source maps; then C++.
2. Word form: section, type, constant, data and entity words; a decoder that rebuilds the byte form and compares.
3. LLVM IR: `memmove`, `llvm.trap`, aggregate values and results, indirect calls and function addresses (`CALLI`, `FNADDR`), atomics, `extractvalue`/`insertvalue`, more constant expressions, source maps from debug locations, split of the intrinsic refusals.
4. External calls, after the compiler writes foreign imports.
5. Java (class files) as the next language with a complete binary input; then Rust MIR, Go, Python, JavaScript and TypeScript, Ruby.
6. `_to` (VBF to source).
7. Registry rows and compiler changes: Sections 8 and 9 of the scheme page.
