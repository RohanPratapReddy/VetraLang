# wasm32 wasi seed kit

WebAssembly text assembly (llvm-mc syntax) assembled to relocatable wasm objects, triple `wasm32-unknown-wasi`, features `atomics` and `bulk-memory`.

## Notes

- Pointers and sizes are i32. `vt_sys_*` results are >= 0 or `-errno`. The OS layer imports WASI preview1 (`fd_write`, `fd_read`, `fd_close`, `fd_seek`, `proc_exit`, `clock_time_get`, `random_get`, `path_open`, `args_get`, `environ_get`).
- Linear memory helpers: `vt_mem_size`, `vt_mem_grow`, `vt_mem_copy`, `vt_mem_fill`, `vt_mem_bump` (heap from `__heap_base`).
- Atomics are native wasm instructions on 8, 16, 32 and 64 bits; the futex is `memory.atomic.wait32` / `notify`. The thread block address lives in a mutable global.
- No stack switching: the `vt_ctx_*` calls trap. JIT code is a new module instantiated by the host (`vt_jit_instantiate`); instruction-cache calls are no-ops.
- `header.s` is the module writer: `vt_wasm_tmpl` is a complete module (types, imports, function, memory, exports, code section header with padded 5-byte sizes) and `vt_wasm_build(out, body, body_len)` patches and appends a function body.

## Verification

Assembled, disassembled, template parsed with the LLVM object tools and (when Node.js is present) validated, instantiated and run: see `tests/platform/vdk/seed_targets/run.sh`. The objects are relocatable: linking them into a module needs a wasm linker that is not available here. See `GAPS.md` in `../..`.
