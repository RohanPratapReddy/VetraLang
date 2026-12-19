# debugger: interfaces and conventions per part

The module merges the parts below; each part keeps its own checklist.

## Part `step_debug` (converted from pdb)

Part `step_debug` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `class Pdb(Bdb, Cmd)`, `Result[T, PdbError]` | status `int64` (0 success, else `ERR_STEP_DEBUG_*` of `errors.vtra`), out parameters `&uint64` | classes, generics |
| command words as strings, `do_*` methods | `step_debug_command_id` returns an id (1 help .. 38 exceptions) | strings as values, closures |
| frames, `sys.settrace` | the program marks functions, lines and variables | interpreter hooks |

Public names: the `$export` list of `vpi.vtra`; status of each in `GAPS.md`.

## Part `step_debug_enhanced` (converted from ipdb)

Part `step_debug_enhanced` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, IpdbError]` | status + out parameters (`ERR_STEP_DEBUG_ENHANCED_*`) | generics |
| `get_context_from_config()` ini/toml parsing | `step_debug_enhanced_config_line` one `key = value` line | files, strings as values |
| IPython `Pdb` class | the `step_debug` session with a context window | classes, interpreter hooks |

Public names: the `$export` list of `vpi.vtra`; status of each in `GAPS.md`.

## Part `console_debug` (converted from pudb)

Part `console_debug` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| urwid widgets, `Debugger(bdb.Bdb)` class | a text screen and one key per line | classes, terminal I/O |
| keymap dict | `console_debug_key_action` returns action ids `PUDB_ACT_*` | maps |
| `Result[T, PudbError]` | status `int64` + out parameters | generics |

Public names: the `$export` list of `vpi.vtra`; status of each in `GAPS.md`.

## Part `debug_adapter` (converted from debugpy)

Part `debug_adapter` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `debugpy.listen((host, port))` tuple | endpoint text `host:port`, `debug_adapter_protocol_parse_port` | tuples, strings as values |
| DAP request/response/event objects | command id from `debug_adapter_protocol_command_id`; body bytes opaque | JSON values, generics |
| `Result[T, DebugpyError]` | status `int64`, `ERR_DEBUG_ADAPTER_NEED_MORE` for an incomplete header | generics |

Public names: the `$export` list of `vpi.vtra`; status of each in `GAPS.md`.

## Part `line_trace` (converted from pysnooper)

Part `line_trace` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `snoop(...)` decorator and context manager | `line_trace_snoop_enter` / `_exit` calls | decorators, closures, `sys.settrace` |
| `dict` of locals, `Result[T, E]` | hash tables as arrays, status `int64` | maps, strings as values, generics |

Public names: the `$export` list of `vpi.vtra`; status of each in `GAPS.md`.

## Part `print_inspect` (converted from icecream)

Part `print_inspect` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `ic(*args)` returning its argument, `IceCreamDebugger` object | `print_inspect_show` with expression and value texts | variadics, objects, caller frame source lookup |
| `Result[T, IcecreamError]` | status `int64` + out parameters | generics |
| `prefix` string option | `&[uint8]` argument of `print_inspect_format_line` | none |

Public names: the `$export` list of `vpi.vtra`; status of each in `GAPS.md`.
