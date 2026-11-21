# debugger: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Part `step_debug` (converted from pdb)

Status values: `built` (real logic, tested), `subset` (built, narrower than the reference), `stub` (registered not-implemented status), `out-of-scope` (not part of the Vetra design, reason given). Small known answer tests: `tests/stdlib/step_debugger`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| command table (all `do_*` words and aliases) | built | `step_debug_command_id` |
| `Pdb.parseline`, `precmd` splitting at first blank, `!` | built | `step_debug_split_line` |
| `;;` command separator | built | `step_debug_next_semis` |
| break/tbreak `file:lineno` split | built | `step_debug_split_location` |
| `do_list` window arithmetic | subset | first/last of the plain `list`, no continuation state, no `list a, b` forms |
| `set_trace` | stub | needs frames and a terminal |
| `run`, `runeval`, `runcall` | stub | needs an interpreter |
| `post_mortem`, `pm` | stub | needs `sys.last_traceback` |
| `main` (`python -m pdb`) | stub | needs script loading |
| `Pdb.cmdloop`, `Pdb.onecmd`, `do_*` bodies | stub | `step_debug_cmdloop`, `step_debug_execute`; need session state |
| `Pdb.__init__` options (`skip`, `nosigint`, `readrc`, `mode`) | stub | folded in the stubs, no object model |
| `Bdb` stepping engine, `Breakpoint` class | out-of-scope | belongs to the interpreter trace layer, see the document design |
| `.pdbrc` reading, `readline` history | out-of-scope | file and terminal access, owned by the cli/shell modules |
| `alias` / `unalias` expansion (`%1`, `%*`) | out-of-scope | needs strings as values |
| `Pdb.interaction` code objects, `displayhook` | out-of-scope | needs the object model |

## Part `step_debug_enhanced` (converted from ipdb)

Status values: `built`, `subset`, `stub`, `out-of-scope`. Tests: `tests/stdlib/enhanced_step_debugger`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `set_trace(frame=None, context=None, cond=True)` | stub | needs frames and a terminal |
| `post_mortem(tb=None)`, `pm()` | stub | needs traceback objects |
| `run(statement, globals, locals)`, `runcall(func)` | stub | needs an interpreter |
| `launch_ipdb_on_exception()` | stub | context manager over exceptions |
| `main()`, `python -m ipdb script.py` | stub | script loading |
| `iex` decorator | out-of-scope | decorator form of `launch_ipdb_on_exception` (stub); no decorators in the converted design |
| `get_context_from_config()` | subset | `step_debug_enhanced_config_line` parses one line of `context`; no file discovery, no `pyproject.toml` |
| `context` default value (21) | built | `STEP_DEBUG_ENHANCED_DEFAULT_CONTEXT` |
| environment `STEP_DEBUG_ENHANCED_CONTEXT_SIZE`, `STEP_DEBUG_ENHANCED_CONFIG` | built | `step_debug_enhanced_env_id` names; reading the environment is the caller's |
| context window of the displayed source | subset | `step_debug_enhanced_context_window` start/end clipping rule of this design |
| `ipdb.__version__` | out-of-scope | package metadata |
| tab completion, `%debug` magic, syntax colors | out-of-scope | owned by the IPython shell and terminal modules |

## Part `console_debug` (converted from pudb)

Status values: `built`, `subset`, `stub`, `out-of-scope`. Tests: `tests/stdlib/console_debugger`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `set_trace()`, `pudb.set_trace` | stub | needs a terminal (`ERR_CONSOLE_DEBUG_NO_TERMINAL`) |
| `post_mortem()`, `pm()` | stub | needs traceback objects and a terminal |
| `runscript`, `runstatement`, `runcall` | stub | needs an interpreter |
| `set_interrupt_handler(interrupt_signal)` | stub | signals |
| `pudb.remote.set_trace(port)` (telnet) | stub | needs sockets |
| `python -m pudb script.py`, `PUDB_PRE_FORK` etc. | out-of-scope | launcher glue |
| source pane key bindings (n s c r u t b B ! m o / , . L q ? e) | subset | `console_debug_key_action` for the listed single keys; no chords, no rebinding file |
| case insensitive source search (`/`, `,`, `.`) | built | `console_debug_search` |
| saved breakpoints `file:line[, condition]` | built | `console_debug_parse_breakpoint`; saving and loading files is a stub |
| variable stringifier (`type`, `str`, `repr`, custom) | subset | `console_debug_stringifier_id` names only |
| settings file (`pudb.cfg`: theme, line numbers, sidebar weights, shell) | stub | `console_debug_load_settings`, `console_debug_save_settings` |
| themes (`classic`, `vim`, `dark vim`, `midnight`, `solarized`, `agr-256`, `monokai`) and palette | out-of-scope | colors belong to the tui and rich modules |
| variables / stack / breakpoints / console / modules panes | out-of-scope | urwid widget layout, see tui |
| `pudb.debugger.Debugger`, `bdb` hooks | out-of-scope | trace layer of the interpreter |

## Part `debug_adapter` (converted from debugpy)

Status values: `built`, `subset`, `stub`, `out-of-scope`. Tests: `tests/stdlib/debug_adapter`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `debugpy.listen(endpoint)` | stub | needs sockets (`ERR_DEBUG_ADAPTER_NO_TRANSPORT`) |
| `debugpy.connect(endpoint)` | stub | needs sockets |
| `debugpy.wait_for_client()` | stub | blocking wait |
| `debugpy.is_client_connected()` | stub | adapter state |
| `debugpy.breakpoint()` | stub | needs pydevd trace |
| `debugpy.configure(properties)` | stub | global settings object |
| `debugpy.trace_this_thread(enable)` | stub | thread hooks |
| `debugpy.log_to(path)` | stub | file logging |
| `python -m debugpy` adapter and launcher (`--listen`, `--connect`, `--wait-for-client`, `--log-to`, `--configure-*`, `--pid`) | stub | `debug_adapter_adapter`, `debug_adapter_launcher`; process and injection |
| `Content-Length` framing, header parse | built | `debug_adapter_protocol_write_header`, `debug_adapter_protocol_parse_header` |
| DAP request command table | subset | 20 common commands in `debug_adapter_protocol_command_id`, the full capability set is not listed |
| endpoint port parse, default port 5678 | built | `debug_adapter_protocol_parse_port`, `DEBUG_ADAPTER_DEFAULT_PORT` |
| request dispatch, event emission, `seq` counters | stub | `debug_adapter_dispatch` |
| JSON encode/decode of bodies | out-of-scope | serialization modules |
| pydevd tracing (`_pydevd_bundle`, frame evaluation, `sys.monitoring` backend) | out-of-scope | interpreter trace layer, see the document design |
| attach to pid (`pydevd_attach_to_process`, code injection) | out-of-scope | platform specific injection, security sensitive |
| Visual Studio Code launch configuration keys | out-of-scope | editor side |

## Part `line_trace` (converted from pysnooper)

Status values: `built`, `subset`, `stub`, `out-of-scope`. Tests: `tests/stdlib/line_tracer`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `snoop(output, watch, watch_explode, depth, prefix, overwrite, thread_info, custom_repr, max_variable_length, normalize, relative_time, color)` | stub | decorator over `sys.settrace` |
| `snoop` as context manager (`with snoop():`) | stub | `line_trace_snoop_enter` / `_exit` |
| `watch=` expressions, `watch_explode=` | stub | `eval` of expressions |
| `depth` indentation (4 blanks per level) | built | in `line_trace_text_format_event` |
| event kinds call / line / return / exception / opcode | built | `line_trace_text_event_id` |
| "New var" / "Modified var" detection | built | `line_trace_text_diff` on hash tables |
| `Starting var:..` initial listing | subset | all entries are new against an empty previous table |
| timestamp `HH:MM:SS.ffffff` | built | `line_trace_text_format_time`; `relative_time` is a caller subtraction |
| `{event:9} {line_no:4}` column layout | built | `line_trace_text_format_event` |
| `thread_info` column | out-of-scope | needs thread identity |
| `custom_repr`, `max_variable_length` (100) truncation, `normalize` | out-of-scope | repr text is produced by the caller |
| `overwrite`, file output, `color` | out-of-scope | file and terminal output are owned by io and rich modules |
| source line lookup (`linecache`) | stub | `line_trace_get_source_lines` |
| `pysnooper.tracer`, `variables`, `pycompat`, `utils` internals | out-of-scope | implementation modules; their algorithms are the built functions |

## Part `print_inspect` (converted from icecream)

Status values: `built`, `subset`, `stub`, `out-of-scope`. Tests: `tests/stdlib/print_inspector`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `ic(...)` call | stub | needs the caller frame, source text and `executing` |
| `ic.format(...)` | stub | same, returns the text instead of printing |
| `ic.enable()`, `ic.disable()`, `ic.enabled` | stub | global state |
| `ic.configureOutput(prefix, outputFunction, argToStringFunction, includeContext, contextAbsPath)` | stub | callables, global state; the line shapes are built |
| `install()`, `uninstall()` | stub | builtins injection |
| `argToStringFunction`, `pprint` based value text | stub | needs the pretty printer and the object model |
| `lineWrapWidth` (70) | subset | constant and `print_inspect_needs_wrap`; the re-wrapping itself is not built |
| prefix + body line with aligned continuation | built | `print_inspect_format_line` |
| `expr: value` pair | built | `print_inspect_format_pair` |
| `file:line in fn()` context text | built | `print_inspect_format_context` (no absolute path option) |
| splitting `ic(a, f(b, c), "x,y")` into argument texts | built | `print_inspect_arg_end` bracket and quote aware |
| no-argument form (`ic()` prints context only) | subset | context text built, call is a stub |
| `ic.lineWrapWidth` attribute, `ic.prefix` attribute | out-of-scope | attribute access of an object |
| colorized output (`icecream.colorize`, pygments) | out-of-scope | optional extra, owned by the terminal and rich modules |
