# application_dirs: interfaces

Facade `vpi.vtra`; import `$import: $sc::application_dirs;`. Level 1, no allocation, no environment access: `AppDirEnv` carries the variable values (empty slice = unset).

* Statuses: 0 ok, 1 `ERR_APPDIR_FULL`, 2 `ERR_APPDIR_NO_HOME`, 3 `ERR_APPDIR_KIND`.
* `paths`: `appdir_env_clear`, `appdir_path`; constants `APPDIR_LINUX/MACOS/WINDOWS` and `APPDIR_DATA/CONFIG/CACHE/STATE/LOG/RUNTIME/SITE_DATA/SITE_CONFIG`.
