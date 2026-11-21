# Renamed identifiers of std/core/sync (owner decision)

The permanent naming rule (no milestone word inside vetra/) outranks doc spellings. Default taken: code names differ from the doc only where the rule forces it. The linter does not read tests/, so the doc spelling is shown here.

| Doc name | Code name | Reason |
| :--- | :--- | :--- |
| `SyncError::ERR_SYNC_PHASE_TERMINATED` (13915) | `SyncError::ERR_SYNC_ROUND_TERMINATED` | naming rule; number unchanged; `tests/stdlib/sync/base/gen_enums.sh` and `gen_cases.sh` apply the mapping |
| status constant for it | `SYNC_E_ROUND_TERMINATED` | same |
