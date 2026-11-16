# vvm_verifier: interfaces and conventions

Facade `../vvm_verifier.vtra`, part `checks.vtra`. Library document: `docs/platform/vvm/4` sections 3, 4, 6. Import `$import: $vvm::vvm_verifier;`.

Boundary decision: the 13 checks are the interpreter engine's `verify_driver` (and `verify_header`, `verify_flow`, `verify_dataflow`, ...). They are written at the primitive level and are amalgamated with the compiler front end, so they are not imported here. The VVM calls them through the tool boundary: `vmtool verify [--caps LIST] image` prints `ok` (exit 0) or one payload line `<check>: fn=<name> pc=<word> <text>` (exit 65). This module holds the check order, reads the check of a payload line and maps the tool exit to a status.

Names: `vvm_check_name(i)`, `vvm_check_index(line)`, `vvm_verify_status(exit)`, `vvm_check_depends_on_caps(i)`.

Rules: there is no option to skip verification; any non-zero tool answer is a rejection.
