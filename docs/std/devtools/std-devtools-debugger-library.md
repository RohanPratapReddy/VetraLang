# STANDARD DEVTOOLS DEBUGGER LIBRARY ($std::devtools::debugger)

- **NOTE**: This specification defines **`$std::devtools::debugger`**, the member module of the [`std-devtools`](std-devtools-library.md) package that groups every function of one area under function based names. It replaces the former stand alone modules listed below; each former module is one **part** of this module with the identifier prefix of its part.
- **NOTE**: Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.debugger" get .`. One facade `vetra/std/devtools/debugger/vpi.vtra` exports every function of every part; names, status checklists and small known answer tests are kept per part (`debugger/GAPS.md`, `debugger/INTERFACES.md`, `tests/stdlib/devtools/debugger`).
- **NOTE**: Reference tools (brand names) appear only in this prose and in the mapping tables; every module, file, function, constant and test name is function based.

## Parts of this module

| Part | Function | Identifier prefix | Reference tool converted | Former module |
| :--- | :--- | :--- | :--- | :--- |
| `step_debug` | command line step debugger | `step_debug_` | pdb | `step_debugger` |
| `step_debug_enhanced` | step debugger with shell integration and configuration | `step_debug_enhanced_` | ipdb | `enhanced_step_debugger` |
| `console_debug` | full screen console debugger | `console_debug_` | pudb | `console_debugger` |
| `debug_adapter` | debug adapter protocol endpoint | `debug_adapter_` | debugpy | `debug_adapter` |
| `line_trace` | line by line execution tracing | `line_trace_` | pysnooper | `line_tracer` |
| `print_inspect` | print debugging helper | `print_inspect_` | icecream | `print_inspector` |

---

## PART 1: STEP DEBUG (module part `step_debug`, converted from pdb)

- **NOTE**: This specification defines **`$std::devtools::debugger`**, the member module of the [`std-devtools`](std-devtools-library.md) package that reverse engineers the Python standard library `pdb` (the interactive source level debugger, built on `bdb` and `cmd`) into the Vetra design. Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.debugger" get .`.
- **NOTE**: Public surface covered: the functions `set_trace`, `run`, `runeval`, `runcall`, `post_mortem`, `pm`, `main`, the class `Pdb`, every interactive command with its aliases, the `;;` separator, the `!` statement escape, `.pdbrc` and the command line `python -m pdb`.
- **NOTE**: Naming follows the `$xxx` standard in strict snake_case; Python dunder names are converted. All fallible functions return an `int64` status (0 success, else a registered `ERR_STEP_DEBUG_*` code of band E11400..E11407) and use out parameters.
- **NOTE**: The part that is an algorithm (command table, line splitting, argument parsing, list window) is built and tested in `vetra/std/devtools/debugger`. Everything that needs an interpreter trace hook, frames, files or a terminal is a stub with a registered not-implemented status.

#### Table of contents

1. Purpose and architecture
2. Public surface: functions, class, commands
3. How it works internally (`bdb` tracing, `cmd` loop)
4. Edge cases, platform and security notes
5. Converted design in Vetra
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`pdb` stops a running program at a chosen place and lets a person inspect and change it by typing commands. Three layers cooperate:

| Layer | Python module | Role |
| :--- | :--- | :--- |
| trace engine | `bdb` (`Bdb`, `Breakpoint`) | installs a trace function, decides at each event whether to stop |
| command shell | `cmd` (`Cmd`) | prompt `(Pdb) `, reads a line, dispatches `do_<word>`, `help_<word>`, tab completion, `precmd`/`postcmd` |
| debugger | `pdb` (`Pdb(Bdb, Cmd)`) | the commands, frame navigation, source listing, expression evaluation in the selected frame |

In the converted design the three layers become: a trace service of the interpreter plane (out of scope for the library, see section 4), the command language of this module (a pure parser, section 5) and a thin session driver that stays a stub until the interpreter exposes frames.

### 2. PUBLIC SURFACE: FUNCTIONS, CLASS, COMMANDS

#### 2.1 Module functions

| Function | Behaviour |
| :--- | :--- |
| `set_trace(*, header=None, commands=None)` | start a `Pdb` on the caller frame; 3.13 adds `header` (printed once) and `commands` (preloaded command lines) |
| `run(statement, globals=None, locals=None)` | execute a statement string under the debugger |
| `runeval(expression, globals=None, locals=None)` | evaluate an expression under the debugger, returns its value |
| `runcall(function, *args, **kwds)` | call a function under the debugger |
| `post_mortem(t=None)` | debug a traceback (default `sys.exc_info()[2]`); raises `ValueError` when none |
| `pm()` | `post_mortem(sys.last_exc / sys.last_traceback)` |
| `main()` | the `python -m pdb [-c command] [-m module] script args` entry |

#### 2.2 The class `Pdb`

`Pdb(completekey='tab', stdin=None, stdout=None, skip=None, nosigint=False, readrc=True, mode=None)`. `skip` is an iterable of glob patterns of module names never entered; `nosigint` keeps the SIGINT handler; `readrc` reads `~/.pdbrc` then `./.pdbrc`. Attributes: `prompt` (`"(Pdb) "`), `aliases` (dict), `commands` (breakpoint number to command lines), `curframe`, `stack`, `curindex`, `rcLines`, `lineno`, `mainpyfile`, `allow_kbdint`. Methods that matter: `interaction(frame, traceback)`, `setup`, `forget`, `reset`, `get_stack`, `print_stack_entry`, `parseline`, `onecmd`, `precmd`, `default`, `emptyline` (repeats the last command), `lookupmodule`, `error`, `message`, `displayhook`, `handle_command_def`, `do_*` for every command, `complete_*` helpers.

#### 2.3 Interactive commands (id, aliases, argument)

| Id | Command | Aliases | Argument and effect |
| :--- | :--- | :--- | :--- |
| 1 | `help` | `h` | topic; no topic lists commands; `help pdb` prints the module doc |
| 2 | `where` | `w`, `bt` | print the stack, `>` marks the current frame |
| 3 | `down` | `d` | move to a newer frame, count optional |
| 4 | `up` | `u` | move to an older frame, count optional |
| 5 | `break` | `b` | `[([filename:]lineno or function) [, condition]]`; no argument lists breakpoints |
| 6 | `tbreak` | | temporary breakpoint, deleted on first hit |
| 7 | `clear` | `cl` | `[filename:lineno or number...]` |
| 8 | `disable` | | breakpoint numbers |
| 9 | `enable` | | breakpoint numbers |
| 10 | `condition` | | `bpnumber [condition]` |
| 11 | `ignore` | | `bpnumber [count]` |
| 12 | `commands` | | `[bpnumber]`, then command lines until `end`/`silent` |
| 13 | `continue` | `c`, `cont` | run to the next breakpoint |
| 14 | `next` | `n` | run to the next line of this frame |
| 15 | `step` | `s` | stop in the next line, also inside calls |
| 16 | `return` | `r` | run until the current function returns |
| 17 | `until` | `unt` | `[lineno]` run past loop back edges or to a line |
| 18 | `jump` | `j` | `lineno` set the next line (bottom frame only) |
| 19 | `list` | `l` | `[first[, last]]` 11 lines; `.` re-centers; repeat continues |
| 20 | `longlist` | `ll` | whole source of the current function |
| 21 | `args` | `a` | argument list of the current function |
| 22 | `p` | | print `repr` of an expression |
| 23 | `pp` | | pretty print |
| 24 | `whatis` | | type of an expression |
| 25 | `source` | | source of an object |
| 26 | `display` | | `[expression]` show when the value changes |
| 27 | `undisplay` | | `[expression]` |
| 28 | `interact` | | start a console with the current namespace |
| 29 | `alias` | | `[name [command]]`, `%1`..`%9` and `%*` substitution |
| 30 | `unalias` | | remove an alias |
| 31 | `quit` | `q`, `exit` | leave, raises `BdbQuit` |
| 32 | `restart` | `run` | re-execute the program with the same arguments |
| 34 | `retval` | `rv` | print the last return value |
| 35 | `debug` | | `code` debug a statement recursively |
| 36 | `EOF` | | Ctrl-D, same as quit after printing a newline |
| 37 | `!` | | execute the rest as a statement in the current frame |
| 38 | `exceptions` | | 3.13: `[number]` navigate chained exceptions |

Id 33 is unused (`run` shares id 32 with `restart`). A word that is not a command is executed as a statement, exactly as with `!`.

### 3. HOW IT WORKS INTERNALLY

#### 3.1 Trace engine

`Bdb.set_trace(frame)` calls `sys.settrace(self.trace_dispatch)` and sets `f_trace` on every frame of the stack. `trace_dispatch(frame, event, arg)` routes to `dispatch_line`, `dispatch_call`, `dispatch_return`, `dispatch_exception`. A stop happens when `stop_here(frame)` is true (the stepping state: `stopframe`, `returnframe`, `stoplineno`, set by `set_step`, `set_next`, `set_return`, `set_until`, `set_continue`) or `break_here(frame)` is true (a `Breakpoint` for the file and line, enabled, condition true, `ignore` counter exhausted, hit count updated). `skip` patterns are matched with `fnmatch` on `frame.f_globals['__name__']`. In 3.12 and later `sys.monitoring` replaces `sys.settrace` as the backend (`Bdb` option `backend="monitoring"` in 3.14) so the cost drops to the lines that are watched. Breakpoints are stored in `Breakpoint.bpbynumber` (list, index 0 unused) and `Breakpoint.bplist[(file, line)]`.

#### 3.2 Command shell

`Cmd.cmdloop` prints the intro, then loops: `line = input(prompt)`, `line = precmd(line)`, `stop = onecmd(line)`, `stop = postcmd(stop, line)`. `Pdb.precmd` splits a line at `;;` (a non quoted separator) into several commands queued in `cmdqueue`. `Cmd.onecmd` calls `parseline` which strips blanks, treats a leading `?` as `help` and a leading `!` as the `!` command, otherwise takes the identifier characters as the command word and the remainder (after the blanks) as the argument; `getattr(self, 'do_' + word)` finds the handler, else `default` runs the line as a statement via `exec` in the current frame. An empty line repeats `lastcmd`.

#### 3.3 Listing window

`do_list` with no argument and no previous listing uses `first = max(1, lineno - 5)` and `last = first + 10`; a repeated `list` continues from `last + 1`; `list .` resets to the current line. Lines print as `%*d` numbers followed by `->` for the current line, `B` for a breakpoint, `>>` for an exception line.

#### 3.4 `break` argument grammar

`break [location [, condition]]` where location is `lineno`, `filename:lineno` (split at the last colon so drive letters survive), a function name resolved in the frame, or a code object expression. The comma starts the condition. Validation: the line must contain code (`checkline`), else `*** Blank or comment`.

### 4. EDGE CASES, PLATFORM AND SECURITY NOTES

- `jump` is rejected outside the bottom frame and into or out of `finally` blocks; `return` events change the allowed targets.
- `until` needs a line number greater than the current one.
- The debugger evaluates arbitrary code in the target frame: running it is equivalent to full code execution, so it must never be exposed to an untrusted peer (compare the socket based `debugpy` and `pudb.remote`, which need the transport authenticated).
- `.pdbrc` in the current directory is executed with the user's rights: a hostile directory plants commands. Reading it is therefore an explicit option in the converted design.
- `SIGINT` handling: `Pdb` installs a handler during `continue` so Ctrl-C drops back to the prompt; threads other than the main one cannot install signal handlers (`nosigint`).
- Windows: `readline` is optional, `pyreadline` is not shipped; file names are compared with drive letters, hence the last colon rule.
- Multi threaded programs: `set_trace` traces only the calling thread; other threads keep running.
- Frames of generators and coroutines are listed in `where` with the suspended line.
- Output goes through `self.stdout`; a custom `stdout` is how test suites capture sessions.

### 5. CONVERTED DESIGN IN VETRA

The command table is one pure function; no strings are stored.

```vtra
$lang: 1;
$import: ./errors;

$const: int64 ERR_STEP_DEBUG_UNKNOWN_COMMAND <- 11400;
$const: int64 ERR_STEP_DEBUG_BAD_ARGUMENT <- 11401;
$const: int64 ERR_STEP_DEBUG_NO_LOCATION <- 11402;
$const: int64 ERR_STEP_DEBUG_BAD_LINE <- 11403;
$const: int64 ERR_STEP_DEBUG_NOT_IMPLEMENTED <- 11407;

# command word -> id, 0 when no command; aliases collapse onto one id
$fn:"step_debug_command_id"(&[uint8] c) -> uint64;

# first blank splits command and argument; "!" is a command of its own
$fn:"step_debug_split_line"(&[uint8] line, &uint64 cmd_len, &uint64 arg_at) -> int64;
$fn:"step_debug_parse_uint"(&[uint8] s, &uint64 out) -> int64;
$fn:"step_debug_split_location"(&[uint8] s, &uint64 colon) -> int64;   # last colon, ERR_STEP_DEBUG_NO_LOCATION when none
$fn:"step_debug_next_semis"(&[uint8] s, uint64 start, &uint64 at) -> int64;
$fn:"step_debug_list_window"(uint64 current, &uint64 first, &uint64 last) -> int64;   # first = max(1, cur - 5), last = first + 10
```

Session driver (design, stubs until the interpreter plane exposes frames):

```vtra
$fn:"step_debug_set_trace"() -> int64 { $ret ERR_STEP_DEBUG_NOT_IMPLEMENTED; }
$fn:"step_debug_execute"(uint64 command, &[uint8] arg) -> int64 { $ret ERR_STEP_DEBUG_NOT_IMPLEMENTED; }
```

Mapping notes: `Pdb` object state (`stack`, `curindex`, breakpoint table, `aliases`) becomes a session record owned by the interpreter plane; `do_*` bodies become one function per command id taking the session record; `;;` queues become a loop over `step_debug_next_semis`; the `bdb` stepping state is the five fields `stopframe`, `returnframe`, `stoplineno`, `mode`, `skip` of the trace service.

### 6. REAL CODE

Folder `vetra/std/devtools/debugger` (facade `vpi.vtra`, `errors.vtra`, `commands.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools/debugger`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `step_debug_command_id` (all commands and aliases) | built | pure table |
| `step_debug_split_line`, `step_debug_parse_uint`, `step_debug_split_location`, `step_debug_next_semis` | built | pure parsing |
| `step_debug_list_window` | subset | plain `list` only |
| `set_trace`, `run`, `runeval`, `runcall`, `post_mortem`, `pm`, `main`, `cmdloop`, `onecmd`/`do_*` | stub | interpreter frames, files, terminal |
| `Bdb`, `Breakpoint`, `.pdbrc`, `alias` expansion, `readline` | out-of-scope | trace layer / files / strings as values |

Error band: E11400..E11407 (`ERR_STEP_DEBUG_UNKNOWN_COMMAND`, `_BAD_ARGUMENT`, `_NO_LOCATION`, `_BAD_LINE`, `_BUFFER_TOO_SMALL`, `_NO_MORE`, `_BAD_STATE`, `_NOT_IMPLEMENTED`).

### 7. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_STEP_DEBUG_UNKNOWN_COMMAND, ERR_STEP_DEBUG_BAD_ARGUMENT, ERR_STEP_DEBUG_NO_LOCATION, ERR_STEP_DEBUG_BAD_LINE, ERR_STEP_DEBUG_BUFFER_TOO_SMALL,
    ERR_STEP_DEBUG_NO_MORE, ERR_STEP_DEBUG_BAD_STATE, ERR_STEP_DEBUG_NOT_IMPLEMENTED, step_debug_eq, step_debug_command_id, step_debug_split_line, step_debug_parse_uint,
    step_debug_split_location, step_debug_next_semis, step_debug_list_window, step_debug_set_trace, step_debug_run, step_debug_runeval, step_debug_runcall, step_debug_post_mortem,
    step_debug_pm, step_debug_main, step_debug_cmdloop, step_debug_execute };
```

---

## PART 2: STEP DEBUG ENHANCED (module part `step_debug_enhanced`, converted from ipdb)

- **NOTE**: This specification defines **`$std::devtools::debugger`**, the member module of the [`std-devtools`](std-devtools-library.md) package that reverse engineers the third party `ipdb` package (`pdb` with IPython: tab completion, syntax colors, better tracebacks, `%debug`) into the Vetra design. Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.debugger" get .`.
- **NOTE**: Public surface covered: `set_trace`, `post_mortem`, `pm`, `run`, `runcall`, `launch_ipdb_on_exception`, `iex`, `main`, `get_context_from_config`, the configuration keys and environment variables, `python -m ipdb`.
- **NOTE**: snake_case, `$xxx` conventions, status `int64` with registered `ERR_STEP_DEBUG_ENHANCED_*` codes (band E11408..E11415), out parameters. The command language is the one of [`std-devtools-debugger-library`](std-devtools-debugger-library.md); it is imported, not duplicated.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. How it works internally
4. Configuration (files, keys, environment)
5. Edge cases, platform and security notes
6. Converted design in Vetra
7. Real code
8. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`ipdb` is a thin package: it subclasses `IPython.core.debugger.Pdb` (itself a subclass of `pdb.Pdb`) with a colored prompt and the IPython completer, and it exposes the same entry points as `pdb`. The only logic of its own is wiring: pick the IPython shell, choose a context size, install exception hooks. In the converted design it is a configuration reader plus a source window calculator layered on the pdb command language.

| Piece | Origin | Role |
| :--- | :--- | :--- |
| `ipdb.__main__` | ipdb | all public functions, config discovery |
| `IPython.core.debugger.Pdb` | IPython | colors via `pygments`/`Colors`, `context` lines, `%debug` support |
| `pdb.Pdb`, `bdb.Bdb` | standard library | commands and tracing (see pdb) |

### 2. PUBLIC SURFACE

| Name | Behaviour |
| :--- | :--- |
| `set_trace(frame=None, context=None, cond=True)` | when `cond` is true, start the debugger on `frame` (default the caller); `context` overrides the number of source lines shown |
| `post_mortem(tb=None, context=None)` | debug a traceback; default `sys.last_traceback` |
| `pm()` | `post_mortem(sys.last_traceback)` |
| `run(statement, globals=None, locals=None)` | run a statement under the debugger |
| `runcall(function, *args, **kwargs)` | call a function under the debugger |
| `launch_ipdb_on_exception()` | context manager: an exception in the block starts a post mortem session, the exception is then swallowed |
| `iex` | `launch_ipdb_on_exception` as a decorator (`@iex`) |
| `main()` | `python -m ipdb [-c command] [-m module] script args`; on an unhandled exception it enters post mortem |
| `get_context_from_config()` | read the default context size |
| `__version__` | package version |

Commands: all of pdb plus the IPython ones (`pdef`, `pdoc`, `pfile`, `psource`, `%magic` lines inside the prompt, `!` shell escape).

### 3. HOW IT WORKS INTERNALLY

1. `set_trace` obtains `Pdb` through `_init_pdb(context, commands)`: it calls `get_ipython()` or creates `TerminalInteractiveShell.instance()` so completion and colors have a shell; it builds `Pdb(color_scheme=..., context=context)`.
2. The context size passes to `IPython`'s `format_stack_entry`, which prints `context` lines of source around the current line (the current line marked with `->`), instead of pdb's fixed 11 line window.
3. `post_mortem` builds the Pdb, calls `p.reset()` then `p.interaction(None, tb)`.
4. `launch_ipdb_on_exception` is `try: yield; except Exception: post_mortem(sys.exc_info()[2]); finally: pass`.
5. `main()` parses `sys.argv` like pdb, loads the script (`_runscript`), and in `except Exception` enters `post_mortem`; a `SystemExit` that was normal ends silently, `SystemExit` after restart prints "The program finished and will be restarted".

The window arithmetic of this design: `first = max(1, lineno - context // 2)`, `last = min(first + context - 1, total)`; a requested line outside `1..total` is an error. This is the documented behaviour of the converted library, not a transcription of IPython's `inspect.getsourcelines` call.

### 4. CONFIGURATION

`get_context_from_config` searches, in order: environment `STEP_DEBUG_ENHANCED_CONFIG` (path of a file), `.ipdb` in the current directory, `setup.cfg` (`[ipdb]` section), `pyproject.toml` (`[tool.ipdb]`), `~/.ipdb`. Keys: `context` (integer, at least 1). Environment: `STEP_DEBUG_ENHANCED_CONTEXT_SIZE` overrides `context`. The default context is 21 lines. An invalid value (zero, not a number) raises a `ValueError` in Python; here it is `ERR_STEP_DEBUG_ENHANCED_BAD_CONTEXT`. Unknown keys are ignored by ipdb; the converted line parser reports `ERR_STEP_DEBUG_ENHANCED_UNKNOWN_KEY` so the caller can warn.

### 5. EDGE CASES, PLATFORM AND SECURITY NOTES

- `set_trace(cond=False)` is a no-op; this is how conditional breakpoints in code are written.
- Inside a non interactive process there is no terminal; IPython falls back to a plain prompt. The design returns `ERR_STEP_DEBUG_ENHANCED_BAD_STATE` for a session request without a terminal.
- Reading `.ipdb` or `setup.cfg` from the working directory is a trust decision: a hostile directory can set a huge `context`; the converted parser caps digits at 9.
- Colors need an ANSI capable terminal; Windows 10 console and Windows Terminal work, legacy `cmd.exe` does not.
- IPython versions change the `Pdb` constructor (`color_scheme` versus `theme`); the design keeps this as a stub boundary.
- The same security rule as pdb applies: the prompt evaluates code in the debuggee.

### 6. CONVERTED DESIGN IN VETRA

```vtra
$lang: 1;
$import: ./errors;
$const: uint64 STEP_DEBUG_ENHANCED_DEFAULT_CONTEXT <- 21;
$const: uint64 STEP_DEBUG_ENHANCED_ENV_CONTEXT_SIZE <- 1;
$const: uint64 STEP_DEBUG_ENHANCED_ENV_CONFIG <- 2;
$const: uint64 STEP_DEBUG_ENHANCED_KEY_CONTEXT <- 1;

$fn:"step_debug_enhanced_env_id"(&[uint8] name) -> uint64;                       # STEP_DEBUG_ENHANCED_CONTEXT_SIZE 1, STEP_DEBUG_ENHANCED_CONFIG 2, else 0
$fn:"step_debug_enhanced_parse_context"(&[uint8] s, &uint64 out) -> int64;       # >= 1, ERR_STEP_DEBUG_ENHANCED_BAD_CONTEXT otherwise
$fn:"step_debug_enhanced_config_line"(&[uint8] line, &uint64 val_at, &uint64 key_id) -> int64;   # "key = value", blanks trimmed
$fn:"step_debug_enhanced_context_window"(uint64 lineno, uint64 context, uint64 total, &uint64 first, &uint64 last) -> int64;
```

Session functions (`step_debug_enhanced_set_trace`, `step_debug_enhanced_post_mortem`, `step_debug_enhanced_pm`, `step_debug_enhanced_run`, `step_debug_enhanced_runcall`, `step_debug_enhanced_launch_on_exception`, `step_debug_enhanced_main`, `step_debug_enhanced_set_trace_frame`) return `ERR_STEP_DEBUG_ENHANCED_NOT_IMPLEMENTED` until frames and a terminal exist. A user composes `pdb_command_id` from `$sd::step_debugger` with `step_debug_enhanced_context_window` to render a listing.

### 7. REAL CODE

Folder `vetra/std/devtools/debugger` (`vpi.vtra`, `errors.vtra`, `config.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools/debugger`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `step_debug_enhanced_env_id`, `step_debug_enhanced_parse_context`, `STEP_DEBUG_ENHANCED_DEFAULT_CONTEXT` | built | pure |
| `step_debug_enhanced_config_line` | subset | one line, no file discovery, no toml |
| `step_debug_enhanced_context_window` | subset | design rule of this library |
| `set_trace`, `post_mortem`, `pm`, `run`, `runcall`, `launch_ipdb_on_exception`, `main`, frame variant | stub | frames, terminal |
| `iex`, completion, colors, `%debug` | out-of-scope | decorators, IPython shell |

Error band: E11408..E11415 (`ERR_STEP_DEBUG_ENHANCED_BAD_CONTEXT`, `_BAD_CONFIG_LINE`, `_UNKNOWN_KEY`, `_BAD_LINE`, `_BAD_SECTION`, `_BAD_STATE`, `_BUFFER_TOO_SMALL`, `_NOT_IMPLEMENTED`).

### 8. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_STEP_DEBUG_ENHANCED_BAD_CONTEXT, ERR_STEP_DEBUG_ENHANCED_BAD_CONFIG_LINE, ERR_STEP_DEBUG_ENHANCED_UNKNOWN_KEY, ERR_STEP_DEBUG_ENHANCED_BAD_LINE, ERR_STEP_DEBUG_ENHANCED_BAD_SECTION,
    ERR_STEP_DEBUG_ENHANCED_BAD_STATE, ERR_STEP_DEBUG_ENHANCED_BUFFER_TOO_SMALL, ERR_STEP_DEBUG_ENHANCED_NOT_IMPLEMENTED, STEP_DEBUG_ENHANCED_DEFAULT_CONTEXT, STEP_DEBUG_ENHANCED_ENV_CONTEXT_SIZE,
    STEP_DEBUG_ENHANCED_ENV_CONFIG, STEP_DEBUG_ENHANCED_KEY_CONTEXT, step_debug_enhanced_eq, step_debug_enhanced_env_id, step_debug_enhanced_parse_context, step_debug_enhanced_config_line, step_debug_enhanced_context_window,
    step_debug_enhanced_set_trace, step_debug_enhanced_post_mortem, step_debug_enhanced_pm, step_debug_enhanced_run, step_debug_enhanced_runcall, step_debug_enhanced_launch_on_exception, step_debug_enhanced_main, step_debug_enhanced_set_trace_frame };
```

---

## PART 3: CONSOLE DEBUG (module part `console_debug`, converted from pudb)

- **NOTE**: This specification defines **`$std::devtools::debugger`**, the member module of the [`std-devtools`](std-devtools-library.md) package that reverse engineers the third party `pudb` package (a full screen, curses based visual debugger built on `bdb` and `urwid`) into the Vetra design. Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.debugger" get .`.
- **NOTE**: Public surface covered: `set_trace`, `post_mortem`, `pm`, `runscript`, `runstatement`, `runcall`, `set_interrupt_handler`, `remote.set_trace`, the command line `pudb`, every key of the source pane, the settings file, the panes, themes, stringifiers.
- **NOTE**: snake_case, status `int64` with registered `ERR_CONSOLE_DEBUG_*` codes (band E11432..E11439), out parameters. Key table, source search, breakpoint line parser and stringifier names are built and tested in `vetra/std/devtools/debugger`; everything that draws is a stub (the screen model is `$std::devtools::tui`).

#### Table of contents

1. Purpose and architecture
2. Public surface
3. How it works internally
4. Keys, panes and settings
5. Edge cases, platform and security notes
6. Converted design in Vetra
7. Real code
8. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

| Module | Role |
| :--- | :--- |
| `pudb/__init__.py` | `set_trace`, `post_mortem`, `pm`, `runscript`, `runstatement`, `runcall`, `_get_debugger`, `set_interrupt_handler`, the `CURRENT_DEBUGGER` global |
| `pudb/debugger.py` | `Debugger(bdb.Bdb)`: stops, `interaction`, `DebuggerUI` (urwid widgets, key handling, panes) |
| `pudb/settings.py` | `load_config`, `save_config`, `pudb.cfg` handling, defaults |
| `pudb/theme.py` | palettes (`classic`, `vim`, `dark vim`, `midnight`, `solarized`, `agr-256`, `monokai`, `monokai-256`) |
| `pudb/var_view.py` | variables pane, stringifiers, watches, `FrameVarInfoKeeper` |
| `pudb/source_view.py` | source pane, line numbers, breakpoint markers, search |
| `pudb/shell.py` | internal shells (`classic`, `bpython`, `ipython`, `ptpython`) |
| `pudb/remote/` | telnet based remote debugging (`RemoteDebugger`, `set_trace(port=6899)`) |
| `pudb/lowlevel.py` | `lookup_module`, `detect_encoding`, `decode_lines`, settings dir |
| `pudb/ui_tools.py` | urwid helpers (`SelectableText`, `SignalWrap`, `labelled_value`) |

### 2. PUBLIC SURFACE

| Name | Behaviour |
| :--- | :--- |
| `set_trace(paused=True)` | open the UI on the caller frame; `paused=False` continues until the next break |
| `post_mortem(tb=None, e_type=None, e_value=None)` | debug an exception |
| `pm()` | post mortem of `sys.last_type/value/traceback` |
| `runscript(mainpyfile, args=None, pre_run="", steal_output=False)` | run a script under the debugger |
| `runstatement(statement, globals=None, locals=None)` | run a statement |
| `runcall(function, *args, **kwargs)` | call a function |
| `set_interrupt_handler(interrupt_signal=SIGINT)` | Ctrl-C breaks into the debugger |
| `pudb.remote.set_trace(host='127.0.0.1', port=6899, term_size=None, reverse=False)` | debug over telnet |
| `python -m pudb script.py` / `pudb3 script.py` | the command line |
| environment `XDG_CONFIG_HOME` | base of the settings directory (`pudb/` under it) |

### 3. HOW IT WORKS INTERNALLY

`Debugger.interaction(frame, exc_tuple)` builds or reuses `DebuggerUI`, loads the saved breakpoints, then runs the urwid main loop (`ui.call_with_ui(ui.event_loop, ...)`): the screen is switched with `curses`, a raw terminal mode is entered and always restored on exit. `user_line(frame)` (called by `bdb` on a stop) refreshes the stack, the variable panes and the source pane, and enters the loop. Keys are received as urwid key names; unhandled keys fall to the focused pane. The source pane uses `pygments` to tokenize each line (`python3` lexer) into palette attributes. Breakpoints are `bdb.Breakpoint` objects; the file `breakpoints` in the settings dir stores them as `b <file>:<line>` with an optional `, <condition>` (saved on exit and re-set on start for files that still exist). The variable pane keeps for each frame an expansion state; the stringifier setting (`type`, `str`, `repr`, `custom`) picks how an entry value becomes text, `custom` loads a user supplied function.

### 4. KEYS, PANES AND SETTINGS

Source pane (single key actions in the design): `n` next, `s` step into, `c` continue, `r` finish (run to return), `u` until, `t` run to cursor, `b` toggle breakpoint, `B` edit breakpoints, `!` Python shell, `m` module browser, `o` output screen, `/` search, `,` search next, `.` search previous, `L` go to line, `e` show exception, `q` quit, `?` help. Others: `ctrl-p` preferences, `tab` toggle the focus, `H` go to the current line, `+`/`-` sidebar size, `V`/`S`/`C`/`B` focus panes, `j`/`k` move, `ctrl-x` switch to console, `F1` help.

Panes: source, variables, stack, breakpoints, command line / Python console (`ctrl-x`). Settings in `pudb.cfg` (`[pudb]` section): `breakpoints_weight`, `current_stack_frame`, `custom_shell`, `custom_stringifier`, `display` (`auto`, `raw`, `curses`), `line_numbers`, `prompt_on_quit`, `seen_welcome`, `shell`, `sidebar_width`, `stack_weight`, `stringifier`, `theme`, `variables_weight`, `wrap_variables`, `hide_cmdline_win`, `default_variables_access_level`.

The search of the source pane is case insensitive substring search starting after the cursor (`/` to enter the text, `,`/`.` repeat); the design models it as `console_debug_search(hay, needle, from)`.

### 5. EDGE CASES, PLATFORM AND SECURITY NOTES

- Needs a real terminal (a tty with curses); without one pudb falls back to a raw `Pdb`-like prompt or fails; the design returns `ERR_CONSOLE_DEBUG_NO_TERMINAL`.
- Windows needs `windows-curses`; the terminal must support 256 colors for the `-256` themes.
- Terminal restore: the UI uses `try`/`finally` so a crash restores the screen; a killed process may leave the tty raw (`reset`).
- Threads: `set_trace` stops only the calling thread; the interrupt handler works in the main thread only.
- Remote debugging opens a telnet port without authentication: bind to localhost only, tunnel over SSH; anyone who connects can execute code in the process.
- The settings and breakpoints files are read at start: a world writable settings directory is a code execution vector (`custom_stringifier` and `custom_shell` run user code).
- Source decoding uses the PEP 263 coding comment through `detect_encoding`.
- A breakpoint line `file:line` splits at the last colon before the comma; conditions may themselves contain commas, so only the first `, ` separates.

### 6. CONVERTED DESIGN IN VETRA

```vtra
$lang: 1;
$import: ./errors;
$const: uint64 CONSOLE_DEBUG_ACT_NEXT <- 1;
$const: uint64 CONSOLE_DEBUG_ACT_STEP <- 2;
$const: uint64 CONSOLE_DEBUG_ACT_CONTINUE <- 3;
$const: uint64 CONSOLE_DEBUG_ACT_FINISH <- 4;
$const: uint64 CONSOLE_DEBUG_ACT_UNTIL <- 5;
$const: uint64 CONSOLE_DEBUG_ACT_RUN_TO_CURSOR <- 6;
$const: uint64 CONSOLE_DEBUG_ACT_TOGGLE_BREAKPOINT <- 7;

$fn:"console_debug_key_action"(uint64 key) -> uint64;                           # ASCII key -> action id, 0 unbound
$fn:"console_debug_search"(&[uint8] hay, &[uint8] needle, uint64 from, &uint64 at) -> int64;
$fn:"console_debug_parse_breakpoint"(&[uint8] s, &uint64 colon, &uint64 line, &uint64 cond_at) -> int64;
$fn:"console_debug_stringifier_id"(&[uint8] name) -> uint64;                    # type 1, str 2, repr 3, custom 4
```

Screens are built from `$std::devtools::tui` widgets (panes are rectangles of a layout, the diff renderer repaints changed cells); stepping is the same trace service as in `pdb`. `console_debug_set_trace` returns `ERR_CONSOLE_DEBUG_NO_TERMINAL` and the run functions `ERR_CONSOLE_DEBUG_NOT_IMPLEMENTED` until both exist.

### 7. REAL CODE

Folder `vetra/std/devtools/debugger` (`vpi.vtra`, `errors.vtra`, `ui.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools/debugger`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `console_debug_search`, `console_debug_parse_breakpoint`, `console_debug_lower` | built | pure |
| `console_debug_key_action` | subset | single keys of the source pane |
| `console_debug_stringifier_id` | subset | names only |
| `set_trace`, `post_mortem`, `pm`, `runscript`, `runstatement`, `runcall`, `set_interrupt_handler`, `remote.set_trace`, settings load/save | stub | terminal, interpreter, sockets, files |
| themes, panes, `bdb` hooks, launcher | out-of-scope | owned by tui/rich and the trace layer |

Error band: E11432..E11439.

### 8. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_CONSOLE_DEBUG_NOT_FOUND, ERR_CONSOLE_DEBUG_BAD_BREAKPOINT, ERR_CONSOLE_DEBUG_BAD_KEY, ERR_CONSOLE_DEBUG_BAD_ARGUMENT, ERR_CONSOLE_DEBUG_BAD_SETTING,
    ERR_CONSOLE_DEBUG_NO_TERMINAL, ERR_CONSOLE_DEBUG_BAD_STATE, ERR_CONSOLE_DEBUG_NOT_IMPLEMENTED, CONSOLE_DEBUG_ACT_NEXT, CONSOLE_DEBUG_ACT_STEP, CONSOLE_DEBUG_ACT_CONTINUE,
    CONSOLE_DEBUG_ACT_FINISH, CONSOLE_DEBUG_ACT_UNTIL, CONSOLE_DEBUG_ACT_RUN_TO_CURSOR, CONSOLE_DEBUG_ACT_TOGGLE_BREAKPOINT, CONSOLE_DEBUG_ACT_EDIT_BREAKPOINTS,
    CONSOLE_DEBUG_ACT_SHELL, CONSOLE_DEBUG_ACT_MODULE_BROWSER, CONSOLE_DEBUG_ACT_OUTPUT, CONSOLE_DEBUG_ACT_SEARCH, CONSOLE_DEBUG_ACT_SEARCH_NEXT, CONSOLE_DEBUG_ACT_SEARCH_PREV,
    CONSOLE_DEBUG_ACT_GOTO_LINE, CONSOLE_DEBUG_ACT_QUIT, CONSOLE_DEBUG_ACT_HELP, CONSOLE_DEBUG_ACT_EXCEPTION, console_debug_key_action, console_debug_lower, console_debug_search,
    console_debug_parse_breakpoint, console_debug_stringifier_id, console_debug_set_trace, console_debug_post_mortem, console_debug_pm, console_debug_runscript, console_debug_runstatement,
    console_debug_runcall, console_debug_set_interrupt_handler, console_debug_remote_set_trace, console_debug_load_settings, console_debug_save_settings,
    console_debug_save_breakpoints };
```

---

## PART 4: DEBUG ADAPTER (module part `debug_adapter`, converted from debugpy)

- **NOTE**: This specification defines **`$std::devtools::debugger`**, the member module of the [`std-devtools`](std-devtools-library.md) package that reverse engineers the third party `debugpy` package (the Python implementation of the Debug Adapter Protocol, DAP, used by editors; built on `pydevd`) into the Vetra design. Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.debugger" get .`.
- **NOTE**: Public surface covered: `listen`, `connect`, `wait_for_client`, `is_client_connected`, `breakpoint`, `configure`, `trace_this_thread`, `log_to`, the command line `python -m debugpy` with all its options, the DAP base protocol framing, the request set and the events.
- **NOTE**: snake_case, status `int64` with registered `ERR_DEBUG_ADAPTER_*` codes (band E11440..E11447), out parameters. The framing, the command table and the endpoint parsing are built and tested in `vetra/std/devtools/debugger`; sockets, the adapter and the pydevd tracer are stubs.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. How it works internally (DAP framing, sessions, tracing)
4. Message flow of a debugging session
5. Edge cases, platform and security notes
6. Converted design in Vetra
7. Real code
8. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

An editor (the DAP client) talks to a debug adapter; the adapter controls the debuggee. debugpy has three processes: the client, the adapter (`debugpy.adapter`, a server speaking DAP to the editor and to the launcher/server), and the debuggee side (`debugpy.server` with `pydevd` inside the program). Source tree: `debugpy/public_api.py` (the functions), `debugpy/server/` (`api.py`, `attach_pid_injected.py`), `debugpy/adapter/` (`clients.py`, `servers.py`, `launchers.py`, `sessions.py`, `components.py`), `debugpy/launcher/` (spawns the program, `debuggee.py`), `debugpy/common/` (`messaging.py`: the JSON message layer, `json.py`, `sockets.py`, `log.py`, `singleton.py`, `util.py`, `timestamp.py`), `debugpy/_vendored/pydevd/` (tracing engine: `_pydevd_bundle`, `pydevd_frame_eval`, `pydevd_attach_to_process`).

### 2. PUBLIC SURFACE

| Name | Behaviour |
| :--- | :--- |
| `debugpy.listen((host, port) or port, in_process_debug_adapter=False)` | start the adapter and accept a client; returns `(host, port)`; `port 0` picks a free one; default host `127.0.0.1` |
| `debugpy.connect((host, port) or port)` | connect out to a client that listens (reverse attach) |
| `debugpy.wait_for_client()` | block until a client has attached |
| `debugpy.is_client_connected()` | boolean |
| `debugpy.breakpoint()` | break when a client is attached (the hook behind `breakpoint()`) |
| `debugpy.configure(properties=None, **kwargs)` | `python` (interpreter for the adapter and launcher subprocesses), `subProcess` (bool), `qt` |
| `debugpy.trace_this_thread(enable)` | enable or disable tracing of the current thread |
| `debugpy.log_to(path)` | write the log files in that directory |
| `debugpy.__version__` | package version |

Command line `python -m debugpy [--listen [host:]port | --connect [host:]port] [--wait-for-client] [--log-to path] [--log-to-stderr] [--configure-<prop> value] [--no-debug-sub-processes] (-m module | -c code | --pid pid | file) [args]`. Port default used in documentation: 5678 (the library has no default: `listen` needs a port).

### 3. HOW IT WORKS INTERNALLY

#### 3.1 DAP base protocol

Every message is a header block plus a JSON body: `Content-Length: <bytes>\r\n\r\n<body>`. Other header fields are allowed (`Content-Type: application/vscode-jsonrpc; charset=utf-8`) and ignored. The header is ASCII, lines end in CR LF, the block ends with an empty line; the length counts body bytes (UTF-8), not characters. A reader accumulates bytes until `\r\n\r\n` is present (else needs more), parses the length, then waits for that many body bytes. Field names are case insensitive. A negative, non numeric or absurdly large length is a protocol error (a limit protects memory: 64 MiB in this design). Bodies are JSON objects with `seq` (integer, unique per sender), `type` (`request`, `response`, `event`), and for requests `command` and `arguments`, for responses `request_seq`, `success`, `command`, `message`, `body`, for events `event` and `body`.

#### 3.2 Requests handled

`initialize` (capabilities exchange), `launch`, `attach`, `configurationDone`, `setBreakpoints`, `setFunctionBreakpoints`, `setExceptionBreakpoints`, `setDataBreakpoints`, `threads`, `stackTrace`, `scopes`, `variables`, `setVariable`, `source`, `evaluate`, `completions`, `continue`, `next`, `stepIn`, `stepOut`, `pause`, `goto`, `restartFrame`, `exceptionInfo`, `disconnect`, `terminate`, `loadedSources`, `modules`, `setExpression`, `dataBreakpointInfo`, `runInTerminal` (reverse request from the adapter). Events: `initialized`, `stopped`, `continued`, `exited`, `terminated`, `thread`, `output`, `breakpoint`, `module`, `loadedSource`, `process`, `debugpyAttach`, `debugpySockets`.

#### 3.3 Tracing in the debuggee

`pydevd` installs `sys.settrace` (or `sys.monitoring` on 3.12+, or the frame evaluator in Cython) through `pydevd.settrace`. Per thread it keeps a `PyDBAdditionalThreadInfo` with the stepping mode (`pydev_step_cmd`, `pydev_step_stop`), breakpoint lookup is per file in `breakpoints` dicts, condition and hit count are evaluated in the frame, `skip` rules exclude library code (`just my code`). A stop notifies the adapter through the server connection, which sends a `stopped` event to the client.

#### 3.4 Attach to pid

`--pid` injects a shared library into the target using `gdb` on Linux, `lldb` on macOS, and a `CreateRemoteThread` helper (`attach_amd64.dll`) on Windows; the injected code runs `attach_pid_injected.attach` which imports debugpy and calls `listen`.

### 4. MESSAGE FLOW OF A SESSION

1. Client sends `initialize`; adapter answers with capabilities and sends the `initialized` event.
2. Client sends `attach` or `launch`; adapter contacts or spawns the debuggee.
3. Client sends `setBreakpoints` per file, `setExceptionBreakpoints`, then `configurationDone`.
4. Debuggee runs; a hit creates `stopped` (reason `breakpoint`, `step`, `exception`, `pause`); client asks `threads`, `stackTrace`, `scopes`, `variables`.
5. The client resumes with `continue`/`next`/`stepIn`/`stepOut`; at the end `exited` and `terminated` events, then `disconnect`.

### 5. EDGE CASES, PLATFORM AND SECURITY NOTES

- A partial read: a header split across reads must not be parsed until the blank line is complete; a body split likewise.
- A header without Content-Length is a protocol error; a header line without CR LF (bare LF) is rejected.
- Security: `listen` with a host other than localhost exposes full code execution to the network with no authentication; debugpy documents this and recommends SSH tunnels. `--pid` injection needs ptrace rights (Yama `ptrace_scope` on Linux).
- `evaluate` and `setVariable` run arbitrary code in the debuggee.
- Subprocess debugging (`subProcess`) patches `subprocess`/`os.exec*` to start children under debugpy with a new port.
- Platform: on Windows the launcher uses `CreateProcess` with a console option; `runInTerminal` asks the editor to spawn an integrated terminal.
- Threads started by native code need `trace_this_thread` or `pydevd.settrace` per thread.
- Logging may include source text and variable values; keep log directories private.

### 6. CONVERTED DESIGN IN VETRA

```vtra
$lang: 1;
$import: ./errors;
$const: uint64 DEBUG_ADAPTER_DEFAULT_PORT <- 5678;
$const: uint64 DEBUG_ADAPTER_MAX_BODY <- 67108864;

# "Content-Length: N\r\n\r\n"
$fn:"debug_adapter_protocol_write_header"(uint64 body_len, &[uint8] out, &uint64 n) -> int64;
# ERR_DEBUG_ADAPTER_NEED_MORE (header incomplete), ERR_DEBUG_ADAPTER_NO_CONTENT_LENGTH, ERR_DEBUG_ADAPTER_BAD_HEADER
$fn:"debug_adapter_protocol_parse_header"(&[uint8] buf, &uint64 content_len, &uint64 body_at) -> int64;
$fn:"debug_adapter_protocol_command_id"(&[uint8] c) -> uint64;                  # 20 request commands, 0 unknown
$fn:"debug_adapter_protocol_parse_port"(&[uint8] s, &uint64 port) -> int64;     # "host:port" or "port", 1..65535
```

Transport and adapter are stubs (`ERR_DEBUG_ADAPTER_NO_TRANSPORT`, `ERR_DEBUG_ADAPTER_NOT_IMPLEMENTED`). In the full design the adapter is a daemon of the interpreter plane: it reads with a loop around `debug_adapter_protocol_parse_header`, decodes the body with the JSON module, routes by `debug_adapter_protocol_command_id` to handlers that operate on the trace service shared with `pdb`, and writes responses with `debug_adapter_protocol_write_header` followed by the body. Sequence numbers are a monotone counter per sender.

### 7. REAL CODE

Folder `vetra/std/devtools/debugger` (`vpi.vtra`, `errors.vtra`, `dap.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools/debugger`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `debug_adapter_protocol_write_header`, `debug_adapter_protocol_parse_header`, `debug_adapter_protocol_parse_port` | built | pure framing |
| `debug_adapter_protocol_command_id` | subset | 20 commands |
| `listen`, `connect`, `wait_for_client`, `is_client_connected`, `breakpoint`, `configure`, `trace_this_thread`, `log_to`, adapter, launcher, dispatch | stub | sockets, processes, tracer |
| pydevd, attach to pid, JSON bodies | out-of-scope | trace layer, injection, serialization modules |

Error band: E11440..E11447.

### 8. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_DEBUG_ADAPTER_NEED_MORE, ERR_DEBUG_ADAPTER_BAD_HEADER, ERR_DEBUG_ADAPTER_NO_CONTENT_LENGTH, ERR_DEBUG_ADAPTER_BAD_PORT,
    ERR_DEBUG_ADAPTER_BUFFER_TOO_SMALL, ERR_DEBUG_ADAPTER_UNKNOWN_COMMAND, ERR_DEBUG_ADAPTER_NO_TRANSPORT, ERR_DEBUG_ADAPTER_NOT_IMPLEMENTED,
    DEBUG_ADAPTER_DEFAULT_PORT, DEBUG_ADAPTER_MAX_BODY, debug_adapter_protocol_write_header, debug_adapter_protocol_lower, debug_adapter_protocol_is_length_field, debug_adapter_protocol_parse_header, debug_adapter_protocol_eq,
    debug_adapter_protocol_command_id, debug_adapter_protocol_parse_port, debug_adapter_listen, debug_adapter_connect, debug_adapter_wait_for_client, debug_adapter_is_client_connected,
    debug_adapter_breakpoint, debug_adapter_configure, debug_adapter_trace_this_thread, debug_adapter_log_to, debug_adapter_adapter, debug_adapter_launcher,
    debug_adapter_dispatch };
```

---

## PART 5: LINE TRACE (module part `line_trace`, converted from pysnooper)

- **NOTE**: This specification defines **`$std::devtools::debugger`**, the member module of the [`std-devtools`](std-devtools-library.md) package that reverse engineers the third party `PySnooper` package (a poor man's debugger: the `@pysnooper.snoop()` decorator logs every executed line and every variable change) into the Vetra design. Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.debugger" get .`.
- **NOTE**: Public surface covered: `snoop` with every parameter, the context manager form, the event line format, the variable change protocol (`Starting var`, `New var`, `Modified var`), `watch`, `watch_explode`, `depth`, `thread_info`, `relative_time`, `custom_repr`, `max_variable_length`, `normalize`, `color`.
- **NOTE**: snake_case, status `int64` with registered `ERR_LINE_TRACE_*` codes (band E11424..E11431), out parameters. The event line assembly and the variable table diff are built and tested in `vetra/std/devtools/debugger`; the `sys.settrace` tracer is a stub.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. How it works internally
4. Output format
5. Edge cases, platform and security notes
6. Converted design in Vetra
7. Real code
8. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

Modules of the package: `tracer.py` (class `Tracer`, the decorator/context manager `snoop`), `variables.py` (`BaseVariable`, `CommonVariable`, `Attrs`, `Keys`, `Indices`, `Exploding`: how a watch expression turns into `(name, value)` pairs), `pycompat.py` (Python 2/3 shims, `PathLike`, `time_isoformat`), `utils.py` (`shitcode`, `get_shortish_repr`, `truncate`, `ensure_tuple`, `WritableStream`, `DEFAULT_REPR_RE`), `__init__.py` (exports `snoop`, `__version__`).

### 2. PUBLIC SURFACE

`snoop(output=None, watch=(), watch_explode=(), depth=1, prefix='', overwrite=False, thread_info=False, custom_repr=(), max_variable_length=100, normalize=False, relative_time=False, color=True)`

| Parameter | Meaning |
| :--- | :--- |
| `output` | `None` stderr; a path (string or `PathLike`) appends to the file; a stream with `write`; a callable receiving each text |
| `watch` | extra expressions evaluated each line, for example `'self.x'`, `'foo.bar'` |
| `watch_explode` | like `watch` but shows the items: `Attrs` (`'foo'` all attributes), `Keys` (`'d['`) mappings, `Indices` (`'l'` sequences), `Exploding` chooses by type |
| `depth` | how many call levels below the decorated function are traced; the lines are indented 4 blanks per level |
| `prefix` | text in front of every line, to tell two snoopers apart |
| `overwrite` | truncate the output file at start instead of appending |
| `thread_info` | add thread id and name before the event |
| `custom_repr` | pairs `(predicate-or-type, repr_function)` consulted before `repr` |
| `max_variable_length` | truncate value text to this length with `...` in the middle (default 100, `None` unlimited) |
| `normalize` | remove machine specific parts (file path prefix, times, `0x...` addresses) for diffable logs |
| `relative_time` | print time since the start instead of the clock |
| `color` | colorize on a terminal that supports it (`Style`: variable lines green/yellow, events cyan) |

`snoop` returns a `Tracer`; applied to a function it wraps it (also generators, coroutines and classes: all methods), used in `with` it traces the block. Applied to a class it decorates the methods. `pysnooper.__version__` is the package version.

### 3. HOW IT WORKS INTERNALLY

1. `Tracer.__call__(function)` builds a wrapper; on call it enters `self`, runs the function, leaves; for generators it wraps the generator so tracing starts at every resume.
2. `__enter__` stores the caller frame (`thread_local.original_trace_functions`), `sys.settrace(self.trace)` and sets `frame.f_trace`; `__exit__` restores the previous trace functions.
3. `trace(frame, event, arg)` is the dispatch function. It ignores frames outside the decorated code except when `depth` allows (`thread_local.depth` counts the call depth by `call`/`return` events; frames deeper than `depth` return `None`, which stops tracing them).
4. At `call` it prints `Starting var:.. name = value` for every local (the first table is compared against an empty one, so all entries are new) and the source line of the `def`.
5. At `line` it computes the new variable table: `self.frame_to_local_reprs[frame]` is a dict name to repr text. For each variable of `local_reprs` plus the `watch` entries it compares with the previous dict: absent -> `New var:....... name = value`, different -> `Modified var:.. name = value`, equal -> nothing. Names are right aligned dots (`New var:.......`, `Modified var:..`). Then prints the event line.
6. At `return` prints `Return value:.. value` and the line with event `return`; at `exception` prints `Exception:..` with the exception repr and the event line; the text `Call ended by exception` marks a frame left by an exception.
7. The source text of a line comes from `linecache` (`get_source_from_frame`, handles `.pyc`, zip imports and `IPython` cells); a line that is not found prints `SOURCE IS UNAVAILABLE`.
8. Output is written with `self._write`, which formats `prefix + text + "\n"`.

### 4. OUTPUT FORMAT

```
event line : {indent}{time} {thread_info}{event:9} {line_no:4} {source_line}
indent     : "    " * depth
time       : HH:MM:SS.ffffff  (time of day, microseconds) ; relative_time: elapsed
event      : call | line | return | exception | opcode   (left aligned in 9 columns)
line_no    : right aligned in 4 columns
variable   : {indent}{prefix_dots} name = value
```

Example: `    21:13:12.521211 line        42 x = 1` (here a depth of 1).

### 5. EDGE CASES, PLATFORM AND SECURITY NOTES

- `sys.settrace` is per thread: other threads are not traced; the decorator on a function that starts threads shows only the calling thread.
- A debugger or coverage tool already using `sys.settrace` is saved and restored, but runs only while PySnooper does not trace; `sys.monitoring` is not used by PySnooper (3.12+ still works through the legacy hook).
- Watch expressions are evaluated with `eval` in the frame: they run arbitrary code and may have side effects; never take them from untrusted input.
- Values are shown through `repr` (bounded by `max_variable_length`): secrets in locals end up in the log file; `custom_repr` can mask them. `normalize` helps with reproducible logs but does not scrub secrets.
- Overhead is large (every line event runs Python code); not for production.
- Time: wall clock of the local zone; the design takes the time of day in microseconds as input and rejects 24 hours or more (`ERR_LINE_TRACE_BAD_TIME`).
- Long line source: the line text is printed as is, no wrapping.

### 6. CONVERTED DESIGN IN VETRA

```vtra
$lang: 1;
$import: ./errors;
$const: uint64 LINE_TRACE_TEXT_EVENT_CALL <- 1;
$const: uint64 LINE_TRACE_TEXT_EVENT_LINE <- 2;
$const: uint64 LINE_TRACE_TEXT_EVENT_RETURN <- 3;
$const: uint64 LINE_TRACE_TEXT_EVENT_EXCEPTION <- 4;
$const: uint64 LINE_TRACE_TEXT_EVENT_OPCODE <- 5;
$const: uint64 LINE_TRACE_TEXT_CHANGE_NONE <- 0;
$const: uint64 LINE_TRACE_TEXT_CHANGE_NEW <- 1;
$const: uint64 LINE_TRACE_TEXT_CHANGE_MODIFIED <- 2;

$fn:"line_trace_text_event_id"(&[uint8] name) -> uint64;
# parallel hash tables; kind[i] per current entry, returns the number of changed entries
$fn:"line_trace_text_diff"(&[uint64] prev_names, &[uint64] prev_values, uint64 prev_count,
              &[uint64] cur_names, &[uint64] cur_values, uint64 cur_count, &[uint64] kind) -> int64;
$fn:"line_trace_text_format_time"(uint64 us, &[uint8] out, &uint64 n) -> int64;        # "HH:MM:SS.ffffff", 15 bytes
$fn:"line_trace_text_format_event"(uint64 depth, uint64 us, &[uint8] event, uint64 lineno, &[uint8] source, &[uint8] out, &uint64 n) -> int64;
```

Tracer design: the tracer is an interpreter plane service with a callback per event; the callback fills the current variable table (hash of the name text, hash of the repr text), calls `line_trace_text_diff` against the stored table, then emits one text line per changed entry (`New var` / `Modified var`) and the event line from `line_trace_text_format_event`. The stub entry points `line_trace_snoop`, `line_trace_snoop_enter`, `line_trace_snoop_exit` return `ERR_LINE_TRACE_NOT_IMPLEMENTED` until the trace service exists.

### 7. REAL CODE

Folder `vetra/std/devtools/debugger` (`vpi.vtra`, `errors.vtra`, `trace.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools/debugger`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `line_trace_text_event_id`, `line_trace_text_diff`, `line_trace_text_format_time`, `line_trace_text_format_event`, `line_trace_text_put`, `line_trace_text_eq` | built | pure |
| `snoop` (all parameters), context manager | stub | `sys.settrace`, decorators |
| `watch`, `watch_explode`, `custom_repr`, `normalize`, `thread_info`, `color`, `overwrite` | out-of-scope / stub | needs `eval`, strings as values, threads, terminal |
| source lookup | stub | `linecache` |

Error band: E11424..E11431.

### 8. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_LINE_TRACE_BUFFER_TOO_SMALL, ERR_LINE_TRACE_BAD_EVENT, ERR_LINE_TRACE_BAD_TIME, ERR_LINE_TRACE_TABLE_FULL,
    ERR_LINE_TRACE_BAD_ARGUMENT, ERR_LINE_TRACE_NO_SOURCE, ERR_LINE_TRACE_BAD_STATE, ERR_LINE_TRACE_NOT_IMPLEMENTED, LINE_TRACE_TEXT_EVENT_CALL,
    LINE_TRACE_TEXT_EVENT_LINE, LINE_TRACE_TEXT_EVENT_RETURN, LINE_TRACE_TEXT_EVENT_EXCEPTION, LINE_TRACE_TEXT_EVENT_OPCODE, LINE_TRACE_TEXT_CHANGE_NONE, LINE_TRACE_TEXT_CHANGE_NEW, LINE_TRACE_TEXT_CHANGE_MODIFIED,
    line_trace_text_eq, line_trace_text_event_id, line_trace_text_diff, line_trace_text_put, line_trace_text_format_time, line_trace_text_format_event, line_trace_snoop, line_trace_snoop_enter,
    line_trace_snoop_exit, line_trace_watch, line_trace_watch_explode, line_trace_snapshot_variables, line_trace_get_source_lines };
```

---

## PART 6: PRINT INSPECT (module part `print_inspect`, converted from icecream)

- **NOTE**: This specification defines **`$std::devtools::debugger`**, the member module of the [`std-devtools`](std-devtools-library.md) package that reverse engineers the third party `icecream` package (`ic()`, a better `print` for debugging) into the Vetra design. Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.debugger" get .`.
- **NOTE**: Public surface covered: `ic`, `ic.format`, `ic.enable`, `ic.disable`, `ic.enabled`, `ic.configureOutput` and all its options, `install`, `uninstall`, the module constants and the output line shapes.
- **NOTE**: snake_case, status `int64` with registered `ERR_PRINT_INSPECT_*` codes (band E11416..E11423), caller owned output buffers, out parameters.
- **NOTE**: The text assembly and the argument splitting are built and tested in `vetra/std/devtools/debugger`; reading the caller's source text and pretty printing values are stubs.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. How it works internally
4. Output line grammar
5. Edge cases, platform and security notes
6. Converted design in Vetra
7. Real code
8. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`ic(a, b)` prints `ic| a: 1, b: 2` and returns its arguments, so it can be dropped into an expression. It differs from `print` in that it shows the source text of every argument. The package is five small modules: `icecream.py` (`IceCreamDebugger`, `ic`, `install`), `builtins.py`, `coloring.py` (a pygments style for colorized output), `__init__.py`, and the dependency `executing` (source node lookup) plus `asttokens`.

### 2. PUBLIC SURFACE

| Name | Behaviour |
| :--- | :--- |
| `ic(*args)` | print `prefix + "expr: value"` per argument on one line; no arguments prints the context `ic| file:line in fn()`; returns `None` (no args), the single argument, or the tuple of arguments |
| `ic.format(*args)` | same text, returned instead of printed |
| `ic.enable()` / `ic.disable()` | switch output; the call still returns its arguments |
| `ic.enabled` | property, current state |
| `ic.configureOutput(prefix, outputFunction, argToStringFunction, includeContext, contextAbsPath)` | change options; a value left `unspecified` stays; calling with nothing raises `TypeError` |
| `install(ic='ic')` / `uninstall(ic='ic')` | add or remove the name in `builtins` so no import is needed |
| `ic.lineWrapWidth` | wrap limit, default 70 |
| `DEFAULT_PREFIX` | `"ic| "` |
| `DEFAULT_LINE_WRAP_WIDTH` | 70 |
| `DEFAULT_CONTEXT_DELIMITER` | `"- "` |
| `NO_SOURCE_AVAILABLE_WARNING_MESSAGE` | printed when no source is found: `Failed to access the underlying source code for analysis. Was ic() invoked in a REPL (e.g. python -i), a frozen application (e.g. packaged with PyInstaller), or did the source code change during execution?` |

`prefix` may be a string or a callable returning a string; `outputFunction` receives the finished text (default writes to `sys.stderr`); `argToStringFunction` converts a value to text (default `pprint.pformat` with the wrap width, strings through `repr`).

### 3. HOW IT WORKS INTERNALLY

1. `ic` is an `IceCreamDebugger` instance; `__call__(*args)` gets the caller frame with `inspect.currentframe().f_back`.
2. `_formatArgs` asks `executing.Source.executing(callFrame)` for the AST node of the call at the current bytecode offset. The argument source texts come from `asttokens` (`source.asttokens().get_text(arg)`); when the node is unavailable the text is the argument index and the warning above is printed once.
3. Every `(expr_text, value)` pair becomes `expr: value_text`, where `value_text` is `argToStringFunction(value)`; string literals as arguments show only their value (`ic("hi")` prints `ic| 'hi'`).
4. `_formatContext` builds `filename:lineno in parentFunction()`; the file name is the base name unless `contextAbsPath` is set; for module level the ` in fn()` part is omitted (design rule here for the empty function name).
5. The pieces are joined: with context `prefix + context + "- " + args` (delimiter `DEFAULT_CONTEXT_DELIMITER`), without `prefix + args`. Arguments are joined by `", "` when the one line form fits in `lineWrapWidth`; otherwise every pair goes on its own line.
6. Multi line values keep their line feeds; `_prefixLines` indents every continuation line with `len(prefix)` blanks so the text stays aligned under the first line.
7. Return value: no args `None`; one arg that arg; several the tuple.

The splitting of the argument text of a call into top level arguments is the part of step 2 that is a pure algorithm: scan, track bracket depth over `( [ {`, skip quoted strings with backslash escapes, cut at the commas of depth zero.

### 4. OUTPUT LINE GRAMMAR

```
line      = prefix body
body      = [context "- "] pair {", " pair} | context
pair      = expr ": " value_text
context   = file ":" decimal [" in " function "()"]
prefix    = "ic| " by default
wrapped   = prefix + first_line ; each following line = blanks(len(prefix)) + text
```

### 5. EDGE CASES, PLATFORM AND SECURITY NOTES

- Source lookup fails in the REPL, in `exec` strings, in frozen executables and after the file changed on disk: the fallback prints the warning and uses positional text.
- Two `ic()` calls on one line need the `executing` bytecode matching to be unambiguous; in 3.11+ it is, with the specializing interpreter it needs care.
- Output goes to stderr by default so it does not mix with program output; `outputFunction=logging.debug` redirects.
- Values are formatted by `repr`/`pformat`: a malicious `__repr__` runs code, and large objects cost time; `argToStringFunction` can bound it.
- Colorizing uses pygments and terminal detection; `NO_COLOR` is not read by icecream itself.
- Thread safety: output of one `ic` call is a single write; two threads interleave whole lines.
- Calling `ic` disabled costs the argument evaluation only, no formatting.

### 6. CONVERTED DESIGN IN VETRA

```vtra
$lang: 1;
$import: ./errors;
$const: uint64 PRINT_INSPECT_LINE_WRAP_WIDTH <- 70;

$fn:"print_inspect_append"(&[uint8] out, &uint64 n, &[uint8] src) -> int64;          # ERR_PRINT_INSPECT_BUFFER_TOO_SMALL
$fn:"print_inspect_append_u64"(&[uint8] out, &uint64 n, uint64 v) -> int64;
$fn:"print_inspect_format_pair"(&[uint8] expr, &[uint8] value, &[uint8] out, &uint64 n) -> int64;     # "expr: value"
$fn:"print_inspect_format_line"(&[uint8] prefix, &[uint8] body, &[uint8] out, &uint64 n) -> int64;    # aligned continuation lines
$fn:"print_inspect_format_context"(&[uint8] file, uint64 line, &[uint8] func, &[uint8] out, &uint64 n) -> int64;
$fn:"print_inspect_needs_wrap"(uint64 length) -> uint64;
$fn:"print_inspect_arg_end"(&[uint8] s, uint64 start, &uint64 end) -> int64;   # next top level comma; ERR_PRINT_INSPECT_UNBALANCED / _NO_MORE
```

Typical use: the compiler front end passes the call's argument text; the caller loops `print_inspect_arg_end` to cut it, formats every value to text with the value formatters of its own module, builds `print_inspect_format_pair` per argument and `print_inspect_format_line` for the whole. The call itself (`ic`, `print_inspect_format`) needs the caller's source node: the design asks the compiler to hand the argument texts as a constant slice, which removes the `executing` dependency entirely; until then the entry points are stubs.

### 7. REAL CODE

Folder `vetra/std/devtools/debugger` (`vpi.vtra`, `errors.vtra`, `format.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools/debugger`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `print_inspect_format_pair`, `print_inspect_format_line`, `print_inspect_format_context`, `print_inspect_arg_end`, `print_inspect_append`, `print_inspect_append_u64` | built | pure |
| `print_inspect_needs_wrap`, `lineWrapWidth` | subset | rule only, no re-wrapping |
| `ic`, `ic.format`, `enable`, `disable`, `enabled`, `configureOutput`, `install`, `uninstall`, `argToStringFunction` | stub | call site source, global state, pretty printer |
| attributes, colorize | out-of-scope | object attributes, pygments |

Error band: E11416..E11423.

### 8. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_PRINT_INSPECT_BUFFER_TOO_SMALL, ERR_PRINT_INSPECT_UNBALANCED, ERR_PRINT_INSPECT_NO_MORE, ERR_PRINT_INSPECT_BAD_ARGUMENT,
    ERR_PRINT_INSPECT_NO_SOURCE, ERR_PRINT_INSPECT_DISABLED, ERR_PRINT_INSPECT_BAD_STATE, ERR_PRINT_INSPECT_NOT_IMPLEMENTED, PRINT_INSPECT_LINE_WRAP_WIDTH,
    print_inspect_append, print_inspect_append_u64, print_inspect_format_pair, print_inspect_format_line, print_inspect_format_context, print_inspect_needs_wrap, print_inspect_arg_end, ic, print_inspect_format,
    print_inspect_enable, print_inspect_disable, print_inspect_enabled, print_inspect_configure_output, print_inspect_install, print_inspect_uninstall, print_inspect_argument_to_string,
    print_inspect_set_line_wrap_width };
```
