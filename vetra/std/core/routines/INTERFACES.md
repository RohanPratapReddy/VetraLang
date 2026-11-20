# routines module: interfaces and conventions

Facade `../routines.vtra`; import `$import: $sc::routines;`. Level 1. No routine runs here: the scheduler, stacks, timers and worker pools need threads, closures and async. The parts are the data models of the document: `errors` (RoutinesError 13980 .. 13996, `RTN_E_*`, ENOSYS -38 for the stubs, 13997 for an argument error), `enums` (section 2 as numbered `RTN_<PREFIX>_<NAME>` constants with name functions), `fsm` (four state machines as step tables), `chan` (bounded and priority channels, single threaded), `workers` (work stealing deque, wait group, stop and scope propagation, watermark admission, lanes with aging), `pipeline` (hazards, in order cycle model, reorder buffer).

`stages` (level 8): closure pipelines and sequential worker run.
