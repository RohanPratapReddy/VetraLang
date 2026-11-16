# vvm_traps: interfaces and conventions

Facade `../vvm_traps.vtra`, part `codes.vtra`. Library documents: `docs/platform/vvm/9`, `12` section 12. Import `$import: $vvm::vvm_traps;` with `--root vvm=<vetra>/platform/vvm/src` (parts import alone, for example `$vvm::vvm_traps::codes`). All parts are `$lang: 1;`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, InterpError]` | `int64` status: zero or the registry number (E9460 to E9477, `ERR_CLI_BAD_FLAG` E9230) as `VVM_E_*` | payload enums, registry enum |
| trap payload | reason code one to eleven (`VVM_TRAP_*`) | payload enums |
| exit status table | `vvm_exit_status(outcome, arg)` over `VVM_OUT_*` | none |

Names: `VVM_TRAP_DIV0 .. VVM_TRAP_FUEL`, `VVM_OK`, `VVM_E_BAD_FLAG VVM_E_SANDBOX_VIOLATION VVM_E_TIMEOUT VVM_E_MEMORY_LIMIT VVM_E_STACK_DEPTH VVM_E_BYTECODE_VERIFY VVM_E_TRAP`, `VVM_OUT_*`, `vvm_trap_name vvm_trap_message vvm_trap_status vvm_exit_status`.

Rules: a machine trap exits with 1 (compatibility with native programs); the verifier rejection is 65 (the engine's tool status; the mapping to the CLI family is open in the document); `fuel` and `stack_depth` have their own registry statuses, every other reason is `ERR_INTERP_TRAP`.
