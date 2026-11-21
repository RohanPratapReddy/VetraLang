# tests/platform/vvm/interpreter/bytecode_compiler : the compiler on its own

* `constructs/NAME.vtra` with `NAME.dis`: the listing of `vmtool dis` (reviewed against the register layout in `platform/vvm/interpreter/spec/bytecode_compiler.md`), verification, byte-identical output across directory, umask and environment.
* `probes.tbl`: `<id> @@@ <program> @@@ rc=N|trap`, expectations from the probe table of `platform/vdk/compiler/spec/primitive_language.md` (recorded results of the primitive compiler's programs) or derived by hand (rows marked `*`).
* `hashes.txt`: `<sha256> <construct>` of compiled containers (digest checked with `sha256sum`).
* behaviours: arguments, exit status, standard input, the trap detail line with its source line, `--no-debug`, counters and polls (10 calls and 10 iterations give 21 polls), the register-file limit diagnostic, missing source, usage status.
