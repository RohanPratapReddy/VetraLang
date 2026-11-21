# diagnostics: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Error recovery: continue after the first failure per function (today one latch per unit): 'expected a punctuation token' 358 files.
- Map every cv_fail text to an ERR_FE_DIAG code (errors.vtra) and expose it as cv_stat[12].
- DIAG, PERR, DBGI, MACX records in the VBF stream (emit owner provides the writer).
