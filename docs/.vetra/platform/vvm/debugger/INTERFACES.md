# debug engine: interfaces

Import `$import: $vm::debugger;` with roots `en` and `bt`. Status values `int64`: 0 success, else an `ERR_DEBUG_*` code. The breakpoint table is a caller slice of `DbgBp` rows; ids are 1 based row numbers.

| Part | Functions |
| :-- | :-- |
| errors | `ERR_DEBUG_*` (9400..9418, 9439), `dbg_error_name` |
| breakpoints | `DbgBp`, `dbg_kind_find/name`, `dbg_bp_init/add/remove/set_ignore/set_thread/set_enabled/hit`, `dbg_hw_slots_used` |
| stepping | `DbgStep`, `dbg_step_begin`, `dbg_step_event` |
| ttd | `DbgTtd`, `dbg_ttd_init/record/first/goto/reverse_step/forward_step` |
| session | `dbg_cmd_allowed`, `dbg_attach_check` |
| host | `dbg_launch`, `dbg_attach`, `dbg_detach`, `dbg_continue`, `dbg_single_step`, `dbg_kill`, `dbg_wait_stop`, `dbg_read_registers`, `dbg_write_registers`, `dbg_read_target_memory`, `dbg_write_target_memory`, `dbg_unwind`, `dbg_core_open/registers/read/close`, `dbg_rsp_checksum/encode/decode`, `dbg_dap_encode/decode` (level one, `$sys_call`; count or handle returning functions answer the negated `ERR_DEBUG_*` code, status functions the code) |

Conditions are evaluated by the caller and passed as `cond` (no expression compiler here).

`typed` (level 8): `Option`, `Result`, `DebugTarget`, `PtraceTarget`, `dbg_open`, `dbg_read_checked`, `dbg_bp_each`, `dbg_bp_count`, `dbg_bp_first_match`, `dbg_ttd_fill`, `StopWait`.
