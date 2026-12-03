# Files outside `vdk/engines` and `vdk/lookups` that import them

Made on 2026-12-03 by a path scan of tracked `.vtra` files (`$import`, `$module` and `$export` lines with relative paths). It replaces an earlier count of 128, which wrongly included files inside the two folders.
5 files import by path; none names them as a package.
Each must keep working through the rewrite of those folders for `mvc`, or be listed as broken with the reason.

| File | Targets | State |
| :--- | :--- | :--- |
| `tests/vdk/engines/math/selftest.vtra` | `engines/math/core/vpi`, `engines/math/router/vpi` | to check |
| `vetra/vdk/vre/vlib/_base/pipe/pipe.vtra` | `engines/pipe` | to check |
| `vetra/vdk/vre/vlib/_base/pipe/vpi.vtra` | `engines/pipe` | to check |
| `vetra/vdk/vre/vlib/_base/re/re.vtra` | `engines/re` | to check |
| `vetra/vdk/vre/vlib/_base/re/vpi.vtra` | `engines/re` | to check |
