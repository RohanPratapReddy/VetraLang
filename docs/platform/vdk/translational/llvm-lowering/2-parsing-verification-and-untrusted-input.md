# 2. Parsing, verification and untrusted input

## 2.1 Threat statement

Every input byte is hostile. LLVM's own readers and verifier are written for trusted compiler output: they are treated as **sandboxed filters that may crash, loop or exhaust memory**, not as a security boundary. The boundary is the Vetra reader, the lowering's own checks and finally the VBF verifier ([`vbf/13`](../../../vbf/13-verifier-rules-and-errors.md)) on the written module.

## 2.2 Observed provider behaviour

| Probe (OBSERVED, 21.1.8) | Result |
| :--- | :--- |
| a function whose value does not dominate its use, `opt -passes=verify` | message `Instruction does not dominate all uses!`, exit status 1 |
| bitcode truncated to 100 bytes, `llvm-dis` | error `can't skip to bit ...` |
| typed pointer spelling in text, `llvm-as` | accepted (exit status 0) |
| `shl i32 %x, 40`, `opt -passes=instsimplify` | the verifier accepts it; the optimiser turns it into `poison` |

The verifier checks structure and typing. It does **not** check for undefined behaviour, poison, data races, ABI honesty or termination.

## 2.3 Reader design

The canonical text places attribute groups and metadata **after** the functions that refer to them. The lowering therefore does two streaming passes over the file and retains no module-wide tree (translational-engine Section 23.1).

| Pass | Reads | Keeps |
| :-: | :--- | :--- |
| index | header lines, type definitions, comdats, global definitions, function signature lines, `attributes #n`, `!n =` lines | symbol table (name to byte offset and signature), type table, attribute groups, metadata byte offsets (nodes are parsed on demand) |
| lower | one function body at a time, in file order | nothing from the previous body except the finished VBF function |

A function body is read in two steps inside the pass: collect block labels and result names, then build instructions, because a `phi` or a branch may name a later value or block.

## 2.4 Checks done by the Vetra reader (independent of the provider)

| Id | Check |
| :--- | :--- |
| LLV-V01 | the grammar of the pinned printer; any other token is refused |
| LLV-V02 | every name defined once; every use resolved; no forward reference left open at the end |
| LLV-V03 | SSA: each definition dominates each use (computed on the reader's own CFG); `phi` incoming list matches the predecessor multiset; equal values for repeated predecessors |
| LLV-V04 | operand and result types of every instruction; aggregate indices in range; call arguments against the call site function type |
| LLV-V05 | every block ends in one terminator; the entry block has no predecessor; pads are reached only by unwind edges |
| LLV-V06 | atomic instructions: legal ordering for the instruction, size a power of two from 8 to 128 bits, alignment at least the size |
| LLV-V07 | the data layout string parses completely and matches the pinned layout of the triple (chapter 3) |
| LLV-V08 | constant initializers have exactly the size of the global |
| LLV-V09 | `immarg` operands of intrinsics are immediates in their documented ranges |
| LLV-V10 | intrinsic declarations match the pinned signature of their name; a name starting with `llvm.` that is unknown is refused |

## 2.5 Limits

All limits are checked before allocation. Values are proposals (LLV-P06).

| Quantity | Limit |
| :--- | :--- |
| input file | 256 MiB |
| canonical text | 1 GiB |
| provider time and memory | 60 s and 2 GiB each (PGX-8 defaults) |
| name length | 64 KiB |
| type nesting depth, constant expression depth, metadata walk depth | 256 (all walks use an explicit stack, none recurses on input) |
| integer width | 16384 bits (VBF limit); wider is refused |
| array element count, global size | `2^32 - 1` elements, 1 GiB per global |
| parameters per function, struct fields | 65535 |
| instructions per function, blocks per function | `2^22`, `2^20` |
| `switch` cases, `phi` incoming entries | `2^20` |
| entities per module | `2^22` ([`vbf/4`](../../../vbf/4-pools-types-and-symbol-tables.md)) |
| legalisation growth (vector scalarisation, funclet cloning, atomic loops) | 16 times the input instruction count of the function |

The foreign block text limit of PGX-8 (4 MiB, [`dcvbf/24`](../../../dcvbf/24-foreign-recovery-records.md)) is smaller than many IR modules; it applies to recovery text, not to translation (chapter 14 Section 14.7).

## 2.6 Hostile constructs

| Attack | Defence |
| :--- | :--- |
| names that look like paths or options (`@"../x"`, `-load=`) | names are data; they never reach a command line or the file system |
| `source_filename`, `DIFile`, module identifier pointing at host files | never opened. A source file is read only if the request lists it |
| embedded `module asm`, `!llvm.linker.options`, `!llvm.dependent-libraries` | refused (module asm) or ignored with a diagnostic (linker directives never load anything) |
| exponential constant or metadata graphs | graphs are processed with a visited set; sizes are bounded after expansion |
| bidirectional or confusable characters in names and strings | kept as bytes in recovery data; diagnostics escape them |
| bare metal bypass or sync tags inside strings or comments of the IR | IR text is not Vetra source; tags are never honoured ([`../../22-bare-metal-bypass-compilation.md`](../../22-bare-metal-bypass-compilation.md), [`../../23-sync-region-compilation.md`](../../23-sync-region-compilation.md)) |
| `target-features`, `target-cpu` strings used to smuggle options | parsed against a closed list; never forwarded |
| a module claiming attributes it does not satisfy (`memory(none)`, `nounwind`, `noalias`) | no safety property of the output depends on an input attribute: attributes may only remove behaviour where a VBF check re-establishes it |

## 2.7 Trust level of the result

Translated IR is foreign code. It runs in the foreign domain with the isolation class and capabilities of its block (PGX-9). LLVM IR can forge pointers (`inttoptr`) and index freely, so a translated module is an `$unsafe` domain as a whole; safe Vetra callers see only boundary types. Until per allocation provenance exists in the machine, the protection level reported is "arena bounds only", as in the C and C++ set.
