# debugger executor: gaps

| Item | Status |
| :-- | :-- |
| hook return words | the interpreter ignores the return word of a hook (doc 38), so pause is a handler that runs inside the hook and abort exits the process from the handler; the words `DBX_HK_*` document the decision only. A loop that honours them (stop the run, return to the caller of `vx_run`) needs a change in the interpreter |
| function argument of the instruction hook | the interpreter does not restore `cur` when a frame returns, so after a return the hook receives the callee as the function; the debugger uses its shadow stack. The unattached interpreter is unaffected |
| attach in the middle of a run | not built: attach is before `vx_run` (the shadow stack is rooted at the entry function). Detach works at any stop |
| source lines | not built: the interpreter loads no debug section (doc 8 of platform/vbf), so a step is one VBF record and locals are slots (`sK`) without names; function names are `fU` (uid) |
| native code | a debugger never runs with machine code: attach clears every entry and the tier word; stepping through machine code is not a goal (doc 37 section 13) |
| RINS section | the provenance rows are filled by `instance` commands; a RINS payload of a container is not decoded here because `platform/dcvbf/sections` needs the level eight root (its error facade uses sum types) and the interpreter driver is a level six root; a driver that has both can call `dbx_pack_open/add_*` from `dcv_ins_*` rows |
| nested package under `platform/vvm/debugger` | the folder `executor` is not declared by `debugger/vpi.vtra` (`WARN_PKG_VPI_ORPHAN_FILE`): declaring it would make every consumer of the generic debug engine facade need the roots of the interpreter; declare it when the consumers build with the full compiler |
| the driver | the flag `--debug` is added to a copy of the reference driver by `make_driver.sh`; the proper place is `vbfx_main.vtra` itself (a few lines) |
| watches | a slot watch is bound to a frame index; reverse execution, conditions and expressions are not built |
| rigorous tests | small tests only (36 sessions); rigorous end to end tests come in the final pass |
