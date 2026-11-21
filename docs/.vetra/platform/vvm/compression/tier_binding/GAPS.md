# tier_binding: gaps

* No device or VRAM call: the watermark chooser only lists victims; transfers, pinned host memory and non blocking copies are `vdk` and backend work (cs:317 stays `partial`). No gigabyte benchmark and no OS paging: the arena is a caller buffer (cs:023, cs:030 stay `partial`; raw length per catalog frame is still 2^26).
* The quantized zero copy codec of the PDF sorter is lossy and not planned; codec binding covers raw, the stock zstd frame and neural_ac.
* The binding table is the design default (hot raw, warm zstd, cold neural); a tier specific table per deployment is a caller policy, not built. Class thresholds are not self tuning.
* Prefetch only detects strictly sequential access (stride one, either direction); no stride or pattern learning. The host runtime runs the queued jobs.
* The arena holds at most 16 slots of one block length and decodes through the router set only (no seek checkpoints inside a block: `neural_seek` is not combined).
