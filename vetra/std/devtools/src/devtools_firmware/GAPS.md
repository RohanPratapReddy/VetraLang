# devtools_firmware: status of the document sections

`done`, `subset`, `blocked`. Rigorous pass done (tests/stdlib/devtools rigorous_*): seeded differential tests against an independent oracle (zlib, hashing formula, CSS specificity, source map VLQ, Kahn order, optimal string alignment), edge corpora, mutation_check.sh. Still open: reference tool comparison and the blocked sections. Known subset: tui_wcwidth is a range table and misses most of the wide characters of the Unicode tables (for example everything above U+2FFFF).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 8 DevtoolsFirmwareError | done | codes 10580 .. 10599 |
| 2.2 regions, budget | subset | overlap and budget gates; no linker script text |
| 3.2 clock tree | subset | integer PLL brute force solver |
| 4.1 image formats | subset | ihex checksum, CRC-32; no signing |
| 2.3 ELF, 3.1 SVD, 3.2 dts, 4.2 ota fsm, 5 probes, 6 wcet and hil | blocked | needs parsers over values, USB, OS; stubs |
