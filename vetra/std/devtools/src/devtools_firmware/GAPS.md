# devtools_firmware: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, edge corpora, comparison with reference tools, property tests.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 8 DevtoolsFirmwareError | done | codes 10580 .. 10599 |
| 2.2 regions, budget | subset | overlap and budget gates; no linker script text |
| 3.2 clock tree | subset | integer PLL brute force solver |
| 4.1 image formats | subset | ihex checksum, CRC-32; no signing |
| 2.3 ELF, 3.1 SVD, 3.2 dts, 4.2 ota fsm, 5 probes, 6 wcet and hil | blocked | needs parsers over values, USB, OS; stubs |
