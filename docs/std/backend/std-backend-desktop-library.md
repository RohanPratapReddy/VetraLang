# STANDARD DESKTOP APPLICATION BACKEND & LOCAL IPC BRIDGE ($std::backend::desktop)

- **NOTE**: This specification defines **`$std::backend::desktop`** (a member module of the [`std-backend`](std-backend-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.backend.desktop" get .`).
- **NOTE**: Provides Tauri / Electron-class native desktop backend tooling backing [`$std::devtools::webui`](../devtools/std-devtools-webui-library.md) Webviews and [`$std::devtools::gui`](../devtools/std-devtools-gui-library.md) native windows: typed **`$@DesktopCommand` Webview <-> Native IPC bridge**, **Scoped Capability ACL Manifest** (`fs:scope`, `net:allowlist`, `shell:deny`), cross-platform **AppDirs + SQLite WAL / SQLCipher encrypted DB**, OS **Keyring / Keychain / Credential Locker (`KeychainVault`)**, **CRDT Offline-First Sync Engine**, managed **Sidecar child-process supervisor**, **Single-Instance + Deep-Link URI (`myapp://`) Router**, **Cryptographically Signed Ed25519 Auto-Updater (`desktop_updater_fsm`)**, and `$tc` background CPU/GPU worker offload.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. WEBVIEW <-> NATIVE IPC BRIDGE & SCOPED CAPABILITY ACL (`desktop::ipc`, `desktop::security`)

```vetra
$struct: CapabilityRule {
    string capability_id;    # e.g., "fs:read", "vault:read", "net:fetch", "shell:spawn"
    $list<string> allow_patterns; # e.g., ["$APPDATA/projects/**", "https://api.example.com/*"]
    $list<string> deny_patterns;
}

$class: "CapabilityManifest" {
    # Rejects unauthorized Webview invoke() calls even if XSS occurs inside rendered HTML/JS
    $fn:"from_toml"(string capabilities_toml_path) -> Result<CapabilityManifest, $list<Diagnostic>>;
    $fn:"check_access"($self_ref, string capability_id, string target_resource) -> bool;
}

$class: "DesktopApp" {
    $fn:"builder"(string bundle_id, CapabilityManifest acl) -> DesktopApp;
    $fn:"emit_to_window"(&$self, string window_label, string event_name, string json_payload) -> Result<void, string>;
    $fn:"invoke_raw"(&$self, string cmd_name, string args_json, &$buf[u8] binary_buf) -> Result<string, string>;
    $fn:"spawn_offload_worker"(&$self, string job_name, $fn() -> void work_fn) -> void; # Runs off GUI thread via $tc
}
```

---

# 2. LOCAL ENCRYPTED STORAGE, OS KEYRING & OFFLINE CRDT SYNC (`desktop::store`, `desktop::sync`)

```vetra
$enum: AppDirKind { Config, DataLocal, DataRoaming, Cache, Logs, Documents }

$class: "AppDirs" {
    $fn:"resolve"(string org_qualifier, string app_name, AppDirKind kind) -> Result<string, string>;
}

$class: "EncryptedLocalDb" {
    # Opens local SQLite WAL with SQLCipher AES-256-GCM page encryption
    $fn:"open_sqlcipher"(string db_path, string master_key_hex) -> Result<EncryptedLocalDb, string>;
    $fn:"execute_sql"(&mut $self, string sql, $list<string> bind_params) -> Result<u64, string>;
}

$class: "KeychainVault" {
    # Bridges macOS Keychain, Windows Credential Locker, and Linux Secret Service D-Bus
    $fn:"open_system_vault"() -> Result<KeychainVault, string>;
    $fn:"set_secret"(&mut $self, string service_id, string account_key, string secret_val) -> Result<void, string>;
    $fn:"get_secret"($self_ref, string service_id, string account_key) -> Result<string, string>;
    $fn:"delete_secret"(&mut $self, string service_id, string account_key) -> Result<void, string>;
}

$class: "OfflineCrdtSync" {
    $fn:"new"(string local_replica_id, string remote_sync_url) -> OfflineCrdtSync;
    $fn:"record_local_mutation"(&mut $self, string table, string row_pk, u64 hlc_ts, string patch_json) -> void;
    $fn:"sync_delta_bidirectional"(&mut $self) -> Result<(u32, u32), string>; # (pushed_ops, merged_ops)
}
```

---

# 3. SIDECAR PROCESSES, SINGLE-INSTANCE, DEEP LINKS & SIGNED AUTO-UPDATER (`desktop::runtime`)

## 1. Signed Auto-Updater Lifecycle State Machine (`$stmac`)

```vetra
$struct: $state_upd_up_to_date     { string current_version; u64 last_checked_unix; }
$struct: $state_upd_checking       { string update_manifest_url; }
$struct: $state_upd_downloading    { string new_version; float64 download_pct; }
$struct: $state_upd_verifying_sig  { string sha512_hex; string ed25519_sig; }
$struct: $state_upd_ready_restart  { string staged_installer_path; bool sig_verified; }
$struct: $state_upd_failed         { string error_reason; }

$stmac: ($name <- "desktop_updater_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_upd_up_to_date, $struct:$state_upd_checking,
        $struct:$state_upd_downloading, $struct:$state_upd_verifying_sig,
        $struct:$state_upd_ready_restart, $struct:$state_upd_failed
    ];
    $init: $struct:$state_upd_up_to_date;
    $transition: (from: $state_upd_up_to_date,    to: $state_upd_checking,      on: check_now);
    $transition: (from: $state_upd_checking,      to: $state_upd_downloading,   on: newer_version_found);
    $transition: (from: $state_upd_checking,      to: $state_upd_up_to_date,    on: already_latest);
    $transition: (from: $state_upd_downloading,   to: $state_upd_verifying_sig, on: download_complete, if: $state_upd_downloading.download_pct >= 100.0);
    $transition: (from: $state_upd_verifying_sig, to: $state_upd_ready_restart, on: signature_ok,      if: $state_upd_ready_restart.sig_verified === true);
    $transition: (from: *,                        to: $state_upd_failed,        on: updater_error);
}
```

## 2. Sidecars, Single-Instance Deep Links, Updater & Crash Packager

```vetra
$class: "SidecarSupervisor" {
    # Spawns bundled helper binaries inside OS Job Object / cgroup so crash never leaves orphan processes
    $fn:"spawn_managed"(string binary_name, $list<string> args) -> Result<SidecarSupervisor, string>;
    $fn:"terminate_gracefully"(&mut $self, u64 timeout_ms) -> void;
}

$class: "SingleInstanceRouter" {
    $fn:"acquire_or_forward_argv"(string mutex_id, $list<string> argv) -> Result<bool, string>; # false => handed to primary instance
    $fn:"register_deep_link_scheme"(string scheme, $fn(string full_uri) -> void on_open) -> Result<void, string>; # "myapp://"
}

$class: "AutoUpdater" {
    $fn:"new"(string manifest_url, string ed25519_pubkey_b64) -> AutoUpdater;
    $fn:"check_download_and_verify"(&mut $self) -> Result<bool, string>;
    $fn:"apply_and_relaunch"(&mut $self) -> Result<void, string>;
}

$test: "desktop_capability_scope_guard_smoke" {
    $var: CapabilityManifest acl <- CapabilityManifest::from_toml("capabilities/default.toml")?;
    assert_true(acl.check_access("fs:read", "$APPDATA/notes/todo.db"));
    assert_false(acl.check_access("shell:spawn", "/bin/sh"));
}
```

---

# 4. ZERO-COPY SHARED-MEMORY IPC CHANNEL & UNIFIED `$export` MANIFEST

```vetra
$class: "SharedMemIpcChannel" {
    # Zero-copy ring buffer between native Vetra backend and Webview ArrayBuffer / GPU canvas
    $fn:"create"(string channel_id, u64 ring_bytes) -> Result<SharedMemIpcChannel, string>;
    $fn:"write_frame"(&mut $self, &$buf[u8] payload) -> Result<u64, string>;
}

$export: {
    CapabilityRule, CapabilityManifest, DesktopApp, AppDirKind, AppDirs,
    EncryptedLocalDb, KeychainVault, OfflineCrdtSync, SidecarSupervisor,
    SingleInstanceRouter, AutoUpdater, SharedMemIpcChannel, desktop_updater_fsm,
    $state_upd_up_to_date, $state_upd_checking, $state_upd_downloading,
    $state_upd_verifying_sig, $state_upd_ready_restart, $state_upd_failed
};
```
