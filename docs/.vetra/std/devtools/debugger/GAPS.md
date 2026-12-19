# debugger: status of the public names per part

The language has no trace hook and no interpreter, so a program marks its functions, lines and variables (`debug_enter`, `step_debug_line`, `debug_var`, `debug_exit` and the part's own forms) and reports variable values as text. All parts share the session in `step_debug/session.vtra`.

`vprof pdb|snoop|dap program.vtra` inserts these marks into a copy of the program, compiles and runs it, so nothing is marked by hand (checked by `tests/vdk/vlib_run/data/vprof_check.py`). It reports the integer, bool and str parameters and locals of the functions of that file; structs, lists and maps are not shown.

Status values: `built`, `subset` (narrower than the reference), `not built`, `out-of-scope`.
Checked by `tests/vdk/vlib_run/step_debug_test.vtra`, `debugger_parts_test.vtra` and `data/debug_adapter_check.py`.

## Part `step_debug` (converted from pdb)

| Name | Status | Reason |
| :--- | :--- | :--- |
| prompt commands: help where up down break tbreak clear disable enable condition ignore commands continue next step return until list longlist args p pp whatis source display undisplay alias unalias quit restart retval ! exceptions | subset | `p` evaluates a variable, a literal, one comparison or `len()`; `!` only assigns; `break function` finds functions on the stack and those told by `debug_function` (which `vprof pdb` does for all); `commands` takes its commands on the same line, split by `;` |
| `set_trace`, `post_mortem`, `pm`, `cmdloop` | built | over the marked stack; `debug_exception` records the stack |
| `jump`, `interact`, `debug` | not built | answer with a message; no interpreter |
| `python -m pdb`, `run` | built | `vprof pdb program.vtra` |
| `runeval`, `runcall`, `.pdbrc`, history | out-of-scope | need an interpreter |

## Part `step_debug_enhanced` (converted from ipdb)

| Name | Status | Reason |
| :--- | :--- | :--- |
| `set_trace`, `set_trace(frame, context)`, `post_mortem`, `pm`, `launch_on_exception` | subset | source window of `context` lines |
| context from `IPDB_CONTEXT_SIZE` and `IPDB_CONFIG` | subset | `context = N` lines only; no `pyproject.toml` |
| `run`, `runcall`, `main`, `iex`, completion, colours, magics | out-of-scope | need an interpreter or the IPython shell |

## Part `console_debug` (converted from pudb)

| Name | Status | Reason |
| :--- | :--- | :--- |
| screen with source, variables, stack, breakpoints | subset | plain text reprinted after each key; one key per input line, no raw terminal, cursor moves by search and goto |
| keys n s c r u t b B ! m o / , . L q ? e | subset | `m` lists the files of the stack, `o` shows the last return value |
| `set_trace`, `post_mortem`, `pm`, `remote.set_trace(port)` | built | remote serves one client on 127.0.0.1; checked by `data/remote_paths_check.py` |
| settings and breakpoint files | subset | `variable_stringifier`, `lines` |
| `runscript`, `runstatement`, `runcall`, interrupt handler, themes | out-of-scope | need an interpreter or signals |

## Part `line_trace` (converted from pysnooper)

| Name | Status | Reason |
| :--- | :--- | :--- |
| `snoop(output, depth)` enter and exit, line events, new and modified variables, return value, elapsed time | subset | explicit marks; times are UTC; a file output is rewritten at each flush |
| `watch`, `watch_explode` | subset | variables by name; explode covers names starting `x[` or `x.` |
| exception events, `prefix`, `thread_info`, `max_variable_length`, colour, custom repr | not built | |

## Part `print_inspect` (converted from icecream)

| Name | Status | Reason |
| :--- | :--- | :--- |
| `ic(...)`, `ic.format`, enable, disable, `configureOutput(prefix, includeContext)`, wrap width, argument to string | subset | the caller passes the expression text and value texts; one line per argument when too wide, no nested pretty printing |
| `install`, `uninstall`, returning the arguments | out-of-scope | need builtins and generics |

## Part `debug_adapter` (converted from debugpy)

| Name | Status | Reason |
| :--- | :--- | :--- |
| `listen`, `wait_for_client`, `connect`, `is_client_connected`, `breakpoint`, `trace_this_thread`, `log_to` | built | loopback only for listen; `connect` checked by `data/remote_paths_check.py` |
| requests initialize, launch, attach, setBreakpoints (with conditions), setExceptionBreakpoints, configurationDone, threads, stackTrace, scopes, variables, evaluate, setVariable, source, continue, next, stepIn, stepOut, pause, disconnect, terminate | subset | one thread; variables are flat texts; requests are read only while the program is stopped, so `pause` takes effect only then |
| `configure` | subset | `stopOnEntry`, `breakOnException` |
| `adapter`, `launcher`, subprocess debugging, step filters, logpoints | out-of-scope | need a Python debuggee |

