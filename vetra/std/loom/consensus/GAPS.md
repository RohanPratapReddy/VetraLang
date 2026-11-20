# consensus: status
Modules: bootstrap_seed clock consensus shard timesync witness 
| Item | Status |
| :--- | :--- |
| enums, FSM transition tables, symbol registry | done (generated from the document) |
| structs, classes, traits, $async methods, $pl, $dec, $stmac macros | names only; methods are stubs returning the module fault code (generics, classes, async handles, OS and network effects not built) |
Rigorous tests still to write: every FSM table against the document transitions (reachability, no dead state), enum values against the document, stub fault codes against the band.

## Container adapters (part `container`)

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `vote_request` | `loom_consensus_container_vote_request_encode` / `_decode` | term (uint), candidate (text), last_index (uint), last_term (uint) |
| `vote_reply` | `loom_consensus_container_vote_reply_encode` / `_decode` | term (uint), granted (uint) |
| `append_entry` | `loom_consensus_container_append_entry_encode` / `_decode` | term (uint), index (uint), prev_index (uint), prev_term (uint), commit (uint), payload (bytes) |
| `append_reply` | `loom_consensus_container_append_reply_encode` / `_decode` | term (uint), success (uint), match_index (uint) |

| Status | Notes |
| :--- | :--- |
| done | adapters and tests `container_consensus` (round trip, wrong schema, truncation, hostile count, seal and encryption bit flips) |
| subset | the record shapes are defined by this part from the documented concepts (the module has no record types of its own yet); compression and key lookup are the caller's |
