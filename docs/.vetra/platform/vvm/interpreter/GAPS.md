# Interpreter gaps (VM and runtime features not yet built that std modules would rely on)

- `faddr` and `call.ind` (`CALL_INDIR` is a reserved P1 row): design in `docs/platform/vvm/36`. The front end of the interpreter is the level zero primitive front end, which has no function pointer types; callables need the level one front end or VBF input.
- Execution of VBF float math (70), number theory (13), complex (25), vector and atomic operations (`docs/platform/vbf/27`, `29`): the machine has the integer profile plus a few F64 rows; there is no VBF-to-bytecode path.
- Closures, generics at run time, traits and dynamic dispatch, async and threads, channels (P2 rows reserved, no handlers).
- Host services: only open, read, write, close, mmap and exit through `CALL_NATIVE`; no time, sockets, directory, process, environment, signals, dynamic loading or FFI.
- REPL.
