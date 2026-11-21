# networking: interfaces
Facade vpi.vtra; one part per documented module: bgp_anycast broker cdn client_sdk decoy dns edge_ingress egress gatekeeper mesh_sidecar nat_relay net_registrar netsvc polyglot_ipc registry rpc topology transport 
Level 1. Per part (prefix from the fault code name, e.g. wrk for worker): enum variants as int64 constants LOOM_<PFX>_<ENUM>_<VARIANT>, FSM states LOOM_<PFX>_ST_*, events LOOM_<PFX>_EV_*, loom_<pfx>_fsm_next(st, ev) -> next state or -1, loom_<pfx>_fsm_error -> ERR_LOOM_FSM_INVALID_TRANSITION (10704), loom_<pfx>_symbol_count / loom_<pfx>_symbol(i) (names of documented structs, classes, traits), one stub loom_<pfx>_<method>() per documented method returning ERR_LOOM_<PFX>_FAULT. Codes: ../errors/codes (E10700..E10899). Generated from the document tables, edit by hand from here on.

## Container adapters (part `container`)

Imports `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<vetra>/std/core`). Functions `loom_networking_container_<record>_encode(lim, fields.., scratch, dst, start, &end)` and `_decode(lim, buf, start, outs.., &end)` (text and byte fields come back as an output slice and a length), plus `loom_networking_container_schema_put` and `loom_networking_container_schema_check`. Status is the container status, 0 on success.
