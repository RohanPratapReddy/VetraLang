# compilation engine: status

Rigorous tests still to write: every step row against the doc table, every mode/emit/option combination of the argument parser, hostile argument lines.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1.2 modes, 1.4 pipeline map | subset | tables and mode schedule; no pass runs |
| 2 front end | blocked | lives in the bootstrap compiler (level 1 only); `comp_run_step` answers ERR_COMP_ICE for 1..12 |
| 3.4 VIR catalog, 3.7 file kinds | subset | group and root mnemonic lookup; no IR, builder or verifier |
| 4 optimizer, 5/6 back ends, 11 link, 12 cache | blocked | stubs answer ERR_COMP_ICE (band E9220..E9229 has no free slot; request a not-implemented slot) |
| 10 driver | subset | `--mode --emit --opt --target` and one input; no response files, no cache policy |
| 16.4 CompileError | done | all ten codes |
| typed part (level 8) | done | `Result`/`Option`, `CompBackend` trait with `NoBackend`, `comp_parse_result`, `comp_run_pipeline` (mode schedule, verify after step 6, link after 11, closure observer), float64 `comp_opt_ratio`; the passes behind the steps stay blocked |

Rigorous tests (tests/platform/vdk/compilation): argument parser against a Python reference over hostile lines, step table, error names, VIR catalog against the doc table (flag, predicate and domain families), pipeline schedule matrix for every mode with failures injected at every step, mutation_check.sh.
