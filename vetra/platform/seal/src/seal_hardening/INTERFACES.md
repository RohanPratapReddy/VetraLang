# seal_hardening: interfaces and conventions

Facade `../seal_hardening.vtra`, parts in this folder. Import `$import: $sl::seal_hardening;`. Level `$lang: 4;`.

`adapters`: `SEAL_STORE_*` kinds, `seal_store_available` (only the in memory store), `seal_store_open`, `seal_process_protect` (always `ERR_SEAL_STAGING_UNPROTECTED`), `seal_wipe`.
