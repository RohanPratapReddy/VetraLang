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
