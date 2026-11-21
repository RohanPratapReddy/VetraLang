# harness tests: status

| Item | Status | Notes |
| :-- | :-- | :-- |
| vector exchange | built | two fixtures (the engine test known answers); more fixtures come from the owner's trained predictor |
| cross host determinism | tool built | verified here only as a local rehearsal and against a corrupted second host; no run across different CPUs or devices has been made |
| perf report | tool built | small fixed inputs; a multi-megabyte parallel search timing and a real model run are not done (final pass, owner) |
| default gate | partial | `run.sh` is not yet called from the parent `run.sh` (hookup) |
