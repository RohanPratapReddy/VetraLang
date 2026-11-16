# vre_launcher: open points against docs/platform/vre/2

| Doc | State |
| :--- | :--- |
| 2 section 2 (launch modes) | subset: subcommand and target parsing; container mode, source mode refusal (`.vtra` gives the binary invalid status), package binary mode need the manifest and registrar data (blocked) |
| 2 section 3 (options) | done for the table (44 flags) with value checks for threads, vmem tier, mode, jit, verify, color, durations, clones, tc_qos, size flags; flags `--timeout` and friends are validated, not executed; `--stdin` and `--verify off` policy refusal are not modelled |
| 2 section 4 (environment) | subset: 11 variables map to flags, `NO_COLOR`, `VETRA_OFFLINE`, `VETRA_LIMITS`, `VETRA_RUNTIME_OPTIONS`; `VETRA_HOME` and cache variables are config layer inputs, not parsed here |
| 2 section 5 (exit codes) | done in `vre_layout/status`; registry code names are comments only |
| 2 section 6.1 (flag resolution), 6.2 (layers) | precedence flag over env done; building layer 5 and 6 config text from arguments is not written |
| 2 sections 7 to 12 (launch sequence, signals, streams, subcommands output, degradation, strict) | blocked: they need the VVM and OS; `--json` output contract not built |
| `vre-pkg`, `vre-verify`, `vre-info` tools | stubs (not built) |

Rigorous tests needed later: every flag with a good and a bad value, repeatable flag orders, runtime options conflicts, exit pick table, all subcommands.

Typed forms (Result/Option, traits, closures) of part of this module: `vre_typed/GAPS.md`.
