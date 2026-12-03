# VBF: LOWERING OF BARE METAL BYPASS REGIONS AND THEIR 64-BIT WORDS

- **NOTE**: Status **DESIGN** (add-only; nothing is implemented). Language rules: [`../../conventions/bare-metal-bypass.md`](../../conventions/bare-metal-bypass.md). Compilation: [`../vdk/22-bare-metal-bypass-compilation.md`](../vdk/22-bare-metal-bypass-compilation.md). Recoverable form: [`../dcvbf/27-bare-metal-bypass-recovery.md`](../dcvbf/27-bare-metal-bypass-recovery.md).
- **NOTE (implementation, add-only, 2026-12-03)**: partly implemented in `vetra/vdk/tools/vetrac/compl/common/_bypass.vtra`: recognition with fail-closed near misses (BM-001 to BM-003, BM-070), tags in strings and block comments inert (BM-004 without the lint), pairing and selectors with their words and masks (BM-010 to BM-012, BM-020, BM-021), the gates refuse, report, check and permit with level, manifest and hashes (BM-050 for hosted x86-64, BM-060, BM-061), a report line per region and an audit record for permit builds. Code generation: permit only for `$checks:$bounds` (inline array and slice checks) and `$checks:$overflow` in block regions inside function bodies; every other selector, the line form, bare functions, the shadow gate and every container output are refused. Section BARE and DCVBF recovery of bare modules are not implemented (no such container is produced; a reader refuses feature bit 20). Sync tags are refused (`E1-2449`). The 188 words are registry rows now.
- **NOTE (assignment status)**: every word, bit, section kind and code of this document is **assigned here and pending registry rows**. The registry, the `.vcf` and the spreadsheet were not edited.
- **NOTE (PENDING CONVENTION R22-BARE-01)**: section kind `22`, feature bit `20`, header revision `6` (v2.6), word sub-domain `0x0004` of classifier `0x20`, slot `E1-2400`..`E1-2439`.

## Table of Contents

1. [Principle](#1-principle)
2. [Header and Feature Bit](#2-header-and-feature-bit)
3. [Section BARE (kind 22)](#3-section-bare-kind-22)
4. [Lowering of the Flow Table](#4-lowering-of-the-flow-table)
5. [Verifier Check 20](#5-verifier-check-20)
6. [Loaders and Execution](#6-loaders-and-execution)
7. [64-Bit Word Assignments](#7-64-bit-word-assignments)
8. [Worked Examples](#8-worked-examples)
9. [Requirement Ledger](#9-requirement-ledger)

---

# 1. Principle

The comment is semantic, so its meaning must be in the **core** of the module, not in debug or recovery data: (1) checks that a region removes are simply absent from `FLOW`; (2) the permission to omit them is recorded in a core section, so that stripping cannot hide it; (3) a reader that does not know the feature refuses the module.

# 2. Header and Feature Bit

| Field | Value |
| :--- | :--- |
| `required_features` bit `20` `BARE` (`0x00100000`) | set exactly when section `22` is present |
| minor revision | v2.6 |
| old readers | bits `20..31` are reserved zero and an unknown required bit is refused: **fail closed** without any change to old code |
| `core_hash` | covers `required_features` and the section: adding, removing or widening a region changes the module identity |
| `opt_feat`, flags | unchanged |
| shadow builds | same bit and section; row flag bit 1 set |

# 3. Section BARE (kind 22)

Core, required with bit 20, never `OPTIONAL`, from the reserved core range `21 to 30` of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 5 (kind `21` is claimed by the polyglot `GPUM` design and by a provisional compiler section, so it is avoided).

| Field | Type | Rule |
| :--- | :--- | :--- |
| `version` | `u8` | `1` |
| `max_level` | `u8` | highest row level: `1` hosted, `2` driver, `3` ring0, `4` image, `5` firmware, `6` device |
| `module_kernel_mask` | `u64le` | union of the rows |
| `module_axis_mask` | `u64le` | union of the rows |
| `row_count` | ULEB | `1` to `2^20` |
| rows | | strictly ascending by (`fn_uid`, `first`, `count`) |
| `fn_uid` | ULEB | function entity with a body |
| `first` | ULEB | ordinal of the first instruction of the range in the function body, terminators counted |
| `count` | ULEB | number of instructions, at least `1`; one region that is not contiguous after block ordering gives several rows |
| `form` | `u8` | `1` block, `2` line |
| `flags` | `u8` | bit 0 whole bare function; bit 1 shadow build; bit 2 contains target assembly; bits 3 to 7 zero |
| `level` | `u8` | as `max_level`; never `0`, never `7` |
| `kernel_mask` | ULEB | Section 3.1 |
| `axis_mask` | ULEB | Section 3.2 |
| `target_mask` | ULEB | bit `code - 0x0400` of each `$target` word; `0` means `$build` (portable) |

The section carries **no names, no paths, no comment text** and no manifest hash (the manifest is provenance, kept in the signed audit record, so that recovery and rebuild do not depend on a file path). Nested regions are stored flattened: each maximal instruction range with one effective mask is one row; rows of a function do not overlap.

`$kernels:$all` is `kernel_mask = 0x000000003fffffff` and `axis_mask = 0x003ffc7fff7ff7ff`.

## 3.1 Kernel mask

| Bit | Selector | Word |
| :-: | :--- | :--- |
| 0 | `$kernels:$comp` | `0x20000000_00040210` |
| 1 | `$kernels:$exec` | `0x20000000_00040211` |
| 2 | `$kernels:$tc` | `0x20000000_00040212` |
| 3 | `$kernels:$hw` | `0x20000000_00040213` |
| 4 | `$kernels:$vm` | `0x20000000_00040214` |
| 5 | `$kernels:$dbg` | `0x20000000_00040215` |
| 6 | `$kernels:$vmem` | `0x20000000_00040216` |
| 7 | `$kernels:$autograd` | `0x20000000_00040217` |
| 8 | `$kernels:$nete` | `0x20000000_00040218` |
| 9 | `$kernels:$dbe` | `0x20000000_00040219` |
| 10 | `$kernels:$mk` | `0x20000000_0004021A` |
| 11 | `$kernels:$agce` | `0x20000000_0004021B` |
| 12 | `$kernels:$cachee` | `0x20000000_0004021C` |
| 13 | `$kernels:$dsae` | `0x20000000_0004021D` |
| 14 | `$kernels:$maoe` | `0x20000000_0004021E` |
| 15 | `$kernels:$mesh` | `0x20000000_0004021F` |
| 16 | `$kernels:$pipeline` | `0x20000000_00040220` |
| 17 | `$kernels:$vctrl` | `0x20000000_00040221` |
| 18 | `$kernels:$vetragot` | `0x20000000_00040222` |
| 19 | `$kernels:$vmmu` | `0x20000000_00040223` |
| 20 | `$kernels:$exec_sched` | `0x20000000_00040224` |
| 21 | `$kernels:$exec_steal` | `0x20000000_00040225` |
| 22 | `$kernels:$stackpointer` | `0x20000000_00040226` |
| 23 | `$kernels:$addr_trans_table` | `0x20000000_00040227` |
| 24 | `$kernels:$addr_ref_table` | `0x20000000_00040228` |
| 25 | `$kernels:$vmem_core` | `0x20000000_00040230` |
| 26 | `$kernels:$vmem_store` | `0x20000000_00040231` |
| 27 | `$kernels:$vmem_resilience` | `0x20000000_00040232` |
| 28 | `$kernels:$vmem_engine` | `0x20000000_00040233` |
| 29 | `$kernels:$vmem_bridge` | `0x20000000_00040234` |

Bits `30` to `63` are zero.

## 3.2 Axis mask

An `$axis:$all` value sets all bits of its axis; implications of the kernel selectors (conventions Section 5) are applied before writing.

| Bit | Selector | Word | Implied by `$kernels:$all` |
| :-: | :--- | :--- | :-: |
| 0 | `$checks:$bounds` | `0x20000000_00040301` | yes |
| 1 | `$checks:$div0` | `0x20000000_00040302` | yes |
| 2 | `$checks:$overflow` | `0x20000000_00040303` | yes |
| 3 | `$checks:$shift` | `0x20000000_00040304` | yes |
| 4 | `$checks:$align` | `0x20000000_00040305` | yes |
| 5 | `$checks:$null` | `0x20000000_00040306` | yes |
| 6 | `$checks:$init` | `0x20000000_00040307` | yes |
| 7 | `$checks:$type` | `0x20000000_00040308` | yes |
| 8 | `$checks:$assert` | `0x20000000_00040309` | yes |
| 9 | `$checks:$stack` | `0x20000000_0004030A` | yes |
| 10 | `$checks:$unreachable` | `0x20000000_0004030B` | yes |
| 12 | `$borrow:$move` | `0x20000000_00040321` | yes |
| 13 | `$borrow:$alias` | `0x20000000_00040322` | yes |
| 14 | `$borrow:$lifetime` | `0x20000000_00040323` | yes |
| 15 | `$borrow:$send_sync` | `0x20000000_00040324` | yes |
| 16 | `$addr:$raw` | `0x20000000_00040331` | yes |
| 17 | `$addr:$phys` | `0x20000000_00040332` | yes |
| 18 | `$addr:$identity` | `0x20000000_00040333` | yes |
| 19 | `$addr:$mmu_off` | `0x20000000_00040334` | yes |
| 20 | `$addr:$guard` | `0x20000000_00040335` | yes |
| 21 | `$addr:$wx` | `0x20000000_00040336` | yes |
| 22 | `$addr:$pkey` | `0x20000000_00040337` | yes |
| 24 | `$mem:$dram` | `0x20000000_00040341` | yes |
| 25 | `$mem:$reg` | `0x20000000_00040342` | yes |
| 26 | `$mem:$mmio` | `0x20000000_00040343` | yes |
| 27 | `$mem:$pio` | `0x20000000_00040344` | yes |
| 28 | `$mem:$dma` | `0x20000000_00040345` | yes |
| 29 | `$mem:$rodata` | `0x20000000_00040346` | yes |
| 30 | `$mem:$gpu_global` | `0x20000000_00040347` | yes |
| 31 | `$mem:$gpu_shared` | `0x20000000_00040348` | yes |
| 32 | `$mem:$gpu_local` | `0x20000000_00040349` | yes |
| 33 | `$mem:$gpu_const` | `0x20000000_0004034A` | yes |
| 34 | `$mem:$gpu_param` | `0x20000000_0004034B` | yes |
| 35 | `$mem:$gpu_sreg` | `0x20000000_0004034C` | yes |
| 36 | `$mem:$gds` | `0x20000000_0004034D` | yes |
| 37 | `$mem:$host_pinned` | `0x20000000_0004034E` | yes |
| 38 | `$mem:$tpu_sram` | `0x20000000_0004034F` | yes |
| 40 | `$order:$relaxed` | `0x20000000_00040361` | no |
| 41 | `$order:$fenced` | `0x20000000_00040362` | no |
| 42 | `$intr:$mask` | `0x20000000_00040371` | yes |
| 43 | `$intr:$handler` | `0x20000000_00040372` | yes |
| 44 | `$priv:$sysreg` | `0x20000000_00040379` | yes |
| 45 | `$priv:$inst` | `0x20000000_0004037A` | yes |
| 46 | `$priv:$asm` | `0x20000000_0004037B` | yes |
| 47 | `$sched:$preempt` | `0x20000000_00040381` | yes |
| 48 | `$sched:$hazard` | `0x20000000_00040382` | yes |
| 49 | `$mm:$gc` | `0x20000000_00040389` | yes |
| 50 | `$mm:$drop` | `0x20000000_0004038A` | yes |
| 51 | `$mm:$zeroize` | `0x20000000_0004038B` | yes |
| 52 | `$errors:$unwind` | `0x20000000_00040391` | yes |
| 53 | `$errors:$trap` | `0x20000000_00040392` | yes |
| 54 | `$secret:$expose` | `0x20000000_00040398` | no |

Bits `11`, `23`, `39` and `55` to `63` are zero.

# 4. Lowering of the Flow Table

No new operation is needed. The region changes which existing operations are written.

| Source in a region | VBF |
| :--- | :--- |
| raw load, store under `$program` | `load` `88`, `store` `89` (or their compact forms with the same memory flag byte) with `volatile` (bit 4) set and `nonnull`, `noalias` clear |
| raw load, store under `$relaxed` | the same without `volatile`; no alias facts |
| integer to pointer, pointer to integer | `inttoptr` `83`, `ptrtoint` `82` |
| pointer arithmetic | `gep.elem`, `gep.byte`, `gep.field`, `ptrcast` |
| removed checks | no `bounds` `BD`, no `trap.if` `BE`, wrapping arithmetic forms |
| `$order:$fenced` | the existing sequentially consistent fence operation at entry and exit |
| pointer types | `ptr` type rows; the finer classes of Section 7 (MMIO, GPU spaces and so on) are expressed by the existing tier tag and the target predicate, never by a new type tag |
| boundary pin and unpin | ordinary `$vmem` operations of guarded code, **outside** the range |
| bare function | one row with flag bit 0 covering the whole body; calls to it are ordinary `call` |
| `$asm` | VBF has **no portable assembly operation**: a module whose region contains assembly cannot be written as portable VBF (`E1-2425`). Gap `G-BARE-01`; native output is unaffected |
| physical, port, system register access | only through `$asm`, therefore as above |

# 5. Verifier Check 20

Added to the checks of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md); a failure is `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) with `check=bare`, rule id below (`E1-2422` at build time).

| Rule | Statement |
| :--- | :--- |
| V20.01 | feature bit 20 and section 22 are both present or both absent |
| V20.02 | version, lengths and ULEB forms are canonical; no trailing bytes |
| V20.03 | rows strictly ascending, inside the body, not overlapping |
| V20.04 | reserved mask and flag bits are zero; `kernel_mask` and `axis_mask` are not both zero |
| V20.05 | module masks equal the union; `max_level` equals the maximum |
| V20.06 | an assembly flag requires a non-zero `target_mask` |
| V20.07 | a row whose written operations or flags need a higher level than its `level` is refused; capability bits that the level cannot give grant nothing |
| V20.08 | no branch enters a row range except at its first instruction, unless the row covers the whole body |
| V20.09 | every operation that is outside all rows satisfies the ordinary rules: the section relaxes nothing outside its ranges |
| V20.10 | types, SSA, definedness of values and table indices are checked **inside** ranges too |

The verifier cannot prove that bare code is safe. It proves only that the module says truthfully where its unchecked code is. A producer can also omit checks without saying so only for operations that VBF already allows without checks (`load`, `store`, `inttoptr`); that is why sandbox policies must not rely on the absence of section 22 alone and keep their memory sandbox.

# 6. Loaders and Execution

| Consumer | Behaviour with bit 20 |
| :--- | :--- |
| any reader of version 2.5 or older | refuses (unknown required feature) |
| VVM and VRE loader | refuses by default (`E1-2423`); accepts only with a runtime policy naming the exact `core_hash` (`--allow-bare=<hash>`) and, where signatures are required, a valid one |
| interpreter, baseline and tiering JIT | never execute rows: such a module is runnable only by ahead of time lowering (`Q-15`) |
| reduced trust session (`jit_harden`, untrusted evaluation) | always refuses; no option |
| `--from-vbf` lowering | requires `--bypass=permit`, level and a manifest entry with the module `core_hash` in the `sha256` column |
| linker | the output carries the union of the inputs; linking never drops the section |
| strip and slim tools | cannot strip a core section |
| inspection (`dis`, listing) | prints every row and the decoded selectors |

# 7. 64-Bit Word Assignments

## 7.1 Word form

`[classifier:8 | header:24 | payload:32]`. All new words use the existing classifier `0x20`, new sub-domain `0x0004` ("bare metal bypass"), payload `0x0004cccc`. No word of `0x05..0x1F` or `0x25..0x7F` is used.

| Form | Header (bits 55:32) | Fields | Use |
| :--- | :--- | :--- | :--- |
| canonical | `000000` | identity, as the registry prints rows | registry |
| instance | `320860` | format VBF `00`, execution class `11` UNSAFE, no compression, canonical `1`, continuation `0`, tier field `000`, not secret, order `100` sequentially consistent, mandatory, revision `6`, core, local | word view of a module |
| instance with continuation | `330860` | continuation `1` | all but the last word of a tag |
| DCVBF instance | `720868` | format DCVBF `01`, as above, tier field `10` | the same words inside recovery data |

A tag is written as: the form word (`$bare_open`, `$bare_close` or `$bare_line`), then one word per selector value in source order (a list gives one word per value). The axis is implied by the value word. Identity comparison ignores the header (mask `0xFF000000_FFFFFFFF`).

These words are the **word view** (listings, containers, tools). The bytes of a module are Sections 3 and 4.

## 7.2 Assignment table (188 words)

To make registry rows: `word`, `msb = 0x20`, `sub = 0x0004`, `code`, `sheet = Bare Metal Bypass`, `category`, `name`, `symbol`, `description`; the remaining columns (`arity`, `ret`, `flags`, dtype and lowering columns) stay empty until implemented.

| Word (canonical, header zero) | Sub | Code | Category | Name | Symbol | Description |
| :--- | :-: | :-: | :--- | :--- | :--- | :--- |
| `0x20000000_00040000` | `0x0004` | `0x0000` | Bare Forms & Records | `$bare_tag` | `# <BYPASS::...>` | any bypass tag (class word) |
| `0x20000000_00040001` | `0x0004` | `0x0001` | Bare Forms & Records | `$bare_open` | `# <BYPASS::S>` | block form opening tag |
| `0x20000000_00040002` | `0x0004` | `0x0002` | Bare Forms & Records | `$bare_close` | `# </BYPASS::S>` | block form closing tag |
| `0x20000000_00040003` | `0x0004` | `0x0003` | Bare Forms & Records | `$bare_line` | `# <[BYPASS]::S>` | line form, to the end of the source file |
| `0x20000000_00040004` | `0x0004` | `0x0004` | Bare Forms & Records | `$bare_eof_end` | `(end of file)` | implicit end of a line form region |
| `0x20000000_00040005` | `0x0004` | `0x0005` | Bare Forms & Records | `$bare_region` | `region` | region record of section BARE |
| `0x20000000_00040006` | `0x0004` | `0x0006` | Bare Forms & Records | `$bare_fn` | `bare function` | function declared inside a region |
| `0x20000000_00040007` | `0x0004` | `0x0007` | Bare Forms & Records | `$bare_call_in` | `$unsafe { f(); }` | call from guarded code into a bare function |
| `0x20000000_00040008` | `0x0004` | `0x0008` | Bare Forms & Records | `$bare_enter` | `region entry` | first instruction boundary of a region |
| `0x20000000_00040009` | `0x0004` | `0x0009` | Bare Forms & Records | `$bare_leave` | `region exit` | last instruction boundary of a region |
| `0x20000000_00040010` | `0x0004` | `0x0010` | Bare Gate & Policy | `$bare_gate_refuse` | `--bypass=refuse` | default: any tag is an error |
| `0x20000000_00040011` | `0x0004` | `0x0011` | Bare Gate & Policy | `$bare_gate_report` | `--bypass=report` | list every region, then fail |
| `0x20000000_00040012` | `0x0004` | `0x0012` | Bare Gate & Policy | `$bare_gate_check` | `--bypass=check` | analyse regions, emit nothing |
| `0x20000000_00040013` | `0x0004` | `0x0013` | Bare Gate & Policy | `$bare_gate_permit` | `--bypass=permit` | emit bare code for listed files |
| `0x20000000_00040014` | `0x0004` | `0x0014` | Bare Gate & Policy | `$bare_gate_shadow` | `--bypass=shadow` | test build: guards kept, artifact marked |
| `0x20000000_00040015` | `0x0004` | `0x0015` | Bare Gate & Policy | `$bare_manifest` | `bypass.vcf` | manifest of permitted files |
| `0x20000000_00040016` | `0x0004` | `0x0016` | Bare Gate & Policy | `$bare_manifest_entry` | `manifest row` | one permitted file with its hash and ceilings |
| `0x20000000_00040017` | `0x0004` | `0x0017` | Bare Gate & Policy | `$bare_audit_record` | `audit row` | one reported region of a build |
| `0x20000000_00040018` | `0x0004` | `0x0018` | Bare Gate & Policy | `$bare_load_deny` | `loader default` | loader refuses a module with section BARE |
| `0x20000000_00040019` | `0x0004` | `0x0019` | Bare Gate & Policy | `$bare_load_allow` | `--allow-bare=hash` | loader accepts one module by core hash |
| `0x20000000_00040100` | `0x0004` | `0x0100` | Bare Selector Axes | `$bare_axis_kernels` | `$kernels:` | selector axis kernels |
| `0x20000000_00040101` | `0x0004` | `0x0101` | Bare Selector Axes | `$bare_axis_checks` | `$checks:` | selector axis checks |
| `0x20000000_00040102` | `0x0004` | `0x0102` | Bare Selector Axes | `$bare_axis_borrow` | `$borrow:` | selector axis borrow |
| `0x20000000_00040103` | `0x0004` | `0x0103` | Bare Selector Axes | `$bare_axis_addr` | `$addr:` | selector axis addr |
| `0x20000000_00040104` | `0x0004` | `0x0104` | Bare Selector Axes | `$bare_axis_mem` | `$mem:` | selector axis mem |
| `0x20000000_00040105` | `0x0004` | `0x0105` | Bare Selector Axes | `$bare_axis_order` | `$order:` | selector axis order |
| `0x20000000_00040106` | `0x0004` | `0x0106` | Bare Selector Axes | `$bare_axis_intr` | `$intr:` | selector axis intr |
| `0x20000000_00040107` | `0x0004` | `0x0107` | Bare Selector Axes | `$bare_axis_priv` | `$priv:` | selector axis priv |
| `0x20000000_00040108` | `0x0004` | `0x0108` | Bare Selector Axes | `$bare_axis_sched` | `$sched:` | selector axis sched |
| `0x20000000_00040109` | `0x0004` | `0x0109` | Bare Selector Axes | `$bare_axis_mm` | `$mm:` | selector axis mm |
| `0x20000000_0004010A` | `0x0004` | `0x010A` | Bare Selector Axes | `$bare_axis_errors` | `$errors:` | selector axis errors |
| `0x20000000_0004010B` | `0x0004` | `0x010B` | Bare Selector Axes | `$bare_axis_target` | `$target:` | selector axis target |
| `0x20000000_0004010C` | `0x0004` | `0x010C` | Bare Selector Axes | `$bare_axis_host` | `$host:` | selector axis host |
| `0x20000000_0004010D` | `0x0004` | `0x010D` | Bare Selector Axes | `$bare_axis_secret` | `$secret:` | selector axis secret |
| `0x20000000_00040200` | `0x0004` | `0x0200` | Bare Kernel Selectors | `$bare_k_all` | `$kernels:$all` | every kernel and every protection |
| `0x20000000_00040201` | `0x0004` | `0x0201` | Bare Kernel Selectors | `$bare_k_none` | `$kernels:$none` | no kernel; other axes only |
| `0x20000000_00040210` | `0x0004` | `0x0210` | Bare Kernel Selectors | `$bare_k_comp` | `$kernels:$comp` | kernel selector comp; kernel_mask bit 0 |
| `0x20000000_00040211` | `0x0004` | `0x0211` | Bare Kernel Selectors | `$bare_k_exec` | `$kernels:$exec` | kernel selector exec; kernel_mask bit 1 |
| `0x20000000_00040212` | `0x0004` | `0x0212` | Bare Kernel Selectors | `$bare_k_tc` | `$kernels:$tc` | kernel selector tc; kernel_mask bit 2 |
| `0x20000000_00040213` | `0x0004` | `0x0213` | Bare Kernel Selectors | `$bare_k_hw` | `$kernels:$hw` | kernel selector hw; kernel_mask bit 3 |
| `0x20000000_00040214` | `0x0004` | `0x0214` | Bare Kernel Selectors | `$bare_k_vm` | `$kernels:$vm` | kernel selector vm; kernel_mask bit 4 |
| `0x20000000_00040215` | `0x0004` | `0x0215` | Bare Kernel Selectors | `$bare_k_dbg` | `$kernels:$dbg` | kernel selector dbg; kernel_mask bit 5 |
| `0x20000000_00040216` | `0x0004` | `0x0216` | Bare Kernel Selectors | `$bare_k_vmem` | `$kernels:$vmem` | kernel selector vmem; kernel_mask bit 6 |
| `0x20000000_00040217` | `0x0004` | `0x0217` | Bare Kernel Selectors | `$bare_k_autograd` | `$kernels:$autograd` | kernel selector autograd; kernel_mask bit 7 |
| `0x20000000_00040218` | `0x0004` | `0x0218` | Bare Kernel Selectors | `$bare_k_nete` | `$kernels:$nete` | kernel selector nete; kernel_mask bit 8 |
| `0x20000000_00040219` | `0x0004` | `0x0219` | Bare Kernel Selectors | `$bare_k_dbe` | `$kernels:$dbe` | kernel selector dbe; kernel_mask bit 9 |
| `0x20000000_0004021A` | `0x0004` | `0x021A` | Bare Kernel Selectors | `$bare_k_mk` | `$kernels:$mk` | kernel selector mk; kernel_mask bit 10 |
| `0x20000000_0004021B` | `0x0004` | `0x021B` | Bare Kernel Selectors | `$bare_k_agce` | `$kernels:$agce` | kernel selector agce; kernel_mask bit 11 |
| `0x20000000_0004021C` | `0x0004` | `0x021C` | Bare Kernel Selectors | `$bare_k_cachee` | `$kernels:$cachee` | kernel selector cachee; kernel_mask bit 12 |
| `0x20000000_0004021D` | `0x0004` | `0x021D` | Bare Kernel Selectors | `$bare_k_dsae` | `$kernels:$dsae` | kernel selector dsae; kernel_mask bit 13 |
| `0x20000000_0004021E` | `0x0004` | `0x021E` | Bare Kernel Selectors | `$bare_k_maoe` | `$kernels:$maoe` | kernel selector maoe; kernel_mask bit 14 |
| `0x20000000_0004021F` | `0x0004` | `0x021F` | Bare Kernel Selectors | `$bare_k_mesh` | `$kernels:$mesh` | kernel selector mesh; kernel_mask bit 15 |
| `0x20000000_00040220` | `0x0004` | `0x0220` | Bare Kernel Selectors | `$bare_k_pipeline` | `$kernels:$pipeline` | kernel selector pipeline; kernel_mask bit 16 |
| `0x20000000_00040221` | `0x0004` | `0x0221` | Bare Kernel Selectors | `$bare_k_vctrl` | `$kernels:$vctrl` | kernel selector vctrl; kernel_mask bit 17 |
| `0x20000000_00040222` | `0x0004` | `0x0222` | Bare Kernel Selectors | `$bare_k_vetragot` | `$kernels:$vetragot` | kernel selector vetragot; kernel_mask bit 18 |
| `0x20000000_00040223` | `0x0004` | `0x0223` | Bare Kernel Selectors | `$bare_k_vmmu` | `$kernels:$vmmu` | kernel selector vmmu; kernel_mask bit 19 |
| `0x20000000_00040224` | `0x0004` | `0x0224` | Bare Kernel Selectors | `$bare_k_exec_sched` | `$kernels:$exec_sched` | kernel selector exec_sched; kernel_mask bit 20 |
| `0x20000000_00040225` | `0x0004` | `0x0225` | Bare Kernel Selectors | `$bare_k_exec_steal` | `$kernels:$exec_steal` | kernel selector exec_steal; kernel_mask bit 21 |
| `0x20000000_00040226` | `0x0004` | `0x0226` | Bare Kernel Selectors | `$bare_k_stackpointer` | `$kernels:$stackpointer` | kernel selector stackpointer; kernel_mask bit 22 |
| `0x20000000_00040227` | `0x0004` | `0x0227` | Bare Kernel Selectors | `$bare_k_addr_trans_table` | `$kernels:$addr_trans_table` | kernel selector addr_trans_table; kernel_mask bit 23 |
| `0x20000000_00040228` | `0x0004` | `0x0228` | Bare Kernel Selectors | `$bare_k_addr_ref_table` | `$kernels:$addr_ref_table` | kernel selector addr_ref_table; kernel_mask bit 24 |
| `0x20000000_00040230` | `0x0004` | `0x0230` | Bare Kernel Selectors | `$bare_k_vmem_core` | `$kernels:$vmem_core` | kernel selector vmem_core; kernel_mask bit 25 |
| `0x20000000_00040231` | `0x0004` | `0x0231` | Bare Kernel Selectors | `$bare_k_vmem_store` | `$kernels:$vmem_store` | kernel selector vmem_store; kernel_mask bit 26 |
| `0x20000000_00040232` | `0x0004` | `0x0232` | Bare Kernel Selectors | `$bare_k_vmem_resilience` | `$kernels:$vmem_resilience` | kernel selector vmem_resilience; kernel_mask bit 27 |
| `0x20000000_00040233` | `0x0004` | `0x0233` | Bare Kernel Selectors | `$bare_k_vmem_engine` | `$kernels:$vmem_engine` | kernel selector vmem_engine; kernel_mask bit 28 |
| `0x20000000_00040234` | `0x0004` | `0x0234` | Bare Kernel Selectors | `$bare_k_vmem_bridge` | `$kernels:$vmem_bridge` | kernel selector vmem_bridge; kernel_mask bit 29 |
| `0x20000000_00040300` | `0x0004` | `0x0300` | Bare Checks Values | `$bare_checks_all` | `$checks:$all` | all run time checks |
| `0x20000000_00040301` | `0x0004` | `0x0301` | Bare Checks Values | `$bare_checks_bounds` | `$checks:$bounds` | bounds checks (trap oob); axis_mask bit 0 |
| `0x20000000_00040302` | `0x0004` | `0x0302` | Bare Checks Values | `$bare_checks_div0` | `$checks:$div0` | divide by zero check; axis_mask bit 1 |
| `0x20000000_00040303` | `0x0004` | `0x0303` | Bare Checks Values | `$bare_checks_overflow` | `$checks:$overflow` | checked overflow traps; axis_mask bit 2 |
| `0x20000000_00040304` | `0x0004` | `0x0304` | Bare Checks Values | `$bare_checks_shift` | `$checks:$shift` | shift range trap; axis_mask bit 3 |
| `0x20000000_00040305` | `0x0004` | `0x0305` | Bare Checks Values | `$bare_checks_align` | `$checks:$align` | alignment checks; axis_mask bit 4 |
| `0x20000000_00040306` | `0x0004` | `0x0306` | Bare Checks Values | `$bare_checks_null` | `$checks:$null` | null checks; axis_mask bit 5 |
| `0x20000000_00040307` | `0x0004` | `0x0307` | Bare Checks Values | `$bare_checks_init` | `$checks:$init` | definite initialization; axis_mask bit 6 |
| `0x20000000_00040308` | `0x0004` | `0x0308` | Bare Checks Values | `$bare_checks_type` | `$checks:$type` | tag and checked cast checks; axis_mask bit 7 |
| `0x20000000_00040309` | `0x0004` | `0x0309` | Bare Checks Values | `$bare_checks_assert` | `$checks:$assert` | assertions and contracts; axis_mask bit 8 |
| `0x20000000_0004030A` | `0x0004` | `0x030A` | Bare Checks Values | `$bare_checks_stack` | `$checks:$stack` | stack probes and depth limit; axis_mask bit 9 |
| `0x20000000_0004030B` | `0x0004` | `0x030B` | Bare Checks Values | `$bare_checks_unreachable` | `$checks:$unreachable` | unreachable traps; axis_mask bit 10 |
| `0x20000000_00040320` | `0x0004` | `0x0320` | Bare Borrow Values | `$bare_borrow_all` | `$borrow:$all` | all borrow checking |
| `0x20000000_00040321` | `0x0004` | `0x0321` | Bare Borrow Values | `$bare_borrow_move` | `$borrow:$move` | move rules; axis_mask bit 12 |
| `0x20000000_00040322` | `0x0004` | `0x0322` | Bare Borrow Values | `$bare_borrow_alias` | `$borrow:$alias` | alias rules; axis_mask bit 13 |
| `0x20000000_00040323` | `0x0004` | `0x0323` | Bare Borrow Values | `$bare_borrow_lifetime` | `$borrow:$lifetime` | lifetime rules; axis_mask bit 14 |
| `0x20000000_00040324` | `0x0004` | `0x0324` | Bare Borrow Values | `$bare_borrow_send_sync` | `$borrow:$send_sync` | send_sync rules; axis_mask bit 15 |
| `0x20000000_00040330` | `0x0004` | `0x0330` | Bare Addr Values | `$bare_addr_all` | `$addr:$all` | all addressing protections |
| `0x20000000_00040331` | `0x0004` | `0x0331` | Bare Addr Values | `$bare_addr_raw` | `$addr:$raw` | raw machine addresses; axis_mask bit 16 |
| `0x20000000_00040332` | `0x0004` | `0x0332` | Bare Addr Values | `$bare_addr_phys` | `$addr:$phys` | physical addresses; axis_mask bit 17 |
| `0x20000000_00040333` | `0x0004` | `0x0333` | Bare Addr Values | `$bare_addr_identity` | `$addr:$identity` | identity mapped address space; axis_mask bit 18 |
| `0x20000000_00040334` | `0x0004` | `0x0334` | Bare Addr Values | `$bare_addr_mmu_off` | `$addr:$mmu_off` | execute with translation off; axis_mask bit 19 |
| `0x20000000_00040335` | `0x0004` | `0x0335` | Bare Addr Values | `$bare_addr_guard` | `$addr:$guard` | no guard pages, canaries or red zones; axis_mask bit 20 |
| `0x20000000_00040336` | `0x0004` | `0x0336` | Bare Addr Values | `$bare_addr_wx` | `$addr:$wx` | writable and executable memory; axis_mask bit 21 |
| `0x20000000_00040337` | `0x0004` | `0x0337` | Bare Addr Values | `$bare_addr_pkey` | `$addr:$pkey` | no protection key switching; axis_mask bit 22 |
| `0x20000000_00040340` | `0x0004` | `0x0340` | Bare Mem Values | `$bare_mem_all` | `$mem:$all` | every memory space |
| `0x20000000_00040341` | `0x0004` | `0x0341` | Bare Mem Values | `$bare_mem_dram` | `$mem:$dram` | host or device main memory; axis_mask bit 24 |
| `0x20000000_00040342` | `0x0004` | `0x0342` | Bare Mem Values | `$bare_mem_reg` | `$mem:$reg` | named registers; axis_mask bit 25 |
| `0x20000000_00040343` | `0x0004` | `0x0343` | Bare Mem Values | `$bare_mem_mmio` | `$mem:$mmio` | memory mapped device registers; axis_mask bit 26 |
| `0x20000000_00040344` | `0x0004` | `0x0344` | Bare Mem Values | `$bare_mem_pio` | `$mem:$pio` | x86 port input output; axis_mask bit 27 |
| `0x20000000_00040345` | `0x0004` | `0x0345` | Bare Mem Values | `$bare_mem_dma` | `$mem:$dma` | DMA descriptors and bus addresses; axis_mask bit 28 |
| `0x20000000_00040346` | `0x0004` | `0x0346` | Bare Mem Values | `$bare_mem_rodata` | `$mem:$rodata` | stores into read only data; axis_mask bit 29 |
| `0x20000000_00040347` | `0x0004` | `0x0347` | Bare Mem Values | `$bare_mem_gpu_global` | `$mem:$gpu_global` | GPU global memory; axis_mask bit 30 |
| `0x20000000_00040348` | `0x0004` | `0x0348` | Bare Mem Values | `$bare_mem_gpu_shared` | `$mem:$gpu_shared` | PTX shared, CDNA LDS, Xe SLM; axis_mask bit 31 |
| `0x20000000_00040349` | `0x0004` | `0x0349` | Bare Mem Values | `$bare_mem_gpu_local` | `$mem:$gpu_local` | GPU private or scratch memory; axis_mask bit 32 |
| `0x20000000_0004034A` | `0x0004` | `0x034A` | Bare Mem Values | `$bare_mem_gpu_const` | `$mem:$gpu_const` | GPU constant memory; axis_mask bit 33 |
| `0x20000000_0004034B` | `0x0004` | `0x034B` | Bare Mem Values | `$bare_mem_gpu_param` | `$mem:$gpu_param` | GPU parameter space; axis_mask bit 34 |
| `0x20000000_0004034C` | `0x0004` | `0x034C` | Bare Mem Values | `$bare_mem_gpu_sreg` | `$mem:$gpu_sreg` | GPU special registers; axis_mask bit 35 |
| `0x20000000_0004034D` | `0x0004` | `0x034D` | Bare Mem Values | `$bare_mem_gds` | `$mem:$gds` | AMD global data share; axis_mask bit 36 |
| `0x20000000_0004034E` | `0x0004` | `0x034E` | Bare Mem Values | `$bare_mem_host_pinned` | `$mem:$host_pinned` | pinned host memory seen by a device; axis_mask bit 37 |
| `0x20000000_0004034F` | `0x0004` | `0x034F` | Bare Mem Values | `$bare_mem_tpu_sram` | `$mem:$tpu_sram` | TPU on chip SRAM; axis_mask bit 38 |
| `0x20000000_00040360` | `0x0004` | `0x0360` | Bare Order Values | `$bare_order_program` | `$order:$program` | default: accesses keep program order and count |
| `0x20000000_00040361` | `0x0004` | `0x0361` | Bare Order Values | `$bare_order_relaxed` | `$order:$relaxed` | compiler may optimize accesses as if in C; axis_mask bit 40 |
| `0x20000000_00040362` | `0x0004` | `0x0362` | Bare Order Values | `$bare_order_fenced` | `$order:$fenced` | full hardware fence at region entry and exit; axis_mask bit 41 |
| `0x20000000_00040370` | `0x0004` | `0x0370` | Bare Intr Values | `$bare_intr_all` | `$intr:$all` | all interrupt control |
| `0x20000000_00040371` | `0x0004` | `0x0371` | Bare Intr Values | `$bare_intr_mask` | `$intr:$mask` | real interrupt masking; axis_mask bit 42 |
| `0x20000000_00040372` | `0x0004` | `0x0372` | Bare Intr Values | `$bare_intr_handler` | `$intr:$handler` | raw interrupt and exception entry; axis_mask bit 43 |
| `0x20000000_00040378` | `0x0004` | `0x0378` | Bare Priv Values | `$bare_priv_all` | `$priv:$all` | all privileged machine access |
| `0x20000000_00040379` | `0x0004` | `0x0379` | Bare Priv Values | `$bare_priv_sysreg` | `$priv:$sysreg` | system and model specific registers; axis_mask bit 44 |
| `0x20000000_0004037A` | `0x0004` | `0x037A` | Bare Priv Values | `$bare_priv_inst` | `$priv:$inst` | privileged instructions; axis_mask bit 45 |
| `0x20000000_0004037B` | `0x0004` | `0x037B` | Bare Priv Values | `$bare_priv_asm` | `$priv:$asm` | inline assembly without extra $unsafe; axis_mask bit 46 |
| `0x20000000_00040380` | `0x0004` | `0x0380` | Bare Sched Values | `$bare_sched_all` | `$sched:$all` | all scheduler mediation |
| `0x20000000_00040381` | `0x0004` | `0x0381` | Bare Sched Values | `$bare_sched_preempt` | `$sched:$preempt` | no safepoints or yield points; axis_mask bit 47 |
| `0x20000000_00040382` | `0x0004` | `0x0382` | Bare Sched Values | `$bare_sched_hazard` | `$sched:$hazard` | no pipeline hazard interlock; axis_mask bit 48 |
| `0x20000000_00040388` | `0x0004` | `0x0388` | Bare Mm Values | `$bare_mm_all` | `$mm:$all` | all automatic memory management |
| `0x20000000_00040389` | `0x0004` | `0x0389` | Bare Mm Values | `$bare_mm_gc` | `$mm:$gc` | no collector barriers or roots; axis_mask bit 49 |
| `0x20000000_0004038A` | `0x0004` | `0x038A` | Bare Mm Values | `$bare_mm_drop` | `$mm:$drop` | no automatic drop; axis_mask bit 50 |
| `0x20000000_0004038B` | `0x0004` | `0x038B` | Bare Mm Values | `$bare_mm_zeroize` | `$mm:$zeroize` | no automatic wiping of non secret data; axis_mask bit 51 |
| `0x20000000_00040390` | `0x0004` | `0x0390` | Bare Errors Values | `$bare_errors_all` | `$errors:$all` | all error machinery |
| `0x20000000_00040391` | `0x0004` | `0x0391` | Bare Errors Values | `$bare_errors_unwind` | `$errors:$unwind` | no unwinding tables; axis_mask bit 52 |
| `0x20000000_00040392` | `0x0004` | `0x0392` | Bare Errors Values | `$bare_errors_trap` | `$errors:$trap` | no compiler inserted trap blocks; axis_mask bit 53 |
| `0x20000000_00040398` | `0x0004` | `0x0398` | Bare Secret Values | `$bare_secret_expose` | `$secret:$expose` | secret typed data may enter; never implied by $all; axis_mask bit 54 |
| `0x20000000_00040400` | `0x0004` | `0x0400` | Bare Targets | `$bare_t_build` | `$target:$build` | the target of the build |
| `0x20000000_00040401` | `0x0004` | `0x0401` | Bare Targets | `$bare_t_cpu` | `$target:$cpu` | any CPU target |
| `0x20000000_00040402` | `0x0004` | `0x0402` | Bare Targets | `$bare_t_gpu` | `$target:$gpu` | any GPU target |
| `0x20000000_00040403` | `0x0004` | `0x0403` | Bare Targets | `$bare_t_accel` | `$target:$accel` | any other accelerator |
| `0x20000000_00040411` | `0x0004` | `0x0411` | Bare Targets | `$bare_t_x86_64` | `$target:$x86_64` | x86-64 |
| `0x20000000_00040412` | `0x0004` | `0x0412` | Bare Targets | `$bare_t_aarch64` | `$target:$aarch64` | AArch64 |
| `0x20000000_00040413` | `0x0004` | `0x0413` | Bare Targets | `$bare_t_riscv64` | `$target:$riscv64` | RISC-V 64 |
| `0x20000000_00040414` | `0x0004` | `0x0414` | Bare Targets | `$bare_t_wasm64` | `$target:$wasm64` | Wasm64 |
| `0x20000000_00040415` | `0x0004` | `0x0415` | Bare Targets | `$bare_t_ptx` | `$target:$ptx` | NVIDIA PTX |
| `0x20000000_00040416` | `0x0004` | `0x0416` | Bare Targets | `$bare_t_rocm` | `$target:$rocm` | AMD CDNA and RDNA |
| `0x20000000_00040417` | `0x0004` | `0x0417` | Bare Targets | `$bare_t_xe` | `$target:$xe` | Intel Xe and SPIR-V |
| `0x20000000_00040418` | `0x0004` | `0x0418` | Bare Targets | `$bare_t_metal` | `$target:$metal` | Apple Metal |
| `0x20000000_00040419` | `0x0004` | `0x0419` | Bare Targets | `$bare_t_tpu` | `$target:$tpu` | TPU |
| `0x20000000_0004041A` | `0x0004` | `0x041A` | Bare Targets | `$bare_t_npu` | `$target:$npu` | closed neural engines |
| `0x20000000_00040500` | `0x0004` | `0x0500` | Bare Hosting Levels | `$bare_h_any` | `$host:$any` | level computed from the operations used |
| `0x20000000_00040501` | `0x0004` | `0x0501` | Bare Hosting Levels | `$bare_h_hosted` | `$host:$hosted` | H0 user process under an operating system |
| `0x20000000_00040502` | `0x0004` | `0x0502` | Bare Hosting Levels | `$bare_h_driver` | `$host:$driver` | H1 user process with operating system device grants |
| `0x20000000_00040503` | `0x0004` | `0x0503` | Bare Hosting Levels | `$bare_h_ring0` | `$host:$ring0` | H2 supervisor mode |
| `0x20000000_00040504` | `0x0004` | `0x0504` | Bare Hosting Levels | `$bare_h_image` | `$host:$image` | H3 bare metal image with own page tables |
| `0x20000000_00040505` | `0x0004` | `0x0505` | Bare Hosting Levels | `$bare_h_firmware` | `$host:$firmware` | H4 firmware or machine mode, translation off |
| `0x20000000_00040506` | `0x0004` | `0x0506` | Bare Hosting Levels | `$bare_h_device` | `$host:$device` | D0 kernel loaded through a vendor GPU driver |
| `0x20000000_00040507` | `0x0004` | `0x0507` | Bare Hosting Levels | `$bare_h_device_phys` | `$host:$device_phys` | D1 physical device memory; no Vetra target, always refused |
| `0x20000000_00040600` | `0x0004` | `0x0600` | Bare Types | `$bare_ty_ptr` | `type ptr` | raw machine pointer in the current address space |
| `0x20000000_00040601` | `0x0004` | `0x0601` | Bare Types | `$bare_ty_phys` | `type phys` | physical address |
| `0x20000000_00040602` | `0x0004` | `0x0602` | Bare Types | `$bare_ty_mmio_ptr` | `type mmio_ptr` | device register pointer |
| `0x20000000_00040603` | `0x0004` | `0x0603` | Bare Types | `$bare_ty_port` | `type port` | x86 I/O port number |
| `0x20000000_00040604` | `0x0004` | `0x0604` | Bare Types | `$bare_ty_dma_addr` | `type dma_addr` | bus or IOVA address |
| `0x20000000_00040605` | `0x0004` | `0x0605` | Bare Types | `$bare_ty_gpu_global_ptr` | `type gpu_global_ptr` | GPU global pointer |
| `0x20000000_00040606` | `0x0004` | `0x0606` | Bare Types | `$bare_ty_gpu_shared_ptr` | `type gpu_shared_ptr` | GPU shared, LDS or SLM pointer |
| `0x20000000_00040607` | `0x0004` | `0x0607` | Bare Types | `$bare_ty_gpu_local_ptr` | `type gpu_local_ptr` | GPU private or scratch pointer |
| `0x20000000_00040608` | `0x0004` | `0x0608` | Bare Types | `$bare_ty_gpu_const_ptr` | `type gpu_const_ptr` | GPU constant pointer |
| `0x20000000_00040609` | `0x0004` | `0x0609` | Bare Types | `$bare_ty_gpu_param_ptr` | `type gpu_param_ptr` | GPU parameter pointer |
| `0x20000000_0004060A` | `0x0004` | `0x060A` | Bare Types | `$bare_ty_gpu_sreg` | `type gpu_sreg` | GPU special register value |
| `0x20000000_0004060B` | `0x0004` | `0x060B` | Bare Types | `$bare_ty_gds_ptr` | `type gds_ptr` | AMD GDS pointer |
| `0x20000000_0004060C` | `0x0004` | `0x060C` | Bare Types | `$bare_ty_tpu_sram_ptr` | `type tpu_sram_ptr` | TPU SRAM pointer |
| `0x20000000_0004060D` | `0x0004` | `0x060D` | Bare Types | `$bare_ty_code_ptr` | `type code_ptr` | raw code address |
| `0x20000000_0004060E` | `0x0004` | `0x060E` | Bare Types | `$bare_ty_mask` | `type mask` | 64 bit selector mask |
| `0x20000000_0004060F` | `0x0004` | `0x060F` | Bare Types | `$bare_ty_region_record` | `type region_record` | region row of section BARE |
| `0x20000000_00040610` | `0x0004` | `0x0610` | Bare Types | `$bare_ty_sysreg` | `type sysreg` | system register identifier |
| `0x20000000_00040611` | `0x0004` | `0x0611` | Bare Types | `$bare_ty_manifest_hash` | `type manifest_hash` | 32 byte manifest digest |
| `0x20000000_00040700` | `0x0004` | `0x0700` | Bare Lowering Operations | `$bare_op_load` | `op load` | raw load without checks |
| `0x20000000_00040701` | `0x0004` | `0x0701` | Bare Lowering Operations | `$bare_op_store` | `op store` | raw store without checks |
| `0x20000000_00040702` | `0x0004` | `0x0702` | Bare Lowering Operations | `$bare_op_vload` | `op vload` | raw load that is never elided or moved |
| `0x20000000_00040703` | `0x0004` | `0x0703` | Bare Lowering Operations | `$bare_op_vstore` | `op vstore` | raw store that is never elided or moved |
| `0x20000000_00040704` | `0x0004` | `0x0704` | Bare Lowering Operations | `$bare_op_inttoptr` | `op inttoptr` | integer to raw pointer |
| `0x20000000_00040705` | `0x0004` | `0x0705` | Bare Lowering Operations | `$bare_op_ptrtoint` | `op ptrtoint` | raw pointer to integer |
| `0x20000000_00040706` | `0x0004` | `0x0706` | Bare Lowering Operations | `$bare_op_pin_in` | `op pin_in` | guarded side translation and pin before entry |
| `0x20000000_00040707` | `0x0004` | `0x0707` | Bare Lowering Operations | `$bare_op_unpin_out` | `op unpin_out` | guarded side unpin after exit |
| `0x20000000_00040708` | `0x0004` | `0x0708` | Bare Lowering Operations | `$bare_op_barrier` | `op barrier` | compiler barrier at a region boundary |
| `0x20000000_00040709` | `0x0004` | `0x0709` | Bare Lowering Operations | `$bare_op_fence` | `op fence` | hardware fence |
| `0x20000000_0004070A` | `0x0004` | `0x070A` | Bare Lowering Operations | `$bare_op_cache_ctl` | `op cache_ctl` | cache clean, invalidate or flush |
| `0x20000000_0004070B` | `0x0004` | `0x070B` | Bare Lowering Operations | `$bare_op_tlb_ctl` | `op tlb_ctl` | translation cache invalidation |
| `0x20000000_0004070C` | `0x0004` | `0x070C` | Bare Lowering Operations | `$bare_op_sysreg_read` | `op sysreg_read` | read a system register |
| `0x20000000_0004070D` | `0x0004` | `0x070D` | Bare Lowering Operations | `$bare_op_sysreg_write` | `op sysreg_write` | write a system register |
| `0x20000000_0004070E` | `0x0004` | `0x070E` | Bare Lowering Operations | `$bare_op_port_in` | `op port_in` | port input |
| `0x20000000_0004070F` | `0x0004` | `0x070F` | Bare Lowering Operations | `$bare_op_port_out` | `op port_out` | port output |
| `0x20000000_00040710` | `0x0004` | `0x0710` | Bare Lowering Operations | `$bare_op_intr_off` | `op intr_off` | mask interrupts |
| `0x20000000_00040711` | `0x0004` | `0x0711` | Bare Lowering Operations | `$bare_op_intr_on` | `op intr_on` | unmask interrupts |
| `0x20000000_00040712` | `0x0004` | `0x0712` | Bare Lowering Operations | `$bare_op_asm` | `op asm` | target assembly block |
| `0x20000000_00040713` | `0x0004` | `0x0713` | Bare Lowering Operations | `$bare_op_escape` | `op escape` | raw value leaves a region |

## 7.3 Existing words used beside them

| Word | Name | Use |
| :--- | :--- | :--- |
| `0x20000000_000300EF` | `$unsafe_blk` | boundary call from guarded code |
| `0x20000000_000300D2` | `$prof_bare` | the `$baremetal` profile of levels H3 and H4 |
| `0x20000000_0001005C` | `$fence` | explicit fences |
| `0x20000000_00010059` | `$intr` | interrupt surface |
| `0x20000000_0001004E` | `$hlt` | halt |
| `0x03...` dunder words | kernels | listed with the kernel selectors in the conventions document Section 5; a selector word never replaces or grants the dunder word |
| `0x04` translational words | targets | the low nibble of the `$x86_64`..`$tpu` target codes (`0x0411`..`0x0419`) equals the `0x04` target architecture number |
| `0x02` `$vmem` words | pin, unpin, flush | guarded boundary code |

## 7.4 Error words (26 codes, enum `BareError`)

Classifier `0x00`, namespace `1`. Registry rows are pending.

| Code | Name | 64-bit error word | Raised when |
| :--- | :--- | :--- | :--- |
| `E1-2400` | `ERR_BARE_TAG_MALFORMED` | `0x00000001_00000960` | a comment looks like a bypass tag and does not match the grammar |
| `E1-2401` | `ERR_BARE_TAG_LOOKALIKE` | `0x00000001_00000961` | non-ASCII, confusable or bidirectional characters in or around a tag |
| `E1-2402` | `ERR_BARE_TAG_POSITION` | `0x00000001_00000962` | tag not alone on its line, inside a group, or line form not at module level |
| `E1-2403` | `ERR_BARE_TAG_UNCLOSED` | `0x00000001_00000963` | block form opened and not closed in the same block |
| `E1-2404` | `ERR_BARE_TAG_STRAY_CLOSE` | `0x00000001_00000964` | closing tag with nothing open, or a closing tag for a line form |
| `E1-2405` | `ERR_BARE_TAG_MISMATCH` | `0x00000001_00000965` | closing selector text differs, wrong order, or crossing a brace |
| `E1-2406` | `ERR_BARE_SELECTOR_UNKNOWN` | `0x00000001_00000966` | unknown axis or value |
| `E1-2407` | `ERR_BARE_SELECTOR_CONFLICT` | `0x00000001_00000967` | duplicate, redundant or contradictory selectors |
| `E1-2408` | `ERR_BARE_NEST_LIMIT` | `0x00000001_00000968` | more than 8 nested regions |
| `E1-2409` | `ERR_BARE_REFUSED` | `0x00000001_00000969` | a valid tag while the gate is refuse or report |
| `E1-2410` | `ERR_BARE_NOT_LISTED` | `0x00000001_0000096A` | file not listed in the manifest |
| `E1-2411` | `ERR_BARE_MANIFEST_INVALID` | `0x00000001_0000096B` | manifest malformed, hash mismatch, ceiling exceeded or expired |
| `E1-2412` | `ERR_BARE_LEVEL_EXCEEDED` | `0x00000001_0000096C` | operation or $host selector above the build level |
| `E1-2413` | `ERR_BARE_TARGET_MISMATCH` | `0x00000001_0000096D` | $target selector does not include the build target |
| `E1-2414` | `ERR_BARE_TARGET_UNSUPPORTED` | `0x00000001_0000096E` | target has no bare mode |
| `E1-2415` | `ERR_BARE_UNTRUSTED_ORIGIN` | `0x00000001_0000096F` | tag in a dependency, translated, generated, evaluated or macro produced text |
| `E1-2416` | `ERR_BARE_FORBIDDEN_CONSTRUCT` | `0x00000001_00000970` | construct that needs a bypassed kernel |
| `E1-2417` | `ERR_BARE_CALL_BOUNDARY` | `0x00000001_00000971` | call not allowed across the boundary |
| `E1-2418` | `ERR_BARE_VALUE_ESCAPE` | `0x00000001_00000972` | raw value used as a safe reference or $vmem object |
| `E1-2419` | `ERR_BARE_SECRET` | `0x00000001_00000973` | secret typed value enters without $secret:$expose |
| `E1-2420` | `ERR_BARE_PRIVILEGED_INSTRUCTION` | `0x00000001_00000974` | privileged instruction at a hosted level |
| `E1-2421` | `ERR_BARE_PROFILE` | `0x00000001_00000975` | profile forbids bypass |
| `E1-2422` | `ERR_BARE_VERIFY` | `0x00000001_00000976` | section BARE or feature bit 20 inconsistent |
| `E1-2423` | `ERR_BARE_LOAD_DENIED` | `0x00000001_00000977` | loader policy refuses the module |
| `E1-2424` | `ERR_BARE_RECOVERY_MISMATCH` | `0x00000001_00000978` | recovered tags differ from section BARE |
| `E1-2425` | `ERR_BARE_PORTABLE_ASM` | `0x00000001_00000979` | assembly block cannot be written into portable VBF |

## 7.5 Collision check (2026-12-03)

All words of Sections 7.2 and 7.4 were compared by program against `registry/words.vcf`, `operational-bytecodes.vcf`, a cell by cell extraction of `operational-bytecodes-v14.xlsx`, and every 64-bit word printed in the `.md`, `.tsv` and `.vcf` files under `docs/` (including the translational lowering proposals): 6,230 distinct existing words, **0** identity collisions, **0** existing `0x20` words with payload `0x0004xxxx`, **0** name clashes with registry `$` names, **0** collisions of the error words. In the workbook, `0x0004` is used as a sub-domain only under classifier `0x23`, which is a different identity. The check must be repeated when rows are added.

# 8. Worked Examples

Sources are those of the conventions document Section 13. No producer exists: words and bytes are constructed from the rules above; instruction ordinals are illustrative.

## 8.1 CPU, x86-64 hosted (`sum_raw`)

| # | Word | Name | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `0x20330860_00040001` | `$bare_open` | open tag, continuation follows |
| 1 | `0x20330860_00040200` | `$bare_k_all` | `$kernels:$all` |
| 2 | `0x20330860_00040411` | `$bare_t_x86_64` | `$target:$x86_64` |
| 3 | `0x20320860_00040501` | `$bare_h_hosted` | `$host:$hosted`, last word of the tag |
| 4 | `0x20320860_00040008` | `$bare_enter` | region entry (compiler barrier) |
| 5 | `0x20320860_00040702` | `$bare_op_vload` | `*(base + i)`: lowered as volatile `load.n` |
| 6 | `0x20320860_00040009` | `$bare_leave` | region exit |
| 7 | `0x20330860_00040002` | `$bare_close` | close tag |
| 8 | `0x20330860_00040200` | `$bare_k_all` | same selectors |
| 9 | `0x20330860_00040411` | `$bare_t_x86_64` |  |
| 10 | `0x20320860_00040501` | `$bare_h_hosted` |  |

Section 22 (41 bytes, one row: function 0, instructions 3 to 11, level 1, target x86-64):

```text
01 01 ff ff ff 3f 00 00 00 00 ff f7 7f ff 7f fc 3f 00 01 00 03 09 01 00 01 ff ff ff ff 03 ff ef ff fb ff 8f ff 1f 80 80 08
```

## 8.2 GPU, PTX (`clear_shared`)

The region encloses the whole body, so flag bit 0 is set.

| # | Word | Name | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `0x20330860_00040001` | `$bare_open` | open tag |
| 1 | `0x20330860_00040200` | `$bare_k_all` | `$kernels:$all` |
| 2 | `0x20330860_00040415` | `$bare_t_ptx` | `$target:$ptx` |
| 3 | `0x20320860_00040506` | `$bare_h_device` | `$host:$device` |
| 4 | `0x20320860_00040008` | `$bare_enter` | region entry |
| 5 | `0x20320860_00040606` | `$bare_ty_gpu_shared_ptr` | type of `cells + i` |
| 6 | `0x20320860_00040703` | `$bare_op_vstore` | `*(cells + i) <- 0`: shared space store without guard |
| 7 | `0x20320860_00040009` | `$bare_leave` | region exit |
| 8 | `0x20330860_00040002` | `$bare_close` | close tag |
| 9 | `0x20330860_00040200` | `$bare_k_all` |  |
| 10 | `0x20330860_00040415` | `$bare_t_ptx` |  |
| 11 | `0x20320860_00040506` | `$bare_h_device` |  |

Section 22 (42 bytes):

```text
01 06 ff ff ff 3f 00 00 00 00 ff f7 7f ff 7f fc 3f 00 01 00 00 0c 01 01 06 ff ff ff ff 03 ff ef ff fb ff 8f ff 1f 80 80 80 01
```

## 8.3 AArch64 firmware, line form (`uart_put`)

| # | Word | Name | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `0x20330860_00040003` | `$bare_line` | line form tag |
| 1 | `0x20330860_00040200` | `$bare_k_all` | `$kernels:$all` |
| 2 | `0x20330860_00040412` | `$bare_t_aarch64` | `$target:$aarch64` |
| 3 | `0x20320860_00040505` | `$bare_h_firmware` | `$host:$firmware` |
| 4 | `0x20320860_00040008` | `$bare_enter` | function entry of the bare function |
| 5 | `0x20320860_00040704` | `$bare_op_inttoptr` | `uart_data as *mut uint32` |
| 6 | `0x20320860_00040602` | `$bare_ty_mmio_ptr` | pointer class chosen by the grant of `$mem:$mmio` |
| 7 | `0x20320860_00040703` | `$bare_op_vstore` | `*reg <- c as uint32` |
| 8 | `0x20320860_00040009` | `$bare_leave` | function exit |
| 9 | `0x20320860_00040004` | `$bare_eof_end` | implicit end of the line form at end of file |

Section 22 (41 bytes):

```text
01 05 ff ff ff 3f 00 00 00 00 ff f7 7f ff 7f fc 3f 00 01 00 00 05 02 01 05 ff ff ff ff 03 ff ef ff fb ff 8f ff 1f 80 80 10
```

## 8.4 Narrow region (`dot`)

Opening tag (the closing tag is the same with `$bare_close` as the first word):

| # | Word | Name | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `0x20330860_00040001` | `$bare_open` | open tag |
| 1 | `0x20330860_00040301` | `$bare_checks_bounds` | bounds off |
| 2 | `0x20320860_00040303` | `$bare_checks_overflow` | overflow off, last word |

Section 22 (28 bytes; `kernel_mask` 0, `axis_mask` 5):

```text
01 01 00 00 00 00 00 00 00 00 05 00 00 00 00 00 00 00 01 00 02 0e 01 00 01 00 05 00
```

## 8.5 Error

`# <BYPAS::$kernels:$all>` gives `ERR_BARE_TAG_MALFORMED`, word `0x00000001_00000960`; no module is written.

# 9. Requirement Ledger

All rows: status OPEN.

| Id | Requirement |
| :--- | :--- |
| VB-01 | feature bit 20 and section 22 exactly as Sections 2 and 3 |
| VB-02 | deterministic row order and flattening of nested regions |
| VB-03 | lowering of Section 4; no check removed outside rows |
| VB-04 | verifier rules V20.01 to V20.10 with negative vectors for each |
| VB-05 | loader and execution behaviour of Section 6; old reader refusal vector |
| VB-06 | registry rows generated from the table of 7.2 and error rows from 7.4, with the collision check repeated |
| VB-07 | portable output refuses assembly (`G-BARE-01`) until an operation is designed |
