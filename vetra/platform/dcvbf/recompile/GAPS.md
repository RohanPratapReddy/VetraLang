# dcvbf_recompile: status

| Item | Status |
| :--- | :--- |
| level zero check wired to `cv_convert` | done; accepts the canonical demo_sum text, rejects an altered operator |
| text outside the converter subset (struct, enum, `$match`, `$switch`, floats, loops other than `$while`, calls outside the unit) | reported as `ERR_DCV_UNSUPPORTED_FEATURE`; blocked on vdk/frontend GAPS (M4 constructs) |
| use inside `dcv_ip_check` (the attach and verify path) | not wired: the check needs the front end root in every consumer; callers run it after `dcv_ip_convert` |

Update: the converter now accepts floats, `$const`, `$buf` globals, array and struct literals, enums (integer underlying type), `load_*` and `store_*` intrinsics and `$for (i in lo..hi)`; the check needs no change and is tested on each class (same core hash, altered text is `ERR_DCV_CORE_MISMATCH`) in `check_ext.vtra`. `dcv_recompile_core` returns the recompiled core hash for callers that compare it themselves. Still refused as `ERR_DCV_UNSUPPORTED_FEATURE`: payload enums with `$match`, tuples, atomics and fences, `$for` over strings, slices and arrays.
