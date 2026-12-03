# 6. RUNTIME SUPPORT, LIBRARY, FOREIGN CALLS, EMISSION, WORDS, ERRORS AND SECURITY

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). The word format is [`../javascript-and-typescript-lowering/11-word-format-64-bit.md`](../javascript-and-typescript-lowering/11-word-format-64-bit.md); this file gives the Ruby constants.

# 6.1 Runtime support

Existing names (engine 26.14.4) take `rt_id` 1 to 14 in table order: `int_pow`, `float_round`, `divmod`, `str_index`, `str_append`, `hash_op`, `sort_stable`, `symbol_text`, `block_call`, `inspect`, `puts_write`, `payload_enter`, `handle_retain`, `handle_release`. **Proposed** (namespace `0x4652540E`):

| `rt_id` | Name | Class | Purpose |
| :-: | :--- | :--- | :--- |
| `0x0100` | `frt_rb_send` | COMPUTE | full method lookup and call |
| `0x0101` | `frt_rb_lookup` | COMPUTE | fill a call-site cache |
| `0x0102` | `frt_rb_define` | COMPUTE | method, class, constant registration |
| `0x0103` | `frt_rb_new` | COMPUTE | object and literal construction by kind |
| `0x0104` | `frt_rb_raise` | COMPUTE | exception or control record |
| `0x0105` | `frt_rb_match_exit` | COMPUTE | test a pad's record (class or tag) |
| `0x0106` | `frt_rb_int_slow` | COMPUTE | bignum and mixed numeric operators |
| `0x0107` | `frt_rb_gc_alloc` | COMPUTE | allocation |
| `0x0108` | `frt_rb_gc_frame_push` | COMPUTE | shadow frame |
| `0x0109` | `frt_rb_gc_frame_pop` | COMPUTE | shadow frame |
| `0x010A` | `frt_rb_poll` | SYNC-GATE | safepoint, thread switch, interrupts |
| `0x010B` | `frt_rb_fiber` | ASYNC | fiber operations |
| `0x010C` | `frt_rb_thread` | ASYNC | thread and synchronisation operations |
| `0x010D` | `frt_rb_ractor` | ASYNC | ractor and port operations |
| `0x010E` | `frt_rb_require` | ASYNC | run a linked file body once |
| `0x010F` | `frt_rb_builtin` | COMPUTE | numbered built-in method |

Interim path: until the current compiler writes `FRIT`, the runtime is compiled as Vetra functions into the same module.

# 6.2 Library

| Layer | Provision |
| :--- | :--- |
| core classes (`Kernel`, `Object`, `Module`, `Comparable`, `Enumerable`, numerics, `String`, `Symbol`, `Array`, `Hash`, `Set`, `Range`, `Regexp`, `Proc`, `Method`, `Time`, `Process` subset, `IO`, `File`, `Dir`, `Math`, `Random`, `Marshal` (in-process), `GC`, `Signal` subset) | runtime support in `.vtra` |
| default and bundled gems written in Ruby | translated from the pinned, hash-listed sources like user code |
| C extensions of the standard library (`json` parser, `digest`, `openssl`, `zlib`, `socket`, `strscan`, `date`, ...) | Vetra implementations behind the same method names; missing: `ERR_RBL_LIBRARY` |
| capabilities | files, network, processes, environment, clock, randomness |

There is **no Ruby ledger** under `docs/std/ledger/`; creating `ruby.tsv` and `ruby_libraries.tsv` with the same columns is requirement RBL-014.

# 6.3 Foreign calls

| Direction | Rule |
| :--- | :--- |
| Vetra to Ruby | exported methods with `FTYP` signatures; marshaling classes of engine 26.14.5 |
| Ruby to Vetra | a literal `require` under the reserved prefix `vetra/` binds modules whose methods are stubs that check arguments (`TypeError`) |
| C | no extension API; no `Fiddle` |
| across isolation | copies or counted handles |

# 6.4 VBF content

`META`, `IMPI` (namespace `0x4652540E`), `TYPS`, `CNST`, `DATA` (symbol table, literals), `ENTY`, `EXPT`, `FLOW`, `PGLM`, `FTYP`, `FRIT`, DCVBF 68 to 71. Features `POLY`, `EH`, `ASYNC` (boundary, I/O, ractors), `ATOMIC` (version words), `VMEM` (stacks, buffers), `DCV`. No `FPAY`, `GRPH`, `INST`; no `inttoptr`; no `tailcall` guarantee.

# 6.5 Ruby word constants

| Item | Word |
| :--- | :--- |
| unit, to VBF / DCVBF | `0x04_003800_bbbbffff` / `0x04_123800_bbbbffff` |
| local / with recovery / exported method | `0x84_383800_000uuuuu` / `0x84_383808_...` / `0x84_3A3800_...` |
| fiber or thread body (kind 9, async profile) | `0x84_983900_...` |
| class / module / foreign block | `0x84_283800_...` / `0x84_083800_...` / `0x84_D838B8_...` |
| pointer type row / function type row / data entity / `CNST` row (proposed section) | `0x84_B83810_8rrrrrrr` / `0x84_383810_8rrrrrrr` / `0x84_B83800_000uuuuu` / `0x84_B838C0_8rrrrrrr` |
| runtime import / translated module import | `0x83_CA3B18_8rrrrrrr` / `0x83_223808_oooooooo` |
| vendored gem | `0x82_863821_pppppppp` |
| operation mirror (proposed) | `0x20_hhhhhh_010Eoooo`, record ids `0x010E_2000` (`RFBL`) to `_2003` (`RFRC`) |
| recovery row words | `0x81_AFA07B_8…`, `0x81_AF6080_8…`, `0x81_AFA09D_8…`, `0x81_AF60A9_8…` |
| error words | `E1-1800..E1-1859` = `0x00_000001_00000708` to `..._00000743` |

Collision check (2026-12-03): no `0x20` payload `0x010Exxxx` exists in the registry, the `.vcf` or the spreadsheet; sibling sets use other `0x0100 + lang_id` values. Registry words are reused as the word-format file lists.

# 6.6 Recovery and source maps

`RFBL` holds each file's bytes; `RFMP` maps every operation that can raise, call or switch; `RFNM` holds method, constant and mangled names (`Class#method`, `Class.method`). Line numbers that the program can observe (`__LINE__`, backtraces) are program data in constant tables. `RFRC` uses common items and the existing `0x20` (decorator or macro list), `0x21` (block form, `{}` or `do`), `0x22` (string prefix and quote form, heredoc), `0x23` (documentation comment); **proposed**: `0x30` method definition form (endless, singleton, operator), `0x31` parameter forms and anonymous forwarding, `0x32` call without parentheses, `0x33` modifier conditionals and loops, `0x34` reopening and refinement, `0x35` magic comments.

# 6.7 Errors

`$enum: RubyLoweringError @error_band("E1-1800..E1-1859")` (**proposed**):

| Code | Variant |
| :-: | :--- |
| 1800 | `ERR_RBL_EVAL` |
| 1801 | `ERR_RBL_DYNAMIC_LOAD` |
| 1802 | `ERR_RBL_C_EXTENSION` |
| 1803 | `ERR_RBL_UNSAFE_LOAD` |
| 1804 | `ERR_RBL_SHELL` |
| 1805 | `ERR_RBL_REFLECTIVE_RUNTIME` |
| 1806 | `ERR_RBL_ENCODING` |
| 1807 | `ERR_RBL_REDO` |
| 1808 | `ERR_RBL_READER_DISAGREES` |
| 1809 | `ERR_RBL_PROVIDER_REJECTED` |
| 1810 | `ERR_RBL_VERSION` |
| 1811 | `ERR_RBL_GEM_NOT_VENDORED` |
| 1812 | `ERR_RBL_LIBRARY` |
| 1813 | `ERR_RBL_RACTOR_ISOLATION` (translation-time capture) |
| 1814 | `ERR_RBL_BOUNDARY_TYPE` |
| 1815 | `ERR_RBL_LIMIT` |
| 1816 to 1859 | reserved |

# 6.8 Determinism and security

| Topic | Control |
| :--- | :--- |
| scheduling | deterministic quantum, FIFO queues, recorded I/O completion order |
| clock, `rand`, `object_id`, `hash` | capability or seeded; `object_id` is a counter; `Hash` order is insertion order |
| code from data | no evaluator; PGX-1, 3, 10 |
| dynamic names | guest tables only; host unreachable |
| memory | handle checks, `bounds`, frozen flags |
| resources | heap, depth, regexp steps, symbol count, thread and fiber count, fuel |
| supply chain | vendored hashed gems, no hooks, no network |
| secrets | not marshaled into the collected heap |

# 6.9 What cannot be expressed today

| Need | Missing in | Default |
| :--- | :--- | :--- |
| `POLY`, `FRIT`, `PGLM`; `ASYNC`, `VMEM` required features | current compiler | interim single module |
| Ruby input | current compiler | new reader |
| typed `routine.*`, `chan.*` | VBF (R8-VBF-13) | runtime calls |
| fiber transfer between routines | no VBF operation for symmetric transfer | runtime call |
| stack maps | VBF | shadow frames |
| `resume`, `invoke` in VVM native lowering (`E9345`) | VVM | interpreter or compiler native path; Ruby uses them heavily |
| exception values on the compiler's own `$throw` (integer kind) | current compiler | `resume` with a record pointer |
| DCVBF 68 to 71, word runs | no tool | design only |
