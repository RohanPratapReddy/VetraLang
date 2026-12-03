# compl audit: before and after (work in progress)

Before = `compl_v39` (report `compl-audit-report.md`). After = `compl_stable` (fixpoint builds; see `compiler-status.md`). Same tools (`tools/`), same host.

| Section | Before | After (99182edb, 2026-12-02) | Notes |
|---|---|---|---|
| 1 sources of vetra/ (--lib) | 109 / 664 pass (16.4%) | 248 / 679 pass (36.5%); 408 fail, 23 timeout (at 6bd5f196, `/root/.tmp/sources_after4.tsv`) | first-failure causes: unknown name 177 (126 are calls of functions defined in other modules/std), unknown type 88, type error 75, other 37, import 19. The 59 files that stopped on `unknown name (transition action)` no longer do (0 left). The 23 timeouts are the 38-46 MB table files (60 s limit; ia.vtra compiles in 2.5 min) |
| 2 doc blocks (4838) | 306 pass (6.3%) | 976 pass (20.2%) | rest mostly `$word` forms that are doc prose/pseudo-syntax (`at` text, `$pl`, `$bulk`, `$lang_block`) and `$std::` types (need the std build) |
| 3 probes (75) | 25 pass, 2 partial, 48 fail | 46 pass, 1 partial, 28 fail (full 75-probe run at 6bd5f196's predecessor 84aadca1 build; operator/assoc-const/comptime pass afterwards in single runs) | |
| 4 robustness | 3 crash classes, arena exhaustion, 4m47 to compile compiler | no crash class left in suite/fuzz (fuzz 500/0, 300/0 per group), compile of compiler 16 s, 38 MB table file 2.5 min | |
| 5 back ends and flags | silent `--target` | unknown `--target` and options are errors; only x86-64 Linux built | ARM64/RISC-V/PE/Mach-O/BSD not built yet |

Root cause of the pipeline agent's "uint64 != literal" anomaly: one module loaded twice (absolute and relative spellings); fixed in 08d42609 (regression `multi/module_identity`), symlinks in 99182edb.

Built since baseline (commits): d837494c, 30771635, 43e2ecea (robustness, closures, speed, control flow, patterns, exceptions), 08d42609 (module identity), 0fabe40a (pipe, named args, asserts), 67845d72 (`$test`, `--test`), 99182edb (symlinks, `$class`/`$mod`/`$export`, field defaults `<-`, bodyless fns), 1f133dac (inferred generics, `where`, trait default methods, nested patterns, bare variants, mutable captures).

Open: `$states`, `$namespace` forms, tuple scalar patterns, const generics, trait objects/derive/assoc consts, `$operator`, `$comptime`, `$stmac $stdef`, `$dec` before/after, formatted strings, slices, unsafe/extern/asm, SIMD, atomics, vmem, lifetimes, variadics, generators, `$async` suspension/`$chan`/`$routine`, complex/decimal/dict/tensor dtypes, `$std::` imports (need std build), P2 type rules, P5 back ends and optimizer.
