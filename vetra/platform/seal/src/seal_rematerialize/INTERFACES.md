# seal_rematerialize: interfaces and conventions

Facade `../seal_rematerialize.vtra`, parts in this folder. Import `$import: $sl::seal_rematerialize;`. Level `$lang: 4;`. A model: no file, lock, rename or process exists here.

## Names

`states`: `SEAL_TX_*` (IDLE .. ABORTED, ids 0 .. 14), `SealTx` (state, error_code, committed), `seal_tx_init/next/can_abort/advance/fail`, `seal_tx_record_kind` (the journal kind written by the edge leaving a state).
`journal`: `SEAL_JOURNAL_*` kinds (BEGIN, STEP, PREPARE, COMMIT, END, ABORT), `SEAL_RECOVER_*` actions, `seal_journal_put` (record with prev hash and self hash), `SealRecoveryFacts`, `SealRecovery`, `seal_journal_recover`.

## Rules

* Failure edges exist from every state before COMMITTED; none after: `seal_tx_fail` on a committed transaction is `ERR_SEAL_INTERNAL` (a commit is never undone).
* The journal holds hashes and paths only; the recovery decision table of section 6.3 is `seal_journal_recover` (idempotent, never needs a key). A bad record with data after it is `ERR_SEAL_JOURNAL_CORRUPT`; a bad record at the tail is a torn write and is cut.
