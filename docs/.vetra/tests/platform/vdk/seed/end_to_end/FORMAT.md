# tests/platform/vdk/seed/end_to_end : end-to-end run tests 

Each case `<name>` is a self-contained Vetra-0 program plus its expectation:

| file | meaning |
| :-- | :-- |
| `<name>.vtra` | the program (compiled with `$PRIMITIVE <name>.vtra -o <exe>`; must exit 0) |
| `<name>.out` | exact expected stdout (`cmp`, byte for byte) |
| `<name>.rc` | expected exit status (decimal; `main`'s return value `& 0xFF`, or the status of `$sys_exit`) |
| `<name>.in` | optional stdin (default `/dev/null`) |
| `<name>.args` | optional program arguments, one per line (an empty line is an empty argument) |
| `<name>.dat` | optional data file copied into the (fresh) working directory of the run; refer to it by its basename |
| `<name>.err` | optional exact expected stderr (used by the runtime-trap cases) |

Every program runs in a fresh private directory under `timeout 5` and `ulimit -v 1048576`.

`gen.sh` regenerates the whole corpus (`sh gen.sh`). It is the single source of truth: the programs are heredocs in it,
`lib/*.vt` are fragments spliced in at `#@lib <name>` lines (so each committed `.vtra` is self-contained), and every
expected value is derived without the compiler: hand-computed constants, or computed with awk/shell/coreutils
(`sort`, `tr`, `rev`, `od`) and the exact 64-bit routines of `../arith/u_sixty_four.awk` (awk doubles are not exact).
Independent known answers used: FNV-1a("a") = AF63DC4C8601EC8C, FNV-1a("foobar") = 85944171F73967E8, FNV-1a("") = CBF29CE484222325.

Language assumptions the corpus relies on (all from master 2.1-2.3 and 15.1-15.2; failing programs here are only a
compiler defect if the assumption is in the spec):
* names are declared before use except functions (forward calls allowed); a local name is declared once per function;
* every non-void function ends with `$ret`;
* `//` and `%` trap (exit 1, stderr `vetra: runtime trap (arithmetic)`) for a zero divisor and for `INT64_MIN` with divisor -1
  (the design applies the check to both operators; `trap_min_mod_m_one` encodes that choice);
* arguments of calls are never relied on to be evaluated in a particular order;
* hexadecimal and binary literals use a lowercase prefix (`0x`, `0b`) as in master 15.1; `007` leading zeros are fine;
* operands of one operator have the same declared signedness (signed `int64`/`ptr`, unsigned `uint64`/`uint8`);
  `uint8` variables only hold values < 256.

Validation of the corpus itself: every program was also run through an independent Vetra-0 -> C++ translator (scratch only,
not in the repo) and all 156 results matched the expectation files before any real compiler existed.
`END_TO_END_REGEN_CHECK=1 sh run.sh` verifies that the committed files equal the `gen.sh` output.
