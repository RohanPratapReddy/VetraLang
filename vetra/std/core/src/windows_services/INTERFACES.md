# windows_services: interface conventions

Facade `../windows_services.vtra`, parts in this folder; level 1. Status convention: value or 0 on success, the negated `WinSvcError` code on failure; off Windows every OS-bound call returns `0 - 14720` after its argument checks. `RegKey`/`RegValue` become key path strings plus `(type, num, text)`; `Result` becomes `int64` plus out parameter. `MemoryRegistry` is the one static store of `registry.vtra` (64 entries). Codes E14720..E14732 are taken here pending registry confirmation.
