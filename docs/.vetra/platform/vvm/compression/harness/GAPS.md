# harness tests: status

| Item | Status | Notes |
| :-- | :-- | :-- |
| vector exchange | built | two fixtures (the engine test known answers); more fixtures come from a trained predictor |
| cross host determinism | built | `cross_host_bundle.sh pack DIR` builds a self contained bundle (encode and decode programs, expected output, standalone `verify.sh`, checksums) that another machine runs without the repository; `verify.sh` also runs under another locale and time zone, a masked CPU feature set (glibc hwcaps) and every CPU core in turn; the gate packs and verifies a bundle here and checks that a tampered expected output fails. `cross_host_determinism.sh` keeps the two prefix form. |
| run on a different physical host | not done | only this machine (an x86-64 virtual machine) was available: the check across cores, locale, time zone and masked CPU features passes (all 7 frames equal, every decode exact); a run on a different CPU model, vendor or operating system needs a second machine |
| perf report | built | `perf_large.sh`: multi megabyte inputs (4 MiB of text like, pseudo random and structured binary data; 256 KiB for the neural coders, 1 MiB for BPE) through zstd, deflate, the block router, neural_ac, neural_blocks, rank_pack with the automatic unit and BPE, printing ratio and MB/s of encode and decode and checking the round trip; the measured table of this host is in `PERF_LARGE.md` |
| default gate | built | `run.sh` of the suite calls the sub-suites and the harness gate |
