# tests/platform/vdk/seed/scale : the compiler stress ladder

Large generated Vetra-0 programs, compiled at every arena size, run, and compared with an independent model of the documented limits.
Nothing large is committed: `gen_ladder.awk` writes every program into a private temp dir. Only POSIX sh, awk, coreutils and
`/usr/bin/time` (with a `/proc` sampling fallback) are used. `RESULTS.md` holds one recorded measurement run.

`sh tests/platform/vdk/seed/run.sh scale` (or `sh tests/platform/vdk/seed/scale/run.sh` with `PRIMITIVE`, `PRIMITIVE_DEBUG`, `PRIMITIVE_SELFTEST` set).
Default runtime is under 2 minutes; `SCALE_FULL=1` adds the 120,000- and 240,000-line programs, more seeds and every boundary at every
arena size (about 3 minutes). `SCALE_TABLE=file` and `SCALE_BOUNDS=file` write the measurement rows (markdown) that `RESULTS.md` was
built from. `SCALE_SKIP="group ..."` skips groups.

## Generator

`gen_ladder.awk -v nf=N -v lines=L [-v lp= nb= sd= bd= fixups= order= syms= seed=] -v expfile=F -v statfile=F` prints a program with
`nb` buffers (`$buf[uint8:4096]`), `nf` functions `f_<i>() -> int64` and a `main` that sums every result and returns the sum modulo 256.
Each function declares `lp` locals and runs string-literal reads (`load_u8("...")` of distinct literals), buffer stores and buffer
loads at `sd` and `bd` per 100 lines. The generator tracks the content of every buffer cell and the value of `x`, so the expected exit
status (`expfile`) is computed without running anything, and writes counts (`statfile`: string and buffer references, forward calls,
live symbols, literal bytes, order). `order=first` puts `main` first (every call is a forward call), `syms=T` pads `main` with unused
locals to exactly T live symbols, `fixups=N` fixes the number of string plus buffer references. The generator uses a private
Park-Miller generator and integer arithmetic below 2^53 only, so it does not depend on the awk's random numbers (byte-identical output verified with gawk, mawk and busybox awk).

## The model (independent of the compiler's code)

Region sizes at `--arena-mb M` are `round_up_4096(default * M / 17)` with defaults 4 MiB source, 2 MiB symbols, 8 MiB code, 1 MiB patch
table (16-byte records), 2 MiB data. Live symbols are half of the largest power of two not above `symbol region / 64` (16,384 at 17,
32,768 from 34). The patch table holds string and buffer references to the end; the `_start` call to `main` takes one record until
`main` ends (main last: `records - 1` references; main first: `records`); forward calls count only while pending. README values for
17, 34, 48 and 64 are spelled out in `run.sh` (`model.*` checks) so a formula slip cannot hide.

## Groups

| group | what it checks |
| :-- | :-- |
| ladder | 5k/15k/30k/60k lines (1,000/3,000/5,000/5,000 functions), the two dense variants (over 16,384 and over 32,768 symbols), with `SCALE_FULL=1` 120k and 240k; each at arena 17/34/48/64: exit status against the model, ELF validity, run result against the generator's answer, `--dump-symbols` count against the generator, byte-identical output across arena sizes, truthful messages and hints |
| symbols | exactly 16,384 / 16,385 at 17; 32,768 / 32,769 at 17, 34, 48, 64; the diagnostic line of the first symbol over the ceiling |
| patch | references = cap - 1 / cap with main last, cap / cap + 1 with main first, at 17, 34, 64 (every arena with `SCALE_FULL=1`) |
| source | a real program of about 4 MiB, padded with one trailing comment to cap - 1, cap, cap + 1 bytes at each arena size; the hint must be the smallest sufficient arena |
| code | chains of `x<-x+1+...`: the longest chain the code region allows compiles and runs, one more term is rejected (model: code length is linear in the number of terms, measured with `--dump-code`) |
| data | one string literal bisected to the largest length that compiles; it must use the region to within 4,096 bytes and never exceed it |
| ulimit | smallest `ulimit -v` at which the compiler maps its arena: at most 2 MiB above the arena, clean `ERR_BOOT_00n` (exit 1, no signal, no output) below it; a real 15,000-line program under a tight limit |
| seeds | varied shapes: locals per function from 1 to 220 (frame displacement 8-bit and 32-bit forms), both call orders, varied densities, at 17 and 64 |
| nesting | 1,000-deep parentheses compile and run; 100,000 and 1,000,000 end in `ERR_BOOT_002 nesting too deep`, never a crash |
| meta | a wrong expected exit status and a wrong documented outcome make the harness fail |
| determinism | the same input twice gives byte-identical output; the generator itself is deterministic |

## Message truth rules enforced by `chk`

A rejection must exit 1, create no output file and name a region the model says is exceeded. `--arena-mb K would suffice` must be true
for that region at K (and K must be the smallest such arena); `--arena-mb K enlarges it` must be the documented number (smallest arena
with twice the region, 34 for symbols, else 64) and the recompile at K must again agree with the model; `maximum 32768 live symbols`
only at 34 and above and only for more than 32,768 symbols; `64 is the maximum` only at 64; `source is S bytes` must give the true
size. An `enlarges it` hint that cannot make the program fit (more than 32,768 symbols) is reported as a NOTE, not a failure, because
that wording claims no sufficiency.
