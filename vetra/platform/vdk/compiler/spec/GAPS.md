# Language features that std code commonly needs and that the ladder does not have yet

Intent only; a level is built when its owner contract exists. "Level" is the planned compiler ladder level (next free number 13). Status of built levels: 1 (typed memory, aggregates, function pointers, enums), 2 (sum types, `$match`, UFCS: contract only, placeholders), 3 intrinsics, 4 secrets, 5 packages, 6 floats, 7 generics, 8 traits and closures, 9 async functions, 10 state machines, 11 callables and references, 12 packs.

| Feature | State | Target level | Note |
| :--- | :--- | :--- | :--- |
| strings as values (length-carrying `str` with concatenation, slices of text, formatting) | `str` exists with equality and `$slice` only | 13 | needs a std-owned layout decision (UTF-8 bytes + length) and an allocation story |
| dynamic dispatch (`dyn Trait`, vtables, trait objects) | not built | 14 | static dispatch only at level 8 |
| closures with capture that escape (returned, stored) | closures are non-escaping at level 8; `$callable` has no environment | 15 | needs heap environments and an ownership rule |
| lambdas and bound methods as `$callable` values | refused at level 11 | 15 | with the previous row |
| generics at the lowest levels (std core written before level 7) | level 7 only | none (order the std files above level 7) | generics are monomorphized text, so they can be used by every std file at level 7 or above |
| traits with associated types and generic bounds across modules | bounds on one module only | 14 | with dispatch |
| async runtime (scheduler, wakers, `$select`) | futures protocol only (level 9) | 16 | library work first, compiler needs `$handle`, `$spawn` keywords |
| floats at all levels | level 6; `float64` default of `$var` at 11 and 12 | built | float32 math functions beyond `sqrt` and `fabs` are library code |
| threads, atomics | atomics built (level 3); no thread creation primitive | 13 | `$sys_call` clone is enough for std; scheduler is library |
| FFI and `$extern` | not built | 14 | the call convention of level 1 is the System V one already |
| I/O | `$sys_call` forms only | none | std over system calls |
| typed packs `$var: T *name`, packs in methods and generics | not built | 13 | follows the front end open list |
| `$obj`/`$ins` borrow checking, class descriptors with content | not built | 15 | UNENFORCED in the bootstrap profile |
