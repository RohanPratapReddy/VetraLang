# backends: back end target layer

Implements docs/platform/vvm/30 (target matrix, capability descriptor, lowering tables, containers, fallback). Import a module as `$import: $be::<module>;` with `--root be=<this folder> --root bt=<vetra>/platform/vdk/lib`.

| Module | Content |
| :-- | :-- |
| targets | `ids` (every id, magic and error number: one file to renumber), `emit` (byte buffer), `registry` (29 rows), `caps` (128 byte descriptor) |
| select | VBF opcode subset, selection rows per family, vector widths, tile shapes |
| x86_64 | encoder, System V and Windows x64 conventions, scalar lowering, Linux in-process executor (mmap, mprotect, call) |
| aarch64 | encoder, AAPCS64 variants, scalar lowering (not executed) |
| apple_silicon | unified memory descriptors, AMX words, MSL and ANE texts |
| gpu | PTX, GCN / RDNA / CDNA text, HLO text, Neuron descriptor |
| formats | ELF64, PE32+, Mach-O, Apple universal, `vfat`, `vdev` |
| fallback | device order of fallback, CPU SIMD rules, lowered body key, loader capability check |

The step rows of the pipeline live in `../compilation/backend_steps.vtra`. Tests: `tests/platform/vdk/backends` (run.sh).
