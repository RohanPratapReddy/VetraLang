# APPLICATION DIRECTORIES LIBRARY ($std::application_dirs)

- **NOTE**: One function module for "where does an application keep its files": the per user and per site directories for data, configuration, cache, state, log and runtime files. Source libraries merged here: platformdirs (and its older name appdirs), the Rust crates `dirs` and `directories`, Go `os.UserConfigDir`, `os.UserCacheDir`, `os.UserHomeDir`, Java `user.home`, Node `os.homedir` and `os.tmpdir`, the XDG Base Directory specification. Pure `COMPUTE`: the environment is an input record.
- **NOTE**: Snake_case. Conventions are the published ones (XDG rules, macOS `Library` folders, Windows `AppData` folders); platformdirs was not available on the development host, so the tests assert the documented rules, not library output.

## 1. Purpose and internals
Reference algorithm (platformdirs, `unix.py`, `macos.py`, `windows.py`): choose the base by platform and kind, append the application name (and on Windows the author level when given), an opinion subfolder (`Cache` on Windows, `log` on Linux, `Logs` on Windows) and the version. Linux uses `$XDG_*_HOME` when set and non-empty, else `~/.local/share`, `~/.config`, `~/.cache`, `~/.local/state`; runtime is `$XDG_RUNTIME_DIR` or `/run/user/<uid>`; site data `/usr/local/share`, site config `/etc/xdg`. macOS: `~/Library/Application Support` (data, config, state), `~/Library/Caches`, `~/Library/Logs`, `~/Library/Caches/TemporaryItems`. Windows: `%LOCALAPPDATA%` (or `%APPDATA%` when roaming) `\author\app`, `\Cache`, `\Logs`, runtime under `%TEMP%`, site `C:\ProgramData`. Reading the real environment is the job of `std-os-services-library.md` (`getenv`); this module takes the values.

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| platformdirs `user_data_dir`, `user_config_dir`, `user_cache_dir`, `user_state_dir`, `user_log_dir`, `user_runtime_dir`, `site_data_dir`, `site_config_dir` (args `appname`, `appauthor`, `version`, `roaming`) | `appdir_path(&env, platform, kind, app, author, version, roaming, uid, out, &len)` with `APPDIR_DATA`, `_CONFIG`, `_CACHE`, `_STATE`, `_LOG`, `_RUNTIME`, `_SITE_DATA`, `_SITE_CONFIG` |
| platformdirs `PlatformDirs`, `AppDirs` classes, `user_documents_dir`, `user_downloads_dir`, `user_pictures_dir`, `user_music_dir`, `user_videos_dir`, `user_desktop_dir`, `*_path` variants, `ensure_exists`, `multipath` | stub: user media folders need `user-dirs.dirs` parsing and the Windows known-folder API (platform bridge); path variants are the same string through the fs `Path`; see GAPS.md |
| Rust `dirs::home_dir`, `config_dir`, `data_dir`, `cache_dir`, `state_dir`, `runtime_dir`, `data_local_dir`; `directories::ProjectDirs`, `BaseDirs`, `UserDirs` | the same kinds; `ProjectDirs::from(qualifier, organization, application)` -> `author` and `app` |
| Go `os.UserConfigDir`, `os.UserCacheDir`, `os.UserHomeDir` | `appdir_path` with an empty `app` for the base directory (`APPDIR_CONFIG`, `APPDIR_CACHE`); home is `env.home` |
| Node `os.homedir()`, `os.tmpdir()`; Java `System.getProperty("user.home")`, `java.io.tmpdir` | `env.home`, `env.temp` (read by os services) |
| XDG variables `XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME XDG_STATE_HOME XDG_RUNTIME_DIR` | the fields of `AppDirEnv` |
## 3. Error band
`ERR_APPDIR_FULL` 1, `ERR_APPDIR_NO_HOME` 2 (the needed base variable is unset), `ERR_APPDIR_KIND` 3.
## 4. Design in Vetra code format
```vetra
$struct:AppDirEnv { &[uint8] home; &[uint8] xdg_data_home; /* ... */ &[uint8] temp; }
$fn:"appdir_path"(&AppDirEnv e, uint64 platform, uint64 kind, &[uint8] app, &[uint8] author, &[uint8] version, bool roaming, uint64 uid, &[uint8] out, &uint64 len) -> int64;
```
## 5. Edge cases and notes
An empty XDG variable counts as unset (the specification). Relative XDG values are not rejected here (the specification says to ignore them; the caller validates). Paths are returned without a trailing separator and are not created; `ensure_exists` belongs to `std-fs-library.md`. Security: never use the runtime or temp base for secrets without checking owner and mode.
## 6. Test plan
`tests/stdlib/misc_modules/application_dirs_basic`: every kind on three platforms, XDG overrides, version, author, roaming, missing home, buffer full. Later: oracle run against the reference library on a host that has it.
