# STANDARD DEBUGGING & INSPECTION LIBRARY: IN-SOURCE BREAKPOINTS, EXPRESSION PRINTING, RICH TRACEBACKS, NON-STOPPING TRACING, IN-PROCESS AGENT, POST-MORTEM, REPLAY HOOKS & SECRET REDACTION ($std::debug)

- **NOTE**: This specification defines the **library tier** of Vetra's debugging support: the `$std::debug` modules a program links to inspect itself (print an expression with its source text, render a value or a failure richly, trace a function without stopping, expose an in-process debug agent, install a crash handler, mark a replay scope, redact secrets). The **engine tier** (the `vetra debug` front end, breakpoints, watchpoints, stepping, time-travel recording, unwinding, sanitizers, the `DebugSession` API, DAP and GDB-RSP protocol layers, core dumps, the threat model, `DebugError` `E9400..E9439`) is [`../../engines/debug-engine.md`](../../engines/debug-engine.md) and the command-line surface is [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md); both are **linked, never redefined or edited, here**. The module path `$std::debug` is shared with the engine's `DebugSession` API (engine Section 24); this document specifies its sub-modules.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard and strict snake_case ([`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md)); the engine-only `__xxx__` tokens never appear in user code ([`../../conventions/dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md)). Foreign-language material (pdb, ipdb, icecream, rich, PySnooper, debugpy, pudb, gdb, lldb) appears only as prose and tables, never as code fences.
- **NOTE (execution classes)**: every API is `COMPUTE` (inline, never parks) or `ASYNC` (returns `$handle[T]`) as labelled; this library adds **no** `SYNC-GATE`. The only gates reached through it are the engine's (trap top half, patch commit, constant-time zeroisation of redacted values; engine 24.4).
- **NOTE (errors)**: library failures are values of `DebugLibError` (band `E14570..E14589`, 18 variants, [Section 14](#14-error-enum-debugliberror-e14570e14587)); engine failures keep `DebugError` (`ERR_DEBUG_*`, `E9400..E9418`) and are reused unchanged.
- **NOTE (what is built)**: no part of `$std::debug` is built. What exists in the repository is the **interpreter debugger monitor** (`vmtool debug`, `vetra/platform/vvm/interpreter`): command-driven stepping, breakpoints, a register watch, backtrace, and **reverse execution by restart-and-replay**. Section 17 states precisely what it does and does not implement; everything else here is design.
- **NOTE (survey source)**: the library was designed against a saved LLM survey of Python debugging tools (`.dmp/.oth/pylib.pdf`), checked critically on a host with Python 3.14.4 using only the standard library plus the `rich` package that happened to be present; nothing was installed. Section 1.4 lists the errors and omissions found.

## Table of Contents

1. Scope, Layering, What Already Exists vs What This Document Adds, Survey Corrections
2. Module Layout, Registration & Execution Classes
3. Interactive Stepping: In-Source Breakpoint Hook, REPL Commands, pdb / ipdb / pudb Command Map
4. Quick Inspection: `show` Expression Printer, Pretty Formatting, `inspect`
5. Rich Tracebacks with Locals
6. Tracing Without Pausing (`$@ Snoop`, Filters, Sinks)
7. Remote, Container & IDE Debugging: the In-Process Agent and DAP Hooks
8. Post-Mortem Debugging and the Crash Handler
9. Core, Dump & Checkpoint Inspection (Links)
10. Assertion & Log Helpers
11. Deterministic Replay Hooks
12. Redaction of Secrets
13. Trace-Session State Machine (`$stmac`)
14. Error Enum `DebugLibError`
15. API Reference (Signatures)
16. Parity & Migration Tables
17. Implementation Status
18. Tests & Benchmarks
19. PENDING Register (`R13-DBG-nn`)
20. Cross-Links & `$export`

---

# 1. SCOPE, LAYERING, WHAT ALREADY EXISTS VS WHAT THIS DOCUMENT ADDS, SURVEY CORRECTIONS

In this document **`CLI`** means [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) (section numbers are its own) and **`engine`** means `debug-engine.md`; other documents are named in full.

## 1.1 Layering

```text
+---------------------------------------------------------------------------------------------+
| user program:  `$import: { $std::debug; }`   show(x)   breakpoint()   $@ Snoop   crash handler  |
+---------------------------------------------------------------------------------------------+
         | library tier (THIS document)                         | engine tier (debug-engine.md)
         v                                                      v
+------------------------------------------+   +----------------------------------------------+
| $std::debug::{show, inspect, traceback,  |   | DebugSession, breakpoints, watchpoints, TTD,  |
|   snoop, agent, postmortem, replay,      |-->| unwinding, sanitizers, DAP / RSP, formatters, |
|   assertlog, redact}                     |   | .vdump, threat model, DebugError E9400..E9439 |
+------------------------------------------+   +----------------------------------------------+
         | uses                                                 | driven by
         v                                                      v
 $std::{hooks, errors, io, devtools::tui, profiler}       vetra debug | vetra run --core-on-abort
```

## 1.2 What already exists in the documents vs what this document adds

| Topic | Already in the documents (do not duplicate) | Added here |
| :--- | :--- | :--- |
| Breakpoints, watchpoints, catchpoints, stepping, `rstep`, TTD, REPL command set | engine Sections 2-3; CLI Section 2.2 (full REPL table) | the in-source `breakpoint()` hook with environment control (3.1) and the **pdb / ipdb / pudb to REPL command map** (3.3) |
| `DebugSession` API, `StopEvent`, `DebugValue`, `$formatter` | engine Sections 19, 24 | nothing redefined; library helpers call it |
| Value rendering rules (`19.1`) and `dbg.eval` | engine Section 19 | the **`show` expression printer**, the width-aware pretty printer and `inspect` (Section 4) |
| Backtrace capture, `ErrorChain`, `DiagnosticReport` | [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) | rendering with locals, frame filtering, sinks (Section 5) |
| Trace/monitoring hook points (`TraceEventKind`, `register_trace_hook`) | [`std-hooks-library.md`](std-hooks-library.md) 6.3 | the user-level tracer built on them: filters, variable-change reporting, sinks, decorator (Section 6) |
| Tracing and profiling interface (collectors, folded stacks) | engine Section 23; profiler 11C (spans) | not duplicated; Section 6.6 links the two |
| Attach modes incl. the **in-process agent**, threat model | engine Section 21 (one table row for the agent) | the agent API: `listen`, `wait_for_client`, credentials, breakpoints pre-registration, DAP extension hooks (Section 7) |
| Core dumps, `.vdump`, post-mortem workflow | engine Section 20; CLI 2.5 | `post_mortem`, the crash handler policy, panic-to-dump wiring (Section 8) |
| Checkpoint inspection, `vetra checkpoint inspect` | CLI Section 4-5 | links and the inspection API surface only (Section 9) |
| TTD recording and replay | engine 3.3, 3.5, `ERR_DEBUG_TTD_DIVERGED`; CLI `--ttd`, `--record-to`, `--replay` | replay *scopes* and user-defined nondeterminism sources (Section 11) |
| Secret redaction in the debugger (`<redacted: capability required>`, dumps) | engine 19.1, 20.2, 21.2 | one redaction engine shared by every library sink: types, names, regex values, fail-closed (Section 12) |
| gdb / lldb / WinDbg / pdb / jdb command parity | engine 17.3 and 25.1 | not repeated; Section 16 adds ipdb, pudb, icecream, rich, PySnooper, debugpy |
| Build profiles and `$debug_assertions` | [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) | `debug_assert_*` family (Section 10) |

## 1.3 Principles

1. **No source at run time.** Everything that icecream or PySnooper reads from the source file at run time (the expression text, the line) comes from the compiler's **span table** embedded in debug info (engine 18.2), so a stripped binary without source, a REPL cell and an interpreter image all print the same expression text.
2. **Zero cost when off.** Disabled tracing and `show` compile to nothing (`show(x)` becomes `x`); tracing probes exist only in the functions selected for tracing, not in the whole program.
3. **Never leak.** Every output path passes through one redactor (Section 12); it fails closed.
4. **Observation does not perturb semantics.** Library helpers never change program results; a helper that cannot observe a value renders `<unavailable>`, it never evaluates user code with side effects (engine 19.2 pure-mode rule).
5. **Link, do not duplicate.** The REPL, DAP and dump formats belong to the engine; this library is the programmatic and in-source face of them.

## 1.4 Corrections to the survey (`pylib.pdf`, debugging section)

Each row was checked against the real tools (documentation knowledge, plus experiments on this host for `pdb`, `breakpoint()`, `sys.settrace`, `sys.monitoring` and `rich`).

| # | Survey statement | Verdict | Correction and consequence for Vetra |
| :-: | :--- | :--- | :--- |
| D1 | `PYTHONBREAKPOINT=ipdb.set_trace` makes `breakpoint()` launch ipdb | correct, incomplete | the variable also accepts `0` (disables `breakpoint()`, **verified**: `PYTHONBREAKPOINT=0` runs through) and any `module.callable`; the survey omits the disable value, the single most useful setting for shipping code. Vetra's `VETRA_BREAKPOINT` (3.1) defines `off`, `repl`, `tui`, `dap`, `core`, `log` |
| D2 | `pdb` "works everywhere" | imprecise | it needs a terminal on stdin/stdout; under CI, daemons and containers without a tty it blocks or fails; `python -I` ignores `PYTHONBREAKPOINT` (**verified**: isolated mode ignores `PYTHON*` variables). Vetra's hook refuses to block without a controlling terminal or an attached client (`ERR_DEBUGLIB_BREAKPOINT_HOOK_INVALID` or `log` fallback, 3.1 rule B3) |
| D3 | `ic(price, rate)` prints `ic\| price: 100, rate: 0.15` and `ic(expr)` returns the value | correct | but icecream finds the argument text by re-reading the source file at run time (the `executing` library) and degrades when the source is unavailable (REPL cells, frozen or stripped programs). The Vetra equivalent takes the text from the span table (principle 1) |
| D4 | `rich.traceback.install(show_locals=True)` "prints local variables on any crash" | correct, **dangerous** | **verified** signature: `show_locals=False`, `locals_max_length=10`, `locals_max_string=80`, `locals_hide_dunder=True`, `max_frames=100`, `extra_lines=3`, `suppress=()`; truncation limits values but there is **no secret redaction**: a password in a local variable is printed. The survey does not mention this; the Vetra renderer redacts by type, name and value before printing (Section 12) |
| D5 | `inspect(obj, methods=True)` pretty-prints attributes, types and methods | correct | **verified** options: `methods`, `docs`, `private`, `dunder`, `sort`, `all`, `value`, `title`, `help`. Vetra's `inspect` has the equivalent field/impl/doc view over reflection (4.3) |
| D6 | `@pysnooper.snoop()` outputs "every line executed alongside exact timestamps and every variable modification" | correct, incomplete | it also logs `New var:` / `Modified var:` and the return value and elapsed time, supports `depth`, `watch`, `prefix`, `thread_info`, `normalize` (drops timestamps and addresses for golden tests); the survey omits the **cost**: it is built on `sys.settrace`, which **measured 7x** slowdown on a tight loop here (3.14.4, empty trace function, 200 000 iterations), and it conflicts with debuggers and coverage tools that use the same hook. Vetra instruments only the selected functions (6.2) |
| D7 | `debugpy` "official Debug Adapter Protocol server for VS Code, Neovim, Docker" | imprecise | it is Microsoft's DAP implementation for Python used by VS Code; Neovim uses a client plugin (`nvim-dap`) in front of it. The survey omits that `debugpy.listen((host, port))` with a non-loopback host **exposes arbitrary code execution to the network without authentication**; Vetra's agent never binds a non-loopback address (CLI 2.1 `--dap-port`) and uses mutual TLS or a Unix-socket peer credential (engine 21.2) |
| D8 | `pudb` is for SSH sessions "without port forwarding" | correct for a local terminal | pudb has a remote variant (`pudb.remote`, a telnet-based `set_trace`, loopback by default, no authentication); Vetra's TUI front end (`vetra debug`, Section 3) works over a plain SSH terminal and its remote form is the authenticated agent (Section 7) |
| D9 | `ipdb` "upgrades pdb" | correct | it depends on IPython and is a thin layer; the improvements are completion, colour and history, all covered by the `vetra debug` REPL editor (CLI 2.2) |
| D10 | pdb, ipdb, icecream, pysnooper, rich, debugpy, pudb treated as "libraries" of equal rank | incomplete | they are four different jobs: stop-and-look (pdb family), print-with-context (icecream, rich), trace-without-stopping (PySnooper, `sys.monitoring`), attach (debugpy). The survey omits **post-mortem** (`python -m pdb`, `pdb.post_mortem`) and **record/replay**; Sections 8 and 11 specify them |
| D11 | no mention of `sys.monitoring` | omission | Python 3.12+ ships a low-overhead event API (**verified** event set: `PY_START`, `PY_RETURN`, `PY_YIELD`, `PY_RESUME`, `PY_THROW`, `PY_UNWIND`, `CALL`, `LINE`, `INSTRUCTION`, `JUMP`, `BRANCH`, `RAISE`, `RERAISE`, `EXCEPTION_HANDLED`, `STOP_ITERATION`, `C_RETURN`, `C_RAISE`) that supersedes `settrace` for tools; the hooks library already mirrors it (hooks 6.3) and Section 6 builds on that |

Verified standard-library facts used below: the interactive `pdb` command set is `a alias args b break bt c cl clear commands condition cont continue d debug disable display down enable exceptions h help ignore interact j jump l list ll longlist n next p pp q quit r restart retval return run rv s source step tbreak u unalias undisplay unt until up w whatis where` (Section 3.3 maps each); `breakpoint()` calls `sys.breakpointhook`, which honours `PYTHONBREAKPOINT`.

---

# 2. MODULE LAYOUT, REGISTRATION & EXECUTION CLASSES

`$std::debug` is a hosted, lazily loaded module (`.vlib`, capabilities `tty, fs, clock`; [`../../platform/vre/4-standard-library-as-shipped.md`](../../platform/vre/4-standard-library-as-shipped.md)); target source `vetra/std/core/debug.vtra` with parts in `vetra/std/core/debug/` ([`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) Section 3.3). It is **not** in the `$default` prelude. In `$release` builds every in-source helper (`show`, `breakpoint`, `debug_assert_*`, `$@ Snoop`) is stripped unless `$keep_debug: true` (build profile key, Section 10.3).

```vetra
$import: { $std::debug; }                            # show, breakpoint, inspect, install_traceback, post_mortem, ...
$import: { $std::debug::agent; }                     # in-process agent (Section 7)
```

| Sub-module | Responsibility | Class | Engine tie |
| :--- | :--- | :-: | :--- |
| `$std::debug::show` | `show` expression printer, `pformat`, `DbgConfig` | `COMPUTE` | engine 19.1 |
| `$std::debug::inspect` | reflection view of a value or type | `COMPUTE` | engine 19.3 |
| `$std::debug::traceback` | traceback and error-chain renderer, locals capture | `COMPUTE` (symbol resolution `ASYNC`) | engine 4, 16.6 |
| `$std::debug::snoop` | tracer: `TraceSession`, filters, sinks, `$@ Snoop` | `COMPUTE` hot path, `ASYNC` flush | hooks 6.3; engine 23 |
| `$std::debug::agent` | in-process agent, DAP extension hooks | `ASYNC` | engine 17, 21 |
| `$std::debug::postmortem` | crash handler, `post_mortem`, dump wiring | `ASYNC` | engine 16.6, 20 |
| `$std::debug::replay` | replay scopes, nondeterminism sources | `COMPUTE` | engine 3.3, 3.5 |
| `$std::debug::assertlog` | `debug_assert_*`, `dprint`, rate-limited logging | `COMPUTE` | errors library logging ring |
| `$std::debug::redact` | `Redactor`, rules, sink gate | `COMPUTE` | engine 19.1, 20.2, 21.2 |

---

# 3. INTERACTIVE STEPPING: IN-SOURCE BREAKPOINT HOOK, REPL COMMANDS, pdb / ipdb / pudb COMMAND MAP

## 3.1 The in-source `breakpoint()` hook

Python's `breakpoint()` (PEP 553) is a call that stops in the configured debugger; `sys.breakpointhook` and `PYTHONBREAKPOINT` choose which. Vetra's engine already proposes an in-source statement form `$breakpoint(condition <- expr);` (engine 25.4, `R2-B5-01`). This library adds the **function** form and the hook, so a program, a test or an embedding host can decide what "stop here" means.

```vetra
$fn: "breakpoint"() -> $void;                                   # unconditional, same as the statement form without a condition
$fn: "breakpoint_if"(bool cond) -> $void;                       # cond is evaluated first; false does nothing
$fn: "set_breakpoint_hook"(BreakpointHook h) -> BreakpointHook; # returns the previous hook (sys.breakpointhook parity)
$type: BreakpointHook <- Fn[(&StopContext) -> BreakpointAction];

$enum: BreakpointAction : u8 { Stop = 0, Continue = 1, DumpAndContinue = 2, LogAndContinue = 3, Abort = 4 }
$struct: StopContext { str file; u32 line; str function; u64 routine_id; bool has_tty; bool client_attached; }
```

Environment control, read **once at start-up** from the launcher environment (proposed addition to the environment-variable table, CLI 1.4, `R13-DBG-02`):

| `VETRA_BREAKPOINT` | Behaviour of `breakpoint()` | Python analogue |
| :--- | :--- | :--- |
| unset | `repl` when a controlling terminal exists, otherwise `log` | `PYTHONBREAKPOINT` unset: `pdb.set_trace` |
| `off` | no-op (zero instructions after the first test; production setting) | `PYTHONBREAKPOINT=0` (verified) |
| `repl` | raises the engine's `Entry` stop: the `vetra debug` REPL takes over (CLI 2.2) | `pdb` |
| `tui` | same, full-screen front end of the debugger (`vetra debug --tui`, proposed `R13-DBG-04`) | `pudb.set_trace` |
| `dap` | pauses and waits for the attached DAP client (Section 7); without a client, `log` | `debugpy.breakpoint()` |
| `core` | writes a `.vdump` and continues (`DumpAndContinue`) | none (closest: `faulthandler.dump_traceback`) |
| `log` | prints the location and a short traceback to stderr and continues | `logging` + `traceback.print_stack` |
| `<module::function>` | calls that `BreakpointHook` (resolved at link time) | `module.callable` |

| Rule | Definition |
| :-: | :--- |
| B1 | the hook is consulted at **run time per hit**; the call site costs one load and one compare while `off` |
| B2 | `$release` strips `breakpoint()` completely (a `$release` image with a breakpoint is `W_DEBUG_BREAKPOINT_IN_RELEASE`); `$keep_debug: true` keeps it |
| B3 | a stopping action without a terminal and without an attached client **never blocks**: it degrades to `log` and reports `ERR_DEBUGLIB_BREAKPOINT_HOOK_INVALID` (warning severity) once |
| B4 | the hook runs on the calling routine; the engine's stop machinery (breakpoint patch commit, top-half) is unchanged (engine 2.1) |
| B5 | a bad `VETRA_BREAKPOINT` value is `ERR_DEBUGLIB_BREAKPOINT_HOOK_INVALID` at start-up and the mode becomes `log` |

## 3.2 Stepping and REPL commands (link, not redefinition)

The command set (`run`, `start`, `step`, `next`, `finish`, `until`, `rstep`, `rcont`, `break`, `tbreak`, `watch`, `catch`, `bt`, `frame`, `up`, `down`, `info locals`, `print`, `display`, `list`, `commands`, `source`, `define`, ...) is **CLI Section 2.2.1-2.2.3** and is implemented over the `DebugSession` API of engine Section 24. Programmatic stepping from library code goes through that API:

```vetra
$async $fn: "run_to_line"($ref DebugSession s, str file, u32 line) -> Result[StopEvent, DebugError];   # temporary breakpoint + resume (engine 17.3 `run_to`)
$async $fn: "step_n"($ref DebugSession s, u64 handle_id, u32 n, StepScope scope) -> Result[StopEvent, DebugError];
```

Both are thin compositions of `set_breakpoint`, `resume`, `step`; they exist so test code and scripts (`vetra debug --batch --init script.vdbg`) do not repeat the loop.

## 3.3 Command map: pdb, ipdb and pudb to the `vetra debug` REPL

The `pdb` column lists the commands present in the `pdb.Pdb` class on the checked host (Python 3.14.4). The Vetra column names the REPL command of CLI Section 2.2 (no new command is invented here). gdb / lldb / WinDbg / jdb parity is engine 17.3.

| pdb command (aliases) | Action | `vetra debug` REPL | Notes |
| :--- | :--- | :--- | :--- |
| `s`, `step` | step into | `step` | `rstep` is the reverse form (needs `--ttd`) |
| `n`, `next` | step over | `next` | |
| `c`, `cont`, `continue` | continue | `cont` | `rcont` reverse |
| `r`, `return` | run until the current function returns | `finish` | `finish` also prints the returned value; pdb's `rv` / `retval` shows the last return value: `print $_retval` is not defined, use `finish` |
| `unt`, `until [n]` | run to a later line / out of a loop | `until <loc>` | |
| `j`, `jump n` | set the next line | `jump <loc>` | unsafe, needs `--unsafe-debug` |
| `b`, `break [loc[, cond]]` | set breakpoint | `break <loc> [if <expr>]` | |
| `tbreak` | one-shot breakpoint | `tbreak` | |
| `cl`, `clear`, `d`, `disable`, `enable`, `ignore`, `condition` | manage breakpoints | `delete`, `disable`, `enable`, `ignore N COUNT`, `condition N expr` | |
| `commands n` | action list on a breakpoint | `commands <N> ... end` | |
| `a`, `args` | arguments of the current function | `info args` | |
| `p expr`, `pp expr` | print / pretty-print | `print <expr>` | pretty form is the default for composite values (engine 19.1) |
| `whatis expr` | type of an expression | `whatis <expr>` (and `ptype`) | |
| `display`, `undisplay` | re-evaluate after each stop | `display`, `undisplay N` | |
| `l`, `list`, `ll`, `longlist` | source view | `list [loc]` | |
| `source expr` | source of an object | `list <function>` | |
| `w`, `where`, `bt` | stack trace | `bt [N] [full]` | `full` adds locals (rich-traceback style) |
| `u`, `up`, `down` | move in the stack | `up`, `down`, `frame <N>` | |
| `interact` | open an interactive prompt in the frame | `print`/`set var` inside the REPL (no nested interpreter) | |
| `debug expr` | debug a call recursively | `step` into the call; nested sessions are not provided | |
| `run`, `restart` | restart the program | `run [ARGS]` | |
| `exceptions` | list chained exceptions (recent Python versions) | `catch error <E####>` and `bt` of an `ErrorChain` (engine 20.1) | |
| `q`, `quit`, `exit` | quit | `quit`, `kill` | |
| `alias`, `unalias` | command aliases | `define <name> ... end` | |
| `h`, `help` | help | `help` | |

| Front end | What it is | Vetra answer |
| :--- | :--- | :--- |
| ipdb | pdb on the IPython shell: completion, history, colour, `%debug` magic | the `vetra debug` REPL editor already completes, keeps history and colours (CLI 2.2); no separate package |
| pudb | full-screen terminal UI: source, stack, variables, breakpoints side by side; also usable over SSH | `vetra debug --tui` (proposed, `R13-DBG-04`): a front end over `DebugSession` built with [`../devtools/std-devtools-tui-library.md`](../devtools/std-devtools-tui-library.md); remote form = the authenticated agent (Section 7) |

---

# 4. QUICK INSPECTION: `show` EXPRESSION PRINTER, PRETTY FORMATTING, `inspect`

## 4.1 `show(expr)` (icecream `ic`, Rust `dbg!`)

`show` is a compiler intrinsic over expressions (like the assertions of the testing library): it evaluates its argument(s) exactly once, prints `expression text = value` with the source location to the configured sink, and **returns the value unchanged**, so it can be wrapped around any sub-expression.

```vetra
$fn: "show"[T: Debug](T value) -> T;                                  # intrinsic: prints `[file:line] <expr text> = <value>`, returns `value`
$fn: "show_all"[T: DebugTuple](T values) -> T;                        # several expressions: `show(a, b)` lowers to show_all((a, b)); prints one line per expression
$fn: "show_here"() -> $void;                                          # prints `[file:line] function` (no value): "did we get here"
$fn: "show_if"[T: Debug](bool cond, T value) -> T;                    # prints only when cond is true; always returns value
$fn: "show_configure"(DbgConfig cfg) -> DbgConfig;                    # returns the previous configuration
$fn: "show_enabled"(bool on) -> bool;                                 # runtime switch (icecream `ic.disable()` / `enable()`); returns the previous state

$struct: DbgConfig {
    str  prefix;               # default "[" ... see format; icecream default `ic| `
    bool include_location;     # file:line, default true
    bool include_function;     # enclosing function name, default false
    bool include_time;         # RFC 3339 timestamp (off: not deterministic)
    u32  max_width;            # wrap width for pretty values, default terminal width or 100
    DbgSink sink;              # Stderr (default), Stdout, File(path), Ring(capacity), Custom(Fn[(&str) -> $void])
    bool color;                # default: terminal without NO_COLOR
    RedactPolicy redact;       # Section 12, default Standard
}
```

Output format (normative; the golden form used by the tests):

```text
[src/pricing.vtra:12] price = 100
[src/pricing.vtra:12] rate = 0.15
[src/pricing.vtra:13] price * (1 - rate) = 85.0
```

| Rule | Definition |
| :-: | :--- |
| S1 | the expression text is the **source text of the argument** from the span table; it is normalised only by collapsing a run of whitespace/newlines to one space; it is never reconstructed from the AST (so comments and spelling survive) |
| S2 | the value is rendered with its `Debug` form through the engine rules of 19.1 (`Option`, `Result`, enums with discriminants, tensors by shape, `$handle` state, secrets redacted); long values wrap at `max_width` using the pretty printer of 4.2 |
| S3 | `show` evaluates its argument **once** and returns the value by move (`T` by value) or by reference when the argument is a place expression of reference type; it never clones to print: rendering borrows the value before the move |
| S4 | in `$release` the call is replaced by its argument (identity); `show_here` and `show_all` vanish; this is checked by a disassembly test (Section 18) |
| S5 | output order across routines is the order of `show` calls on the shared sink (one atomic write per call, no interleaving inside a call); with `include_time` off, output is deterministic for a deterministic program (rule D6 of the testing library) |
| S6 | when span information is missing (a stripped build with `$debug: none`), the expression text is `<expr>` and `ERR_DEBUGLIB_DBG_SOURCE_UNAVAILABLE` is counted once in the session statistics: the value is still printed |
| S7 | the sink write is best-effort: a failing sink never panics the program (`ERR_DEBUGLIB_TRACE_SINK_FAILED` is recorded, not raised) |

## 4.2 Pretty formatting

```vetra
$fn: "pformat"[T: Debug]($ref T value, PrettyConfig cfg) -> str;           # COMPUTE: width-aware layout (Wadler-Leijen style)
$struct: PrettyConfig { u32 width; u32 indent; u32 max_depth; u32 max_items; u32 max_str; bool sort_keys; bool show_types; RedactPolicy redact; }
```

| Rule | Definition |
| :-: | :--- |
| P1 | layout is a pure function of `(value, cfg)`: the same value and config give byte-identical text on every platform (map keys in `Ord` order when `sort_keys`, otherwise insertion order stated in the header comment) |
| P2 | cycles and shared substructure: a back reference prints `<cycle: path>` and a repeated `Shared[T]` prints `<shared #n>` after the first expansion |
| P3 | limits (`max_depth` 8, `max_items` 64, `max_str` 512 by default) are applied before layout and each truncation prints the omitted count (`... 1 936 more`) |
| P4 | a user `Debug` implementation that panics or exceeds `5 ms` is replaced by `<debug failed: E####>` (the engine formatter limit, 19.3) |
| P5 | secrets: rendered as `<redacted>` (Section 12); never partially |

`pformat` is the shared renderer of `show`, the traceback locals view (Section 5), tracer variable lines (Section 6) and the testing library's failure operands ([`std-testing-library.md`](std-testing-library.md) 4.1).

## 4.3 `inspect(value)` (rich `inspect`, `dir()`/`help()`)

`inspect` renders the **shape** of a value or a type from reflection (`$std::reflect`): kind, size and alignment, fields with types and offsets, implemented traits, methods with signatures, `$doc` text, and, for buffers and tensors, the `$vmem` tier and strides.

```vetra
$struct: InspectOpts { bool methods; bool docs; bool private; bool traits; bool layout; bool value; bool all; u32 max_depth; }
$fn: "inspect"[T]($ref T value, InspectOpts opts) -> $void;                      # prints to the DbgConfig sink
$fn: "inspect_type"[T](InspectOpts opts) -> str;                                  # a type without a value
$fn: "describe"[T]($ref T value) -> InspectReport;                                # structured form for tools
$struct: InspectReport { str type_name; u64 size; u64 align; Option[str] vmem_tier; $list[FieldInfo] fields; $list[MethodInfo] methods; $list[str] traits; Option[str] doc; Option[str] value_text; }
$struct: FieldInfo { str name; str type_name; u64 offset; u64 size; bool is_private; Option[str] value_text; }
$struct: MethodInfo { str name; str signature; Option[str] doc; }
```

`private` shows fields of types from other modules only when the caller is in the same package (the engine's rule for anti-dunder members, 19.1, extends here: `$_x` / `x_$` members appear only to the owning class's frames). `value` shows the rendered value; `all` turns on every option (rich `all=True`).

---

# 5. RICH TRACEBACKS WITH LOCALS

`$std::errors` provides `Backtrace`, `ErrorChain` and `DiagnosticReport` ([`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md)); the engine unwinds and pauses at the first chance (engine 4, 16.6, 20.1). This section renders a captured failure for a human or a log pipeline.

```vetra
$struct: TracebackConfig {
    bool  show_locals;            # default false (locals can hold secrets; see D4)
    u32   locals_max_length;      # items per collection, default 10
    u32   locals_max_string;      # bytes per string, default 80
    bool  locals_hide_dunder;     # hide engine-reserved names, default true
    u32   context_lines;          # source lines around each frame, default 3 (rich `extra_lines`)
    u32   max_frames;             # default 100: keep the first 50 and the last 50 and elide the middle with a count
    Slice[str] suppress;          # module path globs whose frames are folded into `... N frames in <module>`
    u32   width;                  # default terminal width or 100
    bool  show_chain;             # render ErrorChain causes ("caused by") and `$recover` boundaries, default true
    bool  color;                  # terminal without NO_COLOR
    TracebackSink sink;           # Stderr, Stdout, File(path), Json, Html, Custom
    RedactPolicy redact;          # Section 12
}

$fn: "render_traceback"($ref Backtrace bt, $ref ErrorChain chain, $ref TracebackConfig cfg) -> str;      # COMPUTE
$async $fn: "install_traceback"(TracebackConfig cfg) -> Result[RemovableHandle, DebugLibError];          # installs the panic/uncaught-error renderer (rich `traceback.install`)
$fn: "capture_locals"($ref Frame f, $ref TracebackConfig cfg) -> $list[(str, str)];                      # (name, rendering) pairs after redaction
```

| Rule | Definition |
| :-: | :--- |
| T1 | locals are captured **at the panic / error construction point**, not after unwinding (after unwinding they are gone): the panic hook calls `capture_locals` on each frame of the bounded walk (`<= 128` frames, errors library) while the frames are still live. This needs debug info (`$debug: full`); without it the traceback shows frames without locals and notes `locals: no debug info` |
| T2 | capture is **bounded** by the limits above and by a total budget of `64 KiB` per traceback; the cost is paid only on the failure path, never on the success path |
| T3 | every local passes the redactor (Section 12) **before** rendering; a value that cannot be proven non-secret by type (`$secret`, `Zeroizing`, `SecretKey`, `$tier1_secure_sram`) or by name/value rules is rendered by type only when `redact.mode == Strict` |
| T4 | the layout follows `DiagnosticReport` (headline with the registry code `E####` and `error_id`, `--> file:line:col`, source excerpt with a caret, `help:` lines) and then lists frames from the innermost outward with locals as a table; ASCII-only fallback when `color == false` or `NO_COLOR` is set (the devtools renderer, [`../devtools/std-devtools-library.md`](../devtools/std-devtools-library.md) Section 2.1) |
| T5 | an `ErrorChain` is rendered as `error: <top>` then `caused by:` entries oldest-last; a panic that unwound through a `$recover` shows the boundary as `recovered at file:line` |
| T6 | `Json` sink emits one object per failure: `{ "code", "error_id", "message", "frames": [{ "function", "file", "line", "locals": [{ "name", "value" }] }], "chain": [..] }` (keys sorted; no locals unless `show_locals`) |
| T7 | a render failure never masks the original failure: `ERR_DEBUGLIB_TRACEBACK_RENDER_FAILED` is attached as a secondary line and the plain `Backtrace` is printed |
| T8 | `install_traceback` composes with other panic hooks through the hooks library (`register_panic_hook`, [`std-hooks-library.md`](std-hooks-library.md) 6.6): ordering by priority, removable handle, never replacing a hook it did not install |

Interaction: `show_locals` on the **post-mortem** path (Section 8) reads locals from the `.vdump` instead (engine 20.3), under the same redaction.

---

# 6. TRACING WITHOUT PAUSING (`$@ Snoop`, FILTERS, SINKS)

PySnooper prints a play-by-play of one function: each executed line, each new or modified variable, the return value and the elapsed time, by decorating the function. Vetra's tracer has the same user experience on the hooks library's trace events ([`std-hooks-library.md`](std-hooks-library.md) 6.3: `Call`, `FnReturn`, `Line`, `Branch`, `Raise`, ...), with the cost model of `sys.monitoring` (events enabled **per function**) rather than `sys.settrace` (a global per-line callback; measured 7x on a tight loop on the checked host).

## 6.1 The decorator and the session

```vetra
$dec: "Snoop"(u32 depth <- 1, Slice[str] watch <- [], bool watch_explode <- false, str prefix <- "", bool thread_info <- false,
              bool relative_time <- false, bool normalize <- false, u32 max_variable_length <- 100, TraceSinkSpec output <- TraceSinkSpec::Stderr) for [Function, Routine, UsageBlock] {
    $around($proceed): {
        $var: TraceGuard g <- TraceSession::begin_scoped($ctx.target_id, SnoopOptions { depth, watch, watch_explode, prefix, thread_info, relative_time, normalize, max_variable_length, output });
        $ret $proceed();                        # events of the target (and callees to `depth`) go to the sink while `g` lives
    }
}
```

```vetra
$@ Snoop(depth: 1, watch: ["results"])
$fn: "transform_data"(Slice[i32] items) -> Vec[i32] {
    $var: Vec[i32] results <- Vec::new();
    $for ($var: i32 item in items) { results.push(item * 2); }
    $ret results;
}
```

Output (normative format; `normalize: true` removes the time column and addresses so the text can be a golden snapshot):

```text
[trace] call transform_data(items = [1, 2, 3])
[trace]   line src/t.vtra:2   $var: Vec[i32] results <- Vec::new();
[trace]     new  results = []
[trace]   line src/t.vtra:3   $for ($var: i32 item in items) { results.push(item * 2); }
[trace]     new  item = 1
[trace]   line src/t.vtra:3   ...
[trace]     mod  results: [] -> [2]
[trace]   return transform_data -> [2, 4, 6]   (elapsed 0.8 us)
```

| Rule | Definition |
| :-: | :--- |
| N1 | `new` / `mod` lines report **changes** of the traced scope's locals and of `watch` expressions between line events (PySnooper `New var:` / `Modified var:`); comparison is by rendered value (`pformat`, same limits) so unprintable internals never differ spuriously; a `watch` expression is evaluated in the engine's **pure mode** (no side effects, engine 19.2) |
| N2 | `watch_explode` expands the fields of a watched value one level and reports field-wise changes (PySnooper `watch_explode`) |
| N3 | `depth: n` traces callees to `n` levels below the target (PySnooper `depth`); frames beyond are folded into `call ... (not traced)` lines |
| N4 | `normalize: true`: no timestamps, no elapsed times, no addresses, file paths relative to the package root: output is a pure function of the program's behaviour (rule D6 of the testing library) |
| N5 | variables of type `$secret` and values matching redaction rules print as `<redacted>` (Section 12); a **change** in a redacted variable prints `mod  password: <redacted>` without the length |
| N6 | the session object is dropped (RAII) at the end of the call even on `$panic` or error unwinding; probes are removed in reverse order; a leaked session is reported by the end-of-test leak check |

## 6.2 Cost model (why it is cheap off and cheap-ish on)

1. **Probes are compiled only into selected functions.** `$@ Snoop` and the filter set (6.3) name the targets at compile or link time; every other function has no probe (the same mechanism as hooks, [`std-hooks-library.md`](std-hooks-library.md) 2.3: code patched on enable, restored on disable).
2. A disabled session is **zero instructions** in unselected code; in a selected function an inactive probe is one predicted-not-taken branch.
3. An active line probe appends a fixed-size record `(function_id, line, tc_coord)` into a per-routine SPSC ring (the profiler's span-ring design, [`std-profiler-library.md`](std-profiler-library.md) 15.2); rendering (`pformat`, redaction) happens on the **collector** routine, not the traced one, except for `watch` values which are snapshotted by value at the probe (bounded `max_variable_length`).
4. Overflow policy: `Drop` (default; count reported as `ERR_DEBUGLIB_TRACE_OVERFLOW` warning) or `Block` (back-pressure on the traced routine; only for tests where completeness beats speed).
5. Budget: a tracer honours the session `profile_overhead_pct` throttle (engine 23): it never drops the target's work; it samples (`1/N`) instead.

## 6.3 Filters

A filter chooses what is traced without editing the source (`vetra run --trace "<filter>"`, proposed `R13-DBG-05`, and `TraceSession::begin`).

```ebnf
filter_expr  = or_f ;
or_f         = and_f , { "or" , and_f } ;
and_f        = not_f , { "and" , not_f } ;
not_f        = [ "not" ] , atom ;
atom         = "(" , filter_expr , ")" | pred ;
pred         = "fn" , "(" , glob , ")"                       (* function path glob: `net::codec::*` *)
             | "module" , "(" , glob , ")"
             | "file" , "(" , glob , [ ":" , line_range ] , ")"
             | "depth" , "(" , cmp , int , ")"               (* relative to the entry function: depth(<=2) *)
             | "event" , "(" , ev , { "," , ev } , ")"       (* call | return | line | branch | raise | yield *)
             | "when" , "(" , pure_expr , ")"                (* evaluated in pure mode at call entry, e.g. when(len(items) > 100) *)
             | "sample" , "(" , int , ")"                    (* trace 1 of every N calls *)
             | "routine" , "(" , int , ")" ;                 (* only this routine id *)
cmp          = "<" | "<=" | "==" | ">=" | ">" ;
line_range   = int , "-" , int ;
```

A malformed filter is `ERR_DEBUGLIB_TRACE_FILTER_SYNTAX` (exit `2` at the CLI). Line and variable events require debug info (`$debug: lines` at least); a filter asking for them on a build without it is `ERR_DEBUGLIB_TRACE_NO_DEBUG_INFO` (call and return events still work).

## 6.4 Sinks

```vetra
$enum: TraceSinkKind : u8 { Stderr = 0, Stdout = 1, File = 2, Ring = 3, JsonLines = 4, ChromeTrace = 5, Ttd = 6, Custom = 7 }
$struct: TraceSinkSpec { TraceSinkKind kind; Option[str] path; Option[u64] ring_events; Option[u64] rotate_bytes; }
$trait: TraceSink {
    $fn: "write"(&mut self, $ref TraceEvent e) -> Result[$void, DebugLibError];       # called on the collector routine
    $async $fn: "flush"(&mut self) -> Result[$void, DebugLibError];
}
$struct: TraceEvent { u64 seq; u64 tc_coord; u64 routine_id; TraceEventKind kind; str function; str file; u32 line; $list[(str, str)] vars; Option[str] value; }
```

| Sink | Behaviour |
| :--- | :--- |
| `Stderr` / `Stdout` / `File` | the text format above; `File` rotates at `rotate_bytes`; lines are atomic (`write` per event) |
| `Ring` | in-memory **flight recorder** of the last `ring_events` events; dumped by the crash handler (Section 8) or `TraceSession::dump_ring`; survives into the `.vdump` as the trace tail (engine 20.2) |
| `JsonLines` | one JSON object per event; keys sorted; schema `vtrace-events/1` (`R13-DBG-08`) |
| `ChromeTrace` | spans for call/return pairs in Chrome Trace JSON, same exporter as the profiler (profiler 11C) |
| `Ttd` | events are written into the TTD recording as annotations (`ttd save`, CLI 2.2.1) so reverse debugging shows the play-by-play |
| `Custom` | a user `TraceSink` implementation |

## 6.5 Trace sessions API

```vetra
$cls: "TraceSession" {
    $static $mtd: "begin"(TraceFilter f, TraceSinkSpec sink, TraceLimits limits) -> Result[TraceSession, DebugLibError];   # ERR_DEBUGLIB_TRACE_ALREADY_ACTIVE when a conflicting session owns the probes
    $static $mtd: "begin_scoped"(u64 target_id, SnoopOptions o) -> TraceGuard;
    $mtd: "pause"();   $mtd: "resume"();                     # keeps probes, stops recording
    $mtd: "stats"() -> TraceStats;                           # events, drops, redactions, overhead_pct
    $mtd: "dump_ring"(str path) -> $handle[Result[$void, DebugLibError]];
    $mtd: "end"() -> $handle[Result[TraceStats, DebugLibError]];      # flush, remove probes, return statistics
}
$struct: TraceLimits { u32 depth; u64 max_events; u32 max_variable_length; bool block_on_overflow; u32 sample_one_in; }
$struct: TraceStats { u64 events; u64 dropped; u64 redactions; f64 overhead_pct; }
```

Conflicting sessions: two sessions may trace the same function only when their event sets are compatible (the hooks library's tool-id model: one owner per event bit and per function, [`std-hooks-library.md`](std-hooks-library.md) 6.3); otherwise `ERR_DEBUGLIB_TRACE_ALREADY_ACTIVE` (the exact conflict `sys.settrace` and coverage tools had in Python, now explicit).

## 6.6 Relation to the profiler and the engine tracing interface

Tracing answers "what happened, in order" (events, variables); profiling answers "where did time go" (samples, spans). They share collectors and sinks: the `ChromeTrace` sink and the span begin/end of the profiler (`span_begin` / `span_end`, profiler 11C) produce the same file format; the engine's sampling and PMU facilities (engine Section 23) are not repeated.

---

# 7. REMOTE, CONTAINER & IDE DEBUGGING: THE IN-PROCESS AGENT AND DAP HOOKS

debugpy lets a running Python process listen for an IDE (`listen`, `wait_for_client`, `breakpoint`). Vetra's equivalent is the **in-process agent** named in engine 21.1 (the target links `$std::debug::agent`; commands arrive over a `$chan` or socket; used where ptrace is blocked, e.g. hardened `$release` containers). The protocol layer (DAP, GDB-RSP, native session channel) is engine Section 17; the security model is engine 21.2.

```vetra
$struct: AgentConfig {
    AgentTransport transport;            # LoopbackTcp(port) | UnixSocket(path) | Stdio
    Option[u16]    port;                 # loopback only; 0 = pick a free port and report it
    Option[str]    socket_path;          # for UnixSocket; permissions 0600, peer credentials checked
    AgentAuth      auth;                 # MutualTls(cert_ref) | PeerCredential | Token(token_ref); never `None`
    Duration       token_ttl;            # default 8 h (engine 21.2)
    Slice[AgentScope] scopes;            # read | control | write_mem | inferior_call | dump  (default: read, control)
    bool           preregister_breakpoints_only;   # default true in $release: the agent patches only locations registered by the program
    Slice[str]     source_map;           # "FROM=TO" path remaps for containers (CLI --source-map)
}

$async $fn: "listen"(AgentConfig cfg) -> Result[AgentHandle, DebugLibError];          # starts the agent; returns the bound endpoint (`AgentHandle::endpoint`)
$async $fn: "wait_for_client"(AgentHandle h, Duration timeout) -> Result[ClientInfo, DebugLibError];     # blocks only the calling routine
$fn: "agent_breakpoint"(AgentHandle h) -> $void;                   # `breakpoint()` for the agent: pause and wait for the client
$fn: "register_breakpoint_site"(AgentHandle h, str file, u32 line, str label) -> Result[u32, DebugLibError];   # pre-registered site (needed under hardened builds)
$cls: "AgentHandle" { $mtd: "endpoint"() -> str; $mtd: "clients"() -> $list[ClientInfo]; $mtd: "stop"() -> $handle[$void]; }
$struct: ClientInfo { str peer; str identity; $list[str] scopes; str adapter_name; }
```

| Rule | Definition |
| :-: | :--- |
| A1 | **Never network-open.** The agent binds only `127.0.0.1` / `::1` or a Unix socket. A non-loopback bind is not an option of `AgentConfig`; `ERR_DEBUGLIB_AGENT_BIND_DENIED` is returned if a transport resolves to a non-loopback address (this matches `--dap-port`, CLI 2.1). Remote access is by SSH tunnel, a container port published to the host loopback, or a Unix socket shared as a volume (correction D7) |
| A2 | **Authenticated always.** `auth` has no `None` variant: mutual TLS, Unix peer credentials, or a scoped, expiring token held in a `$secret` (engine 21.2). A client without credentials gets `ERR_DEBUGLIB_AGENT_AUTH_REQUIRED` and the connection closes before any protocol byte is parsed |
| A3 | **Scopes.** a client holds a subset of `read`, `control`, `write_mem`, `inferior_call`, `dump`; the default is `read` + `control`; `write_mem` and `inferior_call` need an explicit grant in `AgentConfig.scopes` and are audited (`vetra/auditRead`, engine 21.2) |
| A4 | **Release builds.** a `$release` image contains the agent only when built with the `agent` feature (`@cfg(feature = "debug_agent")`); calling `listen` otherwise is `ERR_DEBUGLIB_AGENT_NOT_ENABLED`. Sealed code needs a debug grant (CLI Section 11.3) |
| A5 | **Wait.** `wait_for_client` parks only the calling routine; a timeout is `ERR_DEBUGLIB_AGENT_WAIT_TIMEOUT` (the program can continue, unlike debugpy where a forgotten `wait_for_client` hangs forever) |
| A6 | **Containers.** inside a container the agent listens on the container's loopback; the host reaches it by `--publish 127.0.0.1:<host>:<container>` or a mounted Unix socket; `source_map` remaps container paths to workspace paths |
| A7 | **No state mutation by default.** the agent does not enable `write_mem`, `inferior_call` or `dump` without a grant; redaction (Section 12) applies to every variable and memory read before it leaves the process |

## 7.1 DAP extension hooks

The adapter side is the engine's (engine 17.1 request catalog, CLI 2.4). The library lets an application or a library publish **custom DAP requests and events** under the `vetra/` namespace (the engine already defines `vetra/stmacHistory`, `vetra/vmemMap`, `vetra/routines`, `vetra/tcQueues`, `vetra/checkpointStatus`).

```vetra
$trait: DapExtension {
    $fn: "name"() -> str;                                             # e.g. "app/queueDepth": must start with the registered extension prefix
    $async $fn: "on_request"(&mut self, str command, $ref JsonValue args) -> Result[JsonValue, DebugLibError];
    $fn: "on_initialize"(&mut self, $ref ClientCaps caps) -> $list[str];       # capability keys this extension advertises under `capabilities.vetra`
}
$fn: "register_dap_extension"(AgentHandle h, Box[$dyn DapExtension] ext) -> Result[RemovableHandle, DebugLibError];
$fn: "emit_dap_event"(AgentHandle h, str name, JsonValue body) -> $void;        # server-initiated custom event
```

An extension runs in **pure mode** for anything reading target memory and goes through the same redaction as built-in requests; a request that throws or exceeds the evaluator budget returns a DAP error response (`ERR_DEBUG_TIMEOUT`).

## 7.2 IDE configuration (DAP clients)

The adapter is launched by `vetra debug --dap` (stdio) or reached by `--dap-port <N>` (loopback). A VS Code style launch/attach configuration for a client that supports a generic DAP adapter is plain JSON (kept as a data example; the client schema is the client's, not Vetra's):

```json
{
  "name": "Vetra: attach to agent",
  "type": "vetra",
  "request": "attach",
  "host": "127.0.0.1",
  "port": 5678,
  "sourceMaps": { "/app": "${workspaceFolder}" },
  "tokenFile": "${env:HOME}/.vetra/debug-token"
}
```

| Client | Connection |
| :--- | :--- |
| VS Code, Zed, JetBrains | adapter command `vetra debug --dap` (stdio) or attach over loopback / tunnel |
| Neovim (`nvim-dap`), Emacs (`dap-mode`) | adapter executable `vetra debug --dap`; same capability set |
| gdb / lldb | RSP compat stub of the engine (17.2), reduced capabilities |

---

# 8. POST-MORTEM DEBUGGING AND THE CRASH HANDLER

Python offers `python -m pdb script.py` (enter the debugger when the script ends with an uncaught exception) and `pdb.post_mortem()`/`pdb.pm()` (debug the traceback of the last exception). Vetra's post-mortem model is stronger because the engine can capture state at the **first chance** (before unwinding) and write a full `.vdump` (engine 16.6, 20); this section is the in-program policy and API.

```vetra
$enum: CrashAction : u8 { PrintTraceback = 0, DumpCore = 1, PauseForDebugger = 2, DumpRing = 3, Abort = 4 }
$struct: CrashPolicy {
    Slice[CrashAction] actions;       # executed in order; default [PrintTraceback, DumpRing, DumpCore]
    Option[str]  dump_dir;            # default `target/crash/`; mode 0700
    DumpKind     dump_kind;           # engine DumpKind: Vdump (default), ElfCore, Minidump
    bool         pause_if_interactive;# PauseForDebugger only when a tty or an agent client exists (rule B3)
    u64          max_dump_bytes;      # default 1 GiB; larger dumps are truncated from the TTD tail, never from live state
    TracebackConfig traceback;        # Section 5
    RedactPolicy redact;              # applies to the traceback AND is asserted on the dump (engine 20.2 redaction is mandatory)
}

$async $fn: "install_crash_handler"(CrashPolicy p) -> Result[RemovableHandle, DebugLibError];
$async $fn: "post_mortem"($ref ErrorChain chain, $ref Backtrace bt) -> Result[DumpInfo, DebugLibError];      # explicit: dump now, for an error you caught (pdb.post_mortem)
$async $fn: "dump_now"(str reason, DumpKind kind) -> Result[DumpInfo, DebugLibError];                     # no error needed (a "snapshot for later")
```

| Rule | Definition |
| :-: | :--- |
| M1 | the handler runs on the **first-chance** panic hook (hooks 6.6, engine 20.1 `panic` first chance) so locals and the live frame table are intact; the dump is written by a helper routine so the failing routine's stack is not extended |
| M2 | the handler is **not re-entrant**: a panic inside the handler is `ERR_DEBUGLIB_POSTMORTEM_REENTRANT`; the second failure prints the minimal one-line message and aborts (no recursion, no allocation beyond a preallocated 64 KiB emergency buffer) |
| M3 | a dump is **always redacted** (engine 20.2: `$tier1_secure_sram`, `__vetragot__` tables, physical columns, regions tagged `secret` are zeroised in constant time before leaving the address space); the library adds the name/value rules of Section 12 to anything it serialises itself (ring, locals) |
| M4 | `dump_dir` is created `0700` and files `0600`; the dump file name is `<program>-<utc>-<seed>.vdump` where `<seed>` makes names reproducible in tests |
| M5 | the TTD tail and the trace `Ring` sink (6.4) are included in the dump so the first thing a reader sees is the last `N` events |
| M6 | opening: `vetra debug --core <x.vdump>` / `DebugSession::open_core` (read-only; execution commands return `ERR_DEBUG_READ_ONLY_SESSION`; reverse commands work inside the tail), CLI 2.1 and 2.5 |
| M7 | `vetra run --core-on-abort` (CLI 2.1) installs the equivalent policy from the launcher side for programs that do not link the library |

`PauseForDebugger` with `pause_if_interactive` mirrors `python -m pdb`: when a developer runs the program in a terminal, a crash opens the REPL on the dead state; in CI it silently writes the dump instead.

---

# 9. CORE, DUMP & CHECKPOINT INSPECTION (LINKS)

This library defines no new dump or checkpoint format. The table is the navigation map.

| Artifact | Written by | Opened with | Specified in |
| :--- | :--- | :--- | :--- |
| `.vdump` (ELF core + `vetra.json` + TTD tail) | crash handler (Section 8), `dbg.dump_core`, `vetra run --core-on-abort` | `vetra debug --core x.vdump`, `DebugSession::open_core` | engine 20.2, 20.3; CLI 2.5 |
| ELF core, Windows minidump, Mach-O core | kernel / OS tools | same | engine 20.2 |
| `.vcore` (runtime core on abort) | `vetra run --core-on-abort` | `vetra debug --core <core.vcore> <app_bin>` | CLI 2.1 |
| TTD recording `.vttd` | `vetra debug --ttd --record-to`, `ttd save`, Section 11 | `vetra debug --replay trace.vttd` | engine 3.3, 3.5; CLI 2.1 |
| Checkpoint slot and bundle `.vckpt` | `vetra run --ckpt-enable`, `vetra checkpoint` | `vetra debug --ckpt <CKPT_ID>` (state decrypted inside the host controller, never exposed), `vetra checkpoint inspect` | CLI 4-5 |
| Trace ring dump / JSON Lines trace | Section 6 sinks | any text tool; `ChromeTrace` in a trace viewer | this document, profiler 11C |

Library helpers for programs that inspect artifacts programmatically:

```vetra
$async $fn: "open_dump"(str path) -> Result[DebugSession, DebugError];                  # read-only session (engine open_core)
$async $fn: "summarize_dump"(str path, $ref TracebackConfig cfg) -> Result[str, DebugLibError];      # headline, registry code, top frames, tail events: the "first page" of a crash report
```

`summarize_dump` renders through the same redactor and traceback renderer as live failures, so a crash report attached to a ticket cannot contain more than the live console would have shown.

---

# 10. ASSERTION & LOG HELPERS

## 10.1 `debug_assert_*`

The conventions define `$debug_assertions` in build profiles; these helpers are assertions that exist **only** when it is on (`$dev`, `test`), cost nothing in `$release`, and, unlike the test assertions, are ordinary panics (not test failures).

```vetra
$fn: "debug_assert"(bool cond, str msg = "") -> $void;
$fn: "debug_assert_eq"[T: PartialEq + Debug](T left, T right, str msg = "") -> $void;      # prints both values (redacted) on failure
$fn: "debug_assert_ne"[T: PartialEq + Debug](T left, T right, str msg = "") -> $void;
$fn: "debug_unreachable"(str msg = "") -> !;                                               # `$unreachable` with a message in debug builds; UB hint in release is NOT used
$fn: "debug_todo"(str msg = "") -> !;
$fn: "debug_assert_with_state"(bool cond, Fn[() -> str] state_dump) -> $void;              # `state_dump` runs only on failure, output goes through the redactor
```

| Rule | Definition |
| :-: | :--- |
| G1 | operands are evaluated exactly once and only when `$debug_assertions` is on; `Debug` rendering happens on failure only |
| G2 | a failing assertion raises a `$panic` whose payload carries the expression text (span table) and the redacted operands, so the crash handler (Section 8) and the traceback (Section 5) show them without extra code |
| G3 | `debug_assert_with_state` is the "dump the interesting state on failure" idiom (replaces ad-hoc `print` before `assert`); a failing `state_dump` is `ERR_DEBUGLIB_ASSERT_DUMP_FAILED` and the assertion message is still reported |
| G4 | in `$release` all of them are removed entirely (checked by the disassembly test); in a test build they are equivalent to the engine assertions plus a panic payload |

## 10.2 Printing and rate-limited logging

```vetra
$fn: "dprint"(str text) -> $void;                              # one atomic write to the DbgConfig sink, newline appended, redaction applied
$fn: "dprint_once"(str key, str text) -> $void;                # first call per `key` prints; later calls are dropped (logging "once" idiom)
$fn: "dprint_every"(str key, u64 n, str text) -> $void;        # prints every n-th call per key
$fn: "dlog"(Level level, str message, Slice[(str, str)] fields = []) -> $void;     # structured record into the logging ring of $std::errors (not a new logging system)
```

`dlog` writes to the logging ring that `DiagnosticReport::emit` already uses ([`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md)); this library defines **no second logging framework**. `$secret` field values are redacted. The testing library captures these records with `assert_logs` ([`std-testing-library.md`](std-testing-library.md) 4.3).

## 10.3 Build-profile control

| Item | `$dev` | `test` | `$release` |
| :--- | :-: | :-: | :-: |
| `show`, `show_here`, `show_if`, `dprint*` | on | on | stripped (identity) unless `$keep_debug: true` |
| `breakpoint` | per `VETRA_BREAKPOINT` | per env | stripped (`W_DEBUG_BREAKPOINT_IN_RELEASE`) |
| `debug_assert*` | on | on | stripped |
| `$@ Snoop`, `TraceSession` | on | on | stripped unless `$keep_debug: true` and the `trace` feature |
| `install_traceback`, `install_crash_handler` | on | on | on (they are production features; locals off by default) |
| agent | on | on | only with feature `debug_agent` |

---

# 11. DETERMINISTIC REPLAY HOOKS

The engine records and replays all non-deterministic inputs of a program (syscalls, timers, `RDTSC`/`RDRAND`, interrupts, thread schedule; engine 25.2) into the `__dbg_ttd__` ring, and detects divergence (`ERR_DEBUG_TTD_DIVERGED`). The library adds the **program-visible** half: marking scopes and teaching the recorder about application-level nondeterminism.

```vetra
$struct: ReplayScope { str label; u64 start_seq; }
$fn: "record_scope"(str label) -> ReplayGuard;                 # RAII: marks "record from here" and, on drop, "end"; a TTD recording must be active (otherwise a no-op that counts a skip)
$fn: "mark_event"(str label, Slice[uint8] payload) -> $void;   # an application marker in the TTD log (queryable: `ttd goto event#N`, CLI 2.2.1)
$trait: NondetSource {
    $fn: "name"() -> str;                                       # stable id used in the recording
    $fn: "record"(&mut self) -> Vec[uint8];                     # live: capture the value as bytes
    $fn: "replay"(&mut self, Slice[uint8] bytes) -> $void;      # replay: inject the recorded bytes
}
$fn: "register_nondet_source"(Box[$dyn NondetSource] s) -> Result[RemovableHandle, DebugLibError];
```

| Rule | Definition |
| :-: | :--- |
| Y1 | library clocks (`SystemClock`), entropy (`$std::rand`-class sources), environment reads and file/socket reads are **registered sources already** (the engine records their syscalls); `NondetSource` is for **application** nondeterminism the engine cannot see (a custom hardware register read through FFI, a lock-free queue's arrival order made explicit) |
| Y2 | in replay mode `record` is never called and `replay` is called at exactly the recorded program points; a source that returns different bytes between `record` and `replay` points is detected as divergence (`ERR_DEBUG_TTD_DIVERGED`, engine) |
| Y3 | `mark_event` payloads are redacted like any serialised value and capped at `4 KiB` |
| Y4 | a failing test can request a recording on failure: the test runner (`vetra test --record-on-fail`, proposed `R13-DBG-06`) re-runs the failing item once under `--ttd` with the same seed (rule D2 of the testing library) and writes `target/test/<id>.vttd`; `vetra debug --replay` opens it. This only works because test runs are deterministic functions of `(registry, seed, threads=1)` ([`std-testing-library.md`](std-testing-library.md) 7.3) |
| Y5 | `record_scope` marks cost nothing when no recording is active (one load and a branch) |

---

# 12. REDACTION OF SECRETS

Every sink in this library (the `show` and `dprint` sink, traceback locals and chain text, tracer variable lines, `inspect` values, agent variable and memory reads, dump summaries, `mark_event` payloads, the testing library's failure reports) passes through **one** redaction engine. The engine tier already refuses secret regions (engine 19.1, 20.2, 21.2); this section is the **text-level** layer above it, closing the gap found in survey point D4 (rich prints locals verbatim).

```vetra
$enum: RedactMode : u8 { Off = 0, Standard = 1, Strict = 2 }      # Off is rejected in $release; Strict renders unknown-typed locals by type only
$struct: RedactPolicy {
    RedactMode mode;                    # default Standard
    Slice[RedactRule] rules;            # appended to the built-in set
    str placeholder;                    # default "<redacted>"
    bool keep_length_hint;              # default false: never reveal the length of a secret
}
$enum: RedactRule {
    ByType(str type_path),              # every value of this type
    ByName(str name_glob),              # variable / field / key names, case-insensitive: *password*, *token*, *secret*, *api_key*, authorization, cookie
    ByValueRegex(str pattern),          # text rendering matches: JWT (xxx.yyy.zzz base64url), `AKIA[0-9A-Z]{16}`, PEM `-----BEGIN .*PRIVATE KEY-----`, `ghp_[A-Za-z0-9]{36}`
    ByRegion(str tier_name)             # values living in a protected $vmem tier (`$tier1_secure_sram`)
}

$cls: "Redactor" {
    $static $mtd: "new"(RedactPolicy p) -> Result[Redactor, DebugLibError];                # ERR_DEBUGLIB_REDACTION_RULE_INVALID on a bad glob/regex
    $mtd: "redact_value"[T: Debug]($ref T v, str name) -> str;        # renders then redacts
    $mtd: "redact_text"(str text) -> str;                             # for already-rendered text (ByValueRegex only)
    $mtd: "is_secret_type"(str type_path) -> bool;
    $mtd: "stats"() -> RedactStats;                                   # counts per rule, for the session report
}
$struct: RedactStats { u64 by_type; u64 by_name; u64 by_value; u64 by_region; }
```

Built-in rules (always on, not removable by a user policy in `$release`):

| Built-in | Covers |
| :--- | :--- |
| types | any value with the `$secret` taint; `Zeroizing`, `SecretKey` and the secret types of [`../crypto/std-crypto-library.md`](../crypto/std-crypto-library.md); `$secret str` ([`../../conventions/strings-and-encoding.md`](../../conventions/strings-and-encoding.md)) |
| regions | `$tier1_secure_sram`, `__vetragot__` tables, physical address columns (engine 19.1, 20.2) |
| names | the default glob set above, extended by `RedactPolicy.rules` |
| values | the default regex set above (high-signal token shapes only, to keep false positives low) |

| Rule | Definition |
| :-: | :--- |
| X1 | **Fail closed.** If the redactor cannot classify a value (a `Debug` implementation panics, a regex engine budget is exceeded), the value renders as `<unprintable>`, never raw; `ERR_DEBUGLIB_REDACTION_LEAK_BLOCKED` is recorded when a sink refused text that still matched a rule after rendering |
| X2 | **Before the sink.** Redaction happens in the renderer, before bytes reach any sink or the ring; redacted text is never "un-redacted" later; the ring holds the redacted form |
| X3 | **No partial secrets.** no prefix, suffix, hash prefix or length is shown unless `keep_length_hint` (default off); the placeholder is constant |
| X4 | **Names beat types for unknown types.** a local named `password` of type `str` is redacted even though `str` is not a secret type; the cost is occasional over-redaction (`Standard`); `Strict` additionally renders every local of a type outside the allow-list by type name only |
| X5 | **Constant-time lifetime.** a `Redactor` holds no secret values, only rules; secrets already in memory are zeroised on `$drop` by their owners (engine SYNC-GATE), unaffected by rendering |
| X6 | **Audit.** each lifting of redaction by capability (engine 21.2) is an audited event; the library offers no API that lifts it |
| X7 | **Testable.** the property test of Section 18 generates random secrets in every position (locals, fields, map keys and values, error chains, `show` arguments) and asserts that no sink output contains any generated secret substring of length `>= 6` |

Residual risks (stated, not hidden): a secret that is *derived* and unnamed (an unlabelled byte vector of a key) is only caught by type or region, which is why key material types must carry the `$secret` taint; a secret split across several variables is not reconstructed; regexes catch common token shapes, not all.

---

# 13. TRACE-SESSION STATE MACHINE (`$stmac`)

One machine models a trace session (`TraceSession`), shared by `$@ Snoop`, `vetra run --trace` and the crash handler's ring. Every state is an individual `$struct` (`E4001` rule). The engine's debug-session machines (engine 16.7) model the debugger; this one models the library tracer.

```vetra
$struct: $state_trace_idle      { $id: 0; $name: "IDLE"; }
$struct: $state_trace_armed     { $id: 1; $name: "ARMED"; $probes_installed: u32; }
$struct: $state_trace_recording { $id: 2; $name: "RECORDING"; $events: u64; $dropped: u64; }
$struct: $state_trace_paused    { $id: 3; $name: "PAUSED"; }
$struct: $state_trace_flushing  { $id: 4; $name: "FLUSHING"; }
$struct: $state_trace_closed    { $id: 5; $name: "CLOSED"; $stats_ready: bool; }

$stmac: ($name <- "trace_session_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_trace_idle;
    $transition: ($from <- &$state_trace_idle,      $to <- &$state_trace_armed,     $guard <- (filter_ok == true && no_conflict == true)) { $current_state <- &$state_trace_armed; }
    $transition: ($from <- &$state_trace_armed,     $to <- &$state_trace_recording, $guard <- (first_event_seen == true))                 { $current_state <- &$state_trace_recording; }
    $transition: ($from <- &$state_trace_recording, $to <- &$state_trace_paused,    $guard <- (pause_requested == true))                  { $current_state <- &$state_trace_paused; }
    $transition: ($from <- &$state_trace_paused,    $to <- &$state_trace_recording, $guard <- (resume_requested == true))                 { $current_state <- &$state_trace_recording; }
    $transition: ($from <- &$state_trace_recording, $to <- &$state_trace_flushing,  $guard <- (end_requested == true || limits_hit == true)) { $current_state <- &$state_trace_flushing; }
    $transition: ($from <- &$state_trace_armed,     $to <- &$state_trace_flushing,  $guard <- (end_requested == true))                    { $current_state <- &$state_trace_flushing; }
    $transition: ($from <- &$state_trace_flushing,  $to <- &$state_trace_closed,    $guard <- (sinks_flushed == true && probes_removed == true)) { $current_state <- &$state_trace_closed; }
}
```

Invariants: probes are removed **before** `CLOSED` (a closed session owns no probe); `limits_hit` (`max_events`) moves to `FLUSHING` and reports; in `PAUSED` probes stay installed but no event is recorded; `trace_session_fsm` is checked with the reachability and determinism assertions of the testing library (engine 5.2).

---

# 14. ERROR ENUM `DebugLibError` (`E14570..E14587`)

> **Registry**: slot `E14570..E14589` (`DebugLibError`) is allocated in the core-std overflow band `E14000..E14999` ([`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Sections 8.2 and 8.12); 18 of 20 codes are used (`E14588`, `E14589` free). Engine failures keep `DebugError` `E9400..E9439` (reused: `ERR_DEBUG_ATTACH_DENIED`, `ERR_DEBUG_REDACTED_REGION`, `ERR_DEBUG_TIMEOUT`, `ERR_DEBUG_TTD_DIVERGED`, `ERR_DEBUG_CORE_FORMAT`, `ERR_DEBUG_READ_ONLY_SESSION`).

```vetra
@error_band("E14570..E14589")
$enum: DebugLibError : u16 {
    ERR_DEBUGLIB_DBG_SOURCE_UNAVAILABLE = 14570,     # span table missing: expression text unavailable (S6); counted, not raised
    ERR_DEBUGLIB_TRACE_FILTER_SYNTAX = 14571,        # malformed trace filter (6.3); payload: byte offset
    ERR_DEBUGLIB_TRACE_ALREADY_ACTIVE = 14572,       # a conflicting session owns the probes (6.5)
    ERR_DEBUGLIB_TRACE_SINK_FAILED = 14573,          # sink write failed (recorded; never panics the program)
    ERR_DEBUGLIB_TRACE_OVERFLOW = 14574,             # events dropped by the Drop policy (warning with the count)
    ERR_DEBUGLIB_TRACE_NO_DEBUG_INFO = 14575,        # line/variable events requested without debug info (6.3)
    ERR_DEBUGLIB_REDACTION_RULE_INVALID = 14576,     # bad glob or regex in a RedactRule
    ERR_DEBUGLIB_REDACTION_LEAK_BLOCKED = 14577,     # a sink refused text that still matched a rule (X1)
    ERR_DEBUGLIB_TRACEBACK_RENDER_FAILED = 14578,    # renderer failed; plain backtrace printed instead (T7)
    ERR_DEBUGLIB_AGENT_BIND_DENIED = 14579,          # non-loopback bind attempted (A1)
    ERR_DEBUGLIB_AGENT_AUTH_REQUIRED = 14580,        # client without valid credentials (A2)
    ERR_DEBUGLIB_AGENT_NOT_ENABLED = 14581,          # release build without the `debug_agent` feature (A4)
    ERR_DEBUGLIB_AGENT_WAIT_TIMEOUT = 14582,         # wait_for_client timed out (A5)
    ERR_DEBUGLIB_POSTMORTEM_REENTRANT = 14583,       # panic inside the crash handler (M2)
    ERR_DEBUGLIB_REPLAY_LOG_MISSING = 14584,         # replay requested but no recording is active or the log is absent
    ERR_DEBUGLIB_BREAKPOINT_HOOK_INVALID = 14585,    # bad VETRA_BREAKPOINT value or no terminal/client (B3, B5)
    ERR_DEBUGLIB_FORMATTER_FAILED = 14586,           # a user Debug/$formatter implementation panicked or timed out (P4)
    ERR_DEBUGLIB_ASSERT_DUMP_FAILED = 14587          # debug_assert_with_state state_dump failed (G3)
}
```

| Code | Severity | Raised by | Notes |
| :--- | :--- | :--- | :--- |
| `E14570`, `E14573`, `E14574`, `E14586` | counted / warning | `show`, sinks, tracer, pretty printer | never change program behaviour |
| `E14571`, `E14575` | error | `TraceSession::begin`, CLI `--trace` | CLI exit `2` for syntax |
| `E14572` | error | `TraceSession::begin` | names the owning session |
| `E14576`, `E14577` | error | `Redactor::new`, sinks | `E14577` also ends the offending write |
| `E14578` | warning | traceback renderer | secondary line |
| `E14579`, `E14580`, `E14581` | error | `agent::listen` and connection accept | before any protocol byte is parsed |
| `E14582` | error | `wait_for_client` | program may continue |
| `E14583` | fatal | crash handler | one-line message then abort |
| `E14584` | error | `record_scope`, replay | |
| `E14585` | warning (start-up) | `breakpoint` hook | degrades to `log` |
| `E14587` | warning | `debug_assert_with_state` | assertion still reported |

---

# 15. API REFERENCE (SIGNATURES)

Signatures shown in Sections 3-12 are normative; this section adds the facade and the shared types. Execution class `C` = `COMPUTE`, `A` = `ASYNC`.

```vetra
$enum: DbgSinkKind : u8 { Stderr = 0, Stdout = 1, File = 2, Ring = 3, Custom = 4 }
$struct: DbgSink { DbgSinkKind kind; Option[str] path; Option[u64] ring_events; }
$enum: TracebackSinkKind : u8 { Stderr = 0, Stdout = 1, File = 2, Json = 3, Html = 4, Custom = 5 }
$struct: TracebackSink { TracebackSinkKind kind; Option[str] path; }
$struct: TraceFilter { $list[u8] bytecode; str source; }
$fn: "parse_trace_filter"(str text) -> Result[TraceFilter, DebugLibError];                        # C
$struct: SnoopOptions { u32 depth; Slice[str] watch; bool watch_explode; str prefix; bool thread_info; bool relative_time; bool normalize; u32 max_variable_length; TraceSinkSpec output; }
$cls: "TraceGuard" { $mtd: "stats"() -> TraceStats; }                                               # ends the scoped session in $drop
$enum: TraceEventKind : u16 { Call = 0, Return = 1, Line = 2, Branch = 3, Raise = 4, Yield = 5, VarNew = 6, VarMod = 7 }   # library-level kinds over the hooks library's event bits
$fn: "frame_of"($ref Backtrace bt, u32 index) -> Option[$ref Frame];                                # C
$cls: "ReplayGuard" { }                                                                              # RAII end marker for record_scope
```

| Symbol | Class | Complexity | Thread-safety | Ownership |
| :--- | :-: | :--- | :--- | :--- |
| `show`, `show_all`, `show_if` | C | `O(rendered size)` | atomic write per call | borrows the value to render, then returns it by move (S3) |
| `pformat` | C | `O(n)` over bounded size | pure | allocates the result `str` |
| `inspect`, `describe` | C | `O(fields + methods)` | pure | borrows `value` |
| `render_traceback` | C | `O(frames x locals)` bounded | pure | borrows `Backtrace`, `ErrorChain` |
| `capture_locals` | C | `O(locals)` bounded by `64 KiB` | called on the failing routine | returns owned, already redacted text pairs |
| `install_traceback`, `install_crash_handler` | A | `O(1)` | process-wide, handle removable | the handle owns the registration |
| `TraceSession::begin` / `end` | A | probe patch commit `O(selected functions)` | one owner per event bit per function | session owns probes; `end` removes them |
| tracer hot path (line probe) | C | `<= 12 ns` append (profiler span budget) | per-routine SPSC ring | record is by value |
| `agent::listen` | A | `O(1)` | agent routine owns the transport | handle owns the endpoint |
| `post_mortem`, `dump_now` | A | `O(RSS)` streamed (engine 24.2 `dump_core`) | single writer per process (M2) | writes under `dump_dir` |
| `Redactor::redact_value` | C | `O(rendered size)` | `&self`, lock-free after construction | borrows `value`, returns an owned string |
| `register_nondet_source` | C | `O(1)` | registry lock-free read | the registry owns the boxed source |

Execution classes: `COMPUTE` for rendering, filtering, redaction, `debug_assert_*`, `show` (a sink write is a buffered append); `ASYNC` for session lifetime, agent, dumps, and file sinks' flush; no `SYNC-GATE`.

---

# 16. PARITY & MIGRATION TABLES

## 16.1 Python debugging tools -> `$std::debug`

| Python tool and idiom | Purpose | Vetra |
| :--- | :--- | :--- |
| `breakpoint()`, `import pdb; pdb.set_trace()` | stop here | `breakpoint()` (3.1) or `$breakpoint(...)` (engine 25.4) |
| `PYTHONBREAKPOINT=0` / `=ipdb.set_trace` | choose or disable the hook | `VETRA_BREAKPOINT=off|repl|tui|dap|core|log|<module::fn>` (3.1) |
| `sys.breakpointhook = f` | custom hook | `set_breakpoint_hook` |
| `python -m pdb script.py` | run under the debugger, post-mortem on crash | `vetra debug app.vtra` (CLI 2.1); `PauseForDebugger` crash action (Section 8) |
| `pdb.post_mortem()`, `pdb.pm()` | debug the last exception | `post_mortem(chain, bt)` writing a `.vdump`; open with `vetra debug --core` |
| `pdb` commands (`s n c r unt j b tbreak cl p pp w u d l ll a display commands`) | stepping, inspection | Section 3.3 map to CLI 2.2 |
| `ipdb` | pdb + IPython shell | the `vetra debug` REPL editor |
| `pudb` | full-screen TUI | `vetra debug --tui` (proposed `R13-DBG-04`) |
| `icecream.ic(x)`, `ic()` | print expression and value, return it | `show(x)`, `show_here()` |
| `ic.configureOutput(prefix=, outputFunction=, includeContext=)` | output control | `show_configure(DbgConfig)` |
| `ic.disable()` / `ic.enable()` | switch off | `show_enabled(false)` |
| `rich.print`, `rich.pretty.pprint` | pretty output | `pformat`, `show` |
| `rich.inspect(obj, methods=True, docs=, private=, all=)` | object inspection | `inspect(value, InspectOpts)` (4.3) |
| `rich.traceback.install(show_locals=True, locals_max_length=, locals_max_string=, max_frames=, suppress=)` | rich tracebacks | `install_traceback(TracebackConfig)` (Section 5), with redaction |
| `pysnooper.snoop(depth=, watch=, watch_explode=, prefix=, thread_info=, normalize=, relative_time=)` | trace one function | `$@ Snoop(...)` (6.1) |
| `sys.settrace`, `sys.setprofile` | global trace hook | `TraceSession` with filters (6.5); hooks 6.3 |
| `sys.monitoring` (3.12+) | per-function low-overhead events | the hooks library trace events; the tracer's cost model (6.2) |
| `faulthandler.enable()`, `faulthandler.dump_traceback()` | dump stacks on fatal signals | `install_crash_handler`, `dump_now` |
| `traceback.print_exc()`, `traceback.format_exception()` | render an exception | `render_traceback` |
| `logging` debug levels | diagnostic logging | `dlog` into the logging ring; `dprint_once`, `dprint_every` |
| `assert` with `python -O` stripping | debug-only checks | `debug_assert_*` (stripped in `$release`) |
| `debugpy.listen((host, port))`, `wait_for_client()`, `breakpoint()` | attach an IDE | `agent::listen`, `wait_for_client`, `agent_breakpoint` (Section 7); loopback only, authenticated |
| `debugpy --listen ... -m module` (launch under adapter) | IDE launches the program | `vetra debug --dap` / `--dap-port` (CLI 2.4) |
| `rr` (external tool; pdb has no reverse execution) | record and replay | TTD (`--ttd`, `--replay`), Section 11 |
| `tracemalloc`, `objgraph` | allocation debugging | profiler `AllocProfiler` / `LeakDetector` ([`std-profiler-library.md`](std-profiler-library.md)) |

## 16.2 Native debugger vocabulary

| Source | Command or file | Vetra |
| :--- | :--- | :--- |
| gdb | `break`, `watch`, `bt`, `info locals`, `x/16xb`, `core-file`, `record full`, Python scripting | engine 17.3 maps every one; scripting is `$std::hooks` + `dbg.*` |
| lldb | `breakpoint set`, `frame variable`, `memory read`, `process save-core`, formatters | engine 17.3; formatters = `$formatter` |
| WinDbg | `bp`, `dx`, `.dump /ma`, TTD `!tt` | engine 17.3, 20.2 |
| gdb `dprintf` / lldb breakpoint commands | print without stopping | logpoints (`$breakpoint { $log_message }`) and `$@ Snoop` |
| `strace` / `ltrace` | trace syscalls / library calls | `TraceSession` with `fn(...)` filters over the std I/O wrappers; syscall level is the engine's (engine 23) |
| Java `jdb`, JDWP | attach and step | `DebugSession` / DAP |
| Rust `dbg!`, `RUST_BACKTRACE=full`, `color-eyre`, `tracing` | print/trace/backtrace | `show`, `Backtrace::capture` and `install_traceback`, `TraceSession` / spans |
| Go `delve`, `runtime/pprof`, `log.Printf` | debugger, profiles, prints | `vetra debug`, profiler, `dprint` |

## 16.3 What is deliberately not provided

| Python feature | Reason |
| :--- | :--- |
| `pdb.set_trace()` that evaluates arbitrary statements in the paused frame by default | the REPL evaluates **expressions** in pure mode unless `--allow-inferior-calls` (engine 19.2); statement execution mutates state invisibly |
| `debugpy.listen` on a non-loopback address | A1 / A2: a network-reachable debugger is remote code execution |
| `rich` `show_locals` without redaction | D4, rule T3 |
| `sys.settrace` global per-line hook | cost and conflicts; per-function probes instead (6.2) |
| `ic()` re-reading the source file at run time | span table instead (principle 1) |
| `pudb.remote.set_trace` (unauthenticated telnet) | authenticated agent only |

---

# 17. IMPLEMENTATION STATUS

## 17.1 What exists (checked in the tree)

| Piece | Location | Status |
| :--- | :--- | :--- |
| `$std::debug` library (`show`, `inspect`, tracer, agent, crash handler, redactor) | none | **design only**; no `debug.vtra`, no CLI front end for it |
| Debug engine (`vetra debug`, `DebugSession`, DAP, TTD ring, `.vdump`) | none | **design only** (engine document) |
| **Interpreter debugger monitor** `vmtool debug` | `vetra/platform/vvm/interpreter/monitor.vtra` (1 217 lines, Vetra), spec `vetra/platform/vvm/interpreter/spec/debugger.md`, tests `vetra/tests/platform/vvm/interpreter/debugger/` (scripted sessions, `FORMAT.md`) | **implemented** for the VVM interpreter machine |
| Step hook in the machine | `vm_step`; `vm_poll` at every function entry (`SAFEPOINT`) and loop head (`OSR_ENTRY`); a pending flag ends the run loop with `RS_PAUSED` and the machine stays resumable | **implemented** |

## 17.2 What the interpreter monitor implements (precise)

`vmtool debug [run options] [--stdin FILE] [--replay-steps N] file.vmar|src.vtra [args...]` compiles a `.vtra` source or loads a container, verifies and loads it, and reads commands from standard input, one per line, until `quit` or end of input; each command is echoed after the prompt `vdb> `. Commands (from the spec): `break FUNCTION [PC]`, `break line N`, `delete [ID]`, `breakpoints`, `run`, `continue` (`c`), `stepi [N]`, `step`, `next`, `finish` (prints the returned value), `watch vN` / `unwatch` (stop when register N of the current frame changes), reverse: `rstepi [N]`, `rstep`, `rcontinue`, `goto STEP`; inspection: `bt`, `frame N`, `up`, `down`, `regs [FIRST [COUNT]]`, `print vN`, `x ADDRESS [COUNT]`, `xb ADDRESS [COUNT]`, `disasm [N]`, `counters`, `info`, `stack`, `help`. A stop prints `stopped: <reason>`, the location (`function pc=<word> line=<n> step=<n>`) and the next instruction. Stop reasons: breakpoint N, step, finish, watch, program exit with status N, program trapped, reverse, start of execution.

**Reverse execution is implemented by restart and replay**, not by a TTD ring: the machine records the results of the host natives (`open`, `read`, `write`, `close`, with the bytes a read delivered) in a bounded log while it runs; a reverse command restarts the machine (`vm_restart`: same arena, registers, frames and arguments) and runs it again to the earlier step, with natives returning the logged results (output is not repeated, input is not consumed twice); running forward again replays up to the previous frontier and goes live from there. The window is bounded by `--replay-steps N` (default 1 000 000 steps) and a 16 MiB native log.

| Engine / CLI feature | Interpreter monitor today |
| :--- | :--- |
| function and line breakpoints, `delete`, listing | yes (`break`, `breakpoints`, `delete`) |
| step in / over / out | yes (`step`, `next`, `finish`) plus `stepi` |
| watchpoint | register watch of the current frame (`watch vN`) only; no memory or hardware watchpoints |
| conditional breakpoints, ignore counts, logpoints, `commands` | not implemented |
| reverse stepping / continue | yes, restart-and-replay within a bounded window (`rstepi`, `rstep`, `rcontinue`, `goto`) |
| TTD recording to disk (`.vttd`), snapshots, backends | not implemented |
| backtrace, frame selection | yes (`bt`, `frame`, `up`, `down`) |
| expression evaluator | none: `print vN` prints a register; no Vetra expressions, no `$formatter` |
| memory read | yes (`x`, `xb`) over guest memory words/bytes |
| disassembly with source | `disasm` listing; no source interleaving |
| DAP / GDB-RSP / native channel / agent | not implemented |
| core dumps, post-mortem | not implemented |
| sanitizers, `$vmem` views, `$stmac`/`$tc` views | not implemented |
| sessions as scripts | yes: the standard input of `vmtool debug` is a script; tests assert the transcript byte for byte |

## 17.3 Relation to the library

The monitor is a **front end of the VVM machine for toolchain developers**; it is the first working piece of the engine tier. The library tier will sit on `DebugSession`, which the monitor does not implement yet. Build order (each step keeps the transcript tests green): (1) keep `vmtool debug` as the reference session; (2) implement `DebugSession` over the monitor's primitives (`mo_run`, `mo_reverse`, `mo_stop`, frame accessors) as the first back end; (3) `show` and `pformat` need only the span table and `Debug` (no debugger); (4) the tracer needs per-function probes (the machine's `vm_poll` is the natural hook); (5) agent, crash handler and redaction follow the engine's protocol layers. The test discipline of the monitor (scripted sessions with transcripts read against the program, `FORMAT.md`) is the model for the library's own debugger tests (Section 18).

---

# 18. TESTS & BENCHMARKS

Tests use the framework of [`std-testing-library.md`](std-testing-library.md); the rule is the same: every guarantee has a case that fails when the guarantee is broken.

```vetra
$test: "show_returns_value_and_prints_expression_text_and_location" {
    $var: CaptureGuard err <- CaptureGuard::stderr();
    $var: i32 v <- show(2 + 3);
    assert_eq(v, 5);
    assert_eq(err.take(), "[tests/debug_test.vtra:3] 2 + 3 = 5\n");
}

$test: "show_evaluates_its_argument_exactly_once" {
    $var: u32 calls <- 0;
    $var: u32 x <- show({ calls += 1; 7 });
    assert_eq((x, calls), (7, 1));
}

$test: "pformat_is_deterministic_wraps_and_marks_cycles" {
    $var: str a <- pformat(&nested_fixture(), PrettyConfig { width: 40, indent: 2, max_depth: 8, max_items: 64, max_str: 512, sort_keys: true, show_types: false, redact: RedactPolicy::standard() });
    $var: str b <- pformat(&nested_fixture(), PrettyConfig { width: 40, indent: 2, max_depth: 8, max_items: 64, max_str: 512, sort_keys: true, show_types: false, redact: RedactPolicy::standard() });
    assert_eq(a, b);
    assert_true(a.lines().all($lambda(l): l.len() <= 40 || l.contains("<cycle:")));
}

$test: "traceback_never_prints_a_secret_local" {
    $var: Backtrace bt <- backtrace_with_locals([("password", "hunter2-hunter2"), ("token", "ghp_0123456789abcdef0123456789abcdef0123"), ("count", "3")]);
    $var: str out <- render_traceback(&bt, &ErrorChain::empty(), &TracebackConfig { show_locals: true, ..TracebackConfig::default() });
    assert_false(out.contains("hunter2"));
    assert_false(out.contains("ghp_0123"));
    assert_true(out.contains("count = 3"));
}

$test: "redaction_property_no_generated_secret_escapes_any_sink" {
    prop::check(gen: prop::text(alphabet: "printable", len_range: 6..=40), |str s| {
        $var: SecretBox sb <- SecretBox::new(s.clone());
        $var: str all_sinks <- render_everywhere(&sb);                 # show, traceback, tracer line, inspect, chain text
        assert_false(all_sinks.contains(s.as_str()));
    });
}

$test: "snoop_reports_new_and_modified_variables_in_normalised_form" {
    $var: str trace <- snoop_capture_normalised(transform_data_example, [1, 2, 3]);
    assert_snapshot("snoop_transform_data", trace);
}

$test: "disabled_show_and_debug_assert_compile_to_nothing_in_release" {
    assert_eq(release_instruction_count(show_wrapped_function), release_instruction_count(plain_function));
}

$test: "agent_refuses_non_loopback_and_unauthenticated_clients" {
    assert_eq(agent::listen(AgentConfig { port: Some(0), ..config_on("0.0.0.0") }).await.unwrap_err(), DebugLibError::ERR_DEBUGLIB_AGENT_BIND_DENIED);
    $var: AgentHandle h <- agent::listen(loopback_config_with_token()).await?;
    assert_eq(connect_without_credentials(h.endpoint()).await.unwrap_err(), DebugLibError::ERR_DEBUGLIB_AGENT_AUTH_REQUIRED);
}

$test: "crash_handler_is_not_reentrant_and_dump_is_redacted" {
    $var: DumpInfo d <- crash_in_child_process_with_policy(CrashPolicy::default()).await?;
    assert_false(file_contains(d.path, secret_fixture_bytes()));
    assert_eq(crash_inside_handler().await.unwrap_err(), DebugLibError::ERR_DEBUGLIB_POSTMORTEM_REENTRANT);
}

$test: "trace_session_fsm_reachable_and_deterministic" {
    assert_reachable(trace_session_fsm::new(), $state_trace_closed);
    assert_deterministic(trace_session_fsm::new());
}

$bench: "show_disabled_call_site"(iterations: 10_000_000, warmup: 100_000) { black_box(show(black_box(41) + 1)); }       # budget: 0 added instructions in release
$bench: "snoop_line_probe_append"(iterations: 1_000_000, warmup: 10_000) { trace_probe_line(black_box(7)); }               # budget: <= 12 ns
$bench: "pformat_1k_field_struct"(samples: 100, iterations: 1) { black_box(pformat(&wide_struct(1000), PrettyConfig::default())); }
```

Required matrix: every sink (stderr, file, ring, JSON Lines, Chrome trace, TTD annotation) x every redaction rule kind (type, name, value, region); engine transcript tests for the interpreter monitor stay in `vetra/tests/platform/vvm/interpreter/debugger` and are not replaced. Required negative tests: `breakpoint()` without terminal under `VETRA_BREAKPOINT` unset does not block (`E14585` once); a trace filter with a syntax error is `E14571`; two incompatible sessions give `E14572`; a failing `Debug` implementation renders `<debug failed: E14586>` without panicking the program; `wait_for_client` timeout returns `E14582` and the program continues; a `$release` build with `listen` and no feature gives `E14581`.

---

# 19. PENDING REGISTER (`R13-DBG-nn`)

| Id | Question / proposal | Default adopted here |
| :-: | :--- | :--- |
| `R13-DBG-01` | the intrinsic names `show`, `show_all`, `show_here`, `show_if` (an icecream/`dbg!` equivalent) are not in the conventions; `dbg` is taken by the engine's command object | named `show` in `$std::debug`; conventions must register the intrinsic form |
| `R13-DBG-02` | `VETRA_BREAKPOINT` environment variable (3.1) is not in the CLI environment table (CLI 1.4) | defined here; the CLI document must adopt it |
| `R13-DBG-03` | `$keep_debug: true` build-profile key and `W_DEBUG_BREAKPOINT_IN_RELEASE` | proposed; `directives-and-build-profiles.md` defines `$keep_docs` only |
| `R13-DBG-04` | `vetra debug --tui` full-screen front end (pudb equivalent) | proposed; built on the devtools TUI library |
| `R13-DBG-05` | `vetra run --trace "<filter>"` flag and the filter language (6.3) | proposed; CLI Section 1 does not define it |
| `R13-DBG-06` | `vetra test --record-on-fail` (11 Y4) | proposed; belongs to the testing CLI surface (`R13-TEST-02` family) |
| `R13-DBG-07` | the feature name `debug_agent` and the in-process agent API (`AgentConfig` etc.) vs engine 21.1's one-row description | defined here as the API of that row; the engine owns the protocol |
| `R13-DBG-08` | stable JSON schemas `vtrace-events/1` (6.4) and the traceback JSON of T6 need a registry entry | defined here |
| `R13-DBG-09` | `RedactPolicy` default regex set (12) is a policy choice (false-positive rate) | high-signal shapes only; extensible per project |
| `R13-DBG-10` | `$@ Snoop` as a `$dec` with `UsageBlock` target (6.1) depends on the decorators library gap `R2-C4-03` (`$proceed_result` helpers) | uses only `$around` / `$proceed` as in the decorators document |
| `R13-DBG-11` | `E14570..E14589` registry rows (done in the registry document) | recorded |
| `R13-DBG-12` | `inspect` uses `$std::reflect`, whose full API is not specified in `docs/std` | uses only the fields shown in `InspectReport`; reflection owner to confirm |

---

# 20. CROSS-LINKS & `$export`

[`../../engines/debug-engine.md`](../../engines/debug-engine.md) · [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) · [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) · [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) · [`../../conventions/dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md) · [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) · [`../../platform/vdk/7-debugger-profiler-and-checkpoint-tools.md`](../../platform/vdk/7-debugger-profiler-and-checkpoint-tools.md) · [`std-testing-library.md`](std-testing-library.md) · [`std-profiler-library.md`](std-profiler-library.md) · [`std-hooks-library.md`](std-hooks-library.md) · [`std-decorators-library.md`](std-decorators-library.md) · [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) · [`../devtools/std-devtools-library.md`](../devtools/std-devtools-library.md) · [`../devtools/std-devtools-tui-library.md`](../devtools/std-devtools-tui-library.md)

```vetra
$export: {
    breakpoint, breakpoint_if, set_breakpoint_hook, BreakpointHook, BreakpointAction, StopContext,
    run_to_line, step_n,
    show, show_all, show_here, show_if, show_configure, show_enabled, DbgConfig, DbgSink, DbgSinkKind,
    pformat, PrettyConfig, inspect, inspect_type, describe, InspectOpts, InspectReport, FieldInfo, MethodInfo,
    TracebackConfig, TracebackSink, TracebackSinkKind, render_traceback, install_traceback, capture_locals,
    TraceSession, TraceGuard, TraceFilter, parse_trace_filter, TraceLimits, TraceStats, TraceSink, TraceSinkKind, TraceSinkSpec,
    TraceEvent, TraceEventKind, SnoopOptions,
    AgentConfig, AgentHandle, ClientInfo, listen, wait_for_client, agent_breakpoint, register_breakpoint_site,
    DapExtension, register_dap_extension, emit_dap_event,
    CrashAction, CrashPolicy, install_crash_handler, post_mortem, dump_now, open_dump, summarize_dump,
    debug_assert, debug_assert_eq, debug_assert_ne, debug_unreachable, debug_todo, debug_assert_with_state,
    dprint, dprint_once, dprint_every, dlog,
    ReplayScope, ReplayGuard, record_scope, mark_event, NondetSource, register_nondet_source,
    RedactMode, RedactPolicy, RedactRule, Redactor, RedactStats,
    DebugLibError
}
```

---

# 21. PYTHON STANDARD LIBRARY PARITY ADDITIONS (`bdb`) (add-only)

Namespace `$std::debug::bdb` (the base-class debugger framework beneath the REPL of Section 3). New names are errors of `DebugLibError` (numbers PENDING, request `R13-DBG-bdb`).

## 21.1 Variables, functions

| Python | Vetra | Signature or value |
| :--- | :--- | :--- |
| `__all__ = ["BdbQuit", "Bdb", "Breakpoint"]` | export list | |
| `GENERATOR_AND_COROUTINE_FLAGS` | `ROUTINE_FRAME_FLAGS` | `uint32`, frame flags of generator and routine frames |
| `CO_ASYNC_GENERATOR` etc. | `FRAME_ROUTINE`, `FRAME_STREAM`, `FRAME_ASYNC_STREAM` | `uint32` |
| `_MonitoringTracer`, `_monitoring` | internal | |
| `checkfuncname(b, frame)` | `check_func_name` | `(Breakpoint b, Frame frame) -> bool` |
| `effective(file, line, frame)` | `effective` | `(str file, uint32 line, Frame frame) -> (Option[Breakpoint], bool delete_temp)` |
| `set_trace()` | `set_trace` | `() -> $void`, `Bdb().set_trace()` |
| `test()` | not exposed | demo |

## 21.2 `BdbQuit`

`BdbQuit` `$struct` (error value `ERR_DEBUGLIB_BDB_QUIT`), raised by `set_quit` to leave the debugged run.

## 21.3 `Bdb` (`$cls`)

`Bdb(skip=None, backend='settrace')`; `skip` is a set of glob patterns of module names; `backend` is `trace` or `monitor` (Vetra: `hook` or `snapshot`). Attributes: `skip`, `breaks` (`Map[str, uint32[]]`), `fncache` (`Map[str, str]`), `frame_trace_lines` -> `frame_trace_lines`, `frame_returning`, `botframe`, `stopframe`, `returnframe`, `stoplineno`, `quitting`, `stop_here_...` state, `trace_dispatch` backend dispatch, `backend`.

| Method | Signature | Notes |
| :--- | :--- | :--- |
| `canonic` | `(str filename) -> str` | cache of canonical paths |
| `reset` | `() -> $void` | |
| `trace_dispatch` | `(Frame frame, str event, Any arg) -> Option[TraceFn]` | events `line call return exception c_call c_return c_exception opcode` (Vetra: `line call return error native_call native_return native_error`) |
| `dispatch_line`, `dispatch_call`, `dispatch_return`, `dispatch_exception` | `(Frame frame) -> Option[TraceFn]` | |
| `is_skipped_module` | `(str module_name) -> bool` | |
| `stop_here` | `(Frame frame) -> bool` | |
| `break_here` | `(Frame frame) -> bool` | |
| `do_clear` | `(Any arg) -> $void` | abstract |
| `break_anywhere` | `(Frame frame) -> bool` | |
| `user_call`, `user_line`, `user_return`, `user_exception` | hooks | `(Frame frame, ...) -> $void`; defaults no-op |
| `_set_trace_opcodes`/`set_trace_opcodes` | `set_trace_instructions` | `(bool enable) -> $void` |
| `set_until` | `(Frame frame, Option[uint32] lineno) -> $void` | |
| `set_step`, `set_next`, `set_return`, `set_continue`, `set_quit` | `(Frame frame) -> $void` or `() -> $void` | |
| `set_trace` | `(Option[Frame] frame) -> $void` | |
| `set_break` | `(str filename, uint32 lineno, bool temporary, Option[str] cond, Option[str] funcname) -> Result[Option[str], DebugLibError]` | returns error text on bad file or line (`ERR_DEBUGLIB_BDB_BAD_LINE`) |
| `clear_break`, `clear_bpbynumber`, `clear_all_file_breaks`, `clear_all_breaks` | `(...) -> Result[Option[str], DebugLibError]` | |
| `get_bpbynumber` | `(str|uint32 arg) -> Result[Breakpoint, DebugLibError]` | `ERR_DEBUGLIB_BDB_BAD_BPNUM` |
| `get_break`, `get_breaks`, `get_file_breaks`, `get_all_breaks` | `(...) -> bool / Breakpoint[] / uint32[] / Map` | |
| `get_stack` | `(Option[Frame] f, Option[Traceback] t) -> ((Frame, uint32)[] stack, uint32 index)` | |
| `format_stack_entry` | `(Frame frame_lineno, str lprefix) -> str` | `lprefix` default `": "` |
| `run` | `(str|CodeObject cmd, Option[Map] globals, Option[Map] locals) -> Result[$void, DebugLibError]` | |
| `runeval` | `(str expr, Option[Map] globals, Option[Map] locals) -> Result[Any, DebugLibError]` | |
| `runctx` | `(str cmd, Map globals, Map locals) -> Result[$void, DebugLibError]` | deprecated alias |
| `runcall` | `(Fn func, Args args) -> Result[Option[Any], DebugLibError]` | |
| `_prune_traceback`, `_get_traceback`, `_is_stop_here`, `_run_stop_trace` | internal | |

## 21.4 `Breakpoint` (`$cls`)

Class attributes `next` (`uint32`, number counter), `bplist` (`Map[(str, uint32), Breakpoint[]]`), `bpbynumber` (`Option[Breakpoint][]`). Constructor `Breakpoint(file, line, temporary=False, cond=None, funcname=None)`: attributes `funcname`, `func_first_executable_line`, `file`, `line`, `temporary`, `cond`, `enabled` (true), `ignore` (0), `hits` (0), `number`. Methods `deleteMe` -> `delete_me`, `enable`, `disable`, `bpprint(out=None)` -> `bp_print`, `bpformat` -> `bp_format() -> str`, `$str`; static `clearBreakpoints` -> `clear_breakpoints`.

## 21.5 Errors, tests

`ERR_DEBUGLIB_BDB_QUIT`, `ERR_DEBUGLIB_BDB_BAD_LINE`, `ERR_DEBUGLIB_BDB_BAD_BPNUM`, `ERR_DEBUGLIB_BDB_NO_SUCH_FILE`, `ERR_DEBUGLIB_BDB_BACKEND_UNSUPPORTED` (all PENDING). Tests: stepping (`set_step/next/return/until/continue`) on a scripted routine, breakpoint set/clear/enable/ignore/temporary/condition, `effective` precedence, `skip` globs, stack walk, `run*` forms, `format_stack_entry`, quit propagation.
