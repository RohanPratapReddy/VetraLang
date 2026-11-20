# tests/platform/vdk/seed/fuzz : seeded, reproducible fuzzing 

`FUZZ_ITER=<n> FUZZ_SEED=<s> sh run.sh` (defaults 300 / 1; the full campaign is `FUZZ_ITER=20000`). Iteration `i` of seed `s`
uses PRNG seed `s*1000003+i`, so any failure is reproducible with the same two variables (the label contains both).
Iteration kinds (`i mod 6`): 0 byte-mutation of a random end_to_end/diag program, 1 byte-mutation of a diag program, 2 a generated
valid program (`gen_prog.awk`), 3 random bytes (`gen_bytes.awk`), 4 token soup (`gen_soup.awk`), 5 byte-mutation of a generated
program.

Files: `prng.awk` (Park-Miller, exact in awk doubles, identical in gawk/mawk), `mutate.awk` (bit flips, byte replacement biased
to syntax characters, delete/insert/duplicate/swap lines, truncation, token insertion, byte-run repetition; output is an octal
printf format so the shell rewrites it binary-safely), `gen_prog.awk` (grammar-directed valid programs: counted loops,
acyclic calls, masked memory accesses, up to 6 parameters, structs, all operators; main returns `acc & 63`),
`gen_soup.awk`, `gen_bytes.awk`, `pick.awk`, `crashers/`.

Invariants (a violation is saved to `crashers/<label>.vtra` + `.info`, printed as a FAIL line, and replayed first on every
later run): the compiler is never killed by a signal and never hangs (`timeout 20`; exit 124/>=128 is a failure); its exit
status is 0, 1 or 2; exit 1 prints exactly one `[ERR_BOOT_nnn] <msg> (<file>:<line>)` line; exit 0 writes a valid ELF
(`readelf -h`) with mode 0755 and a second compile gives identical bytes; any non-zero exit leaves no output file.
Generated programs must additionally compile with exit 0 (a rejected valid program is a failure) and run (under `timeout 5`,
`ulimit -v 1 GiB`) to a status < 64, or to status 1 with exactly the trap message (about 1% of divisions use an unguarded
divisor). Mutated programs are never executed (they could open arbitrary paths).
