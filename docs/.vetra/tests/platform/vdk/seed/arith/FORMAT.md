# tests/platform/vdk/seed/arith : arithmetic differential corpus 

`sh gen.sh <outdir> [seed] [nrand]` (defaults: seed 1, 120 random pairs per operator; env `ARITH_SEED`, `ARITH_NRAND`) writes,
for every category X, three files: `X.vtra` (a Vetra-0 program printing one decimal result per line with its own `put_i64`
routine, taken from `../end_to_end/lib/itoa.vt`), `X.exp` (expected stdout) and `X.cases` (one human-readable case per output line,
used by run.sh to say which case failed). `run.sh` generates into a temp dir, compiles each program with `$PRIMITIVE`, runs it
and compares with `cmp`. The default corpus has 30 categories and about 62,000 cases (the minimum is 400).

Oracle: `u_sixty_four.awk`, an exact 64-bit integer library in plain awk (values are 16-digit hex strings; add/mul on 16-bit limbs,
bitwise ops through digit tables, shifts on the bit string, long division by restoring shift-subtract). It does not use awk
doubles beyond 2^48, bc or dc, and runs identically in gawk and mawk (verified: byte-identical corpora). Semantics encoded:
two's complement wraparound for `+ - *`, unary `-` and `~`; `//` floor division and `%` with the sign of the divisor
(`r = a - floor(a/b)*b`; `INT64_MIN // -1` and a zero divisor are excluded, they are runtime traps covered by end_to_end);
shift counts masked to 6 bits (so counts 64, 65, 127, 200, -1 are exercised); `>&s` arithmetic on `int64` and logical on
`uint64`; `<&s` the same on both; signed comparisons for `int64`, unsigned for `uint64`; `&&`, `||`, `!` yield 0/1.

Categories: `s_add s_sub s_mul s_and s_or s_xor s_eq s_ne s_lt s_le s_gt s_ge s_land s_lor s_floordiv s_floormod s_shl s_sar
s_unary` (declared `int64`) and `u_shr u_shl u_eq u_ne u_lt u_le u_gt u_ge u_and u_or u_xor` (declared `uint64`). Operand
values: 0, +-1, +-2, +-3, +-10, INT64_MIN, INT64_MAX, -(2^63-1), +-2^32, 2^31-ish values, every third power of two, +-2^40,
+-2^62, 255/256, plus seeded pseudo-random 64-bit values (some shifted down so small magnitudes occur). Every boundary
pair (all combinations) is emitted for each operator. Signed programs also emit each fourth case in literal form
(`(-5) + 3` instead of variables) to cover the constant-operand code paths. Unsigned programs use variables only, because a
literal carries no declared signedness.

Independent check of the corpus: every category program was also run through an independent Vetra-0 -> C++ translator
(scratch only, not in the repo; its operators are written separately from the awk oracle) and matched the `.exp` files.
