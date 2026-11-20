# tests/platform/vvm/interpreter/differential : the machine against the primitive compiler

`sh tests/platform/vvm/interpreter/run.sh differential` (`QUICK=1`: every fifth program of each corpus; `DIFF_ONLY="end_to_end disasm codegen arith selfhost parity"` selects sections; `DIFF_VM_TIMEOUT`, `DIFF_NATIVE_TIMEOUT` seconds).

Run corpora (the oracle is the program compiled by the primitive compiler and run natively): `primitive/end_to_end` (with `.args`, `.in`, `.dat` honoured), `primitive/disasm`, `primitive/codegen`, the generated `primitive/arith` programs (here also compared with the awk oracle `.exp`), and the `primitive/selfhost` workloads on every input. Each program runs natively as `./prog` and on the machine as `vmtool exec --argv0 ./prog src`, each in its own fresh directory; stdout, stderr, the exit status and the files left in the directory must be identical.

Compile parity: every `.vtra` of `primitive/diag`, `primitive/parse` and `primitive/lex` (with `.flags`) is compiled by both compilers in the directory of the source; exit status and standard error must be identical (tag, line, message) and accepted programs must verify.

`skip.txt` lists the only programs that are not compared (`corpus/name reason`): 22 snippets of `primitive/codegen` whose result is a host address or a crash, because `main` uses the unspecified values of its extra argument registers. Everything else must match; a native timeout is a failure. `random_programs` (generated programs, mutants) uses the same comparison. `perf.sh` prints the speed table (not a test).
