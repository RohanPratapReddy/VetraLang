# routing: interfaces

Import a part: `$import: $vvm::routing::packet;` with roots `vvm`, `bt`, `sc`. `machines` and the facade are level 9 (they drive `$sc::routines` stmac_engine).

| Part | Contents |
| :-- | :-- |
| ids | every numeric id, opcode, flag, state and error code (`UC_*`); the one file to renumber |
| errors | `uc_error_name`, band, warning and fatal classes |
| packet | `PkHdr`, `pk_begin/end/read`, payload put and get per op, completion payload |
| queues | `Ring`, `rq_*` queue kinds, indexes, per op routing, admission |
| completion | `CpGraph`, `cp_fail` (cancelled by error), `cp_device_lost`, `cp_seen` |
| asyncproto | `ApTable`: submit, poll, tick (timeouts), cancel (self or subtree), slice end |
| tokens | capability tokens, `seal_check`, `lim_check`, `epoch_ok` |
| ring0 | authority split `r0_allowed`, `r0_sign`, `r0_executor_accept`, orders, `DecisionLog` |
| machines | work, replica, device, transfer and controller machines as stmac rows |
