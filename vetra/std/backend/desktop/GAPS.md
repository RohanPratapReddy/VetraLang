# backend_desktop: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 IPC bridge, capability ACL | subset | glob matching, default-deny decision, permission id check; no commands, no isolation encryption |
| 2 windows, tray, menus, dialogs, clipboard | blocked | needs OS windowing; stubs |
| 3 encrypted storage, keyring, CRDT sync | blocked | needs OS keyring, SQLCipher; stubs |
| 4.1 updater machine | done | bdsk_updater_next |
| 4.2 sidecars, single instance, deep links, crash reporter | blocked | needs OS; stubs |
| 5 shared-memory IPC | blocked | needs shared memory |
