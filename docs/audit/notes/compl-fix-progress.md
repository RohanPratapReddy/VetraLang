# compl audit fixes: progress (updated 2026-12-02)

Compiler builds: /root/.tmp/compl_fix_N (never overwrite compl_v*); /root/.tmp/compl_stable = the fixpoint build of the last green run (see compiler-status.md).

## done and committed
- d837494c P0: no crash on top-level initializers / lambdas in constants; closure objects that leave their function are heap mappings; unknown options/--target diagnosed (--target, -O0..3, --check, --help, -o without name); instruction buffers reused (compile 0.24 s/function -> ms; prelude 4.3 s -> 0.1 s; compiling the compiler 4m47 -> 16 s); string literal buffers sized by the literal (tables of strings were quadratic: arena exhaustion on ix*.vtra tables is fixed, ia.vtra with 38 MB tables compiles in 2.5 min with 411 MB).
- 30771635 std: shifts `<&s` `>&s` and `#` comments in 206+9 library files (spec: `<<`/`>>` are multi-scale comparisons); MAX_FNS 65536, MAX_CONSTS 1048576.
- 43e2ecea compl: bare keyword statements (if/else if/while/loop/for/do/switch/match/break/continue/pass/fallthrough/try/error), labels with break/continue, switch with ranges/multi values/fallthrough, `for i from a to b step s`, `for x in e`, do-while, while with `do` completion block, match guards/bindings/ranges, error/except/catch short form (kind = FNV hash of the name before ':'), usize/isize/string, `$id` in struct, `$use`/`$namespace`/`$package`/`$pkg`, stmac actions that are methods, tree: label unit code 0x840F.
- tests added (tests/vetrac/compl/lang, uncommitted by rule): err_global_nonconst, err_global_lambda, closure_escape, str_table_big, control_spec, match_forms. Suite 173/173, --ssa 173, python layers green, fuzz 500/0.

## next (in order)
1. codegen anomaly of the pipeline agent (`$if (global != 8)` after atomic adds): not reproduced with small programs; check repro/ for compare_uint64_literal.vtra; add own stress + a defensive check.
2. re-measure the audit sections with compl_stable (sources_after1.tsv from fix_4 exists in /root/.tmp: 215 pass of 674 before the later fixes).
3. P2 type rules (bool operands, mixed width), P3 rest (tuple/nested patterns, $class, $test, generics where/const/infer, trait defaults, $operator, $comptime, $unsafe, closures capture lists, $async true suspension...), P4 std, P5 back ends.
4. write compl-audit-report-after.md as numbers come in.

## decisions: see compl-fix-decisions.md (added: shifts in library converted to spec spelling; label code 0x840F; except/error kind = hash)

## 2026-12-02 update
- 08d42609 module identity by canonical path (root cause of the uint64 comparison anomaly; regression multi/module_identity)
- 0fabe40a pipe |>, named args, assert*/panic/todo/unsafe
- 67845d72 $test + --test
- Next: re-measure audit sections (running: /root/.tmp/doc_blocks_after.tsv, sources_after2.tsv), then $class/$states/$mod, generics where/const/infer, traits, nested/tuple patterns, closure mut, async suspend, P2 type rules, P4 std, P5 back ends.

## 2026-12-02 late update (1f133dac, compl_stable = its fixpoint build; lang 185/185, fuzz 300/0)
Done this round: symlink identity + same-name test (99182edb), `$class/$mod/$export` skipped, field defaults `<-`, bodyless fn declarations, inferred generic args, `where`, trait default methods, nested enum patterns, bare Some/None/Ok/Err, assignment to captured vars (closure copy), `$test`/`--test`, pipe, named args, assert family.
Measured (report-after has the table): doc blocks 976/4838 (was 306), sources 221/677 at 0fabe40a (was 109/664; re-run `tools/audit_sources.py` with the current compl_stable), probes 35/75 at 99182edb (re-run `tools/run_probes.py`; 8 more known to pass now).
Next, in order: re-run all three audits and fill report-after; scalar tuple patterns `(1, y)`; `$states`; `$stmac` arrow-form actions that are external events (59 library files stop on `unknown name (transition action)`: events like ev_fw_start are not functions; decide: treat unknown action names as events and skip the call in gen_stmacs); const generics; trait objects/derive/assoc consts; `$operator`; `$comptime`; formatted strings/slices; `$unsafe/$extern/$asm`; `$async` true suspension (needs separate stacks + context switch; hooks from vetra/vdk/kernels/priority/__pipeline__/executor.vtra — not started); P2 type rules (13 narrowing + 8 operand-type + 8 uint64 first-failures in sources); P4 `$std::` resolver (needs vetra/std built from docs/std — the queued stdlib build); P5 back ends (only x86-64 Linux exists; `--target` refuses others) and optimization passes.
Notes: `.dmp/.audit` is untracked (do not `git add -f` it). Boot stage (seed-built) cannot use new `$sys_*` words: any compiler source change must stay in forms the seed reads (both-tagged files).
- (after 1f133dac, uncommitted until the build below finishes) by-reference/move closure capture, stmac event actions, scalar tuple patterns; tests closure_capture_ref_move, stmac_event_action, tuple_patterns; closure_capture rc 36 -> 131.

## 2026-12-02 night (6bd5f196 + uncommitted: facade re-export, ancestor fallback via canonical importer, stmac method actions)
Measured at 6bd5f196-era builds: sources 248/679 (was 109/664); probes 46/75 (was 25); doc blocks 976/4838 (was 306); `transition action` errors 0.
Priority kernels: registry.vtra import path fixed (../../vre); package facades (`$pub $module:` and imported names) now re-export; all __xxx__/vpi.vtra of my list compile alone; fabric.vtra fails only on `PipelineKernel` (declared in __pipeline__/vpi.vtra import list but not defined in __pipeline__/kernel.vtra: the pipeline agent's domain, report to coordinator).
Next (coordinator order): compile-time evaluator ($const K <- fact(5), $comptime), const generics, trait objects, derive, $states, formatted strings, slices, $unsafe/$extern/$asm, borrow diag for by-ref closure that outlives var, $async true suspension, P2, P4, P5. Remaining probes failing (29): gen_const trait_object derive async_* routine_spawn chan_basic stmac_stdef dec_before_after comptime_fn fmt_string str_slice arr_slice extern_fn inline_asm simd_spec_vec atomic_spec vmem_alloc own_move lifetime variadic generator complex/decimal/dict/tensor dtype.

## 2026-12-03 (e2fa6f8f published = compile-time evaluator; uncommitted: const generics)
Landed since last note: 128-bit atomics f199473d, aligned stack/regions + --poison 1c4b767b, --privilege=off + whole-fabric boot test fd9b413a, comptime interpreter e2fa6f8f (bytecode/comptime.vtra; retains VIR of scalar-signature fns in fn_rec[248]; FN_REC=256). Poison runs of all kernel suites: all pass (t_int_vmem test fixed: import order + cast).
Const generics built (CONSTARG_BASE encoding of numeric type args, `const N: T` params, N usable as a value) — test lang/const_generics; needs green run + commit.
Remaining list in order: trait objects (&dyn: synthetic fat struct {data, vt}, vtable in string pool like cls_vtable, call through VO_CALLI; trait signature needed), @derive (generate impl text like stmac), $states, $stmac $stdef, $dec before/after, formatted strings, slices, variadics, generators, lifetimes/move, $unsafe/$extern/$asm, $async suspension (separate stacks + context switch), dtypes complex/decimal/dict/tensor, P2 type rules, P4 $std:: resolver, P5 back ends + -O passes, library failures (re-run audit_sources.py).

## resumed run (2026-12-03)
- 9be4578a: $states / $stmac block layout (new bytecode/stmac.vtra), $dec hooks, exact comparisons, durations. Seed fix: tables OFF_FN_NAMES/CALL_PATCH/STR_PATCH/FN_ADDR relocated (boot stage segfaulted once the compiler passed 1024 functions). Probes 55/75; sources 263/682 (measured with 913e86be build, 32 timeouts under load).
- next: formatted strings, slices, variadics, generators, lifetimes/move, borrow diag, unsafe/extern/asm, async, dtypes, P2, std resolver, back ends, optimizer.
- 5b5afd07: formatted strings (bytecode/fstring.vtra, prelude fmt_ runtime; checked against 1200 reference conversions).
- 9eb3cb74: slices (bytecode/slice.vtra).
- 4f945a9b: variadic parameters.
- 628dd65d: generators (bytecode/generator.vtra, prelude coroutines), closure capture of structs, outer_restore fix.
- 482c668a: lifetimes accepted; bytecode/ownership.vtra (use-after-move E0382, dangling local reference, escaping by-ref closure, ambiguous result lifetime); label/char tokenization aligned in the tree and vfmt.
- 80f82544: $unsafe, $extern (dynamic ELF against libc/libm), $asm subset (bytecode/foreign.vtra, machinecode/dynamic_link.vtra).
- 92ce3d14: $atomic[T] (prelude, sequentially consistent), Vec[T:N] ($simd), Vec[T] = $list.
- 6f4d2e23: true suspension (bytecode/routine.vtra, prelude routines): $async, $spawn/~>/$routine:, $await/await, $chan[T(, cap: N)], $yield, cancel, sleep_ns, RoutineWaitGroup; generators isolate exception handlers per stack.
- eda5d016: $select (bytecode/select.vtra), ch <- v / x <- ch, await on a channel, bare variant patterns, for ($var: T k in ..), $void, == on tuples and tagged enums, assert_eq on any comparable value.
- 75de7526: $cmplx/$frac/$decimal/$vector/$matrix/$tensor (bytecode/dtypes.vtra, prelude), $dict/$set with literals and structural hashing (bytecode/hashing.vtra), @ matrix product (code 0x7500 in the tree registry), routine_step/routine_next_timer_ns, $async name = expr starts a task.
- backlog (library builders): vlib code uses $sys_call, which compiler.vtra does not know.
- d972e0fc + ee88eed1: bypass registry rows; common/_bypass.vtra (BM-070 and the gate), $std:: resolver (bytecode/stdpath.vtra), type rules (widening, mixed signedness compare), await declaration, decorator crash fix. Remaining: $sys_call, back ends, optimizer, library compile failures, audits.
