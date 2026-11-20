# virt_wasm module: interfaces and conventions

Facade `../wasm.vtra`, parts `errors`, `binary`. Import `$import: $ns::wasm;` (compile with `--root ns=<vetra>/non_std/virt`). Status values are `int64`: 0 success (or a positive count), else the band number 10960 .. 10979. Modules are byte buffers; no instruction is executed. Function list at the top of `binary.vtra`.

`typed` (level 8): `Option`, `Result`, `WasmHost`, `NoHost`, `vwasm_leb_i32`, `vwasm_leb_len`, `vwasm_eval`, `vwasm_gas_fraction`.
