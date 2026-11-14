# The debugger monitor (`vmtool debug`)

`vmtool debug [run options] [--stdin FILE] [--replay-steps N] file.vmar|src.vtra [args...]` compiles a `.vtra` source (or loads a container), verifies and loads it, and reads commands from standard input, one per line, until `quit` or the end of input. Every command is echoed after the prompt `vdb> ` so a transcript explains itself; output goes to standard output, where the program's own writes also go (unbuffered, in order). Defaults: arena 32 MiB, stack 8 MiB. The program's descriptor 0 is the file given with `--stdin`, or empty, so it never competes with the command stream. The session exits with status 0.

| Command | Meaning |
| :-- | :-- |
| `break FUNCTION [PC]`, `break line N` | breakpoint at a function entry, a word of a function, or the first code of a source line |
| `delete [ID]`, `breakpoints` | remove one or all breakpoints; list them |
| `run`, `continue` (`c`) | run to a breakpoint, a watch change, the exit or a trap |
| `stepi [N]`, `step`, `next`, `finish` | N instructions; to the start of another source line (into calls); likewise over calls; until the current function returns (prints the returned value) |
| `watch vN`, `unwatch` | stop when register N of the current frame changes (or the frame ends) |
| `rstepi [N]`, `rstep`, `rcontinue`, `goto STEP` | reverse execution: N instructions back; to the start of the previous source line; to the previous breakpoint location (or the start); to an absolute step |
| `bt`, `frame N`, `up`, `down` | backtrace (`#k function pc=W line=L`), select a frame for `regs` and `print` |
| `regs [FIRST [COUNT]]`, `print vN` | registers of the selected frame |
| `x ADDRESS [COUNT]`, `xb ADDRESS [COUNT]` | guest memory as 8-byte words or bytes |
| `disasm [N]`, `counters`, `info`, `stack`, `help` | listing from the next instruction; invocation and back-edge counters and polls; state; stack depth |

A stop prints `stopped: <reason>`, the location (`function pc=<word> line=<n> step=<n>`) and the next instruction (`=>`). Reasons: breakpoint N, step, finish, watch, program exited with status N, program trapped, reverse, start of execution.

## Reverse execution

The machine records the results of the host natives (open, read, write, close, with the bytes a read delivered) in a bounded log while it runs. A reverse command restarts the machine (`vm_restart`: same arena, registers, frames and arguments) and runs it again to the earlier step; during the replay natives return the logged results without touching the host, so output is not repeated and input is not consumed twice. Running forward again replays up to the previous frontier and goes live from there. The window is bounded: `--replay-steps N` (default 1,000,000 steps) and a 16 MiB native log; beyond either bound the reverse commands answer that reverse execution is unavailable. A reverse step costs a replay of the run so far.

## Machine support

`vm_step` is the step hook. Every function entry (`SAFEPOINT`) and every loop head (`OSR_ENTRY`) calls `vm_poll`, which counts the poll and, when `cpu.pending` is set, ends the run loop with `RS_PAUSED` (the machine stays resumable). The machine counts, per function, invocations and taken back edges (`vmtool run --counters` prints them on standard error; the monitor's `counters`), the inputs a tiering policy needs.
