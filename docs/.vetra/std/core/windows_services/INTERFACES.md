# windows_services: interface conventions

Facade `../windows_services.vtra`, parts in this folder; level 1. Status convention: value or 0 on success, the negated `WinSvcError` code on failure. `RegKey`/`RegValue` become key path strings plus `(type, num, text)`; `Result` becomes `int64` plus out parameter. `MemoryRegistry` is the one static store of `registry.vtra` (the portable test fake of the document).

## The host call table (part `host`)

Every Windows facility (kernel32, the C runtime, winmm, user32) is one call of `WinHost { is_windows, ctx, call }`. `call(ctx, api, args, nargs, &ret, &last_error)` runs the Windows function numbered `api` (the `WA_*` constants; `winhost_symbol(api, &name)` gives `dll!Function`, the binding list of a Windows target) with integer arguments (handles, flags, addresses of buffers in the Windows ABI layout) and answers 0 with the return value and `GetLastError()`, or a negative status. A Windows target installs its table with `winhost_use`; `winhost_native` is the table of any other host: `is_windows` is 0 and every call answers `0 - 14720` (`ERR_WINSVC_NOT_WINDOWS`, "host is not windows", `winhost_reason`), so such tests are host bound and are never faked. Tests use a scripted table that checks the marshalling.

| Part | Content |
| :--- | :--- |
| `host` | the table, `win_invoke`, the status of a failed call (`win_failed_status`: access denied, invalid handle, timeout, io pending, privilege, not found, else `ERR_WINSVC_OS` with the code in `win_last_error()`), UTF-8 and UTF-16 conversion (`win_wide`, `win_narrow`), `winhost_symbol` |
| `winapi` | `_winapi` over the table: handles, processes (`create_process` with STARTUPINFOW and PROCESS_INFORMATION), pipes, files, waiting, events, junctions (REPARSE_DATA_BUFFER), `LCMapStringEx`, path names, file mappings, `CopyFile2`; `nt`: `logical_drives`, `disk_usage`, `supports_virtual_terminal`; the pure decoders `std_handle_index`, `wait_result_kind`, `wait_result_index`, `winapi_op_known`, `nt_name_known` |
| `crt` | `msvcrt` (`locking`, `setmode`, `open_osfhandle`, `get_osfhandle`, `heapmin`, `kbhit`, `getwch`, `getwche`, `putwch`, the one slot pushback, `set_error_mode`, `get_error_mode`) and `winsound` (`beep`, `play_sound`, `message_beep`) over the table, arguments validated first |
| `registry` | the in-memory registry and `expand_environment_strings` |
| `constants`, `errors` | the constants of the document, `WinSvcError` |
