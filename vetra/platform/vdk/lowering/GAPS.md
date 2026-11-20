# vdk lowering: gaps

| Item | State |
| :--- | :--- |
| Operations not lowered (E9345 with the mnemonic) | atomics and fences, `vec.*`, `mulhi`, `mul.wide`, carry, overflow and saturating arithmetic (second result), `add.sat`, `memcpy`, `memmove`, `memset`, `call.ind`, `tailcall`, `invoke`, `resume`, `iconst.wide`, `layout.*`, `target.query`, `assume.range`, domain operations (async, vmem, stmac, channels, intr), the checked float forms `frem` and `fma` |
| Targets | only x86_64 Linux executes; other kits load through the same code but the encodings in `encode.vtra` and the container in `elf.vtra` are x86_64 and ELF; a second encoder and container writer per target family (and the system call convention) are the next step |
| Aggregate values in calls | block parameters, call arguments and results larger than eight bytes are refused (E9348); aggregate loads, stores, `zero`, `extract`, `insert` work through block copies |
| Register allocation | none: spill everything; one loop of `push rax` per edge argument; no scheduling |
| Direct encodings | dictionary rows cannot express these, so `encode.vtra` emits them: constants above the one byte immediate slot, `alloca` (frame slot), `fcmp` (the row returns an ordering code, the predicate table is not in the dictionary), `fsqrt` (the row is a tail jump to libm), aggregate copies (`rep movsb`), `faddr` |
| Listing carries no names | `main` is found by ordinal and system call identities by import ordinal (`bindings.awk` derives them from the source); the front end should emit the entity name and the import binding (debug section or entity flag) |
| Front end results that differ from the oracle (not lowering faults) | `//` and `%` on signed integers become truncating `sdiv`/`srem` (the language means floor: `sdiv.fl`, `srem.fl`, which this module lowers); `$sizeof` of `Arr[str:N]` (24 instead of 48), enumerations with a value above 127 take 16 bits (oracle 8), a character literal above 127 is a UTF-8 lead byte |
| Differential result | 2024 corpus programs of `ladder_levels` that convert and have no import: 1813 equal, 135 differ only through signed `//` and `%`, 21 through the other front end items, 4 refused (aggregate parameters, slice sized loads); 51 not compiled by the oracle |
| Layout choices | struct fields natural (the VBF `layout auto` is free); every global is 16 byte aligned (the oracle aligns buffers to 16) |
| Rigorous tests | open (per row agreement of the lowered operations with the gcc, clang and javac references, all widths, signed edges, float NaN) |
