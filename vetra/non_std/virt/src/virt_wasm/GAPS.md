# virt_wasm: status of the document sections

Rigorous tests still to write: LEB128 corpus (overlong, sign, five byte limits), section order table from the core spec, real modules from wabt, gas charge boundary, memory grow boundary, trap code classification.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1.1 feature matrix | blocked | no proposals interpreted |
| 2 structs | subset | gas and memory geometry; value, trap info, WASI records not built |
| 3 SFI state machine | blocked | needs an executor |
| 4 module, memory, gas | subset | header check, section walk, bounds check, grow, gas meter; validation, linking, interpreter, JIT blocked |
| 4.5 WASI | blocked | needs host I/O |
| 7 errors | done | constants 10960 .. 10979, trap test |
