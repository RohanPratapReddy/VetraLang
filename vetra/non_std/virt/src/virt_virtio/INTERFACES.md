# virt_virtio module: interfaces and conventions

Facade `../virt_virtio.vtra`, parts `errors`, `queue`. Import `$import: $ns::virt_virtio;` (compile with `--root ns=<vetra>/non_std/virt/src`). Status values are `int64`: 0 success, else the band number 10940 .. 10959. Rings and descriptor tables are byte buffers in the layout of the specification; guest address translation is the caller's job. Function list at the top of `queue.vtra`.

`typed` (level 8): `Option`, `Result`, `VirtioDevice`, `VioBlk`, `vio_chain_total`, `vio_serve`, `vio_each_pending`.
