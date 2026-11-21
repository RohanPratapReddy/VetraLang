# debugger: interfaces and conventions per part

The module merges the parts below; each part keeps its own checklist.

## Part `step_debug` (converted from pdb)

Part `step_debug` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `class Pdb(Bdb, Cmd)`, `Result[T, PdbError]` | status `int64` (0 success, else `ERR_STEP_DEBUG_*` of `errors.vtra`), out parameters `&uint64` | classes, generics |
| command words as strings, `do_*` methods | `step_debug_command_id` returns an id (1 help .. 38 exceptions) | strings as values, closures |
| frames, `sys.settrace` | not modelled, entry points are stubs | interpreter hooks |

Built: `step_debug_eq`, `step_debug_command_id`, `step_debug_split_line`, `step_debug_parse_uint`, `step_debug_split_location`, `step_debug_next_semis`, `step_debug_list_window`. Stubs (`ERR_STEP_DEBUG_NOT_IMPLEMENTED`): `step_debug_set_trace`, `step_debug_run`, `step_debug_runeval`, `step_debug_runcall`, `step_debug_post_mortem`, `step_debug_pm`, `step_debug_main`, `step_debug_cmdloop`, `step_debug_execute`.

## Part `step_debug_enhanced` (converted from ipdb)

Part `step_debug_enhanced` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, IpdbError]` | status + out parameters (`ERR_STEP_DEBUG_ENHANCED_*`) | generics |
| `get_context_from_config()` ini/toml parsing | `step_debug_enhanced_config_line` one `key = value` line | files, strings as values |
| IPython `Pdb` class | stubs | classes, interpreter hooks |

Built: `step_debug_enhanced_eq`, `step_debug_enhanced_env_id`, `step_debug_enhanced_parse_context`, `step_debug_enhanced_config_line`, `step_debug_enhanced_context_window`, constants `STEP_DEBUG_ENHANCED_DEFAULT_CONTEXT`, `IPDB_ENV_*`, `STEP_DEBUG_ENHANCED_KEY_CONTEXT`. Stubs: `step_debug_enhanced_set_trace`, `step_debug_enhanced_post_mortem`, `step_debug_enhanced_pm`, `step_debug_enhanced_run`, `step_debug_enhanced_runcall`, `step_debug_enhanced_launch_on_exception`, `step_debug_enhanced_main`, `step_debug_enhanced_set_trace_frame`.

## Part `console_debug` (converted from pudb)

Part `console_debug` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| urwid widgets, `Debugger(bdb.Bdb)` class | stubs (`ERR_CONSOLE_DEBUG_NO_TERMINAL`, `ERR_CONSOLE_DEBUG_NOT_IMPLEMENTED`) | classes, terminal I/O |
| keymap dict | `console_debug_key_action` returns action ids `PUDB_ACT_*` | maps |
| `Result[T, PudbError]` | status `int64` + out parameters | generics |

Built: `console_debug_key_action`, `console_debug_lower`, `console_debug_search`, `console_debug_parse_breakpoint`, `console_debug_stringifier_id`, constants `PUDB_ACT_*`. Stubs: `console_debug_set_trace`, `console_debug_post_mortem`, `console_debug_pm`, `console_debug_runscript`, `console_debug_runstatement`, `console_debug_runcall`, `console_debug_set_interrupt_handler`, `console_debug_remote_set_trace`, `console_debug_load_settings`, `console_debug_save_settings`, `console_debug_save_breakpoints`.

## Part `debug_adapter` (converted from debugpy)

Part `debug_adapter` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `debugpy.listen((host, port))` tuple | endpoint text `host:port`, `debug_adapter_protocol_parse_port` | tuples, strings as values |
| DAP request/response/event objects | command id from `debug_adapter_protocol_command_id`; body bytes opaque | JSON values, generics |
| `Result[T, DebugpyError]` | status `int64`, `ERR_DEBUG_ADAPTER_NEED_MORE` for an incomplete header | generics |

Built: `debug_adapter_protocol_write_header`, `debug_adapter_protocol_parse_header`, `debug_adapter_protocol_is_length_field`, `debug_adapter_protocol_lower`, `debug_adapter_protocol_eq`, `debug_adapter_protocol_command_id`, `debug_adapter_protocol_parse_port`, `DEBUG_ADAPTER_DEFAULT_PORT`, `DEBUG_ADAPTER_MAX_BODY`. Stubs: `debug_adapter_listen`, `debug_adapter_connect`, `debug_adapter_wait_for_client`, `debug_adapter_is_client_connected`, `debug_adapter_breakpoint`, `debug_adapter_configure`, `debug_adapter_trace_this_thread`, `debug_adapter_log_to`, `debug_adapter_adapter`, `debug_adapter_launcher`, `debug_adapter_dispatch`.

## Part `line_trace` (converted from pysnooper)

Part `line_trace` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `snoop(...)` decorator and context manager | stubs `line_trace_snoop`, `_enter`, `_exit` | decorators, closures, `sys.settrace` |
| `dict` of locals, `Result[T, E]` | hash tables as arrays, status `int64` | maps, strings as values, generics |

Built: `line_trace_text_eq`, `line_trace_text_event_id`, `line_trace_text_diff`, `line_trace_text_put`, `line_trace_text_format_time`, `line_trace_text_format_event`, constants `PS_EVENT_*`, `PS_CHANGE_*`. Stubs: `line_trace_snoop`, `line_trace_snoop_enter`, `line_trace_snoop_exit`, `line_trace_watch`, `line_trace_watch_explode`, `line_trace_snapshot_variables`, `line_trace_get_source_lines`.

## Part `print_inspect` (converted from icecream)

Part `print_inspect` of the module `debugger`; all parts share the facade `vpi.vtra`. `$import: $sd::debugger;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `ic(*args)` returning its argument, `IceCreamDebugger` object | `ic` stub; text assembly is separate (`ic_format_*`) | variadics, objects, caller frame source lookup |
| `Result[T, IcecreamError]` | status `int64` + out parameters | generics |
| `prefix` string option | `&[uint8]` argument of `print_inspect_format_line` | none |

Built: `print_inspect_append`, `print_inspect_append_u64`, `print_inspect_format_pair`, `print_inspect_format_line`, `print_inspect_format_context`, `print_inspect_needs_wrap`, `print_inspect_arg_end`, `PRINT_INSPECT_LINE_WRAP_WIDTH`. Stubs: `ic`, `print_inspect_format`, `print_inspect_enable`, `print_inspect_disable`, `print_inspect_enabled`, `print_inspect_configure_output`, `print_inspect_install`, `print_inspect_uninstall`, `print_inspect_argument_to_string`, `print_inspect_set_line_wrap_width`.
