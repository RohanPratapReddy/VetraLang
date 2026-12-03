# Local compile run

Needs Linux x86_64 (a Linux VM or WSL2 on other systems), `as`, `ld` (binutils), `sha256sum`, `python3`, `git`. State of the code: [`docs/audit/`](../../docs/audit/README.md).

    git clone <repository> Vetra && cd Vetra && git checkout staging
    sh tools/local_compile/build_compiler.sh          # builds $HOME/.tmp/compl and proves the fixpoint
    sh tools/local_compile/check_library.sh           # compiles every library file as a library, one at a time

- Scratch goes to `$TMPDIR` (default `$HOME/.tmp`). The compiler bakes in the path of its `prelude.vtra`, so rebuild after moving the clone.
- `check_library.sh [folder ...]` limits the run, for example `sh tools/local_compile/check_library.sh vetra/vdk/vre/vlib/vndi`. Results: `$TMPDIR/library_check/result.tsv`
  (status, file, first message) and one log per failing file. `JOBS=4` runs in parallel; `LIMIT=120` is the per-file timeout in seconds.
- Do not set a small `ulimit -v`: the compiler reserves more than 8 GiB of address space.
- These scripts were written on the original machine and have not been run from a fresh clone.
- Test suites (`tests/vetrac`, `tests/vdk/kernels`) are not in git. Copy them over separately; a few of them name `/root/projects/Vetra`.
  Then: `sh tests/vetrac/compl/run_tests.sh $HOME/.tmp/compl` and `sh tests/vetrac/compl/fuzz_frontend.sh $HOME/.tmp/compl 500`.

To hand the work to Claude locally, start it in the clone and give it [PROMPT.md](PROMPT.md).

## Bundle of files not in git
On the original machine: `/root/vetra_transfer/vetra-not-in-git.tar.gz` (test suites, the four `_base/math/kernel` files, `ledger-uncommitted.patch`). Copy it over and unpack
in the root of the clone: `tar -xzf vetra-not-in-git.tar.gz`. Apply the ledger patch only if you accept those edits: `git apply ledger-uncommitted.patch`. The math
workbooks (`.dmp/.adv-math`) are not in the bundle.
