# Language features that std code commonly needs and that the ladder does not have yet

Intent only; a level is built when its owner contract exists. "Level" is the planned compiler ladder level (next free number 16; levels 13 to 15 are the std profile levels: floats everywhere, string values, generics from level 1). Status of built levels: 1 (typed memory, aggregates, function pointers, enums), 2 (sum types, `$match`, UFCS: contract only, placeholders), 3 intrinsics, 4 secrets, 5 packages, 6 floats, 7 generics, 8 traits and closures, 9 async functions, 10 state machines, 11 callables and references, 12 packs, 13 std profile for floats, 14 string values, 15 generics at the lowest levels.

| Feature | State | Target level | Note |
| :--- | :--- | :--- | :--- |
| strings as values (length-carrying `str` with concatenation, slices of text, formatting) | built at level 14: `str` (borrowed pointer and length), `s"..."` literal, equality, ordering, slices; concatenation, formatting and UTF-8 helpers are library level | built | layout and ownership decision in `level_fourteen_string_values.md` |
| dynamic dispatch (`dyn Trait`, vtables, trait objects) | not built | 16 | static dispatch only at level 8 |
| closures with capture that escape (returned, stored) | closures are non-escaping at level 8; `$callable` has no environment | 17 | needs heap environments and an ownership rule |
| lambdas and bound methods as `$callable` values | refused at level 11 | 17 | with the previous row |
| generics at the lowest levels (std core written before level 7) | built at level 15 under `--profile std` (the level 7 pass from level 1) | built | std files may use templates from level 1 with the profile; aliases for the old suffixed names are not built |
| traits with associated types and generic bounds across modules | bounds on one module only | 16 | with dispatch |
| async runtime (scheduler, wakers, `$select`) | futures protocol only (level 9) | 18 | library work first, compiler needs `$handle`, `$spawn` keywords |
| floats at all levels | level 6; the profile of level 13 (`--profile std`) opens them from level 1; hexadecimal literals, `$inf`, `$nan` | built | float32 math functions beyond `sqrt` and `fabs` are library code |
| threads, atomics | atomics built (level 3); no thread creation primitive | 16 | `$sys_call` clone is enough for std; scheduler is library |
| FFI and `$extern` | not built | 16 | the call convention of level 1 is the System V one already |
| I/O | `$sys_call` forms only | none | std over system calls |
| typed packs `$var: T *name`, packs in methods and generics | not built | 16 | follows the front end open list |
| `$obj`/`$ins` borrow checking, class descriptors with content | not built | 17 | UNENFORCED in the bootstrap profile |
