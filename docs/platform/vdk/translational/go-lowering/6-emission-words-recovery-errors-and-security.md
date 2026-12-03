# 6. EMISSION, 64-BIT WORDS, RECOVERY, ERRORS AND SECURITY

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). The word format (framing, headers, instruction records, scope delimiters, recovery records, source disagreements) is that of [`../javascript-and-typescript-lowering/11-word-format-64-bit.md`](../javascript-and-typescript-lowering/11-word-format-64-bit.md); this file gives the Go constants.

# 6.1 Module contents

| Part | Content |
| :--- | :--- |
| `META`, `IMPI` | native namespace `0x46525406` |
| `TYPS`, `CNST`, `DATA` | types; string constants, descriptors, itabs, pointer maps |
| `ENTY`, `EXPT`, `FLOW`, `INST` | functions (one per instance), globals, exports, instantiation records (`GENI`) |
| `PGLM`, `FTYP`, `FRIT` | blocks (L1, L2), export signatures, runtime rows |
| DCVBF 68 to 71, `RINS` | recovery |

Features: `POLY`, `EH` (any panic path with a handler), `ASYNC` (boundary and host operations), `ATOMIC`, `VMEM` (stack ranges, pinned lends), `GENI` where `INST` is written, `DCV`. Not used: `inttoptr` (except accepted `unsafe` forms, which lower to `ptrcast`), `tailcall`, `stmac.step`, `FPAY`.

# 6.2 Go word constants

| Item | Word |
| :--- | :--- |
| unit, forward to VBF / to DCVBF | `0x04_001800_bbbbffff` / `0x04_121800_bbbbffff` |
| local / with recovery / exported function | `0x84_381800_000uuuuu` / `0x84_381808_...` / `0x84_3A1800_...` |
| goroutine body (kind 9, async profile) | `0x84_981900_...` |
| struct / interface / foreign block | `0x84_181800_...` / `0x84_481800_...` / `0x84_D818B8_...` |
| pointer type row / function type row / data entity / `CNST` row (proposed section) | `0x84_B81810_8rrrrrrr` / `0x84_381810_8rrrrrrr` / `0x84_B81800_000uuuuu` / `0x84_B818C0_8rrrrrrr` |
| runtime import / translated module import | `0x83_CA1B18_8rrrrrrr` / `0x83_221808_oooooooo` |
| vendored module | `0x82_861821_pppppppp` |
| operation mirror (proposed) | `0x20_hhhhhh_0106oooo`, record ids `0x0106_2000` (`RFBL`) to `_2003` (`RFRC`) |
| recovery row words | `0x81_AFA07B_8…` (`RFBL`), `0x81_AF6080_8…` (`RFMP`), `0x81_AFA09D_8…` (`RFRC`), `0x81_AF60A9_8…` (`RFNM`) |
| error words | `E1-1700..E1-1759` = `0x00_000001_000006A4` to `..._000006DF` |

Headers: `0x02E040`/`0x03E040` register, `0x020040`/`0x030040` memory, `0x02EA40`/`0x03EA40` strict floating point, `0x220840`/`0x230840` `seqcst` atomics, `0x12E040`/`0x13E040` async. Registry words are reused as the word-format file lists; mirror collision check: no `0x20` word with a payload `0x0106xxxx` exists in the registry, the `.vcf` or the spreadsheet.

Target operations in word form, once their typing is closed: `chan.send` `0x20_13E040_010600E4`, `chan.recv` `..._010600E5`, `routine.spawn` `$spawn` `..._00010066`, `frt.poll` `0x20_12E040_010601F4`.

# 6.3 Recovery and source maps

`RFBL` holds each `.go` file; `RFMP` maps operations (every operation that can panic, call or switch has a span); `RFNM` holds Go and mangled names (`pkg/path.Type.Method[args]`). `RFRC`: common `0x02` error shape (defer, panic/recover), `0x05` generic origin, `0x09` capture list, `0x0C` async shape (3 goroutine); existing Go items `0x22` defer order, `0x24` receiver form, `0x25` unsafe region; **proposed** `0x30` range-over-function body, `0x31` struct tags and embedding, `0x32` build constraint line, `0x33` grouped declaration and `iota` form, `0x34` `goto` and `fallthrough` form. Run-time stack traces use `DBGL` lines (or `RFMP` with recovery rights), because Go programs print positions (`runtime.Caller`): positions are then program data and are emitted as constant tables only for functions that can be queried.

# 6.4 What cannot be expressed today

| Need | Missing in | Default |
| :--- | :--- | :--- |
| `chan.*`, `routine.*` typing | VBF (R8-VBF-13) | runtime calls |
| `select` | no VBF operation | runtime call |
| stack maps, movable or growable stacks | VBF, VVM | shadow frames, reserved stacks |
| preemption | only proposed `frt.poll` | poll on back edges |
| `resume`, `invoke` in VVM native lowering (`E9345`) | VVM | interpreter or compiler native path |
| `POLY`, `ASYNC`, `GENI` required features, `INST` | current compiler (accepts SPEC, DCV, ATOMIC, EH, VECTOR) | interim single module, runtime in Vetra |
| Go input and a Go checker | nothing exists | new work |
| unaligned atomics, floating environment, constant time | VBF (R8-VBF-12, 14, 15) | not needed except constant-time library code, which carries no guarantee |
| word runs | no tool | design only |
| targets other than x86-64 Linux | current compiler | VVM |

# 6.5 Errors

`$enum: GoLoweringError @error_band("E1-1700..E1-1759")` (**proposed**):

| Code | Variant | Code | Variant |
| :-: | :--- | :-: | :--- |
| 1700 | `ERR_GOL_PROVIDER_REJECTED` | 1710 | `ERR_GOL_EMBED_PATH` |
| 1701 | `ERR_GOL_CHECKER_DISAGREES` | 1711 | `ERR_GOL_CONSTANT_LIMIT` |
| 1702 | `ERR_GOL_CGO` | 1712 | `ERR_GOL_INSTANTIATION_LIMIT` |
| 1703 | `ERR_GOL_ASSEMBLY` | 1713 | `ERR_GOL_PARALLEL_UNPROVEN` |
| 1704 | `ERR_GOL_LINKNAME` | 1714 | `ERR_GOL_STACK_LIMIT` |
| 1705 | `ERR_GOL_UNSAFE` | 1715 | `ERR_GOL_BOUNDARY_TYPE` |
| 1706 | `ERR_GOL_REFLECT_BY_NAME` | 1716 | `ERR_GOL_CONTROL_FLOW` |
| 1707 | `ERR_GOL_PLUGIN` | 1717 | `ERR_GOL_VERSION` |
| 1708 | `ERR_GOL_OVERLAY_MISSING` | 1718 | `ERR_GOL_UNVENDORED_IMPORT` |
| 1709 | `ERR_GOL_BUILD_CONSTRAINT` | 1719 to 1759 | reserved |

Generic causes stay in `PolyglotError` (provider missing, version, hash, marshaling, unsupported or forbidden lowering, unknown runtime import).

# 6.6 Determinism

Serial scheduling, seeded `select` and map iteration, virtual clock and seeded randomness (`math/rand` without seed, `crypto/rand` only through a capability and recorded), collection at allocation-determined points, no fused floating point, fixed `GOMAXPROCS` 1.

# 6.7 Security

| Threat | Control |
| :--- | :--- |
| code or types chosen from data | PGX-1, 2, 3, 10 as in file 1 |
| memory corruption | checks of file 2; no racing parallel execution without proof |
| supply chain | vendored, `go.sum` verified, `GOTOOLCHAIN=local`, no network, no generators run; the translated standard library and overlays are hash-pinned |
| ambient authority | files, network, processes and environment need capabilities |
| resource use | goroutine count, stack, heap, instantiation, constant and fuel limits |
| secrets | `$secret` values are not marshaled into the collected heap |
