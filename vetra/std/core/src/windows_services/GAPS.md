# windows_services: status per section

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 types | subset | `RegType` codes, typed value as (type, num, text); `RegKey` ownership and `RegValue` enum with payload need classes/enums with data |
| 2.2 winreg functions | subset | `MemoryRegistry` model done (create/delete key, set/query/delete/enum values and keys, query info, access mask check); the real Win32 registry, remote connect, load/save key, reflection keys blocked-by-intrinsic (stub) |
| 2.3 constants | done | |
| 3 msvcrt | subset | pushback, argument checks, constants, error mode; console/CRT calls stubs (blocked-by-intrinsic); POSIX getch fallback not built |
| 4 winsound | subset | range and flag validation; playback stub |
| 5 _winapi | subset | constants, wait-result and std-handle decoders, name registry; calls stubs; `Overlapped` blocked-by-rung (classes) |
| 6 nt | subset | name map only (no duplicate surface by design); `logical_drives` stub |
| 7 errors | done | |
| async forms (`$handle`) | blocked-by-rung | async routines |

Rigorous tests needed later: every RegType round trip, access flags, deep key trees, env expansion edge cases, full constants table against headers.
