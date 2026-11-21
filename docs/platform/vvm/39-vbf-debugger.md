# 39. VBF Debugger: Breakpoints, Stepping, Inspection, Packs and the Scripted Session (add-only)

Companion of [`37-vbf-executor-execution-modes-and-tiering.md`](37-vbf-executor-execution-modes-and-tiering.md) Section 13 and [`38-vbf-interpreter-debugger-hook-table.md`](38-vbf-interpreter-debugger-hook-table.md). Implementation: `vetra/platform/vvm/debugger/executor` (nested packages, one function each); tests `vetra/tests/platform/vvm/debugger_executor`.

## 1. Shape

The debugger is a client of the four interpreter hooks (instruction, call, return, trap), the interpreter state words (`vx_st`, frames, value stack, arena) and the step budget. It is a library linked into the driver: attach before `vx_run`, the hooks observe, a stop calls a handler that reads commands. It never writes interpreter state, so a debugged run has the result of an undebugged one (tested by running the same programs with and without a script that only continues, in every mode).

| Package | Function |
| :-- | :-- |
| `errors` | `ERR_DBGX_*` (9471 to 9480) |
| `session` | state words, shadow call stack, transcript writer, number and word formatting |
| `breakpoints` | table of 64 rows and the match rules |
| `stepping` | run modes and the step decision |
| `watch` | 16 watches on a frame slot or a guest address |
| `inspect` | frames and locals, memory, regions, globals, record disassembly |
| `callables` | function addresses, `call.ind` targets, the call ring, `$obj`/`$ins` reference classification |
| `packs` | provenance rows of pack instances, break on a template, unrolled shape |
| `control_wire` | the hook functions, the stop protocol, attach with tier down, detach, counters |
| `script` | the command interpreter and the session driver |

## 2. Hooks and the stop protocol

The hook functions return a word (`DBX_HK_CONTINUE` 0, `DBX_HK_PAUSE` 1, `DBX_HK_ABORT` 2). The interpreter of doc 38 does not read the return word (hooks cannot change the run), so the words document the decision only: pause is a stop that has already run its handler inside the hook, abort is the command `abort` which ends the process with the given status from inside the handler. A stop is synchronous: the hook prints the stop line (`stop REASON [ID] at fU pc=PC depth=D op=NAME`) and calls the handler, which reads script lines until one resumes the run. The hook runs before the record at `pc` executes; so after a stop the next hook call is for the next record and a breakpoint does not fire twice.

Order at a record: first record (reason `start`), pause request, watches, breakpoints, the armed run mode. The call hook runs after the callee frame is pushed (stops of `break call`, pack steps), the return hook before the frame leaves (`break ret`, return value capture), the trap hook before the exit (`break trap`; after the handler returns the process exits with the trap status as without a debugger).

The debugger keeps its own shadow stack (function per depth, calls made per frame): the function argument of the instruction hook is not restored by the interpreter when a frame returns, so the shadow stack is the source of the running function.

## 3. Breakpoints

Kinds: function entry (`fn U`), record pc (`pc N`), call into a function (`call U`), return from a function (`ret U`), trap (`trap [K]`, 1 trap, 2 arithmetic fault), indirect call (`indirect [U]`: a `call.ind`, optionally with one target uid, read from the frame before the call runs), and `pack TEMPLATE` (a function entry row on every instance of the template). Rows have hit counts, ignore counts, enable flags and a temporary form (`tbreak`, deleted when it stops). Ids are one based row numbers.

## 4. Stepping

The interpreter has no line table, so the unit of a step is one VBF record. `stepi [N]` stops at the next record; `step [N]` at the next *working* record (nop, move and fence are bookkeeping and are passed); `next [N]` is `step` at the same or a lower depth (calls run through); `finish` stops at the first record of the caller and prints the returned word; `until pc N` and `until fn U` run to a pc or to the first record of a function (any depth); `packstep` stops at the next direct call of the current frame and prints its element index. Breakpoints and watches stop a run mode before it ends.

## 5. Watches

`watch slot F S` watches slot S of frame F (valid while the frame is active, dropped when it returns); `watch addr OFF LEN` watches 1, 2, 4 or 8 bytes at an arena offset. A watch is checked before every record: a change is reported at the record after the write, with the old and the new word (`watch ID old=.. new=..`).

## 6. Inspection

Addresses are arena offsets; a word that falls in the arena prints as `arena+0xOFF` (guest addresses are host addresses and differ between runs, so transcripts never contain pointers). `bt`, `frame I`, `locals [I]` (slots `sK`: the interpreter keeps no local names), `mem OFF LEN` (checked by the interpreter's own range check, at most 256 bytes), `rmem R OFF LEN` (a region mapped by a host call), `regions`, `globals`, `dis [PC [N]]` (internal operation name, sub operation, operand slots, immediate), `pc`, `fns`.

## 7. Callables, `$obj` and `$ins` references

A function address is `65536 + uid` (doc 36). `callable V` describes a word (uid, parameters, slots, entry pc); `ref V` classifies a word: function address, data blob (index and offset), global entity, alloca stack, other arena memory. `V` is a number, `sK` (slot K of the running frame) or `@OFF` (an arena offset). The call hook records every call in a ring of 16 (direct or indirect, calling pc, callee, depth): `calls` and `ind`.

## 8. Pack instances

An instance is an ordinary function (an unrolled pack loop has direct calls only, docs/platform/dcvbf/23). The provenance row (RINS semantics: template, packs of kind value or callable, elements, callable callee names) is kept in a table filled by `instance UID TEMPLATE {callable NAME:UID... | value SIZE...}`; the callee uid beside the name lets `packstep` name the element: the i-th direct call of the instance frame is the i-th callable element in pack order. `instances`, `unroll [UID]`, `break pack TEMPLATE`.

## 9. Errors

`ERR_DBGX_BAD_COMMAND` 9471, `BAD_ARGUMENT` 9472, `NO_SUCH_BREAKPOINT` 9473 (also watches), `TABLE_FULL` 9474, `NOT_STOPPED` 9475, `BAD_ADDRESS` 9476, `NO_SUCH_FUNCTION` 9477, `NO_INSTANCES` 9478, `SCRIPT_REFUSED` 9479, `BAD_FRAME` 9480. A refused command prints `error NAME` and the session goes on.

## 10. Attach, tier down, budget, counters

`dbx_attach(entry)` runs before `vx_run`: it resets the session, clears the machine code entries of every function (`vx_nat`), sets the tier word to zero and the install hook to zero (no function tiers up: in `tiered` mode the tier controller records no events), then installs the hooks. `native` mode is refused with debug flags (`ERR_VBFX_NATIVE_NO_DEBUG`, as for `--trace`) and `auto` resolves to interpret. Attach is at the start of the run only (the shadow stack needs the entry frame). `detach` removes the hooks mid-run (the loop reads the pointers on each call). `budget N` sets the step budget (the interpreter exits 124 when it is exceeded). `counters` prints the interpreter's own event words (`VX_ST_EV_*`), the step count and the number of stops. `pause N` stops after N more records.

## 11. The scripted session

A script is a text file of commands, one per line (`#` lines and blank lines are skipped). The transcript is standard output: the stop line, then each command echoed after `dbx> ` followed by its output; at the end of the script the debugger detaches and the program runs free (`script end`); when the program ends the line `exit STATUS steps=N stops=N` closes the transcript. Resuming commands: `continue` (`c`, `run`), `stepi`, `step`, `next`, `finish`, `until`, `packstep`, `detach`, `abort [STATUS]`. Other commands: `break`, `tbreak`, `breaks`, `delete`, `ignore ID N`, `enable`, `disable`, `watch`, `unwatch`, `pause`, `budget`, `bt`, `frame`, `locals`, `pc`, `dis`, `mem`, `rmem`, `regions`, `globals`, `fns`, `callable`, `ref`, `calls`, `ind`, `instance`, `instances`, `unroll`, `counters`, `tierdown`, `state`, `echo`. Numbers are decimal or `0x` hex; a leading `f` or `s` on a uid or slot is ignored.

## 12. Launcher and tests

`vbfx.sh --debug=SCRIPT [flags] MODULE`: the script must exist (status 2); the driver in `$VBFX_DRIVER` must carry the debugger (the test tree builds one from the reference driver with `make_driver.sh`); the program status is the exit status. The test suite has 36 scripted sessions with exact transcripts, hooks-off equivalence in interpret, tiered and auto, determinism with and without address space randomisation, launcher refusals and a mutation check of the runner.
