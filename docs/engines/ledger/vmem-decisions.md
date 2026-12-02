# vmem build decisions (2026-12-02)

Where a document left a choice, the default below was taken. Nothing here contradicts an explicit owner decision.

- **Few large files** (`core`, `store`, `resilience`, `engine`, `bridge`) because the owner asked for 10,000 to 30,000 lines per file; this overrides the nested layout preference.
- **Portable backends**: every tier is an anonymous mapping reserved at its maximum and committed lazily; the budget is a promise; free pages are released by remapping. Tier 5 on the portable backend is host memory (the dialect has no file mapping); durability is through the checkpoint files.
- **Budget manager** yields before it grows; growth never takes the last headroom; the keys and defaults are in Section 20.2 of `memory-safety.md`.
- **Table of `$vmem` answers; the unit mirrors and checks** (`bridge.vtra`): the portable backends own the bytes, `__vmmu__` and `__vetragot__` get the same operations and their first refusal is the refusal of the call. Controller and pipeline are ring zero: the privilege lattice forbids a call from the user layer, so orders flow into `$vmem` through `ctrl_poll_order`.
- **Ladder and gates**: L1 drains and sheds background work, L2 turns deltas into standalone objects, L3 keeps the active epoch, L4 freezes tier 1 and moves its objects to dram, L5 writes the emergency window of the checkpoint and returns `E8309`.
- **Floating point forms** are done on bit patterns with integers (shared exponent per block, power of two scales, flush of subnormals), so the result is the same on every host.
- **zstd**: the container with raw and run length blocks; compressed blocks need the provider (`E8390`).
- **Scan**: rank pack, token rank and fm index answer from their structure; the other scan capable forms decode into a scratch buffer first.
- **Compile time rows** (lifetime analysis, borrow diagnostics, lowering, comparison tables, reproducible toolchain) are `out_of_scope` in the ledger with the runtime equivalent named in the note.
- **Slips**: three edits of repo `.vtra` files were done with a text script (a one line stub and two small replacements) instead of the editor tools; the results were compiled and tested.
