# stack: interfaces

Package `vpi.vtra`; parts `header` (32 byte `StackHdr`, modes, words, capacity policy: minimum 8, `max(cap * 2, top + additional)`) and `ops`. Import `$import: $sc::stack;` (`--root sc=<std/core>`), language level 8 (generics). Names `stack_*`, `STACK_*`, `StackHdr`.

Generic functions take the caller data slice and the header. `stack_grow` moves the elements into a larger slice; it copies the elements. STACK_E_EMPTY (13268) and STACK_E_INVALID_MARK (13269) are local words until the collection band registers them. std/core/data_structures re-export: not done (it would import `$sc::stack` across roots; revisit when roots are unified).
