# windows_services: status per section

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 types | subset | `RegType` codes, typed value as (type, num, text); `RegKey` ownership and `RegValue` enum with payload need classes/enums with data |
| 2.2 winreg functions | subset | `MemoryRegistry` model done (create/delete key, set/query/delete/enum values and keys, query info, access mask check); the advapi32 calls have api numbers in the host table (`WA_REG_*`, `WA_EXPAND_ENVIRONMENT`) but no wrapper functions yet, remote connect, load/save key and reflection keys are not built |
| 2.3 constants | done | |
| 3 msvcrt | done | the calls run through the host call table (checked with a scripted table); on this host they answer `ERR_WINSVC_NOT_WINDOWS` (host bound); the POSIX getch fallback is not built |
| 4 winsound | done | `beep`, `play_sound`, `message_beep` through the table, argument validation first; host bound as above |
| 5 _winapi | subset | the groups of the document run through the table: handles, processes, pipes and files, waiting, junctions, string and path functions, mappings, `CopyFile2`; `batched_wait_for_multiple_objects` needs threads and `Overlapped` needs classes (not built) |
| 6 nt | subset | name map, `logical_drives`, `disk_usage`, `supports_virtual_terminal` through the table; the path functions that fold into os_services, `add_dll_directory`, `is_dev_drive` (needs the verified persistent volume state control code) are not built |
| 7 errors | done | |
| host call table | done | `WinHost`, `winhost_native` (not Windows), `winhost_use`, `winhost_symbol` (the binding list of 68 functions), UTF-16 conversion |
| async forms (`$handle`) | blocked-by-rung | async routines |

Host bound: on a host that is not Windows every call that reaches the table answers `0 - 14720` ("host is not windows"); the real Windows behaviour is covered by the scripted table (ABI layouts) and needs a Windows host for the final differential check.

Rigorous tests needed later: every RegType round trip, access flags, deep key trees, env expansion edge cases, full constants table against headers.
