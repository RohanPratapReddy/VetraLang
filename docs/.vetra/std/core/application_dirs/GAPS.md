# application_dirs: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `user_data_dir user_config_dir user_cache_dir user_state_dir user_log_dir user_runtime_dir site_data_dir site_config_dir` (platformdirs) | functions | built | `appdir_path` kinds |
| `dirs::*_dir`, `directories::ProjectDirs/BaseDirs` (Rust), `os.User*Dir` (Go) | functions | built | same function |
| `user_documents_dir user_downloads_dir user_pictures_dir user_music_dir user_videos_dir user_desktop_dir user_applications_dir` | functions | stub | user-dirs file and known-folder bridge |
| `site_cache_dir site_runtime_dir`, `multipath` colon lists | functions | stub | |
| `PlatformDirs`, `AppDirs`, `BaseDirs`, `ProjectDirs`, `UserDirs` | classes | stub | the record plus one function covers the use |
| `PlatformDirsABC.ensure_exists`, `*_path` | methods | out-of-scope | fs module creates directories; paths are strings |
| Android and iOS conventions, `$XDG_DATA_DIRS` search lists | vars | stub | |
