# vvm_jit: interfaces and conventions

Facade `vpi.vtra` (`$import: $vvm::jit;`, level eight), parts `errors model baseline optimizing profile queue sim install deopt osr host handoff`. Compile with `--root vvm=<vetra>/platform/vvm --root be=<vetra>/platform/vdk/backends --root vbf=<vetra>/platform/vbf` (plus `sc`, `bt`, `vdk` as the backends need). Document: `docs/platform/vvm/5` sections 6 to 14.

Flow: Loader -> Verifier -> Interpreter (always first); Verifier -> JIT (verified records over the async pipe, hot hints, profile); JIT -> Interpreter (compiled entry in the function dispatch cell, next call or OSR; guard failure deoptimizes). Hand-offs: `jit_add_function` (loader/verifier to the function store), `jit_handoff_poll` (pipe to queue), `jit_prof_call`/`jit_q_push` (hot candidate to queue), `jit_pump` (queue to `jit_compile`, the installer), `jit_call` (cell to entry or interpreter), `jit_osr_enter`, `jit_deopt_frame`.

State: one `JitCtx` (function store, cells `s_*`, profile `p_*`, queue `q_*`, events `e_*`, cache counters). Cell: kind (interpreter 0, machine code 1, simulated 2), entry, size, version, tick, state. Install order: entry, size, version, kind last.
Tiers: baseline at 10 calls, optimizing at `cfg_opt` (1000, speculates on arguments that never varied, guarded at the cell), OSR at `cfg_osr` back edges (10000). Flags: `--jit`, `--tierup`, `--jit-tier`, `--async-compile`, `--compile-threads` (launcher/options; the interpreter tool `vmtool` takes the same names, see interpreter/README).
Back ends: x86-64 machine code through `$be::x86_64` (`xe_lower`) into a private mapping (mmap, write, mprotect read-execute; write plus execute refused by `jit_wx_check`); the simulated back-end (`sim`) for other hosts and determinism mode (`cfg_det`). Errors: `ERR_JIT_*` (registry namespace of this module), names by `jit_error_name`.
Records: five words `[op, dst, a, b, c]` of `select/ops.vtra`; record 0 entry slot, records 1..argc argument slots, then the body.
