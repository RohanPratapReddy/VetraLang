# 38. VBF Interpreter: Debugger Hook Table, Step Budget and the Native Install Words (add-only)

Companion of [`37-vbf-executor-execution-modes-and-tiering.md`](37-vbf-executor-execution-modes-and-tiering.md) Sections 9 and 13. Implementation: `vetra/platform/vvm/vbf_interpreter` (`exec.vtra`, `mem.vtra`, `native.vtra`, `state.vtra`).

## 1. Hook points

A hook is a function pointer kept in the state words of the interpreter. The loop reads one local flag `dbg` when `vx_run` starts (set when any of the instruction, call, return hooks or a step budget is present), so an unattached interpreter pays one test of a local per record. The trap hook is read only on the trap path and costs nothing otherwise.

| Kind | Word | Signature | Called |
| :--- | :--- | :--- | :--- |
| 1 instruction | `VX_ST_HK_INSN` | `(uint64 pc, uint64 function) -> uint64` | before every record |
| 2 call | `VX_ST_HK_CALL` | `(uint64 callee, uint64 depth) -> uint64` | after the frame of a `call` or `call.ind` is pushed |
| 3 return | `VX_ST_HK_RET` | `(uint64 function, uint64 depth) -> uint64` | before a `ret` leaves the function |
| 4 trap | `VX_ST_HK_TRAP` | `(uint64 kind) -> uint64` | before the exit of a trap (kind 1) or an arithmetic fault (kind 2) |

API: `vx_hook_set(kind, pointer)`, `vx_hook_clear()`, `vx_step_limit(n)`. The interpreter counts the events itself (`VX_ST_EV_INSN`, `VX_ST_EV_CALL`, `VX_ST_EV_RET`, `VX_ST_EV_TRAP`). Hooks observe; they cannot change the run, so a run with hooks has the same result as one without. Hooks and the machine-code tier exclude each other: a run with a hook or a budget does not install machine code (the driver turns the install off), as `--trace` forces `interpret` under `auto`.

## 2. Step budget

`--max-steps=N` (launcher flag) sets `VX_ST_STEPLIM`; the step count `VX_ST_STEPS` counts records executed, deterministically. When the count exceeds the budget the run writes `vetra: step budget exceeded (ERR_VBFX_STEP_LIMIT)` to standard error and exits with status 124 (registered code `ERR_VBFX_STEP_LIMIT` = 9470).

## 3. Native install

`vx_native_enable()` registers the install hook of the tier controller. At the first hot function the lowering of `platform/vdk/lowering` lowers the module once into an image, the image is copied into a private mapping written first and made read and execute afterwards, and each accepted function gets an entry (`vx_nat`). The loop enters it with an indirect call through a trampoline. The closure rule, the tier down at the call site and the driver inputs (dictionary folder by `VBFX_DICT_DIR`, the listing, the bindings) are in `native.vtra` and `vbf_interpreter/INTERFACES.md`.

## 4. Hook return words (add-only)

A hook returns a word. The words 0, 1 and 2 are ignored as before (a hook that returned them behaves as in sections 1 to 3). A word of 256 or more is an action: the interpreter stores it in `VX_ST_HKACT` (state word 54) and the loop looks at it before the next record (an action of a call or return hook acts at the record that follows). 256 (`VX_HOOK_STOP`) ends the run: `vx_run` returns zero to its caller, `VX_ST_STOPPED` (state word 55) is one and the frames are abandoned, so the run cannot be resumed. 512 (`VX_HOOK_ABORT`) writes `vetra: run aborted by a hook` to standard error and exits with status 125. The words are cleared at the start of `vx_run`. A debugger can also post an action itself by storing the word in `VX_ST_HKACT` from inside a stop handler, which is what the debugger executor does for its `halt` and `terminate` commands. An unattached run is unchanged (one test of a local).
