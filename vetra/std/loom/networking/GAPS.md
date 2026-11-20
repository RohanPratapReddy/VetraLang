# networking: status
Modules: bgp_anycast broker cdn client_sdk decoy dns edge_ingress egress gatekeeper mesh_sidecar nat_relay net_registrar netsvc polyglot_ipc registry rpc topology transport 
| Item | Status |
| :--- | :--- |
| enums, FSM transition tables, symbol registry | done (generated from the document) |
| structs, classes, traits, $async methods, $pl, $dec, $stmac macros | names only; methods are stubs returning the module fault code (generics, classes, async handles, OS and network effects not built) |
Rigorous tests still to write: every FSM table against the document transitions (reachability, no dead state), enum values against the document, stub fault codes against the band.

## Container adapters (part `container`)

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `rpc_call` | `loom_networking_container_rpc_call_encode` / `_decode` | service (text), method (text), request (uint), deadline (uint), payload (bytes) |
| `rpc_reply` | `loom_networking_container_rpc_reply_encode` / `_decode` | request (uint), status (int), payload (bytes) |

| Status | Notes |
| :--- | :--- |
| done | adapters and tests `container_networking` (round trip, wrong schema, truncation, hostile count, seal and encryption bit flips) |
| subset | the record shapes are defined by this part from the documented concepts (the module has no record types of its own yet); compression and key lookup are the caller's |
