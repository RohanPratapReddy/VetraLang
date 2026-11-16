# virt_virtio: status of the document sections

Rigorous tests still to write: descriptor chain corpus (loops, indirect, out of range), wrapping ring indexes, full status handshake table, feature bit corpus, packed ring, block request layouts.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1.1 device ids, features | subset | VERSION_1 check and intersection only |
| 2 descriptor, split ring | subset | table codec, chain walk, pending count; used ring write, packed ring blocked |
| 3 buffer cycle, status handshake | subset | status transition check |
| 4 net, blk, balloon, console, rng, vsock | subset | block sector range check only; devices blocked |
| 4 PCI transport, vhost-user | blocked | needs MMIO, sockets |
| 7 errors | done | constants 10940 .. 10959 |
| typed part (level 8) | done | `VirtioDevice` trait with `VioBlk`, `vio_chain_total`, `vio_serve` (available ring loop), closure `vio_each_pending`; used ring write, packed ring, other devices not built |
