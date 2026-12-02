# __vmmu__ decisions

- The unit is one block of memory (header, meta heap, host model); the host model stands for hardware.
- Compaction machine: added FLUSHING to IDLE on epoch cleared, and ILLEGAL to IDLE on recovery, so no state is a dead end.
- Signed orders use the SipHash word form that the pipeline uses; reject is E9924, outside the E83xx band.
- Budget errors use free slots E8359 to E8363.
- Lazy maps populate every frame at first touch.
- Reset order: replicas first, then the checkpoint.
- Budget keys travel in descriptor form of the tiers dunder (top bit of a0 set, tier bits 8 to 10, key bits 0 to 7).
- The old priority/__vmem__ kernel is folded into this package; its types are exported from the __vmmu__ facade.
- Shootdown follows the architecture: request and acknowledge on x86 and RISC-V, one broadcast on AArch64.
- Heat of a mapping lives in a direct mapped side table (a hint, rebuilt empty when the translation table resizes); the clock of the policy is logical.
- The translation caches live in the meta heap and are resized by building a new empty block (a cache holds no truth), the old block returns after a grace period.
- Migration residue: a simulated hot writer (`H_MIG_STORM`) dirties pages after every copy round, so the residue path is deterministic.
- A fault inside the handling of a fault is a double fault: the unit contains itself at level four and reports E8309.
- Pressure for the pipeline is sent as a signed order of the pipeline supervisor (operation 7); the pipeline never imports the unit.
- The checkpoint interval has a floor of 250 ms; faulted slots are retained for 30 minutes to 7 days.
- Clone autoscaling uses EWMA with a of 0.3 in permille, doubling spawn, halving despawn after 500 ms below 250 permille, a heartbeat limit of 50 microseconds.
