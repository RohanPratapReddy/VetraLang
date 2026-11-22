# backend_desktop module: interfaces and conventions

Facade `vetra/std/backend/desktop/vpi.vtra`; parts `errors`, `core`, `bytes` and the sub-modules `ipc`, `shell`, `store`, `runtime`. Import `$import: $sb::desktop;` (errors) and `$import: $sb::desktop::ipc;` etc. (compile with `--root sb=<vetra>/std/backend`). Nothing allocates and nothing calls the operating system: windows, menus, tray, clipboard, keyring and sidecars are state and codecs the host layer drives; every buffer is the caller's. A status is an `int64`. The header comment of each file lists every signature and rule.

| Part | Functions |
| :--- | :--- |
| core | bdsk_glob bdsk_decide bdsk_permission_ok bdsk_updater_next |
| ipc/command | bdsk_path_canon bdsk_acl_check bdsk_command_register bdsk_command_invoke |
| ipc/event | bdsk_event_name_ok bdsk_json_balanced bdsk_event_emit bdsk_event_next bdsk_channel_init bdsk_channel_send bdsk_channel_ack bdsk_channel_close |
| shell/window | bdsk_window_label_ok bdsk_window_create bdsk_window_create_remote bdsk_window_set bdsk_window_close bdsk_window_clamp |
| shell/menu | bdsk_accel_parse bdsk_shortcut_register bdsk_shortcut_unregister bdsk_shortcut_fire bdsk_menu_set bdsk_menu_click bdsk_tray_set |
| shell/dbus | bdsk_dbus_method_call bdsk_notification_show (D-Bus wire codec) |
| shell/dialog | bdsk_dialog_open bdsk_dialog_response bdsk_dialog_uri_path |
| shell/clipboard | bdsk_clip_init bdsk_clip_write_text bdsk_clip_read_text bdsk_clip_write_png bdsk_clip_read_png bdsk_clip_clear |
| store/records | bdsk_store_open bdsk_store_put bdsk_store_get bdsk_store_delete bdsk_store_close bdsk_keyring_set bdsk_keyring_get bdsk_keyring_delete |
| store/sync | bdsk_hlc_next bdsk_log_record bdsk_sync_merge bdsk_log_pending |
| runtime/sidecar | bdsk_sidecar_init bdsk_sidecar_allow bdsk_sidecar_spawn bdsk_sidecar_restart_ok |
| runtime/instance | bdsk_instance_name bdsk_instance_acquire bdsk_instance_forward_encode bdsk_instance_forward_decode bdsk_deep_link_register bdsk_deep_link_open |
| runtime/updater | bdsk_semver_cmp bdsk_updater_init bdsk_updater_check bdsk_updater_downloaded bdsk_updater_apply bdsk_updater_reset |
| runtime/crash | bdsk_crash_report bdsk_crash_upload_ok |
| runtime/ring | bdsk_shm_open bdsk_shm_write bdsk_shm_read bdsk_shm_used |

The former fixed-status entries are real functions; ERR_BDSK_NOT_IMPLEMENTED is removed. Doc names map: clipboard_read/write = bdsk_clip_*, single_instance = bdsk_instance_*, shm_channel_open = bdsk_shm_open.
