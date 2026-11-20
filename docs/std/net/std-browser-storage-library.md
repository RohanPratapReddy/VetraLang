# BROWSER STORAGE LIBRARY ($std::net::browser_storage)

- **NOTE**: One function module for the Web Storage key value model. Source libraries merged: `localStorage`, `sessionStorage` (`getItem`, `setItem`, `removeItem`, `clear`, `key`, `length`), the Cache API key value part, and the small embedded stores used the same way (Node `node-localstorage`, Python `shelve`-style dict stores for config). IndexedDB is a transactional object store and is mapped to the db/nosql documents, not here. Pure `COMPUTE`.
- **NOTE**: Snake_case, no brand names in identifiers.

## 1. Purpose and internals
Reference behaviour (HTML Standard, Web Storage): an ordered list of key and value strings; `setItem` replaces the value of an existing key (keeping its position) or appends; when the result would exceed the quota (browsers: about 5 MiB of UTF-16 code units per origin) it throws `QuotaExceededError` and leaves the storage unchanged; `key(n)` indexes the insertion order; `removeItem` of an absent key does nothing. This port counts the quota in bytes of keys plus values.

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `localStorage.length` | `wstore_length(&s)` |
| `key(n)` | `wstore_key(&s, n, out)` |
| `getItem(k)` (null when absent) | `wstore_get(&s, key, out, &len)` -> `ERR_WSTORE_NONE` |
| `setItem(k, v)`, `QuotaExceededError` | `wstore_set(&s, key, value)` -> `ERR_WSTORE_QUOTA` |
| `removeItem(k)` | `wstore_remove(&s, key)` |
| `clear()` | `wstore_clear(&s)` |
| (usage) `navigator.storage.estimate()` | `wstore_used(&s)` |
| `storage` events across tabs, `sessionStorage` per-tab lifetime, `IndexedDB`, Cache API request/response pairs, persistence (`navigator.storage.persist`) | stubs: events need the event loop; persistence is the file backed store of `std-fs-library.md` |
## 3. Error band
`ERR_WSTORE_QUOTA` 1, `ERR_WSTORE_FULL` 2, `ERR_WSTORE_NONE` 3.
## 4. Design in Vetra code format
```vetra
$fn:"wstore_set"(&WebStorage s, &[uint8] key, &[uint8] value) -> int64;
```
## 5. Edge cases and notes
Replacing a value appends the new bytes (the old ones become garbage until `wstore_clear`): `ERR_WSTORE_FULL` reports the physical buffer, `ERR_WSTORE_QUOTA` the logical quota. Keys and values are binary safe here (the web requires strings). Security: storage is readable by any script of the origin; never keep secrets in it.
## 6. Test plan
`tests/stdlib/misc_modules/browser_storage_basic`: set, get, missing, order, replace, quota at the boundary, replacement growth, remove, clear. Later: compaction under repeated replacement, 1000 keys.
