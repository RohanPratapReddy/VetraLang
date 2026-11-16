# vvm_launcher: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 1 subcommands | subset: parsed; the subcommand bodies are the engine's tool, `version` text open |
| 2 image and argument passing | subset: image slice and program arguments; `--cwd --env --env-file --clear-env --stdin` open |
| 3 execution options | subset: `--max-steps --argv0 --diag --counters --strict`; `--timeout --time --poison --panic-exits` open |
| 4 memory options | subset: arena, stack, frames; `--vmem-limit --tier-budget --vmem-tier` open |
| 5 tiering and JIT | subset: `--mode --jit --osr --tierup` parsed and resolved (no JIT behind them); `--tier --code-cache-mb --jit-workers --jit-cpu-pct --jit-harden --deterministic-tiering` open |
| 6 capability options | subset: `--caps --allow-foreign --require-signed`; scoped `--cap` parse exists in vvm_sandbox but is not wired |
| 7 diagnostics | subset: `--diag --trace`; `--trace-limit --replay-steps --stdin --json -v -q` open |
| 8 runtime environment options | open: `--ckpt-*`, `--clones`, `--coexec`, `--ecc`, `--tc-qos`, `--threads` |
| 9 tool subcommand arguments | subset: image required check by subcommand |
| 10 environment variables | subset: six `VVM_*` variables; `VVM_CODE_CACHE_MB VVM_MODULE_PATH VVM_HOME` and the `VETRA_*` variables open |
| 11 resolution order | subset: option, environment, default; manifest and `config.yml` layers, `@argfile` open |
| 12 exit status | done (data) in vvm_traps |
| 13 signals | blocked (host) |
Rigorous tests needed later: fuzzed option lines, duplicate and repeatable flags, quoting convention.

| pointer | pure logic of this layer is in `vvm_runtime/options` (Result and closure forms) |
