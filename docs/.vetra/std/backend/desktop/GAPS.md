# backend_desktop: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 IPC bridge, capability ACL | done | canonical paths, default-deny rules with deny wins, origin check, command table, events, back-pressured channel (tests `desktop/ipc`) |
| 2 windows, tray, menus, shortcuts, dialogs, clipboard, notifications | subset | window/menu/tray/shortcut state, D-Bus message codec, portal dialog requests, in-memory clipboard; the native windowing calls need the OS and a display |
| 3 encrypted storage, keyring, sync | subset | sealed record store, keyring over the store, operation log with hybrid logical clocks and merge; SQLCipher and the OS keychain need the OS |
| 4.1 updater machine | done | semver order, signed manifest checks, state machine |
| 4.2 sidecars, single instance, deep links, crash reporter | subset | allow list and restart policy, instance name and forwarding frame, scheme registration rules, crash report assembly; process spawn and OS registration need the OS |
| 5 shared-memory IPC | done | frame ring over a caller supplied region (the map itself needs the OS) |
