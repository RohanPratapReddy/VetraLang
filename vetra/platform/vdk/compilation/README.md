# Compilation engine (data model, driver, step tables)

Source `src/compilation.vtra` plus parts in `src/compilation/`: the CompileError band, the 13 rows of the pass pipeline map, the VIR instruction groups and file kinds, the driver (modes, emit kinds, option record, argument line parser) and stubs for the steps that are not built. The real front end is the bootstrap compiler and the interpreter engine's compiler; the VIR, optimizer and back ends do not exist yet (`GAPS.md`). Interfaces: `src/compilation/INTERFACES.md`. Smoke tests: `sh tests/platform/vdk/compilation/run.sh`.
