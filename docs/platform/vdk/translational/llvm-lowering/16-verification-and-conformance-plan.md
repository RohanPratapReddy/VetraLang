# 16. Verification and conformance plan

Nothing below exists. It is the plan that precedes any support claim.

## 16.1 Layers

| Layer | Method |
| :--- | :--- |
| input | provider verifier, then the `LLV-V` checks of chapter 2 |
| lowering invariants | after each function: no poison trap introduced (static audit: no `.ovf`, `.trap`, trapping float conversion, `bounds` or `assume.range` unless a rule of chapter 6 names it), parameter canonical form |
| output | the VBF verifier on the byte form; word form to byte form and back is the identity |
| layout | for every struct: offsets computed by the lowering compared with a program compiled by the pinned `clang` that prints `offsetof` values |
| behaviour | differential execution |
| ABI | two way calls between clang compiled objects and translated functions, per signature shape and target |
| recovery | recover, re-lower with the pinned tools, compare function semantic hashes |
| determinism | double build, byte comparison; also with shuffled use list order in the input |

## 16.2 Differential execution

| Oracle | Use |
| :--- | :--- |
| pinned `clang` native build of the same IR | main oracle on x86-64 Linux |
| `lli` (interpreter mode) | second oracle for small modules |
| translated path | VBF text listing to native code through the `.vetra` lowering component (its `INTERFACES.md` lists x86-64, AArch64 and RISC-V Linux with differing coverage; not re-checked for this set), later the VVM |

**Comparison is a refinement check, not equality.** Programs whose output can depend on `undef`, `poison` or undefined behaviour may legitimately differ. Test inputs are therefore (a) generated without them, or (b) filtered by running the source under the producer's sanitizers, or (c) checked against the set of allowed results. A translation validator for IR refinement would automate (c); none is installed and none is assumed.

Targets other than x86-64 can be checked only by static means on the development host; their results say "not executed".

## 16.3 Conformance groups

| Group | Content | Expected |
| :--- | :--- | :--- |
| `llvm_inputs` | each input form, wrapper, archive, version boundaries, text with typed pointers | accept or the named error |
| `llvm_hostile` | truncations at every block boundary, bit flips, deep nesting, huge counts, cyclic metadata | error, never a crash of the engine, limits respected |
| `llvm_types` | every type of chapter 3, layout probes | match |
| `llvm_constants_linkage` | initializers, relocations, each linkage and comdat kind, aliases, ctor priority | match |
| `llvm_instructions` | one positive test per accepted instruction and flag, one negative per refused row | match |
| `llvm_poison` | the speculation example of chapter 6, each flag with a violating input on a path whose result is unused | no trap |
| `llvm_ssa` | `phi` swap and lost copy patterns, irreducible flow, unreachable blocks, `switch` duplicates, canonical order | verifier passes, results match |
| `llvm_atomics` | every ordering, failure order join, every `atomicrmw` loop under threads, litmus tests | match, no forbidden outcome |
| `llvm_calls_abi` | chapter 8 rows per target | two way calls match |
| `llvm_eh` | cleanup, nested catch, filter, rethrow, funclets, a pad shared by several invokes with `phi` | order of cleanups and catches matches |
| `llvm_coroutines` | split and pre-split inputs, refused styles | match |
| `llvm_intrinsics` | per D, X and R row: boundary values (zero, minimum, NaN, signed zero) against the oracle; per F row: refusal | match |
| `llvm_vectors` | legalised shapes, bit packed `i1` vectors, memory images byte for byte | match |
| `llvm_debug` | line tables against the producer's, recovery round trip | match |
| `llvm_refusals` | assembly, target intrinsics, address spaces, GPU triples, MIR | the named error, no output |
| `llvm_determinism` | double build | identical bytes |

The minimum of translational-engine Section 27.1 (twelve programs including a boundary marshal round trip, a presence failure, a forbidden construct, a determinism run, a recovery recompile) is a subset of these groups.

## 16.4 Corpus and fuzzing

A corpus of small C and C++ programs compiled at `-O0`, `-O1`, `-O2` with vectorisation both on and off gives realistic IR; random IR generators supplement it for the verifier boundary. Acceptance rate per construct is reported honestly; a corpus pass rate is never presented as coverage of LLVM.

## 16.5 Order of work

| Step | Content | Gate |
| :-: | :--- | :--- |
| 1 | reader and own checks for integer, memory, call, branch subset | `llvm_inputs`, `llvm_hostile` |
| 2 | types, layout, globals | layout probes |
| 3 | SSA conversion and scalar instructions | `llvm_instructions`, `llvm_poison`, `llvm_ssa` |
| 4 | atomics, calls and ABI | `llvm_atomics`, `llvm_calls_abi` |
| 5 | intrinsics D and X, vectors | `llvm_intrinsics`, `llvm_vectors` |
| 6 | exceptions, coroutines | `llvm_eh`, `llvm_coroutines` |
| 7 | debug, recovery, LTO | `llvm_debug`, `llvm_determinism` |
| 8 | L3, GPU second phase | owner decision |
