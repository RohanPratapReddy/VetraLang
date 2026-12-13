# VBF and DCVBF: the forms that exist (2026-12-13)

Written from the code of `vetra/vdk/tools/vetrac` and from what was run in the pass of 2026-12-13. The design pages (`docs/platform/vbf`, `docs/platform/dcvbf`) still call parts of this "design"; this page says what the code does. It replaces the old "Translation lowering audit" of 2026-12-03.

## The container

| Fact | Where |
| :--- | :--- |
| header of 96 bytes, major version 2, file size field, at most 64 sections, section kinds strictly ascending, kinds up to 65535, reserved field zero | `compl/bytecode/compiler.vtra` `vbf_check` |
| header flags: bits above 7 are refused; the stream form (bit 2) is refused by the checker | same |
| required features: `FEAT_SPEC`, `FEAT_DCV`, `FEAT_ATOMIC`, `FEAT_EH`, `FEAT_VECTOR`; any other bit is refused | same |
| sections 1 (META) and 21 (VIRB) are required by pbc; 6 (ENTY) holds the entities | `pbc/compile/reader/container.vtra` |
| sections 22 ASMB, 23 SYMB, 24 TARG carry assembly text, symbol attributes and the target; META may state a pointer width of 8, 16, 32 or 64 | `docs/cli/vbf-native-sections.md` |

## Two producers, two forms of VIRB

| Producer | Writes | Read by |
| :--- | :--- | :--- |
| `compl` (`--emit-vbf FILE`, or the container that `compile_native.sh` passes to pbc) | functions as flow of typed values with an entity table (section 6) | `pbc` (`bin/pbc`) |
| `mvc` (`mvc build`, now its only output) | functions as slots: parameters, a region of local variables, one slot for each temporary of mvc's own intermediate form; plus ASMB, SYMB, TARG | `vtra_lower` only |

**`pbc` refuses an mvc container.** `chain2/pbc` on an mvc container answered `E11302 construct not supported by this target (this VIR operation)` (checked 2026-12-13 with a program that returns 7). `vtra_lower build` and `emit-asm` read it and make the program. The two forms are not yet one form: [vbf-v3-unified-container.md](../../.dmp/.vbf/vbf-v3-unified-container.md) is the draft that would join them and is not built.

What mvc's container cannot carry is refused by name (`mvc/output/container.vtra`). What it does not carry and does not refuse: the development options `--exercised`, `--budget-*` and `--null-below` ([not-done.md](not-done.md)).

## DCVBF

- `compl --emit-dcvbf` sets the feature bit `FEAT_DCV` and writes the recovery sections with the container (`compl/bytecode/dcvbf.vtra`, 42,575 lines in all of `compl/bytecode`). `mvc build --emit-dcvbf` sets `CF_RECOVERY`, which `vbfw_container` takes as its recovery flag.
- Tools in `compl`: `--dcv-strip`, `--dcv-verify`, `--dcv-rewrap`, `--dcv-approve`, `--vc-issue`, `--vc-verify`, `--crypto`. `pbc` has `--dcv-recover`, `--dcv-verify` and `--dcv-inspect`.
- Not run in this pass: any of the above. The older statement that the writer is "design only" (`docs/platform/dcvbf/19`) is stale in the other direction too: the code exists, and no test of it was run on 2026-12-13.

## Lowering of other languages

`vetra/vdk/tools/vetrac/translational` lowers other languages into VBF and DCVBF; `pbc/compile/language/{c,java,llvm_ir,rust}` go the other way. Coverage figures of the 2026-12-03 audit are not repeated here because they were not recounted; the design is in `docs/platform/vdk/translational`. `vtra_lower` is built from the compl sources, mvc's sources and the translational modules (`translational/_from/build_lowering.sh`).

## Open

- one container form for compl and mvc, or an explicit converter
- the development options in the container
- a run of the DCVBF round trip (`emit`, `strip`, `verify`, `recover`) on the current tree
