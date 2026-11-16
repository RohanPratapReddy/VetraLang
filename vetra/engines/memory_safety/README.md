# Memory safety engine (borrow state machine, pointer encoding, tier placement)

Source `src/memory_safety.vtra` plus parts in `src/memory_safety/`: VmemEngineError band, the borrow checker state machine per place, pointer encoding with tier, epoch and tag, allocation and W^X checks, the value class by tier permission matrix with the fallback chain, and stubs for the allocator, compaction, ECC and checkpoints. Tier names come from `engine_controls` (`vmem_tier_name`). Interfaces: `src/memory_safety/INTERFACES.md`. Smoke tests: `sh tests/engines/memory_safety/run.sh`.
