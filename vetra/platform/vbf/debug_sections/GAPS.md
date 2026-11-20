# vbf_debug_sections: status against docs/platform/vbf/8

| Part of the document | Status |
| :--- | :--- |
| `SRCH` (logical names sorted, SHA-256 identities): model, encode, decode, sort and uniqueness checks | done (`lines`) |
| `DBGL` (uid delta, SLEB file and line deltas, ascending rows): model, encode, decode, file index check | done (`lines`) |
| `DBGN` retired (kind 33 refused) | done in `vbf_version` |
| `DBGS` scopes, variables, inline frames | blocked: the byte layout is a pending convention of the document |
| check 17 inside the verifier, `HAS_DEBUG` flag handling in the writer, merging by uid remap | blocked: verifier and writer are not extended |
| `PROF` (kind 12) | blocked |
| rigorous tests | open |
