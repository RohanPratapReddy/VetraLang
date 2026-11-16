# backend_desktop module: interfaces and conventions

Facade `../backend_desktop.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sb::backend_desktop;` (compile with `--root sb=<vetra>/std/backend/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `bdsk_*`.

Functions (core): bdsk_glob bdsk_decide bdsk_permission_ok bdsk_updater_next 

Stubs (answer `ERR_BDSK_NOT_IMPLEMENTED`): bdsk_command_invoke event_emit channel_send window_create window_close tray_set menu_set dialog_open notification_show clipboard_read clipboard_write shortcut_register store_open keyring_get keyring_set sync_merge sidecar_spawn single_instance deep_link_register updater_check updater_apply crash_report shm_channel_open 
