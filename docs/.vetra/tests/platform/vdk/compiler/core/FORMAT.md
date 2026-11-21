# core: unit tests of the bootstrap compiler's core parts

`run.sh` tests the parts `state`, `strings`, `syscalls`, `hashing`, `messages`, `diagnostics` and `regions` of `platform/vdk/compiler/parts/` (contract: `INTERFACES.md` in that folder). Each area is a small primitive-level test program that is assembled from only the parts it needs, compiled by the primitive compiler and run; its output is compared with an oracle that shares no code with the parts.

```sh
sh tests/platform/vdk/compiler/core/run.sh        # about 11 seconds, 2,900 checks
sh tests/platform/vdk/compiler/core/selftest.sh   # proves the layer can fail (mutants and wrong expectations), about 3 minutes
sh tests/platform/vdk/compiler/run.sh core        # through the single runner
```

Environment: `PRIMITIVE` (release primitive compiler; built when unset), `TMPDIR`, `PARTS_DIR` (part directory under test; the selftest uses it for mutants), `CORE_STRACE=0` (skip the checks that need `strace` fault injection), `CORE_MIN` (minimum number of checks, default 300; a run with fewer fails). Tools used: POSIX `sh`, `awk` (mawk and gawk both pass), coreutils, `strace` (optional), `setarch` (optional), `mkfifo`, `dd`, `stat`.

Output: one line `FAIL core/<check>: <detail>` per failed check, one line `SKIP core/<check>: <reason>` per skipped group, and a last line `core: N passed, M failed, K skipped`. Exit status 0 only when nothing failed. Also printed: `core: symbol budget used by the core parts: N live symbols`.

## Files

| File | Role |
| :--- | :--- |
| `run.sh` | the runner: helpers, oracle data generation, building the test programs, the sections, the minimum check count |
| `sections.sh` | the check sections (build and budget, strings, hashing, syscalls, regions, diagnostics, determinism) |
| `mkunit.sh` | assembles any subset of parts plus test sources into one primitive-level program (documented in `INTERFACES.md`, section 8.2); reused by the tests of other parts |
| `selftest.sh` | harness self-check: deliberately wrong expectations and deliberately broken parts must make `run.sh` fail |
| `oracle/oracle.awk` | independent models: 64-bit arithmetic on hexadecimal strings (add-free: multiply, xor, negate), decimal/hexadecimal conversion of 64-bit values by string arithmetic, FNV-1a, byte-wise comparison |
| `oracle/gen.awk` | writes the batch inputs and expected outputs (`<name>.in`, `<name>.want`) from the models |
| `cases/helpers.vtra` | shared test helpers (argument access, file batching, printing) |
| `cases/*_main.vtra` | one test program per area: `strings`, `hashing`, `syscalls`, `regions`, `diagnostics` |
| `cases/diag/*.vtra` | 33 small programs that make the primitive compiler print a diagnostic |

## Test programs

A test program is `<prog> <op> [args]`. Batch operations (`strings`, `hashing`) read the file `argv[2]` and print one result line per input line; the shell compares the whole output with the generated `.want` file line by line, and every line is one check.

| Program | Operations | Oracle |
| :--- | :--- | :--- |
| `strings` | `len cmp find starts ends` | awk `length`, `index`, `substr`, byte table comparison |
| | `u64 i64 hex` (parse: `<status> <16 hex digits>`) | decimal string to hexadecimal by repeated division; range tests by string comparison; every status rule of `INTERFACES.md` section 3 |
| | `fmt_u64 fmt_i64 fmt_hex` | hexadecimal to decimal by repeated multiplication; two's complement by digit complement |
| | `mem` | reference byte loops inside the program (lengths 0..48, all offsets, overlaps) |
| | round trips | parse then format returns the normalized text, for UINT64_MAX, INT64_MIN and 70 other values |
| `hashing` | `fnv stream cstr` | published FNV-1a vectors (empty, `a`, `foobar`) and an awk model with 16-bit limb multiplication, over every byte value 1..255 and 100 texts; `stream` is one call, a split call and a byte-at-a-time call |
| | `mix index` | the same limb model; `hs_index`, `hs_next` by 32-bit folding in awk |
| `syscalls` | `readall` | `yes`/`head -c`/`cat` data through a file, a pipe, a FIFO, a one-byte-chunk pipe and `/dev/null`; sizes 0, 1, 10, 4096, 65536, 65537, 300000 and 1000000 against caps below, at and above the size; the result line carries a canary check (nothing stored beyond the cap) |
| | `readfile writefile` | errno values of the kernel (-2, -20, -21, -36), `stat -c %a` for the mode under umask 022 and 077 |
| | `writeall rawwrite` | slow readers, `/dev/full` (-28), bad descriptors (-9), zero length |
| | EINTR | `strace -e inject=read\|write\|openat:error=EINTR` (and `write:retval=0`): the raw wrappers show `-4`, the retrying functions hide it |
| `regions` | `caps` | `round_up_4096(max * mb // 64)` for 16 regions at nine arena sizes |
| | `seq poison many contains edge report` | hand-derived expected offsets and bytes |
| | `exhaust srcneed` | the full-region message of `INTERFACES.md` section 7.3 modelled in awk for every region at five arena sizes; the source region with a measured need |
| | usage errors | the usage text of the primitive compiler, derived by running it |
| | mapping failure | `ulimit -v`: `[ERR_BOOT_002] cannot map arena: errno 12` |
| `diagnostics` | `dump` | the message table against `spec/primitive_messages.table` plus `messages_extra.table` |
| | `fail expected undefined unsupported errno` | the stderr line, byte for byte, of the primitive compiler on 33 fixture programs, on a missing source, a directory as source, an output that is a directory and the usage text (the primitive compiler is run to derive the expected text; the matching message id is looked up in the program's own dump, whose texts are checked against the table first) |
| | source names | a TAB in the name (shown as `?`) and name lengths 399..402 and 450 (cut at 400 bytes with `...`), derived from the primitive compiler |
| | `format` | an awk model: message cut at 300 bytes (lengths 0..1000), control bytes, errno, tags 1, 2, 4, 6, 7, 99, line 0 and 2^64-1, no source name |

The `syscalls` test program writes a pattern of the letters `a` to `z` in chunks of 4096 bytes (each chunk starts again at `a`).

## Rules

* Expected values come from an oracle that is not the code under test: published vectors, awk or shell models, the kernel, `strace`, coreutils, or the primitive compiler's own output.
* The run is deterministic; the determinism section compiles twice, runs under `env -i`, in another directory and with `setarch -R`, and compares.
* A deliberately wrong expectation must fail the layer: `selftest.sh` edits the oracle data generator, the oracle model and the check sections in a scratch copy, and breaks ten places in the parts (digit formatting, parse overflow bound, the FNV prime, symbol-key mixing, control-byte rule, message cut, EINTR retry, size rounding, capacity rounding, the hint rule); each run must fail on the matching check.
* Fixtures never leave anything in the repository: scratch files live in a private `TMPDIR` subdirectory that is removed on exit.
