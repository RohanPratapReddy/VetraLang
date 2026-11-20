# dcvbf_recompile: status

| Item | Status |
| :--- | :--- |
| level zero check wired to `cv_convert` | done; accepts the canonical demo_sum text, rejects an altered operator |
| text outside the converter subset (struct, enum, `$match`, `$switch`, floats, loops other than `$while`, calls outside the unit) | reported as `ERR_DCV_UNSUPPORTED_FEATURE`; blocked on vdk/frontend GAPS (M4 constructs) |
| use inside `dcv_ip_check` (the attach and verify path) | not wired: the check needs the front end root in every consumer; callers run it after `dcv_ip_convert` |
