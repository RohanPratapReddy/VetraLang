# vvm_exec: interfaces and conventions

Facade `../exec.vtra`, part `engine_link.vtra`. Library documents: `docs/platform/vvm/1`, `5`, `13`. Import `$import: $vvm::exec;`.

Link to the engine: execution is `platform/vvm/interpreter` (`machine_run` and friends), reached through the `vmtool` command line (the engine parts are amalgamated with the compiler front end and are not importable from a platform unit). `vvm_exec_vmtool_line` renders the `run` argument line from the parsed options; the tier functions state that only tier one exists.

Names: `vvm_exec_tier`, `vvm_exec_degraded`, `vvm_exec_vmtool_line`, `vvm_put_str vvm_put_dec vvm_put_caps`.
