# 12. Metadata, debug information, source maps and machine IR

## 12.1 Principle

LLVM allows most metadata to be dropped without changing a program's meaning. The exceptions are the kinds that **add** undefined behaviour (always safe to drop, chapter 6) and a few facts that request behaviour (instrumentation, hardening, section placement). Unknown metadata attached to an instruction is dropped and counted in a diagnostic; unknown **specialised** node classes make the reader refuse (chapter 1).

## 12.2 Fixed attachment kinds (42, numbered 0 to 41, in the pinned release)

| Kinds | Treatment |
| :--- | :--- |
| `dbg`, `DIAssignID` | debug information (12.4) |
| `tbaa`, `tbaa.struct`, `alias.scope`, `noalias`, `llvm.access.group`, `invariant.load`, `invariant.group`, `noalias.addrspace`, `llvm.mem.parallel_loop_access` | dropped (chapter 7) |
| `range`, `nonnull`, `align`, `dereferenceable`, `dereferenceable_or_null`, `noundef` | chapter 6 Section 6.7 |
| `fpmath` | dropped (permits less precision; exact results are allowed) |
| `prof`, `unpredictable`, `irr_loop`, `section_prefix`, `memprof`, `callsite`, `make.implicit` | profile hints: dropped, or `PROF` where that section is defined |
| `llvm.loop` | dropped; `mustprogress` does not license removing a loop in the output |
| `nontemporal` | memory byte bit 5 |
| `nosanitize`, `annotation`, `mmra`, `coro.outside.frame`, `llvm.preserve.access.index` | dropped (the last: R if a relocation actually depends on it, as in BPF, a refused target) |
| `type`, `vcall_visibility`, `callees`, `callback` | dropped; they serve optimisations we do not run. `llvm.type.test` calls are refused (chapter 10) |
| `kcfi_type`, `func_sanitize`, `pcsections` | instrumentation or CFI requests: hardening policy of chapter 8 |
| `associated`, `exclude` | link time: honoured when building the closed set |
| `absolute_symbol` | R: a symbol whose address is a number |

## 12.3 Module flags and named metadata

Module flags carry a merge behaviour (`Error`, `Warning`, `Require`, `Override`, `Append`, `AppendUnique`, `Max`, `Min`), applied at translation-link exactly as written.

| Flag | Treatment |
| :--- | :--- |
| `wchar_size`, `PIC Level`, `PIE Level`, `uwtable`, `frame-pointer`, `Debug Info Version`, `Dwarf Version`, `CodeView` | checked for consistency, then dropped or used for debug rows |
| `branch-target-enforcement`, `sign-return-address*`, `cf-protection-*`, `kcfi`, `cfguard` | hardening policy: warn or refuse |
| `CFI Canonical Jump Tables`, `EnableSplitLTOUnit`, `ThinLTO`, `Virtual Function Elim` | dropped |
| `Objective-C *`, `Swift *` | consistent with the refusal of those runtimes |
| `override-stack-alignment`, `SemanticInterposition` | R |
| unknown flag with behaviour `Error` or `Require` | R |
| `llvm.dbg.cu` | debug units |
| `llvm.ident`, `llvm.commandline` | recovery text |
| `llvm.linker.options`, `llvm.dependent-libraries` | ignored with a diagnostic |
| other named metadata | dropped |

## 12.4 Debug information

OBSERVED with `-g -O1`: the pinned printer emits debug **records** (`#dbg_value(i32 %0, !15, !DIExpression(), !17)`), not `llvm.dbg.*` calls, and a `!DILocation(line: 0, ...)` appears for compiler generated positions.

| LLVM | Output |
| :--- | :--- |
| `!DILocation` on an instruction | `DBGL` row (block, instruction, file delta, line delta, column). Line 0 inherits the previous row of the block; an inlined location records the innermost position and the chain goes to recovery text |
| `!DIFile` | `SRCH` row only if the request supplies the file, whose SHA-256 is then computed. A `DIFile` checksum or embedded `source:` text is untrusted data. Without the file the **canonical IR text** is the source file of the map |
| `!DISubprogram` | `RFNM` name and linkage name; start line |
| `!DICompileUnit` | language and producer text to recovery |
| types (`!DIBasicType`, `!DIDerivedType`, `!DICompositeType`) | `RFRC` original type text; not converted to VBF types |
| variables (`#dbg_declare`, `#dbg_value`, `#dbg_assign`, `#dbg_label`), `!DIExpression` | **gap LLV-G05**: the `DBGS` section layout is pending (C and C++ limit CCL-L13). Records are kept as text only; a debugger sees lines and functions, not variables |
| old `llvm.dbg.*` intrinsic calls | upgraded by the provider |
| CodeView specific flags | as DWARF; the back end derives the format |

A lowering expansion (loop, clone, split edge) inherits the location of the instruction it expands. Every instruction that can trap, call or unwind has a row when debug information exists.

## 12.5 What is lost

Names of local values, comments, use list order, metadata numbering, attribute group numbering, `preds` comments and variable locations are not recoverable from the core. Chapter 14 states what recovery keeps.

## 12.6 Machine IR

OBSERVED (`llc -stop-after=finalize-isel` on the loop of chapter 17): the `.mir` function body holds target opcodes (`TEST32rr`, `JCC_1`), physical registers (`$rdi`, `$esi`, `$eflags`), register classes (`gr32`, `gr64_nosp`) and machine `PHI`s.

| Input | St | Reason |
| :--- | :-: | :--- |
| MIR after instruction selection | R at L1 | instructions are target specific, flags and physical registers carry meaning, memory operands only partly describe accesses; VBF is target erased and has no target operations |
| generic MIR (`G_ADD`, ... before legalisation) | R | closer to IR, but loses IR types of pointers and aggregates, is unstable between releases, and offers nothing the IR it came from does not |
| MIR with an embedded IR module | translate the **IR** part only if the request says so; the machine part is ignored and the diagnostic says that machine level changes are lost |
| MIR passes of a custom back end that change meaning | only L3: compile with the pinned tool to an object and seal it |

No plan exists to lift machine IR to VBF; binary lifting is a different problem with its own proof obligations.
