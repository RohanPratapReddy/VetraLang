# vdk_linkcore: status against docs/platform/vdk/3 and 4

| Part | Status |
| :--- | :--- |
| linker symbol resolution, duplicate and undefined errors, entry check, section layout, relocation range rule | done on an in-memory model (symbol ids, eight objects, 16 symbols each) |
| `Result` replacement of the `VDK_ERR_NOT_IMPLEMENTED` entry points (`vdk_link_run`, front end, back end, bytecode generator) | done as `lc_run` and `vdk_pipe_run` over a driver trait; the original int64 entry points in `vdk_linktools` and `vdk_pipeline` stay (level 1 callers) |
| reading `.vobj` bytes, relocation application to code bytes, image writing | open: the `.vobj` layout is a pending item |
| the stage products (front end, optimizer, back ends) behind `StageDriver` | blocked: other products |
Rigorous tests needed later: object sets at capacity, symbol order permutations, relocation boundaries.
