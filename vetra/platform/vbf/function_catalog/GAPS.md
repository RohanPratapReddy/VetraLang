# vbf_function_catalog: status

| Item | Status |
| :--- | :--- |
| index of converted forms (columns 43 and 44 of the registry CSV) | done for the rows that are not prose: 11,439 of 13,502 converted forms hash (the others are lookup table forms outside the pure subset) and every derivative module verifies (3,290 of 3,290); 45,668 prose rows (catalog-bound form `pat_p<hex>`) are skipped |
| identification of a module function by semantic hash, three confidence levels | done for single block pure functions (the subset of `canonical_dataflow`); a function outside it answers `ERR_VBF_CATALOG_NOT_PURE` |
| prose rows (about 45,700 rows without a function) | by design not in the hash index: they are identified by their name and text pattern columns (`derivatives-regex.md`); a matcher over those columns is not built here |
| hash classes of trivial functions | `x`, `C`, `f * g` and similar identical dataflows map to many rows (the largest class has 414 rows); the result lists them all, up to 512 |
| rows whose forms do not convert | no hash and no row; re-run `cli/build_index.sh` after the front end grows |
| call.ind in forms | a call through a callable parameter hashes (at most two arguments); a call through `faddr` and lookup tables with memory do not |
| other datasets of docs/adv-math-calc | none of the other files is a function table (see docs/platform/vbf/31) |
| derivative function identification | the stored derivative modules are returned by pid; the derivative function of a query is not hashed or indexed |
| GRAD and SEMH of the module | not read by the matcher: the hash is recomputed from the function body |
