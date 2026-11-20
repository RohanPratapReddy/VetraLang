# dl_distributed_compiler_deploy: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 process group model, errors | subset | rank and world checks, band constants |
| 1 DDP, FSDP, TP, PP, tf.distribute | subset | chunk, ring, tensor parallel and pipeline arithmetic plus in process float64 collectives (coll.vtra); transports and overlap blocked (sockets, threads) |
| 2 graph capture, compile, XLA, deployment | blocked | tracing and codegen need closures and floats |
| 3 parity map and examples | informative | |
