Copies of the tests of the feature that pass on the VPS (the originals are in `tests/`; edit those, not these).
- `fabric_host.sh` the test `par_for_gpu_pool_runs_on_the_cpu_without_a_gpu_and_builds_the_ptx` (the program builds, the PTX file is made, no gpu gives the cpu loop and a line saying so).
- `par_for_gpu_cpu.vtra`, `err_par_for_gpu_*` compl language tests (run by `tests/vetrac/compl/run_tests.sh`).
No test can run the real driver without a GPU: add one that skips when `nvidia-smi` is missing once step 02 passes.
