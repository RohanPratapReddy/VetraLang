# STANDARD DESKTOP APPLICATION BACKEND & LOCAL IPC BRIDGE ($std::backend::desktop)

- **NOTE**: This specification defines **`$std::backend::desktop`** (a member module of the [`std-backend`](std-backend-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.backend.desktop" get .`).
- **NOTE**: Provides Tauri / Electron-class native desktop backend tooling backing [`$std::devtools::webui`](../devtools/base/std-devtools-webui-library.md) Webviews and [`$std::devtools::gui`](../devtools/base/std-devtools-gui-library.md) native windows: typed **`$@DesktopCommand` Webview <-> Native IPC bridge**, **Scoped Capability ACL Manifest** (`fs:scope`, `net:allowlist`, `shell:deny`), window/tray/menu/dialog/notification/clipboard/global-shortcut controls, cross-platform **AppDirs + SQLite WAL / SQLCipher encrypted DB**, OS **Keyring / Keychain / Credential Locker (`KeychainVault`)**, **CRDT Offline-First Sync Engine**, managed **Sidecar child-process supervisor**, **Single-Instance + Deep-Link URI (`myapp://`) Router**, **Cryptographically Signed Ed25519 Auto-Updater (`desktop_updater_fsm`)**, crash reporting, and `$tc` background CPU/GPU worker offload.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (round 2)**: Types are spelled in the conventions form (`str`, `u8..u64`, `f64`, `$void`, `Option[T]`, `Result[T, E]`). Methods take no explicit receiver (owner rule R3-1; bodies reach the instance through `$cslf`). **Execution classes**: every call that crosses the Webview boundary, the OS credential store, the network, the file system or a child process is `ASYNC` (returns `$handle[Result[T, DesktopError]]`; only the awaiting routine parks, the GUI thread is never blocked); `CapabilityManifest::check_access`, `AppDirs::resolve`, window property getters and `NativeTheme::current` are `COMPUTE`. The package adds **no `SYNC-GATE`**; the only gates reached through it are the constant-time zeroization of secrets and the durability fence used by the updater and `EncryptedLocalDb` commits (both owned by `$std::crypto` / `$std::fs`). All former `Result[T, string]` signatures are `Result[T, DesktopError]`.

## Table of contents

1. Webview <-> native IPC bridge & scoped capability ACL
2. Windows, tray, menus, dialogs, notifications, clipboard & shortcuts (`desktop::shell`)
3. Local encrypted storage, OS keyring & offline CRDT sync
4. Sidecar processes, single-instance, deep links, signed auto-updater & crash reporter
5. Zero-copy shared-memory IPC channel
6. Typed error model & edge cases
7. Thread-safety, ownership & complexity summary
8. Equivalent features in other libraries (migration tables)
9. Performance & platform notes
10. Testing & benchmark guidance
11. Practical examples
12. Export declarations (`$export`)

---

# 1. WEBVIEW <-> NATIVE IPC BRIDGE & SCOPED CAPABILITY ACL (`desktop::ipc`, `desktop::security`)

```vetra
$struct: CapabilityRule {
    str capability_id;    # e.g., "fs:read", "vault:read", "net:fetch", "shell:spawn"
    $list[str] allow_patterns; # e.g., ["$APPDATA/projects/**", "https://api.example.com/*"]
    $list[str] deny_patterns;
}

$class: "CapabilityManifest" {
    # Rejects unauthorized Webview invoke() calls even if XSS occurs inside rendered HTML/JS
    $fn:"from_toml"(str capabilities_toml_path) -> $handle[Result[CapabilityManifest, DesktopError]];   # ASYNC (reads the file)
    $fn:"check_access"(str capability_id, str target_resource) -> bool;                        # COMPUTE
    $fn:"check_command"(str window_label, str origin, str command) -> Result[$void, DesktopError]; # COMPUTE: per-window + per-origin command gate (Section 1.2)
    $fn:"merge"(CapabilityManifest other) -> $void;                                        # additive; a deny in either wins
}

$class: "DesktopApp" {
    $fn:"builder"(str bundle_id, CapabilityManifest acl) -> DesktopApp;
    $fn:"emit_to_window"(str window_label, str event_name, str json_payload) -> $handle[Result[$void, DesktopError]];       # ASYNC: queued to the webview's message loop
    $fn:"invoke_raw"(str cmd_name, str args_json, &$buf[u8] binary_buf) -> $handle[Result[str, DesktopError]];                # ASYNC
    $fn:"spawn_offload_worker"(str job_name, $fn() -> $void work_fn) -> $handle[Result[$void, DesktopError]]; # Runs off GUI thread via $tc
    $fn:"run"() -> $handle[Result[i32, DesktopError]];                                                           # ASYNC: runs the native event loop (must be called on the main thread on macOS) until exit; returns the exit code
    $fn:"exit"(i32 code) -> $void;                                                                              # COMPUTE: requests a graceful event-loop exit (after `on_exit_requested` hooks)
    $fn:"listen"(str event_name, $fn(str json_payload) -> $void handler) -> ListenerId;                         # COMPUTE: register an event listener (webview -> native)
    $fn:"unlisten"(ListenerId id) -> $void;
    $fn:"windows"() -> WindowManager;                                                                            # COMPUTE: the window manager of this app
}

$struct: ListenerId { u64 id; }                                                                                     # opaque registration token for listen/on_event/on_click/...
```

## 1.1 `$@DesktopCommand`: typed commands, events and streaming channels

```vetra
$@DesktopCommand(capability <- "vault:read")
$async $fn:"unlock_workspace_secret"(str key_name, KeychainVault &vault) -> Result[str, DesktopError] {
    $ret await vault.get_secret("com.registrar.studio", key_name);
}
```

| Aspect | Rule |
| :--- | :--- |
| Registration | `$@DesktopCommand` runs at `$compile` time over `$meta` reflection: it registers the function in the app's command table under its `$fn` name (snake_case; the Webview side calls `invoke("unlock_workspace_secret", {...})`) and generates the argument decoder and the result encoder |
| Arguments | named JSON object; each parameter type must be `$@Schema`-serialisable (scalars, `Option[T]`, `$list[T]`, structs, enums); `&$buf[u8]` parameters receive a binary side-channel frame (no base64); unknown fields -> `ERR_DESKTOP_IPC_PAYLOAD_INVALID` |
| Injected parameters | `DesktopApp &app`, `WindowHandle &window`, `KeychainVault &vault`, `State[T] &state` are supplied by the router, not by the Webview (they do not appear in the generated TypeScript) |
| Return | any serialisable `T`, or `Result[T, E]` where `E` is serialisable; errors reach the Webview as `{ code: "E10xxx", name: "ERR_DESKTOP_...", message }` |
| Execution | commands declared `$async` (or returning `$handle[T]`) run as `$routine`s on the `$tc` pool; plain `$fn` commands run inline on the IPC routine (never on the GUI thread); long CPU work should use `spawn_offload_worker` |
| Type generation | `vetra desktop gen-bindings` emits `.d.ts` + typed `invoke` wrappers from the command table (Tauri `specta`/`ts-rs` equivalent) |
| Events | `emit_to_window(label, name, payload)` (native -> one window), `emit_all(name, payload)` (native -> every window), `listen(name, handler)` (webview -> native); event names `[A-Za-z0-9_/:-]{1,128}`; payloads are JSON up to `max_event_bytes` (default `1 MiB`; larger data goes through `SharedMemIpcChannel`) |
| Channels | `IpcChannel[T]` is a native -> webview ordered stream (Tauri `Channel`): `send(T) -> $handle[Result[$void, DesktopError]]` applies back-pressure (the handle completes when the webview acknowledged the frame window) |

```vetra
$class: "IpcChannel"[T] {
    $fn:"send"(T item) -> $handle[Result[$void, DesktopError]];       # ASYNC: back-pressured by the webview ack window (default 64 frames)
    $fn:"close"() -> $void;
}

$@DesktopCommand(capability <- "fs:read")
$async $fn:"stream_log"(str path, IpcChannel[str] out) -> Result[u64, DesktopError] {
    $var: u64 lines <- 0u;
    for (line in await read_lines(path)?) {
        await out.send(line)?;                      # suspends while the webview is behind
        lines += 1u;
    }
    $ret Ok(lines);
}
```

## 1.2 Capability model (permission identifiers, scopes, per-window and per-origin gates)

- A **permission** is `"<namespace>:<action>"` (`fs:read`, `fs:write`, `net:fetch`, `shell:spawn`, `dialog:open`, `notification:show`, `clipboard:read`, `window:set-title`, `updater:apply`, `vault:read`, `vault:write`). A **scope** attaches `allow_patterns` / `deny_patterns` to a permission; patterns are globs over a *canonicalised* target (`**` crosses directories, `*` does not, `$APPDATA`/`$HOME`/`$RESOURCE`/`$TEMP`/`$CACHE` are expanded from `AppDirs`; URL patterns match scheme+host+path with `*` per segment).
- Evaluation order: `deny_patterns` of every matching rule -> if any matches, **deny**; else `allow_patterns` -> if any matches, **allow**; else **deny** (default-deny). Path targets are canonicalised **before** matching with `openat2(RESOLVE_BENEATH | RESOLVE_NO_MAGICLINKS)` semantics (Linux 5.6+) or component-wise symlink resolution elsewhere, so `..` and symlink tricks cannot escape a scope.
- **Per-window / per-origin gates**: a capability file lists `windows = ["main", "settings"]` and `webviews`; the origin of the calling frame (`tauri://localhost`-equivalent `app://localhost`, or a remote `https://` origin explicitly listed under `remote.urls`) is verified by the router using the **navigation-committed** origin, not a page-supplied value. Remote origins get **no** capabilities unless listed; `invoke` from an iframe is rejected unless `iframes = true`. A violation is `ERR_DESKTOP_IPC_ORIGIN_DENIED(origin)`.
- **Isolation pattern**: with `isolation = true` every IPC message is AES-GCM encrypted by a sandboxed `isolation.html` iframe holding a per-launch key, so a compromised dependency in the main frame cannot forge commands. CSP is injected by the app (`default-src 'self'; connect-src ipc: http://ipc.localhost`), and `eval`/inline scripts are blocked unless the manifest opts in.

```text
# capabilities/default.toml
[capability.main-window]
windows = ["main"]
permissions = ["fs:read", "dialog:open", "vault:read"]

[[scope.fs]]
capability = "fs:read"
allow = ["$APPDATA/projects/**", "$RESOURCE/**"]
deny  = ["$APPDATA/projects/**/.secrets", "**/*.pem"]
```

---

# 2. WINDOWS, TRAY, MENUS, DIALOGS, NOTIFICATIONS, CLIPBOARD & SHORTCUTS (`desktop::shell`)

Window/tray/menu operations marshal to the native UI thread through the app's event-loop proxy; every method below is `ASYNC` unless marked `COMPUTE` (property reads from the cached window state).

```vetra
$struct: WindowConfig {
    str label;                         # unique per app: "main", "settings", ...
    str url;                           # "app://localhost/index.html" or a capability-listed remote URL
    Option[(u32, u32)] inner_size;     # logical px
    Option[(u32, u32)] min_size;
    Option[(u32, u32)] max_size;
    Option[(i32, i32)] position;
    bool decorations <- true;
    bool transparent <- false;
    bool resizable <- true;
    bool always_on_top <- false;
    bool fullscreen <- false;
    bool visible <- true;
    bool focused <- true;
    bool devtools <- false;            # forced false in `$release` unless `@allow_devtools`
    Option[str] parent_label;          # modal/child windows
    Option[str] user_agent;
    bool incognito <- false;           # ephemeral webview data store
}

$enum: WindowEvent { CloseRequested, Resized(u32, u32), Moved(i32, i32), Focused(bool), ScaleFactorChanged(f64), ThemeChanged(Theme), DragDrop($list[str]), Destroyed }
$enum: Theme { Light, Dark }

$class: "WindowManager" {
    $fn:"create"(WindowConfig cfg) -> $handle[Result[WindowHandle, DesktopError]];
    $fn:"get"(str label) -> Option[WindowHandle];                                         # COMPUTE
    $fn:"close"(str label) -> $handle[Result[$void, DesktopError]];                      # raises CloseRequested first; a handler may veto
    $fn:"on_event"(str label, $fn(WindowEvent) -> $void handler) -> ListenerId;           # COMPUTE: registration
    $fn:"save_state"() -> $handle[Result[$void, DesktopError]];                            # window-state plugin: size/position/maximised/monitor per label
    $fn:"restore_state"() -> $handle[Result[$void, DesktopError]];                         # clamps to currently connected monitors
}

$class: "WindowHandle" {
    $fn:"set_title"(str title) -> $handle[Result[$void, DesktopError]];
    $fn:"set_size"(u32 w, u32 h) -> $handle[Result[$void, DesktopError]];
    $fn:"maximize"() -> $handle[Result[$void, DesktopError]];
    $fn:"minimize"() -> $handle[Result[$void, DesktopError]];
    $fn:"set_fullscreen"(bool on) -> $handle[Result[$void, DesktopError]];
    $fn:"set_always_on_top"(bool on) -> $handle[Result[$void, DesktopError]];
    $fn:"eval_js"(str script) -> $handle[Result[str, DesktopError]];                     # requires `window:eval`; results JSON-encoded
    $fn:"print"() -> $handle[Result[$void, DesktopError]];
    $fn:"scale_factor"() -> f64;                                                           # COMPUTE
    $fn:"is_visible"() -> bool;                                                            # COMPUTE
}

$struct: MenuItemSpec { str id; str text; Option[str] accelerator; bool enabled <- true; Option[bool] checked; Option[$list[MenuItemSpec]] submenu; }   # accelerator: "CmdOrCtrl+Shift+P"

$enum: TrayClick { Left(i32, i32), Right(i32, i32), Double(i32, i32) }                           # screen position of the click

$class: "TrayIcon" {
    $fn:"create"(str id, &$buf[u8] icon_png, str tooltip, $list[MenuItemSpec] menu) -> $handle[Result[TrayIcon, DesktopError]];   # Linux without a StatusNotifier host -> ERR_DESKTOP_NOT_SUPPORTED
    $fn:"set_icon"(&$buf[u8] icon_png) -> $handle[Result[$void, DesktopError]];
    $fn:"on_click"($fn(TrayClick) -> $void handler) -> ListenerId;                       # left/right/double, with position
}

$class: "NativeMenu" {
    $fn:"set_app_menu"($list[MenuItemSpec] items) -> $handle[Result[$void, DesktopError]];      # macOS global menu bar / window menu on Windows+Linux
    $fn:"on_item"($fn(str item_id) -> $void handler) -> ListenerId;
}

$class: "NativeDialog" {
    $fn:"open_file"(DialogOptions opts) -> $handle[Result[Option[$list[str]], DesktopError]];       # None = cancelled
    $fn:"save_file"(DialogOptions opts) -> $handle[Result[Option[str], DesktopError]];
    $fn:"message"(str title, str body, DialogLevel level, $list[str] buttons) -> $handle[Result[u32, DesktopError]];   # index of the pressed button
}

$struct: DialogOptions { str title; $list[(str, $list[str])] filters; Option[str] default_path; bool multiple <- false; bool directory <- false; }
$enum: DialogLevel { Info, Warning, Error }

$class: "NotificationCenter" {
    $fn:"request_permission"() -> $handle[Result[bool, DesktopError]];
    $fn:"show"(str title, str body, Option[&$buf[u8]] icon, Option[str] action_id) -> $handle[Result[$void, DesktopError]];
}

$class: "Clipboard" {
    $fn:"read_text"() -> $handle[Result[Option[str], DesktopError]];
    $fn:"write_text"(str text) -> $handle[Result[$void, DesktopError]];
    $fn:"read_image_png"() -> $handle[Result[Option[$buf[u8]], DesktopError]];
    $fn:"write_image_png"(&$buf[u8] png) -> $handle[Result[$void, DesktopError]];
    $fn:"clear"() -> $handle[Result[$void, DesktopError]];
}

$class: "GlobalShortcut" {
    $fn:"register"(str accelerator, $fn() -> $void handler) -> $handle[Result[ListenerId, DesktopError]];   # conflict -> ERR_DESKTOP_SHORTCUT_CONFLICT; Wayland needs the GlobalShortcuts portal
    $fn:"unregister"(ListenerId id) -> $handle[Result[$void, DesktopError]];
}

$class: "NativeTheme" {
    $fn:"current"() -> Theme;                                                                    # COMPUTE: cached; changes arrive as WindowEvent::ThemeChanged
    $fn:"accent_color_rgba"() -> Option[u32];
}

$class: "PowerMonitor" {
    $fn:"on_suspend"($fn() -> $void h) -> ListenerId;  $fn:"on_resume"($fn() -> $void h) -> ListenerId;   # logind PrepareForSleep / WM_POWERBROADCAST / NSWorkspaceWillSleep
    $fn:"on_lock"($fn() -> $void h) -> ListenerId;     $fn:"on_unlock"($fn() -> $void h) -> ListenerId;
    $fn:"idle_seconds"() -> $handle[Result[u64, DesktopError]];
}

$class: "Autostart" {
    $fn:"enable"(Option[$list[str]] args) -> $handle[Result[$void, DesktopError]];   # HKCU\...\Run / LaunchAgents plist (SMAppService) / ~/.config/autostart/*.desktop
    $fn:"disable"() -> $handle[Result[$void, DesktopError]];
    $fn:"is_enabled"() -> $handle[Result[bool, DesktopError]];
}

$class: "AssetProtocol" {
    $fn:"register"(str scheme, $fn(HttpRequest) -> $handle[HttpResponse] handler) -> Result[$void, DesktopError];   # custom `app://` / `asset://` scheme served from embedded resources (`$RESOURCE`); same `HttpRequest`/`HttpResponse` as the server module
}
```

- **Webview engine** by platform: Windows WebView2 (Evergreen, `>= 110`), macOS/iOS WKWebView, Linux WebKitGTK `>= 2.40` (or `webkit2gtk-4.1`). The library does not bundle a browser engine (Electron-class bundling is **Not provided**; see the Migration table). A missing runtime (WebView2 absent) is reported as `ERR_DESKTOP_NOT_SUPPORTED("webview2 runtime")` with an optional bootstrapper download.
- Dialogs and notifications use `xdg-desktop-portal` when sandboxed (Flatpak/Snap), `NSOpenPanel`/`UNUserNotificationCenter` on macOS, `IFileDialog`/`ToastNotification` (requires an AppUserModelID registered by the installer) on Windows.
- The UI thread is never blocked by library calls: a dialog call parks the *calling routine* and the native modal loop runs on the UI thread; closing a window with unsaved work uses `on_event(CloseRequested)` + `NativeDialog::message` + `close`.

---

# 3. LOCAL ENCRYPTED STORAGE, OS KEYRING & OFFLINE CRDT SYNC (`desktop::store`, `desktop::sync`)

```vetra
$enum: AppDirKind { Config, DataLocal, DataRoaming, Cache, Logs, Documents, Runtime, Temp, Downloads, Resources }

$class: "AppDirs" {
    $fn:"resolve"(str org_qualifier, str app_name, AppDirKind kind) -> Result[str, DesktopError];     # COMPUTE: XDG (`$XDG_CONFIG_HOME`, ...), `Library/Application Support`, `%APPDATA%`/`%LOCALAPPDATA%`
    $fn:"ensure"(str org_qualifier, str app_name, AppDirKind kind) -> $handle[Result[str, DesktopError]];   # ASYNC: resolve + create with mode 0700 (0755 for Documents/Downloads)
}

$class: "EncryptedLocalDb" {
    # Opens local SQLite WAL with SQLCipher AES-256-GCM page encryption
    $fn:"open_sqlcipher"(str db_path, str master_key_hex) -> $handle[Result[EncryptedLocalDb, DesktopError]];
    $fn:"execute_sql"(str sql, $list[str] bind_params) -> $handle[Result[u64, DesktopError]];
    $fn:"query"(str sql, $list[str] bind_params) -> $handle[Result[$list[$map[str, str]], DesktopError]];
    $fn:"rekey"(str new_master_key_hex) -> $handle[Result[$void, DesktopError]];                 # PRAGMA rekey; atomic page rewrite, resumable
    $fn:"migrate"($list[Migration] steps) -> $handle[Result[u32, DesktopError]];                 # PRAGMA user_version based; each step in one transaction
    $fn:"backup_to"(str dest_path) -> $handle[Result[$void, DesktopError]];                          # online backup API, re-encrypted with the same key
    $fn:"close"() -> $handle[Result[$void, DesktopError]];                                              # checkpoint WAL, zeroise key
}

$struct: Migration { u32 version; str sql; }

$class: "KeychainVault" {
    # Bridges macOS Keychain, Windows Credential Locker, and Linux Secret Service D-Bus
    $fn:"open_system_vault"() -> $handle[Result[KeychainVault, DesktopError]];
    $fn:"set_secret"(str service_id, str account_key, str secret_val) -> $handle[Result[$void, DesktopError]];
    $fn:"get_secret"(str service_id, str account_key) -> $handle[Result[str, DesktopError]];
    $fn:"delete_secret"(str service_id, str account_key) -> $handle[Result[$void, DesktopError]];
    $fn:"set_secret_bytes"(str service_id, str account_key, &$buf[u8] secret) -> $handle[Result[$void, DesktopError]];
    $fn:"get_secret_bytes"(str service_id, str account_key) -> $handle[Result[$buf[u8], DesktopError]];   # zeroised on drop
    $fn:"list_accounts"(str service_id) -> $handle[Result[$list[str], DesktopError]];
}

$class: "OfflineCrdtSync" {
    $fn:"new"(str local_replica_id, str remote_sync_url) -> OfflineCrdtSync;
    $fn:"record_local_mutation"(str table, str row_pk, u64 hlc_ts, str patch_json) -> $void;     # COMPUTE: appended to the local op log
    $fn:"sync_delta_bidirectional"() -> $handle[Result[(u32, u32), DesktopError]];                 # (pushed_ops, merged_ops)
    $fn:"pending_ops"() -> u64;                                                                        # COMPUTE
    $fn:"set_conflict_policy"(str table, ConflictPolicy policy) -> $void;
}

$enum: ConflictPolicy { LastWriterWinsHlc, FieldLevelLww, MultiValueRegister, Custom }
```

- **Keyring backends**: macOS Keychain (`SecItemAdd`/`SecItemCopyMatching`, `kSecClassGenericPassword`, optional access group), Windows Credential Manager (`CredWriteW`/`CredReadW`, `CRED_TYPE_GENERIC`, blob limit **2560 bytes**: larger secrets are rejected with `ERR_DESKTOP_IPC_PAYLOAD_INVALID`; use an encrypted file keyed by a vault-held key), Linux Secret Service over D-Bus (`org.freedesktop.secrets`; a locked collection triggers the unlock prompt and, if refused or absent, `ERR_DESKTOP_KEYCHAIN_LOCKED`). Secrets are never logged and are zeroised on drop with the constant-time gate.
- **Key hierarchy for `EncryptedLocalDb`**: a random 32-byte database key is generated at first run, stored only in `KeychainVault`; if no vault is available (headless Linux) the key is derived with Argon2id (`m=64 MiB, t=3, p=1`) from a user passphrase and a per-database salt stored in the file header region reserved by SQLCipher (`cipher_salt`).
- **CRDT model**: operations are `(replica_id, hlc_ts, table, row_pk, patch)`; `hlc_ts` is a hybrid logical clock `(wall_ms << 16) | counter` that is monotonic even if the OS clock steps backwards; merge is commutative, associative and idempotent (state-based per field under `FieldLevelLww`), so replaying a batch twice or in any order converges. Tombstones are kept for `tombstone_ttl_days` (default `30`) so deletes propagate to long-offline replicas.

---

# 4. SIDECAR PROCESSES, SINGLE-INSTANCE, DEEP LINKS, SIGNED AUTO-UPDATER & CRASH REPORTER (`desktop::runtime`)

## 4.1 Signed Auto-Updater Lifecycle State Machine (`$stmac`)

```vetra
$struct: $state_upd_up_to_date     { $id: 0; str current_version; u64 last_checked_unix; }
$struct: $state_upd_checking       { $id: 1; str update_manifest_url; }
$struct: $state_upd_downloading    { $id: 2; str new_version; f64 download_pct; }
$struct: $state_upd_verifying_sig  { $id: 3; str sha512_hex; str ed25519_sig; }
$struct: $state_upd_ready_restart  { $id: 4; str staged_installer_path; bool sig_verified; }
$struct: $state_upd_failed         { $id: 5; str error_reason; }

$stmac: ($name <- "desktop_updater_fsm"; $model <- "deterministic-finite-automaton") {
    $current_state: &$state_upd_up_to_date;

    $transition: ($from <- &$state_upd_up_to_date, $to <- &$state_upd_checking, $guard <- (check_now == true)) {
        $current_state <- &$state_upd_checking;
    }
    $transition: ($from <- &$state_upd_checking, $to <- &$state_upd_downloading, $guard <- (newer_version_found == true)) {
        $current_state <- &$state_upd_downloading;
    }
    $transition: ($from <- &$state_upd_checking, $to <- &$state_upd_up_to_date, $guard <- (already_latest == true)) {
        $current_state <- &$state_upd_up_to_date;
    }
    $transition: ($from <- &$state_upd_downloading, $to <- &$state_upd_verifying_sig, $guard <- (download_pct >= 100.0)) {
        $current_state <- &$state_upd_verifying_sig;
    }
    $transition: ($from <- &$state_upd_verifying_sig, $to <- &$state_upd_ready_restart, $guard <- (sig_verified == true)) {
        $current_state <- &$state_upd_ready_restart;
    }
    # `updater_error` from any non-terminal state (explicit edges replace the former wildcard `from: *`)
    $transition: ($from <- &$state_upd_checking, $to <- &$state_upd_failed, $guard <- (updater_error == true)) {
        $current_state <- &$state_upd_failed;
    }
    $transition: ($from <- &$state_upd_downloading, $to <- &$state_upd_failed, $guard <- (updater_error == true)) {
        $current_state <- &$state_upd_failed;
    }
    $transition: ($from <- &$state_upd_verifying_sig, $to <- &$state_upd_failed, $guard <- (updater_error == true || signature_bad == true)) {
        $current_state <- &$state_upd_failed;
    }
    $transition: ($from <- &$state_upd_ready_restart, $to <- &$state_upd_failed, $guard <- (apply_failed == true)) {
        $current_state <- &$state_upd_failed;
    }
    $transition: ($from <- &$state_upd_failed, $to <- &$state_upd_up_to_date, $guard <- (reset == true)) {
        $current_state <- &$state_upd_up_to_date;
    }
}
```

- `ready_restart` is left only by the process restart (`apply_and_relaunch`); the next launch starts again in `up_to_date` with the new `current_version`, or runs the rollback path (Section 4.2) if the first start of the new version crashed. The former guard `$state_upd_ready_restart.sig_verified` read a field of the *target* state; the guard now reads the verification result produced by `verifying_sig`.

## 4.2 Sidecars, Single-Instance Deep Links, Updater & Crash Reporter

```vetra
$class: "SidecarSupervisor" {
    # Spawns bundled helper binaries inside OS Job Object / cgroup so crash never leaves orphan processes
    $fn:"spawn_managed"(str binary_name, $list[str] args) -> $handle[Result[SidecarSupervisor, DesktopError]];
    $fn:"terminate_gracefully"(u64 timeout_ms) -> $handle[Result[$void, DesktopError]];
    $fn:"stdout_lines"() -> $iter[str];                                          # async iteration of the sidecar's stdout (line framed)
    $fn:"send_stdin"(&$buf[u8] data) -> $handle[Result[$void, DesktopError]];
    $fn:"restart_policy"(u32 max_restarts, u64 period_ms) -> $void;            # same budget semantics as std-daemon ChildSupervisor
}

$class: "SingleInstanceRouter" {
    $fn:"acquire_or_forward_argv"(str mutex_id, $list[str] argv) -> $handle[Result[bool, DesktopError]]; # false => handed to primary instance
    $fn:"register_deep_link_scheme"(str scheme, $fn(str full_uri) -> $void on_open) -> $handle[Result[$void, DesktopError]]; # "myapp://"
}

$class: "AutoUpdater" {
    $fn:"new"(str manifest_url, str ed25519_pubkey_b64) -> AutoUpdater;
    $fn:"check_download_and_verify"() -> $handle[Result[bool, DesktopError]];
    $fn:"apply_and_relaunch"() -> $handle[Result[$void, DesktopError]];
    $fn:"set_channel"(str channel) -> $void;                                   # "stable" | "beta" | "nightly"
    $fn:"on_progress"($fn(u64 downloaded, u64 total) -> $void h) -> ListenerId;
    $fn:"rollback"() -> $handle[Result[$void, DesktopError]];                   # restore the previous bundle kept as `<app>.previous`
}

$struct: CrashReportConfig { str upload_url; bool require_consent <- true; $list[str] scrub_patterns; u64 max_dump_bytes <- 33554432u; bool include_logs <- false; }

$class: "CrashReporter" {
    $fn:"install"(CrashReportConfig cfg) -> Result[$void, DesktopError];                  # COMPUTE: registers the trap handler through `$std::errors::traps`; no allocation at crash time
    $fn:"pending_reports"() -> $handle[Result[$list[str], DesktopError]];                 # minidump files written by previous crashed sessions
    $fn:"upload"(str report_path) -> $handle[Result[$void, DesktopError]];                # only with consent; multipart POST, retried with backoff
}
```

- **Update manifest** (JSON, signed): `{ "version": "1.4.2", "pub_date": "2026-11-01T12:00:00Z", "notes": "...", "channel": "stable", "rollout_percent": 25, "platforms": { "windows-x86_64": { "url": "...", "sha512": "...", "signature": "<base64 Ed25519>", "install": "nsis" }, "darwin-aarch64": { ... "install": "app-bundle" }, "linux-x86_64": { ... "install": "appimage" } } }`. Staged rollout uses `hash(install_id) % 100 < rollout_percent`; the manifest itself is fetched over TLS and its signature is checked too. Versions are compared as SemVer; downgrade is refused unless `allow_downgrade`.
- **Apply**: Windows runs the NSIS/MSI installer (`/S`-style passive install, elevated only when installed per-machine); macOS replaces the `.app` bundle atomically (rename of a staged copy on the same volume, notarisation ticket stapled and verified by `spctl`); Linux AppImage swaps the file (`rename`) and re-execs. The previous bundle is kept as `<app>.previous` for `rollback`; a *first-run health check* (the new version must report `Ready` within 30 s) triggers an automatic rollback otherwise.
- **Crash dumps** are minidump-format (Windows `MiniDumpWriteDump`, Linux ELF-core-derived minidump written by an out-of-process handler `crash-helper` started at launch, macOS Mach exception ports); the handler runs in a separate process so a corrupted heap cannot corrupt the report. Uploads never contain Webview content; `scrub_patterns` redact paths and user names in log attachments.

```vetra
$test: "desktop_capability_scope_guard_smoke" {
    $var: CapabilityManifest acl <- CapabilityManifest::from_toml("capabilities/default.toml").await_blocking_in_test().unwrap();
    assert_true(acl.check_access("fs:read", "$APPDATA/notes/todo.db"));
    assert_false(acl.check_access("shell:spawn", "/bin/sh"));
}
```

---

# 5. ZERO-COPY SHARED-MEMORY IPC CHANNEL

```vetra
$class: "SharedMemIpcChannel" {
    # Zero-copy ring buffer between native Vetra backend and Webview ArrayBuffer / GPU canvas
    $fn:"create"(str channel_id, u64 ring_bytes) -> Result[SharedMemIpcChannel, DesktopError];          # COMPUTE (shm_open + mmap)
    $fn:"write_frame"(&$buf[u8] payload) -> $handle[Result[u64, DesktopError]];                # ASYNC: parks while the ring is full; returns the frame sequence number
    $fn:"try_write_frame"(&$buf[u8] payload) -> Result[Option[u64], DesktopError];             # COMPUTE: Ok(None) when full
    $fn:"close"() -> $void;
}
```

- The Webview obtains the mapping through a `SharedArrayBuffer`-compatible transfer: the native side exports the `memfd`/section handle over the IPC channel (`WebView2.PostSharedBufferToScript` on Windows, a custom URL scheme returning a mapped `Blob` on WKWebView/WebKitGTK where `postMessage` of shared buffers is unavailable). Frames carry `u32 length` + `u64 sequence` + payload, 8-byte aligned; the consumer index lives in the shared header (`$tier2_dram`).

# 5.1 Unified `$export` manifest

The authoritative `$export` block is in Section 12.

---

# 6. TYPED ERROR MODEL & EDGE CASES (`$std::backend::desktop`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DesktopError` -> `@error_band("E10500..E10519")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
$struct: CapabilityDenial { str capability_id; str target_resource; }     # payload of ERR_DESKTOP_CAPABILITY_DENIED

@error_band("E10500..E10519")
$enum: DesktopError : uint16 {
    ERR_DESKTOP_CAPABILITY_DENIED(CapabilityDenial), # 10500: (capability_id, target_resource) (legacy ErrCapabilityDenied)
    ERR_DESKTOP_COMMAND_NOT_FOUND(str),      # 10501: (legacy ErrCommandNotFound)
    ERR_DESKTOP_KEYCHAIN_LOCKED = 10502,     # (legacy ErrKeychainLocked)
    ERR_DESKTOP_KEYCHAIN_NOT_FOUND = 10503,  # (legacy ErrKeychainNotFound)
    ERR_DESKTOP_SQLCIPHER_INVALID_KEY = 10504, # (legacy ErrSqlCipherInvalidKey)
    ERR_DESKTOP_SIDECAR_SPAWN_FAILED(str),   # 10505: (legacy ErrSidecarSpawnFailed)
    ERR_DESKTOP_UPDATE_SIGNATURE_INVALID = 10506, # Ed25519 signature verification failed (legacy ErrUpdateSignatureInvalid)
    ERR_DESKTOP_SECONDARY_INSTANCE_FORWARDED = 10507, # non-primary instance handed argv to primary and should exit (legacy ErrSecondaryInstanceForwarded)
    ERR_DESKTOP_WINDOW_NOT_FOUND(str),       # 10508: unknown window label
    ERR_DESKTOP_IPC_PAYLOAD_INVALID(str),    # 10509: malformed/oversized/unknown-field IPC or event payload
    ERR_DESKTOP_IPC_ORIGIN_DENIED(str),      # 10510: calling frame origin not in the capability's windows/remote.urls
    ERR_DESKTOP_NOT_SUPPORTED = 10511,       # missing webview runtime, tray host, portal or platform feature
    ERR_DESKTOP_SYNC_FAILED(str),            # 10512: CRDT sync transport/merge failure
    ERR_DESKTOP_UPDATE_DOWNLOAD_FAILED(str), # 10513: manifest/installer download or hash mismatch
    ERR_DESKTOP_UPDATE_ROLLBACK_FAILED = 10514, # previous bundle missing or restore failed
    ERR_DESKTOP_DEEP_LINK_REGISTRATION_FAILED(str), # 10515: protocol handler registration refused (registry/LaunchServices/xdg-mime)
    ERR_DESKTOP_SHORTCUT_CONFLICT(str),      # 10516: accelerator already owned by another app
    ERR_DESKTOP_CRASH_REPORT_FAILED(str),    # 10517: dump write/upload failure
    ERR_DESKTOP_CANCELLED = 10518,           # handle dropped / dialog dismissed by app shutdown
    ERR_DESKTOP_IO_ERRNO(i32)                # 10519: any other errno / OS error code (payload)
}

$fn:"desktop_error_message"(DesktopError err) -> str;
```

Legacy `ErrXxx` spellings remain accepted aliases for one migration cycle.

**Edge cases**:
- `CapabilityManifest::check_access` evaluates `deny_patterns` **before** `allow_patterns` and canonicalizes paths (`..` resolution) so `fs:read` scopes cannot be escaped via symlink or traversal tricks.
- `EncryptedLocalDb::open_sqlcipher` derives the 256-bit AES-GCM key via Argon2id/PBKDF2 or reads a 32-byte raw key from `KeychainVault::get_secret`; an incorrect key fails immediately on page-1 header verification with `ERR_DESKTOP_SQLCIPHER_INVALID_KEY`.
- `AutoUpdater::check_download_and_verify` verifies the Ed25519 signature over the SHA-512 digest of the downloaded installer *before* transitioning `desktop_updater_fsm` to `$state_upd_ready_restart`; unsigned or tampered artifacts are deleted immediately.
- `SingleInstanceRouter::acquire_or_forward_argv` returns `Ok(false)` on secondary launches after forwarding `argv` (including `myapp://` deep links) over UDS/named pipe to the primary instance; macOS delivers deep links through the `application:openURLs:` Apple Event instead of `argv`, which the router normalises to the same callback.
- A `$@DesktopCommand` panic is isolated by `$recover` at the command boundary: the Webview receives `{ code: "E10xxx" }` for the typed error or a generic internal error, and the app keeps running.
- Event/command names are validated against `[A-Za-z0-9_/:-]{1,128}`; `emit_to_window` on a destroyed window returns `ERR_DESKTOP_WINDOW_NOT_FOUND` (never panics).
- `TrayIcon::create` on a Linux desktop without a StatusNotifierItem host returns `ERR_DESKTOP_NOT_SUPPORTED`; apps should fall back to a normal window.
- `GlobalShortcut::register` is unavailable on Wayland compositors without the GlobalShortcuts portal (`ERR_DESKTOP_NOT_SUPPORTED`); on X11 it uses `XGrabKey` and may collide (`ERR_DESKTOP_SHORTCUT_CONFLICT`).

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `CapabilityManifest` | yes | yes (immutable glob/trie rules) | Owns compiled ACL rules | `O(R)` rule check (`R` rules) |
| `DesktopApp` | yes | yes (thread-safe IPC router) | Owns Webview/GUI bridge & `$tc` pool | `O(1)` command dispatch |
| `WindowManager` / `WindowHandle` | yes | yes (marshals to the UI thread) | Handle is a weak reference to the native window | `O(1)` + one UI-thread hop |
| `TrayIcon`, `NativeMenu`, `NativeDialog` | yes | yes | OS objects released on drop | UI-thread bound |
| `EncryptedLocalDb` | yes | no (serialized SQLite writer) | Owns SQLCipher connection | Query-dependent |
| `KeychainVault` | yes | yes | OS credential store handle | `O(1)` OS IPC call |
| `OfflineCrdtSync` | yes | no | Owns HLC clock & op log | `O(K)` delta sync (`K` ops) |
| `SharedMemIpcChannel` | yes | yes (SPSC/MPMC ring) | Owns shared memory mapping | `O(N)` frame copy (`N` bytes) |
| `AutoUpdater` | yes | no | Owns staged installer file | download-bound |
| `CrashReporter` | yes | yes (handler is process-global) | Owns helper process | `O(1)` install |

---

# 8. EQUIVALENT FEATURES IN OTHER LIBRARIES (MIGRATION TABLES)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Webview IPC + ACL | WebView2 / WebKitGTK / Qt WebEngine | `pywebview` | `tauri` (`#[tauri::command]`, capabilities) | JCEF / JavaFX WebView | `$@DesktopCommand`, `CapabilityManifest` |
| Electron main/renderer IPC | `ipcMain`/`ipcRenderer`, `contextBridge`, preload | none | `tauri` events/channels | none | `DesktopApp::listen/emit_*`, `IpcChannel[T]`, isolation pattern |
| Windows / menus / tray | Win32 / Cocoa / GTK, `QSystemTrayIcon` | `pystray`, Qt | `tao` + `muda` + `tray-icon` | AWT `SystemTray`, JavaFX | `WindowManager`, `NativeMenu`, `TrayIcon` |
| Dialogs / notifications | `IFileDialog`, `NSOpenPanel`, libnotify | `tkinter.filedialog`, `plyer` | `rfd`, `notify-rust`, `tauri-plugin-dialog` | `JFileChooser`, `TrayIcon.displayMessage` | `NativeDialog`, `NotificationCenter` |
| Clipboard / global shortcut | `OpenClipboard`, `XGrabKey` | `pyperclip`, `pynput` | `arboard`, `global-hotkey` | `Toolkit.getSystemClipboard` | `Clipboard`, `GlobalShortcut` |
| Autostart | `Run` key, LaunchAgent, XDG autostart | `pyautostart` | `auto-launch`, `tauri-plugin-autostart` | none | `Autostart` |
| OS Keyring | `libsecret` / `CredWrite` / Keychain | `keyring` | `keyring` crate | `java-keyring` | `KeychainVault` |
| Electron `safeStorage` | `safeStorage.encryptString` | none | none | none | `KeychainVault` + `EncryptedLocalDb` key hierarchy |
| Encrypted SQLite | SQLCipher C API | `sqlcipher3` | `rusqlite` + `bundled-sqlcipher` | SQLCipher Android/JDBC | `EncryptedLocalDb` |
| Signed Auto-Updater | Sparkle / WinSparkle | `tuf` / custom | `tauri-plugin-updater` | Update4j | `AutoUpdater`, `desktop_updater_fsm` |
| Crash reporting | Crashpad / Breakpad | `sentry-sdk` | `crash-handler`, `minidumper` | `Thread.UncaughtExceptionHandler` | `CrashReporter` |
| Single instance / deep links | named mutex, `LSOpenURLsWithRole` | `tendo` | `tauri-plugin-single-instance`, `tauri-plugin-deep-link` | `SingleInstanceService` (JNLP) | `SingleInstanceRouter` |
| Sidecar / child process | `CreateProcess` + Job Object | `subprocess` | `tauri-plugin-shell` sidecar | `ProcessBuilder` | `SidecarSupervisor` over [`$std::process`](../systems/std-process-library.md) |
| Bundling a browser engine | Electron, CEF | none | none | none | **Not provided** (system WebView only; smaller binaries and OS-patched engine) |
| Node.js runtime in main process | Electron main | none | none | none | **Not provided** (the backend is native Vetra) |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **Zero-Copy IPC**: Use `SharedMemIpcChannel` for large binary frames (e.g. 4K video/audio buffers or CAD meshes) instead of base64-encoding JSON over `invoke_raw`.
- **Sidecar Cleanup**: On Windows, `SidecarSupervisor` attaches child processes to a `JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE` Job Object; on Linux, it uses `PR_SET_PDEATHSIG` + cgroup v2; on macOS, `kqueue` `EVFILT_PROC` monitor ensures no orphan sidecars survive a parent crash (see [`std-process-library.md`](../systems/std-process-library.md) `CommandExt::parent_death_signal`/`job_object`).
- **IPC latency**: JSON `invoke` round trip `~60–120 µs` (WebView2 `PostWebMessage` ~40 µs one way); binary side-channel frames avoid JSON/base64 (`> 2 GiB/s` for 1 MiB frames through the shared ring). Commands over `1 MiB` of JSON log a warning (`ipc.large_payload`).
- **Startup**: window shown before the webview finishes loading (`visible: false` until `DOMContentLoaded` event to avoid white flash); WebView2 environment creation (`~150–300 ms` cold) is overlapped with DB open on a separate `$routine`.
- **Memory**: the backend resident set is typically `< 40 MiB` (no bundled Chromium); `EncryptedLocalDb` page cache default `8 MiB` in `$tier2_dram`.
- **Platform notes**: macOS requires `NSApplication.run` on the main thread (`DesktopApp::run` enforces it); Windows needs a registered AppUserModelID for toast notifications and taskbar grouping; Linux Flatpak/Snap sandboxes route dialogs/notifications/shortcuts through portals and restrict `fs` to the sandbox unless permissions are granted; HiDPI uses logical pixels everywhere with `scale_factor()` for physical conversion.

---

# 10. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) `CapabilityManifest` deny-overrides-allow and `..` traversal rejection, (2) `EncryptedLocalDb` wrong-key rejection, (3) `AutoUpdater` tampered Ed25519 signature rejection, (4) `SingleInstanceRouter` secondary launch forwarding `myapp://open?id=1`, (5) `OfflineCrdtSync` concurrent edit merge convergence, (6) remote-origin `invoke` denied (`ERR_DESKTOP_IPC_ORIGIN_DENIED`), (7) `IpcChannel[T]` back-pressure (producer suspends when the ack window is full), (8) updater rollback after a failed first-run health check, (9) staged rollout bucket determinism, (10) HLC monotonicity under clock step-back, (11) window-state restore clamps to a removed monitor.
- Benchmark `SharedMemIpcChannel::write_frame` throughput (GiB/s) vs. `invoke_raw` JSON IPC across 1 KiB, 64 KiB, and 4 MiB payloads.

```vetra
$test: "capability_deny_overrides_allow_and_traversal" {
    $var: CapabilityManifest acl <- CapabilityManifest::from_toml("capabilities/default.toml").await_blocking_in_test().unwrap();
    assert_true(acl.check_access("fs:read", "$APPDATA/projects/a/notes.md"));
    assert_false(acl.check_access("fs:read", "$APPDATA/projects/a/.secrets"));          # deny wins
    assert_false(acl.check_access("fs:read", "$APPDATA/projects/../../etc/passwd"));      # canonicalised before matching
    assert_eq(acl.check_command("main", "https://evil.example", "unlock_workspace_secret").err(),
              Some(DesktopError::ERR_DESKTOP_IPC_ORIGIN_DENIED("https://evil.example")));
}

$test: "crdt_two_replicas_converge" {
    $var: OfflineCrdtSync a <- OfflineCrdtSync::new("a", "mem://hub");
    $var: OfflineCrdtSync b <- OfflineCrdtSync::new("b", "mem://hub");
    a.record_local_mutation("notes", "n1", hlc(1000u64, 0u16), "{\"title\":\"A\"}");
    b.record_local_mutation("notes", "n1", hlc(1000u64, 1u16), "{\"title\":\"B\"}");      # same wall time, higher counter wins
    a.sync_delta_bidirectional().await_blocking_in_test().unwrap();
    b.sync_delta_bidirectional().await_blocking_in_test().unwrap();
    a.sync_delta_bidirectional().await_blocking_in_test().unwrap();
    assert_eq(read_title(&a, "n1"), "B");
    assert_eq(read_title(&b, "n1"), "B");
}

$bench: "shared_ring_write_frame_64k"(iterations: 100, warmup: 10) {
    $var: SharedMemIpcChannel ch <- SharedMemIpcChannel::create("bench", 64u64 * 1048576u64).unwrap();
    $var: $buf[u8] frame <- $buf[u8].zeroed(65536u);
    for (i in 0..10000) { black_box(ch.try_write_frame(&frame)); drain_consumer(&ch); }
}
```

---

# 11. PRACTICAL EXAMPLES

## 11.1 Keychain-unlocked SQLCipher + offline sync
```vetra
at $env:$path::$default <- "std.backend.desktop" get {
    "AppDirs", "AppDirKind", "KeychainVault", "EncryptedLocalDb", "OfflineCrdtSync", "DesktopError"
}

$async $fn:"open_local_workspace"() -> Result[EncryptedLocalDb, DesktopError] {
    $var: str data_dir <- await AppDirs::ensure("com.vetra", "studio", AppDirKind::DataLocal)?;
    $var: KeychainVault vault <- await KeychainVault::open_system_vault()?;
    $var: str db_key <- await vault.get_secret("com.vetra.studio", "sqlcipher_master_key")?;
    $var: EncryptedLocalDb db <- await EncryptedLocalDb::open_sqlcipher("{data_dir}/workspace.db", db_key)?;
    $var: OfflineCrdtSync sync <- OfflineCrdtSync::new("laptop-01", "https://sync.example.com");
    await sync.sync_delta_bidirectional()?;
    $ret Ok(db);
}
```

## 11.2 App bootstrap: capability manifest, main window, tray, single instance, updater check
```vetra
at $env:$path::$default <- "std.backend.desktop" get {
    "DesktopApp", "CapabilityManifest", "WindowManager", "WindowConfig", "TrayIcon", "MenuItemSpec",
    "SingleInstanceRouter", "AutoUpdater", "DesktopError"
}

$async $fn:"desktop_main"($list[str] argv) -> Result[i32, DesktopError] {
    $var: bool primary <- await SingleInstanceRouter::acquire_or_forward_argv("com.vetra.studio", argv)?;
    $if (!primary) { $ret Err(DesktopError::ERR_DESKTOP_SECONDARY_INSTANCE_FORWARDED); }   # caller exits 0

    $var: CapabilityManifest acl <- await CapabilityManifest::from_toml("capabilities/default.toml")?;
    $var: DesktopApp app <- DesktopApp::builder("com.vetra.studio", acl);

    await SingleInstanceRouter::register_deep_link_scheme("studio", $lambda(str uri): app.emit_to_window("main", "deep-link", format("\"{}\"", uri)))?;

    $var: WindowManager wm <- app.windows();
    await wm.restore_state()?;
    $var: WindowHandle main <- await wm.create(WindowConfig { label: "main", url: "app://localhost/index.html",
        inner_size: Some((1280u32, 800u32)), ..WindowConfig::default() })?;

    await TrayIcon::create("studio", icon_png(), "Studio",
        [MenuItemSpec { id: "show", text: "Show", accelerator: None, enabled: true, checked: None, submenu: None },
         MenuItemSpec { id: "quit", text: "Quit", accelerator: Some("CmdOrCtrl+Q"), enabled: true, checked: None, submenu: None }])?;

    # background update check, never blocks the UI
    spawn_update_check(AutoUpdater::new("https://updates.example.com/studio.json", PUBKEY_B64));

    $ret await app.run();
}
```

---

# 12. EXPORT DECLARATIONS ($export)

This is the single authoritative `$export` block of the desktop module (merging the former Section 4 manifest and the addendum):

```vetra
$export: {
    $obj: {
        CapabilityManifest, DesktopApp, AppDirs, EncryptedLocalDb, KeychainVault, OfflineCrdtSync,
        SidecarSupervisor, SingleInstanceRouter, AutoUpdater, SharedMemIpcChannel, IpcChannel,
        WindowManager, WindowHandle, TrayIcon, NativeMenu, NativeDialog, NotificationCenter, Clipboard,
        GlobalShortcut, NativeTheme, PowerMonitor, Autostart, AssetProtocol, CrashReporter
    };
    $struct: {
        CapabilityRule, CapabilityDenial, ListenerId, WindowConfig, MenuItemSpec, DialogOptions, Migration, CrashReportConfig,
        $state_upd_up_to_date, $state_upd_checking, $state_upd_downloading,
        $state_upd_verifying_sig, $state_upd_ready_restart, $state_upd_failed
    };
    $enum: {
        AppDirKind, WindowEvent, TrayClick, Theme, DialogLevel, ConflictPolicy, DesktopError
    };
    $fn: { desktop_error_message };
    $stmac: { desktop_updater_fsm }
}
```


## Python `tkinter.ttk`, `tkinter.scrolledtext`, `tkinter.messagebox` decisions (add-only)

Decision for all three: the desktop toolkit surface is the native widget set of this document, not a Tk binding. `tkinter.ttk` themed widgets (`Button`, `Label`, `Entry`, `Combobox`, `Notebook`, `Treeview`, `Progressbar`, `Scale`, `Scrollbar`, `Separator`, `Sizegrip`, `Spinbox`, `PanedWindow`, `Checkbutton`, `Radiobutton`, `Menubutton`, `LabelFrame`, `Frame`, `Style`, `Widget`) map to the native widgets of the same role; `Style` maps to the theme tokens. `tkinter.scrolledtext.ScrolledText` maps to a text view with an attached vertical scrollbar. `tkinter.messagebox` (`showinfo`, `showwarning`, `showerror`, `askquestion`, `askokcancel`, `askyesno`, `askyesnocancel`, `askretrycancel` and the constants `ERROR INFO QUESTION WARNING ABORTRETRYIGNORE OK OKCANCEL RETRYCANCEL YESNO YESNOCANCEL ABORT RETRY IGNORE CANCEL YES NO`) maps to the modal dialog helpers and their result enum. The Tk event loop and string path option syntax are not reproduced; a stub with a registered not-implemented error answers any direct Tk call.
