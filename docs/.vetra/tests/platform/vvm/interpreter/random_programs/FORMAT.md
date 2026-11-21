# tests/platform/vvm/interpreter/random_programs : seeded random programs

Part 1: `RANDOM_VALID` (default 3200) valid terminating programs from `primitive/fuzz/gen_prog.awk` (seed `RANDOM_SEED`*1000003+i, default 7) run natively and on the machine; stdout, stderr and status identical, zero divergences allowed. Part 2: `RANDOM_MUTANTS` (default 1200) mutated corpus programs, mutated generated programs, token soup and random bytes compiled by both compilers; status and diagnostics identical, accepted ones verify. Mutants are never run. `QUICK=1` uses a tenth.
