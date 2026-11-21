# vvm_vbf_interpreter: interfaces and conventions

Facade `vpi.vtra` (`$import: $vvm::vbf_interpreter::base;`), parts `errors state decode mem numtheory policy tier vector exec native load`. Float math is the separate module `$vvm::vbf_interpreter::float` (parts `fmath register`, level six, roots sm and stdlib): a driver calls `vx_float_register()` after `vx_init()` to fill the closed operation table (`VX_ST_FM_KNOWN`, `VX_ST_FM_RUN`); without it the core refuses float math at decode (`ERR_VBFX_UNSUPPORTED_OP`). The launcher script prefers `VBFX_DRIVER_CORE` (driver without the float module) when it can load the module, else `VBFX_DRIVER`. Level one (`$lang: 1;`) except `fmath.vtra` (level six: it imports `$sm::numerics::float`, so a root that imports the whole package is compiled at level six with the float features and the roots `sm` (std/math) and `stdlib` (std/core); `the facade also exposes `policy` and `errors` as `$pub` children, but any import loads the facade and so needs the level six build). Compile with `--root vvm=<vetra>/platform/vvm --root vbf=<vetra>/platform/vbf --root sc=<vetra>/std/core` (the module imports `$vbf::container pools functions layout reader verifier`). Document: `docs/platform/vvm/37` (modes, tiering), operation semantics `docs/platform/vbf/6, 27, 29`. State is module level (one module per process, not reentrant); the package does no I/O except the system calls a program asks for through its imports and the trap exits.

## Pipeline

1. `vx_init()`; the bytes of a VBF module (the driver turns a listing into bytes with `vbf_text_parse` and `vbf_write`).
2. `vx_load(data, level)`: `vbf_verify` at level 0 (safe) or 1 (canonical) (2: the reader only, for hand written fixtures), then `vx_decode_module`: data blobs, globals and aggregate constants are laid out in the guest arena, every local function is decoded once by `vbf_body_decode` and re-encoded as records (below).
3. `vx_bind_host(ordinal, number, raw)` binds an import function (in entity order) to a Linux system call number (raw: the first argument is the number). The front end does not yet carry the call identity, so the driver reads it from the bindings text (`entry N`, `imp ORDINAL NUMBER RAW`, the format of the lowering tests).
4. `vx_entry_uid(ordinal)` then `vx_run(uid) -> uint64` (the result word of the entry function).

## Parts

| part | contents |
| :-- | :-- |
| `errors` | `ERR_VBFX_*` (band 9460 to 9469), `vx_error_name` |
| `state` | capacities, the verified module (`vx_mod`), the record arrays (`vx_op vx_sub vx_d vx_a vx_b vx_c vx_w vx_m2 vx_k vx_x1 vx_x2`), pools, frames, value stack, guest memory (32 MiB arena: data, globals, constants below an 8 MiB alloca stack), internal operation numbers `VXO_*`, state words `VX_ST_*` |
| `decode` | layout (`vx_layout`, `vx_size`, `vx_foff`: scalars by width, structs in declaration order with natural alignment, the layout the native lowering uses), slots, edges (the parallel copy of block arguments), constants (`cref` folded), globals, the record of every operation (`vx_decode_insn`), the operations the native lowering refuses (`vx_note_op`) |
| `mem` | `vx_ok` (range check: the arena and the regions a host call mapped), `vx_rd` `vx_wr` `vx_copy`, the exits `vx_trap` and `vx_fault` |
| `exec` | the loop `vx_run`, integer, float, conversion, memory, call, host call and atomic semantics, `vx_bind_host` |
| `fmath` | the float math operations over `std/math/numerics_float` and the exact ones (`vx_fmath`, `vx_fmath_known`) |
| `numtheory` | gcd lcm modexp modinv addmod submod mulmod isqrt bitrev clmul clmulh egcd_x egcd_y (`vx_numth`) |
| `vector` | every vector operation B0 to B9 and 100 to 157 over the byte image of a value (`vx_vec`) |
| `policy` | modes, the `auto` policy, `exec_policy.tbl` parsing, resolution order, the XMOD payload (`VxFacts VxPolicy VxResolved VxXmod`) |
| `tier` | counters, candidates, the bounded queue, the lowering probe, cells and events of mode `tiered` |
| `load` | `vx_init`, `vx_load`, `vx_entry_uid` |

## Records, frames, memory

One record per VBF instruction (struct of arrays indexed by pc). A value is a slot (word index into the frame); integers are zero extended to their width after every operation, floats are bit patterns, aggregates and vectors occupy consecutive words as their byte image (little endian). Block parameters are slots; an edge holds `(destination slot, source slot, words)` triples applied as a parallel copy. A call copies the argument words into the callee frame (placed after the caller frame), pushes `(return pc, base, destination, alloca pointer, slots)` on the frame stack (`VX_FRAME_MAX` 100000, trap `bounds` message beyond `--max-frames`), the result is copied to the destination at `ret`. `alloca` is bump allocated below the frame stack and zero filled (the native frame is not zeroed: a program that reads an uninitialised slot is not conforming).

Guest addresses are host addresses of the arena (pointer values differ between modes, as doc 37 section 7 allows). A load or store outside the arena and the mapped regions is the trap; a global of one mebibyte or more and an `mmap` host call are anonymous mappings registered as regions (`VX_REGION_MAX` 16); `munmap` removes the region.

## Traps and faults (identical to the native lowering)

`bounds`, `trap`, `trap.if`, `unreachable`, a failed range check and exceeding the frame limit write `vetra: runtime trap (bounds)` to standard error and exit with status one (the routine of `lw_emit_trap`). Division by zero, the signed minimum divided by minus one, and a float to integer conversion of NaN or out of range (`fptoui`, `fptosi`, doc 6 section 8: trap `overflow`) raise the arithmetic fault signal like the machine instruction (status 136 as seen by a shell). The entry result is the exit status (low eight bits).

## Debugger hooks, step budget, native tier

Built: see `docs/platform/vvm/38`. The loop has one local flag `dbg`; hook kinds instruction, call, return, trap (`vx_hook_set`, `vx_hook_clear`), `vx_step_limit`. `native.vtra`: `vx_native_setup` (dictionary tables and listing into the lowering buffers, the driver reads them; folder from the environment word `VBFX_DICT_DIR`), `vx_native_enable`, `vx_native_install`; driver words `--native-install=off`, `--hook-count`, `--diag` (prints `installed=` and `native_calls=`).
