# neural_blocks: gaps

Built in the gap closure round (tests `cmp_block_modes`, `cmp_lockstep`, `cmp_pipeline`, `cmp_continued`): entry modes 2 (mixed), 3 (adapted), 4 (mixed and adapted) and 5 (continued) inside directory frames, the batched lockstep predictor (`lockstep/`), the three stage software pipeline over the async queue (`pipeline/`), and predictor state continuity across blocks as a directory mode.

* The directory is a container of its own; it is not a codec catalog id and `cmp_encode/cmp_decode` do not dispatch to it.
* `filter_id` and `filter_param` of an entry are stored and returned but not interpreted (mode 4 uses `filter_param` as the adaptation interval, the filter fields of the other modes stay zero; the router applies filters before coding).
* Modes 2, 3, 4 and 5 are coded by the scalar predictor with its own state: they are not seekable (`neural_seek` answers `ERR_CMP_NOT_SCAN_CAPABLE`), and mode 5 blocks decode in sequence (the independent blocks keep their lane parallelism).
* The LoRA adaptation of `neural_adapt` is not a directory mode (it is built as a stream in `neural_adapt/stream/lora_block.vtra`).
* The block router and the solid archive do not use modes 2 to 5: they code blocks with `cmp_nb_block_encode` (mode 0) through the router. Continuity is available at the directory level only.
* The pipeline models the asynchronous prefetch through the request queue of `async_io` (submit, run, complete, poll DONE) and runs the three stages in the order 2, 1, 0 of every tick on one thread; there is no `io_uring` call, thread or double buffer in the VM itself. A host runtime that runs the stages concurrently works on three distinct slots by construction (tested: slot disjointness per tick); that run on real threads and real files is host work and was not made here.
* The lockstep predictor is bit identical to the scalar one (tested over every lane count against the scalar driver); its gain is the weight traffic (each weight read once per step for all lanes), which this VM does not measure as a speed difference of its own: no wall clock gain is claimed.
* Block lengths 16 to 65536 are accepted; the stock codec 56 keeps 8192 to 32768.
