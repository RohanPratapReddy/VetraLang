Copies of the tests of the feature that pass on the VPS (the originals are in `tests/`; edit those, not these).
- `fabric_host.sh` the last three tests (`par_for_gpu_pool_*`) hold the stand-in launcher: a Python script that follows the launcher's arguments and memory file layout and does the arithmetic on the cpu. Read it to see the protocol.
- `par_for_gpu_cpu.vtra`, `err_par_for_gpu_*` compl language tests (run by `tests/vetrac/compl/run_tests.sh`).
