# debug engine: interfaces

Import `$import: $vm::debugger;` with roots `en` and `bt`. Status values `int64`: 0 success, else an `ERR_DEBUG_*` code. The breakpoint table is a caller slice of `DbgBp` rows; ids are 1 based row numbers.

| Part | Functions |
| :-- | :-- |
| errors | `ERR_DEBUG_*` (9400..9418, 9439), `dbg_error_name` |
| breakpoints | `DbgBp`, `dbg_kind_find/name`, `dbg_bp_init/add/remove/set_ignore/set_thread/set_enabled/hit`, `dbg_hw_slots_used` |
| stepping | `DbgStep`, `dbg_step_begin`, `dbg_step_event` |
| ttd | `DbgTtd`, `dbg_ttd_init/record/first/goto/reverse_step/forward_step` |
| session | `dbg_cmd_allowed`, `dbg_attach_check` |
| stubs | `dbg_launch/attach/open_core/unwind/read_registers/read_target_memory/protocol_frame` |

Conditions are evaluated by the caller and passed as `cond` (no expression compiler here).

`typed` (level 8): `Option`, `Result`, `DebugTarget`, `NoTarget`, `dbg_open`, `dbg_read_checked`, `dbg_bp_each`, `dbg_bp_count`, `dbg_bp_first_match`, `dbg_ttd_fill`, `StopWait`.
