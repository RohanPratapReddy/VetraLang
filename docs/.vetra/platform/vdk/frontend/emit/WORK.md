# emit: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Streaming TRLR protocol, DIDX and FREC stream form, function records per hash; INOD records with the inode kind grammar of docs/platform/vbf/26; DIAG, PERR, DBGI, MACX records.
- Type table canonical order without imports: 52 files fail V5.09 (types used only by dead variables: reorder at assembly like cv_type_order does for imports).
- Canonical immediate form failures: V2-03, 24+ files (constant first operand swap, single-use constant forms).
- V9.04 ret type, V12.04 call argument type, V12.17 immediate range, V10.09 and V10.01: about 40 files in total.
- Ask the VBF owner to raise VBF_INO_MAX and fix the import line reader (closing brace after a used list).
- Done: dead block parameter pruning (cv_prune_dead) and parameter ordering by the first-edge key vector on the final numbering (cv_param_final); cref, gaddr, ptrtoint and inttoptr are pure for the dead value pass.
