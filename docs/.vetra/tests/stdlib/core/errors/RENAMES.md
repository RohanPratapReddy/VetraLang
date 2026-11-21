# Renamed identifiers of the exception parts of std/core/errors (owner decision)

The permanent naming rule (no milestone word inside vetra/) outranks doc spellings. Default taken: code names differ from the doc only where the rule forces it. The linter does not read tests/, so the doc spelling is shown here.

| Doc name | Code name | Reason |
| :--- | :--- | :--- |
| state name string `EXC_TWO_PHASE_UNWINDING` (std-errors-library section 21) | `EXC_TWO_STEP_UNWINDING` (`exc_fsm_state_name(2)`) | naming rule |
