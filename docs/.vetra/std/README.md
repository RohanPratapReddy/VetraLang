# std

The standard library. Each domain folder holds `src/`; each module is a facade `<module>.vtra` next to a parts folder `<module>/`.

| Folder | Content |
| :--- | :--- |
| `core/` | the core modules: algorithms, clib, data_structures, encoding, errors, fs, hash, io, mem, memory_ops_casting, memory_resources, strings_format, sync, time, utilities |
| `math/src/` | the math module |

## Module folder

- `<module>.vtra` is the public facade; it imports the parts.
- `<module>/` holds the parts, `INTERFACES.md` (the contract of the module) and `GAPS.md` (the open points against the library document).
- Generated parts have a template `<name>.stamp` and a list `stamp.list`; `tests/tools/stamp.awk` regenerates the part and the gate of the module fails when the committed file differs.
- The tests of a module are in `tests/stdlib/<module>/`, started with `sh tests/stdlib/<module>/run.sh`.
