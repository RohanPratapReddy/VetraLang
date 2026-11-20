# browser_storage: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `length`, `key`, `getItem`, `setItem`, `removeItem`, `clear` | functions | built | `wstore_*` |
| `Storage` class | class | built | `WebStorage` record |
| `QuotaExceededError` | class | built | `ERR_WSTORE_QUOTA` |
| `storage` event, `navigator.storage.estimate/persist` | functions | subset | `wstore_used`; events and persistence stubs |
| `IndexedDB` (`IDBDatabase`, `IDBTransaction`, `IDBObjectStore`), Cache API | classes | out-of-scope | mapped to the db nosql documents |
