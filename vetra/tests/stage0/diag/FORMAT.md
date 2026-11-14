# tests/stage0/diag : exact diagnostics (plan layer L7)

* `gen.sh` regenerates every fixture `<name>.vtra` and the table `diag.tbl`. Fixtures carry a `#@ERR` comment on the line the
  diagnostic must name (the generator extracts the number, so hand counting cannot drift); fixtures whose offending text cannot
  carry a comment (strings, block comments, raw bytes: CRLF, NUL, high bytes, tabs) have an explicit line in `gen.sh`.
* `diag.tbl`: one row per case, `<name> <TAG> <line>`; `line` is `N` (exact), `N-M` (range, for end-of-input errors) or `*`
  (not checked; used for errors raised after parsing, such as a missing `main` or an unresolved call).
* Strict checks (always): exit status 1; no output file; exactly one stderr line
  `[ERR_BOOT_nnn] <message> (<name>.vtra:<line>)`; tag and line equal to the table; the source name is the argv text.
  The compiler is run with cwd = this directory so the name is the bare file name.
* Message text: compared with `golden/<name>.msg` (the part between the tag and the ` (file:line)` suffix). Because parser
  messages were written concurrently with these tests, the goldens do not exist until reviewed:
  1. `STAGE0=<release binary> sh regen-golden.sh` writes a golden only when tag and line already agree with the table
     (a disagreement is listed as NOT WRITTEN: that is a compiler or table defect to settle first);
  2. review every message (`cat golden/*.msg | sort | uniq -c`): spelling, no internal jargon, same wording for the same
     fault, the `--arena-mb` hint present where required;
  3. commit `golden/`. After that `run.sh` fails on any message change. Until then run.sh prints one `SKIP diag/messages` line.
* Also covered by run.sh: usage errors (exit 2, `usage:` on stderr, nothing created) and ERR_BOOT_006 host failures
  (missing/unreadable source, unwritable output path).
* Determinism: each diagnostic is produced twice (normal and `env -i`) and must be byte-identical.

Conventions the table encodes (all from master 7 / 15.1-15.2 and plan 5.5-5.9; a mismatch is a bug in compiler or table):
tag 001 for lexical, grammar, name, arity, redefinition, Language-1-only and dunder errors; tag 004 for a missing `main` or an
unresolved function; lexical errors name the line where the offending token or unterminated construct *starts*; CR alone is
not a line break, CRLF counts once; `$break`/`$continue` outside a loop, `$ret` value/void mismatch, a non-void function
whose last statement is not `$ret`, >6 parameters/arguments, a `$buf` inside a function, redefinition across all
namespaces (function/struct/buf/local/param, one local namespace per function) and a local named like a function are tag 001.
A call to a function defined later with a different parameter count is reported either at the call or at the definition: row `n_arity_forward_call` accepts lines 2-4. Cases whose expectation is a judgement call of the plan (rather than an explicit spec sentence) are `g_nonvoid_no_final_ret`,
`g_buf_size_expr`, `g_buf_negative_size`, `g_struct_chained_dot`: if the compiler owners decide otherwise, change the row, not the compiler.

Status: `golden/` was generated once from the first complete compiler (all 214 rows agreed with the table before the goldens were
written) after reading the distinct messages (`cat golden/*.msg | sort | uniq -c`). Review findings handed to the compiler owners:
parser messages `expected OP_SEMI`, `expected IDENT`, `expected OP_RPAREN`, `expected OP_LBRACE`, `expected OP_LPAREN`, `expected STR`, ... expose
internal token-kind names (about 60 rows); the same fault is worded two ways in two places (`wrong number of arguments for a
$sys_ intrinsic` vs `... for an intrinsic`, `the left side of <- is not an assignable name` vs `... is not a variable`). If the
wording is improved, rerun `regen-golden.sh` and re-review; tag and line checks are unaffected.
