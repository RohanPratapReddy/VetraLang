# debugger executor: interfaces and conventions

Facade `vpi.vtra` (level one) with nested packages `errors session breakpoints stepping watch inspect callables packs control_wire script`, each a folder with its own `vpi.vtra`, files named by function, and `$export: $all`. Document: `docs/platform/vvm/39`. State is module level (one session per process). Names carry the prefix `dbx_` (functions) and `DBX_` (constants); errors `ERR_DBGX_*` (9471 to 9480).

Import and build: the package needs the interpreter (`$import: $vvm::vbf_interpreter::base;`, roots `vvm vbf sc`) and is linked into the driver root (level six with the float features). Because the bootstrap compiler loads every ancestor facade of a package path and `platform/vvm/debugger/vpi.vtra` (the generic debug engine) is level eight with sum types and traits, the test tree reaches the package through a root that is a folder holding a link to this folder: `--root dbx=<scratch>/dbxroot` with `dbxroot/executor -> .../debugger/executor`, `$import: $dbx::executor;`.

| Package | Entry points |
| :-- | :-- |
| `session` | `dbx_s[DBX_S_*]`, `DBX_M_*` run modes, `DBX_R_*` stop reasons, `dbx_sfn` `dbx_scalls`, `dbx_frame_base`, `dbx_o_str/u/i/hex/word/bytes`, `dbx_nl` |
| `breakpoints` | `dbx_bp_add/del/set_ignore/set_enabled`, `dbx_bp_scan_insn/call/ret/trap` |
| `stepping` | `dbx_step_begin`, `dbx_step_due`, `dbx_is_working` |
| `watch` | `dbx_watch_slot/addr/del/check/accept` |
| `inspect` | `dbx_print_bt/locals/mem/region_mem/regions/globals/record`, `dbx_frame_fn/pc` |
| `callables` | `dbx_faddr_uid`, `dbx_describe_callable`, `dbx_log_call`, `dbx_print_call_log`, `dbx_ind_target`, `dbx_print_ref` |
| `packs` | `dbx_pack_reset/open/add_pack/add_callable/add_value/row`, `dbx_pack_print_all/print_unroll`, `dbx_pack_break_template`, `dbx_pack_elem_uid/name` |
| `control_wire` | `dbx_attach(entry)`, `dbx_detach`, `dbx_tier_down`, `dbx_set_handler`, `dbx_stop`, `dbx_h_insn/call/ret/trap`, `dbx_print_counters` |
| `script` | `dbx_session_start(script, entry)` (before `vx_run`), `dbx_session_end(result)`, `dbx_handler`, `dbx_exec_line`, `dbx_sc_load` |

Functions that return an id or an error return the id (one based) or the negated error code; functions that return a status return 0 or the code.

Driver: `tests/platform/vvm/debugger/executor/make_driver.sh IN OUT` edits the reference driver (`tests/platform/vvm/vbf_interpreter/vbfx_main.vtra`) by anchor lines: flag `--debug=SCRIPT` reads the script, forces no machine code, and calls `dbx_session_start(script, entry)` before and `dbx_session_end(result)` after `vx_run`.

Tests: `sh tests/platform/vvm/debugger/executor/run.sh` (about 150 checks; `UPDATE=1` rewrites the expected transcripts).
