# stack: status

Rigorous tests still to write: every error word, fixed mode, growth, marks, monotonic pushes with structs, comparison with a reference.

| Item | Status | Notes |
| :--- | :--- | :--- |
| header, modes, capacity policy, push, pop, peek, swap, dup, rot, over, batch, mark, rollback, frames, monotonic inc and dec | done | caller buffers |
| with_tier, push_async, pop_async, close, mpmc elimination array, 128 bit CAS, drain and iterators, from_list, into_list, monotonic_by closure, emplace | blocked | need allocator, async, atomics, closures |
| std/core/data_structures re-export | not done | roots differ |
