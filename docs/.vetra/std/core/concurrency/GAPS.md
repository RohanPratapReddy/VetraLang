# concurrency: status of std-concurrency-library.md

Rigorous tests still to write: every error code of the band produced by its real operation once the gates exist, edge cases of the models below.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 threads | blocked | OS threads, stub answers ENOSYS |
| 3 futures, cooperative polling | done (`futures`, level 9) | `ConcYield`, async `conc_sum_yielding`, `conc_block_on[F]`, `conc_join_two[A, B]` over the poll protocol, `conc_scope_run_two` with closures; no scheduler or wakers |
| 3 mutexes, 4 condition variables, atomics | blocked | atomics, threads (see sync for the plain models) |
| 5 semaphore, latch, barrier | subset | single threaded counting models |
| 6 executors | subset | single thread closure runner only; thread pool blocked (threads) |
| 7 state machines | blocked | `$stmac` |
| 12.2 ConcError | done | numbers and names |

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters task_message, future_result | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `concurrency_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
