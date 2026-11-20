# backends: status and gaps

| Area | Status | Notes |
| :-- | :-- | :-- |
| ids, magic numbers, error codes | PENDING owner | all in `targets/ids.vtra`; E9980..E9982 are extension rows of this layer |
| x86_64 | subset, executed on Linux x86-64 | scalar integer and f64 (add sub mul div rem shifts compare select fma sqrt neg, branches); minimum / -1 overflow trap, vector forms, calls, memory ops, a full instruction table (the seed encoder tables are not reused yet) |
| aarch64, apple_silicon | subset, golden words only | same subset; encoder bytes match clang; SVE, SME, atomics beyond ldaddal and casal not lowered |
| gpu | text goldens | PTX is reviewed by eye only (no ptxas here); AMD text assembles with clang amdgcn; SASS falls back to PTX (E9926); intel, hexagon, riscv rows have no emitter |
| formats | header bytes verified by an independent oracle, readelf, objdump | no symbol tables, relocations or code signature; metallib, cubin, NEFF, TPU-Bin come from vendor toolchains |
| vdev seal | layout only | the signature slot is written zero; sealing and verification belong to the seal module |
| fallback | rules | no scheduler wiring |
Rigorous tests still to write: every opcode pair against the oracle, fuzzed program records, device runs on real accelerators, per-OS execution of Windows, BSD and macOS images.
