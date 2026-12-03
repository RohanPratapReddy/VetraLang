# VBF: LOWERING OF SYNC REGIONS AND THEIR 64-BIT WORDS

- **NOTE**: Status **DESIGN** (add-only; nothing is implemented). Language rules: [`../../conventions/sync-regions.md`](../../conventions/sync-regions.md). Compilation: [`../vdk/23-sync-region-compilation.md`](../vdk/23-sync-region-compilation.md). Recoverable form: [`../dcvbf/28-sync-region-recovery.md`](../dcvbf/28-sync-region-recovery.md).
- **NOTE (implementation, add-only, 2026-12-03)**: partly implemented in `vetra/vdk/tools/vetrac/compl/common/_sync.vtra` for hosted x86-64 at wait scope `task`: recognition shared with the bypass family, block and line forms (line form and functions declared inside a region are entered at their first statement), pairing, selectors with the nesting rules, gate and ceiling flags, manifest, report lines and the audit record. Generated: completion of `$async` calls at their statement (S-1), `$spawn:$join` with both `$errors` policies on every exit edge, `$spawn:$inline`, `$spawn:$detach`, `$select:$ordered`, `$order:$seqcst` and `$order:$fenced`. Kernel selectors are accepted: a program built by this compiler has no kernel that works in the background, so there is nothing further to wait for. Refused with `E1-2449`: held and stopped wait scopes, `$yield:$forbid`, `$poll:$spin`, budgets, `$depth:$dynamic`, `$chan:$handoff`, `$io:$durable`, `$device:$exit`, `$preempt:$defer`, `$cancel:$defer`, a region around `$yld`, a `$defer` or drop object inside a joining region, a spawn inside a spawned body of a joining region, a region no statement list enters, and every container output (section `SYNC` is not written yet). Differences: the report always says `effect=may_park` (no effect inference), the lints are not emitted, and a dependency file is one outside the directory of the main source file.
- **NOTE (assignment status)**: every word, bit, section kind and code of this document is **assigned here and pending registry rows**. The registry, the `.vcf` and the spreadsheet were not edited.
- **NOTE (PENDING CONVENTION R23-SYNC-01)**: section kind `23`, feature bit `21`, header revision `7` (v2.7), verifier check `21`, word sub-domain `0x0005` of classifier `0x20`, slot `E1-2440`..`E1-2479`.

## Table of Contents

1. [Principle](#1-principle)
2. [Header and Feature Bit](#2-header-and-feature-bit)
3. [Section SYNC (kind 23)](#3-section-sync-kind-23)
4. [Lowering of the Flow Table](#4-lowering-of-the-flow-table)
5. [Verifier Check 21](#5-verifier-check-21)
6. [Loaders and Execution](#6-loaders-and-execution)
7. [64-Bit Word Assignments](#7-64-bit-word-assignments)
8. [Worked Examples](#8-worked-examples)
9. [Requirement Ledger](#9-requirement-ledger)

---

# 1. Principle

The comment is semantic, so its meaning is in the **core** of the module: (1) the completion waits and joins that a region adds are ordinary instructions of `FLOW`; (2) the properties no instruction expresses (wait scope, yield, preemption, budget, kernel selectors) are rows of a core section, so stripping cannot remove them; (3) a reader that does not know the feature refuses the module instead of running it asynchronously.

# 2. Header and Feature Bit

| Field | Value |
| :--- | :--- |
| `required_features` bit `21` `SYNC` (`0x00200000`) | set exactly when section `23` is present |
| bit `3` `ASYNC` | set as usual when `async.*`, `routine.*` or `chan.*` operations are written |
| minor revision | v2.7 |
| old readers | bits `21..31` are reserved zero there; an unknown required bit is refused: fail closed with no change to old code |
| `core_hash` | covers `required_features` and the section: adding, removing or changing a region changes the module identity |
| `optional_features`, flags | unchanged |

Bit `20` and section `22` belong to [`35-bare-metal-bypass-lowering.md`](35-bare-metal-bypass-lowering.md); bit `19` and kind `21` to the GPU addendum of [`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md). A module may carry both bypass and sync sections.

# 3. Section SYNC (kind 23)

Core, required with bit 21, never `OPTIONAL`, from the reserved core range `21 to 30` of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 5.

| Field | Type | Rule |
| :--- | :--- | :--- |
| `version` | `u8` | `1` |
| `max_wait` | `u8` | highest row wait scope: `1` task, `2` worker, `3` process |
| `module_kernel_mask` | `u64le` | union of the rows |
| `module_axis_mask` | `u64le` | union of the rows |
| `row_count` | ULEB | `1` to `2^20` |
| rows | | strictly ascending by (`fn_uid`, `first`) |
| `fn_uid` | ULEB | function entity with a body |
| `first` | ULEB | ordinal of the first instruction of the range, terminators counted |
| `count` | ULEB | at least `1` |
| `region` | ULEB | region ordinal within the function; the segments of one region (split by nested regions or block order) share it |
| `form` | `u8` | `1` block, `2` line |
| `flags` | `u8` | bit 0 whole sync function; bit 1 contains device waits; bits 2 to 7 zero |
| `wait` | `u8` | `1`, `2` or `3`: the **effective** wait scope |
| `level` | `u8` | `0` any, `1` hosted, `2` driver, `3` ring0, `4` image, `5` firmware, `6` device |
| `kernel_mask` | ULEB | Section 3.1; effective set of the segment |
| `axis_mask` | ULEB | Section 3.2; effective non default values |
| `timeout_ns` | ULEB | resolved budget in nanoseconds; `0` none |
| `target_mask` | ULEB | bit `code - 0x0400` of each `$target` word; `0` means `$build` (portable) |

Rows of a function do not overlap. Adjacent segments of **different** regions are never merged, even with equal settings. The section carries no names, paths, comment text or manifest hash. `$kernels:$all` is `kernel_mask = 0x000000003fffffff`; it sets no axis bit.

## 3.1 Kernel mask

Bit positions equal those of the bypass kernel mask, so tools can intersect the two masks directly.

| Bit | Selector | Word |
| :-: | :--- | :--- |
| 0 | `$kernels:$comp` | `0x20000000_00050210` |
| 1 | `$kernels:$exec` | `0x20000000_00050211` |
| 2 | `$kernels:$tc` | `0x20000000_00050212` |
| 3 | `$kernels:$hw` | `0x20000000_00050213` |
| 4 | `$kernels:$vm` | `0x20000000_00050214` |
| 5 | `$kernels:$dbg` | `0x20000000_00050215` |
| 6 | `$kernels:$vmem` | `0x20000000_00050216` |
| 7 | `$kernels:$autograd` | `0x20000000_00050217` |
| 8 | `$kernels:$nete` | `0x20000000_00050218` |
| 9 | `$kernels:$dbe` | `0x20000000_00050219` |
| 10 | `$kernels:$mk` | `0x20000000_0005021A` |
| 11 | `$kernels:$agce` | `0x20000000_0005021B` |
| 12 | `$kernels:$cachee` | `0x20000000_0005021C` |
| 13 | `$kernels:$dsae` | `0x20000000_0005021D` |
| 14 | `$kernels:$maoe` | `0x20000000_0005021E` |
| 15 | `$kernels:$mesh` | `0x20000000_0005021F` |
| 16 | `$kernels:$pipeline` | `0x20000000_00050220` |
| 17 | `$kernels:$vctrl` | `0x20000000_00050221` |
| 18 | `$kernels:$vetragot` | `0x20000000_00050222` |
| 19 | `$kernels:$vmmu` | `0x20000000_00050223` |
| 20 | `$kernels:$exec_sched` | `0x20000000_00050224` |
| 21 | `$kernels:$exec_steal` | `0x20000000_00050225` |
| 22 | `$kernels:$stackpointer` | `0x20000000_00050226` |
| 23 | `$kernels:$addr_trans_table` | `0x20000000_00050227` |
| 24 | `$kernels:$addr_ref_table` | `0x20000000_00050228` |
| 25 | `$kernels:$vmem_core` | `0x20000000_00050230` |
| 26 | `$kernels:$vmem_store` | `0x20000000_00050231` |
| 27 | `$kernels:$vmem_resilience` | `0x20000000_00050232` |
| 28 | `$kernels:$vmem_engine` | `0x20000000_00050233` |
| 29 | `$kernels:$vmem_bridge` | `0x20000000_00050234` |

Bits `30` to `63` are zero.

## 3.2 Axis mask

Default values set no bit. `$wait` and `$timeout` have their own fields.

| Bit | Selector | Word |
| :-: | :--- | :--- |
| 0 | `$yield:$forbid` | `0x20000000_00050309` |
| 1 | `$poll:$spin` | `0x20000000_00050311` |
| 2 | `$depth:$dynamic` | `0x20000000_00050319` |
| 3 | `$spawn:$inline` | `0x20000000_00050321` |
| 4 | `$spawn:$detach` | `0x20000000_00050322` |
| 5 | `$chan:$handoff` | `0x20000000_00050329` |
| 6 | `$select:$ordered` | `0x20000000_00050331` |
| 7 | `$order:$seqcst` | `0x20000000_00050339` |
| 8 | `$order:$fenced` | `0x20000000_0005033A` |
| 9 | `$io:$durable` | `0x20000000_00050341` |
| 10 | `$device:$exit` | `0x20000000_00050349` |
| 11 | `$preempt:$defer` | `0x20000000_00050351` |
| 12 | `$cancel:$defer` | `0x20000000_00050359` |
| 13 | `$errors:$collect_all` | `0x20000000_00050361` |

Bits `14` to `63` are zero.

# 4. Lowering of the Flow Table

No new opcode.

| Source in a region | VBF |
| :--- | :--- |
| statement issuing an asynchronous operation | the existing operation, then `async.await` `DB` of its handle in the same block (the handle stays usable: a settled handle may be awaited by inserted waits and read once by the program; **PENDING CONVENTION (R23-SYNC-02)** for the non consuming wait) |
| callee that provably never suspends | ordinary `call` `C0` |
| `$spawn`, `~>` under `$join` | `async.spawn` `DA` or `routine.spawn` `E6`, registered in a `TaskScope` created at region entry; `scope.join` and `async.await` before every exit edge |
| under `$inline` | spawn followed at once by `async.await` |
| under `$detach` | unchanged |
| `$chan` send, receive | `chan.send` `E4`, `chan.recv` `E5`; `$handoff` adds the receiver acknowledgement wait of the channel runtime |
| `$yield` | `routine.yield` `E7` |
| `vmem.migrate` `E0`, device work | the operation, then the wait on its handle or device event |
| `$order:$seqcst` | the atomic forms with sequentially consistent order, `fence.full` `A9` for written fences |
| `$order:$fenced`, `$io:$durable` | `fence` `A6` with acquire and release order at the boundaries; the durability barrier of the I/O runtime after writes |
| scope entry and exit for held, stopped, spin, preempt, cancel and budget | **not instructions**: the back end emits the runtime entry and leave from the row, at the first instruction of the region and on every edge that leaves its segments |
| `$depth:$dynamic` | mode set and restore emitted by the back end from the row |
| intrinsic runtime entry points | imported like any `$std::runtime` function; no new `rt_id` space is claimed |

# 5. Verifier Check 21

Added to [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md); a failure is `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) with `check=sync`, rule id below (`E1-2463` at build time).

| Rule | Statement |
| :--- | :--- |
| V21.01 | feature bit 21 and section 23 are both present or both absent |
| V21.02 | version, lengths and ULEB forms canonical; no trailing bytes |
| V21.03 | rows ascending, inside the body, not overlapping; `region` ordinals dense from `0` in order of first appearance |
| V21.04 | reserved mask and flag bits are zero; at most one of the two spawn bits is set |
| V21.05 | module masks equal the union; `max_wait` equals the maximum |
| V21.06 | `wait` is in range; `forbid` or `spin` requires `wait >= 2`; `spin`, `preempt defer`, `cancel defer` and `wait >= 2` require `timeout_ns > 0`; `wait = 3` requires `timeout_ns <= 1000000000`; level ring0 requires `wait < 3` and `0 < timeout_ns <= 10000000` |
| V21.07 | a region is entered only at the first instruction of its lowest segment; other segments of the same region are reached only from segments of that region or of regions nested in it |
| V21.08 | under join or inline, every path from a spawn or issued asynchronous operation inside a segment to an edge leaving the region passes its wait or a join covering it |
| V21.09 | no `routine.yield` inside a segment with the forbid bit |
| V21.10 | all ordinary rules hold inside and outside rows; the section relaxes **nothing** |

# 6. Loaders and Execution

| Consumer | Behaviour with bit 21 |
| :--- | :--- |
| reader of version 2.6 or older | refuses (unknown required feature) |
| VVM and VRE loader | accepts up to `max_wait = 1` by default; `--sync-load-max=worker` or `process` raises it (`E1-2464`); nothing is removed from safety, so no per module hash is required |
| reduced trust session (untrusted evaluation, hardened service) | `max_wait = 1` only, no spin bit |
| interpreter, baseline and tiering JIT | implement the rows or refuse the module; never ignore the section |
| `--from-vbf` lowering | same flags and ceiling as a source build |
| linker | output carries the union; rows keep their function uids; linking never drops the section |
| strip and slim tools | cannot strip a core section |
| inspection (`dis`, listing) | prints every row and the decoded settings |

# 7. 64-Bit Word Assignments

## 7.1 Word form

`[classifier:8 | header:24 | payload:32]`. All new words use the existing classifier `0x20`, new sub-domain `0x0005` ("sync regions"), payload `0x0005cccc`. The bypass sub-domain `0x0004` is not touched. No word of `0x05..0x1F` or `0x26..0x7F` is used.

| Form | Header (bits 55:32) | Fields | Use |
| :--- | :--- | :--- | :--- |
| canonical | `000000` | identity, as registry rows are written | registry |
| instance | `120870` | format VBF `00`, execution class `01` ASYNC, no compression, canonical `1`, continuation `0`, tier field `000`, not secret, order `100` sequentially consistent, mandatory, revision `7`, core, local | word view of a module |
| instance with continuation | `130870` | continuation `1` | all but the last word of a tag |
| DCVBF instance | `520878` | format DCVBF `01`, as above, tier field `10` | the same words inside recovery data |

The execution class is `ASYNC`, not `SYNC-GATE`: a region adds waiting to asynchronous operations and adds no engine gate (conventions Section 4). A tag is written as the form word (`$syncr_open`, `$syncr_close`, `$syncr_line`), then one word per selector value in source order. Identity comparison ignores the header (mask `0xFF000000_FFFFFFFF`). These words are the **word view**; the bytes of a module are Sections 3 and 4.

## 7.2 Assignment table (165 fixed words)

To make registry rows: `word`, `msb = 0x20`, `sub = 0x0005`, `code`, `sheet = sync_regions` (as the bypass rows use `bare_metal_bypass`), lowering status `encoded_only`, `not_lowered`, `category`, `name`, `symbol`, `description`; the remaining columns stay empty until implemented.

| Word (canonical, header zero) | Sub | Code | Category | Name | Symbol | Description |
| :--- | :-: | :-: | :--- | :--- | :--- | :--- |
| `0x20000000_00050000` | `0x0005` | `0x0000` | Sync Forms & Records | `$syncr_tag` | `# <SYNC::...>` | any sync tag (class word) |
| `0x20000000_00050001` | `0x0005` | `0x0001` | Sync Forms & Records | `$syncr_open` | `# <SYNC::S>` | block form opening tag |
| `0x20000000_00050002` | `0x0005` | `0x0002` | Sync Forms & Records | `$syncr_close` | `# </SYNC::S>` | block form closing tag |
| `0x20000000_00050003` | `0x0005` | `0x0003` | Sync Forms & Records | `$syncr_line` | `# <[SYNC]::S>` | line form, to the end of the source file |
| `0x20000000_00050004` | `0x0005` | `0x0004` | Sync Forms & Records | `$syncr_eof_end` | `(end of file)` | implicit end of a line form region |
| `0x20000000_00050005` | `0x0005` | `0x0005` | Sync Forms & Records | `$syncr_region` | `region` | region row of section SYNC |
| `0x20000000_00050006` | `0x0005` | `0x0006` | Sync Forms & Records | `$syncr_fn` | `sync function` | function declared inside a region |
| `0x20000000_00050007` | `0x0005` | `0x0007` | Sync Forms & Records | `$syncr_enter` | `region entry` | region entry boundary |
| `0x20000000_00050008` | `0x0005` | `0x0008` | Sync Forms & Records | `$syncr_leave` | `region exit` | region exit boundary, one per exit edge |
| `0x20000000_00050009` | `0x0005` | `0x0009` | Sync Forms & Records | `$syncr_section` | `section 23` | section need word of section SYNC |
| `0x20000000_0005000A` | `0x0005` | `0x000A` | Sync Forms & Records | `$syncr_feature` | `feature bit 21` | required feature bit SYNC |
| `0x20000000_00050010` | `0x0005` | `0x0010` | Sync Gate & Policy | `$syncr_gate_honor` | `--sync=honor` | default: honour tags of the root package |
| `0x20000000_00050011` | `0x0005` | `0x0011` | Sync Gate & Policy | `$syncr_gate_report` | `--sync=report` | list every region, then fail |
| `0x20000000_00050012` | `0x0005` | `0x0012` | Sync Gate & Policy | `$syncr_gate_check` | `--sync=check` | analyse regions, emit nothing |
| `0x20000000_00050013` | `0x0005` | `0x0013` | Sync Gate & Policy | `$syncr_gate_refuse` | `--sync=refuse` | any tag is an error |
| `0x20000000_00050014` | `0x0005` | `0x0014` | Sync Gate & Policy | `$syncr_ceil_task` | `--sync-max-wait=task` | default ceiling of the wait scope |
| `0x20000000_00050015` | `0x0005` | `0x0015` | Sync Gate & Policy | `$syncr_ceil_worker` | `--sync-max-wait=worker` | ceiling admits held workers |
| `0x20000000_00050016` | `0x0005` | `0x0016` | Sync Gate & Policy | `$syncr_ceil_process` | `--sync-max-wait=process` | ceiling admits a stopped process |
| `0x20000000_00050017` | `0x0005` | `0x0017` | Sync Gate & Policy | `$syncr_manifest` | `sync.vcf` | manifest of permitted files |
| `0x20000000_00050018` | `0x0005` | `0x0018` | Sync Gate & Policy | `$syncr_manifest_entry` | `manifest row` | one permitted file with its hash and ceilings |
| `0x20000000_00050019` | `0x0005` | `0x0019` | Sync Gate & Policy | `$syncr_audit_record` | `audit row` | one reported region of a build |
| `0x20000000_0005001A` | `0x0005` | `0x001A` | Sync Gate & Policy | `$syncr_load_ceil` | `--sync-load-max=` | loader ceiling of the wait scope |
| `0x20000000_0005001B` | `0x0005` | `0x001B` | Sync Gate & Policy | `$syncr_not_built` | `reject` | compiler without sync code generation rejects the tag |
| `0x20000000_00050100` | `0x0005` | `0x0100` | Sync Selector Axes | `$syncr_axis_kernels` | `$kernels:` | selector axis kernels |
| `0x20000000_00050101` | `0x0005` | `0x0101` | Sync Selector Axes | `$syncr_axis_wait` | `$wait:` | selector axis wait |
| `0x20000000_00050102` | `0x0005` | `0x0102` | Sync Selector Axes | `$syncr_axis_yield` | `$yield:` | selector axis yield |
| `0x20000000_00050103` | `0x0005` | `0x0103` | Sync Selector Axes | `$syncr_axis_poll` | `$poll:` | selector axis poll |
| `0x20000000_00050104` | `0x0005` | `0x0104` | Sync Selector Axes | `$syncr_axis_depth` | `$depth:` | selector axis depth |
| `0x20000000_00050105` | `0x0005` | `0x0105` | Sync Selector Axes | `$syncr_axis_spawn` | `$spawn:` | selector axis spawn |
| `0x20000000_00050106` | `0x0005` | `0x0106` | Sync Selector Axes | `$syncr_axis_chan` | `$chan:` | selector axis chan |
| `0x20000000_00050107` | `0x0005` | `0x0107` | Sync Selector Axes | `$syncr_axis_select` | `$select:` | selector axis select |
| `0x20000000_00050108` | `0x0005` | `0x0108` | Sync Selector Axes | `$syncr_axis_order` | `$order:` | selector axis order |
| `0x20000000_00050109` | `0x0005` | `0x0109` | Sync Selector Axes | `$syncr_axis_io` | `$io:` | selector axis io |
| `0x20000000_0005010A` | `0x0005` | `0x010A` | Sync Selector Axes | `$syncr_axis_device` | `$device:` | selector axis device |
| `0x20000000_0005010B` | `0x0005` | `0x010B` | Sync Selector Axes | `$syncr_axis_preempt` | `$preempt:` | selector axis preempt |
| `0x20000000_0005010C` | `0x0005` | `0x010C` | Sync Selector Axes | `$syncr_axis_cancel` | `$cancel:` | selector axis cancel |
| `0x20000000_0005010D` | `0x0005` | `0x010D` | Sync Selector Axes | `$syncr_axis_errors` | `$errors:` | selector axis errors |
| `0x20000000_0005010E` | `0x0005` | `0x010E` | Sync Selector Axes | `$syncr_axis_timeout` | `$timeout:` | selector axis timeout |
| `0x20000000_0005010F` | `0x0005` | `0x010F` | Sync Selector Axes | `$syncr_axis_target` | `$target:` | selector axis target |
| `0x20000000_00050110` | `0x0005` | `0x0110` | Sync Selector Axes | `$syncr_axis_host` | `$host:` | selector axis host |
| `0x20000000_00050200` | `0x0005` | `0x0200` | Sync Kernel Selectors | `$syncr_k_all` | `$kernels:$all` | every kernel completes its work inside the region |
| `0x20000000_00050201` | `0x0005` | `0x0201` | Sync Kernel Selectors | `$syncr_k_none` | `$kernels:$none` | no kernel; language level synchrony only |
| `0x20000000_00050210` | `0x0005` | `0x0210` | Sync Kernel Selectors | `$syncr_k_comp` | `$kernels:$comp` | kernel selector comp; kernel_mask bit 0 |
| `0x20000000_00050211` | `0x0005` | `0x0211` | Sync Kernel Selectors | `$syncr_k_exec` | `$kernels:$exec` | kernel selector exec; kernel_mask bit 1 |
| `0x20000000_00050212` | `0x0005` | `0x0212` | Sync Kernel Selectors | `$syncr_k_tc` | `$kernels:$tc` | kernel selector tc; kernel_mask bit 2 |
| `0x20000000_00050213` | `0x0005` | `0x0213` | Sync Kernel Selectors | `$syncr_k_hw` | `$kernels:$hw` | kernel selector hw; kernel_mask bit 3 |
| `0x20000000_00050214` | `0x0005` | `0x0214` | Sync Kernel Selectors | `$syncr_k_vm` | `$kernels:$vm` | kernel selector vm; kernel_mask bit 4 |
| `0x20000000_00050215` | `0x0005` | `0x0215` | Sync Kernel Selectors | `$syncr_k_dbg` | `$kernels:$dbg` | kernel selector dbg; kernel_mask bit 5 |
| `0x20000000_00050216` | `0x0005` | `0x0216` | Sync Kernel Selectors | `$syncr_k_vmem` | `$kernels:$vmem` | kernel selector vmem; kernel_mask bit 6 |
| `0x20000000_00050217` | `0x0005` | `0x0217` | Sync Kernel Selectors | `$syncr_k_autograd` | `$kernels:$autograd` | kernel selector autograd; kernel_mask bit 7 |
| `0x20000000_00050218` | `0x0005` | `0x0218` | Sync Kernel Selectors | `$syncr_k_nete` | `$kernels:$nete` | kernel selector nete; kernel_mask bit 8 |
| `0x20000000_00050219` | `0x0005` | `0x0219` | Sync Kernel Selectors | `$syncr_k_dbe` | `$kernels:$dbe` | kernel selector dbe; kernel_mask bit 9 |
| `0x20000000_0005021A` | `0x0005` | `0x021A` | Sync Kernel Selectors | `$syncr_k_mk` | `$kernels:$mk` | kernel selector mk; kernel_mask bit 10 |
| `0x20000000_0005021B` | `0x0005` | `0x021B` | Sync Kernel Selectors | `$syncr_k_agce` | `$kernels:$agce` | kernel selector agce; kernel_mask bit 11 |
| `0x20000000_0005021C` | `0x0005` | `0x021C` | Sync Kernel Selectors | `$syncr_k_cachee` | `$kernels:$cachee` | kernel selector cachee; kernel_mask bit 12 |
| `0x20000000_0005021D` | `0x0005` | `0x021D` | Sync Kernel Selectors | `$syncr_k_dsae` | `$kernels:$dsae` | kernel selector dsae; kernel_mask bit 13 |
| `0x20000000_0005021E` | `0x0005` | `0x021E` | Sync Kernel Selectors | `$syncr_k_maoe` | `$kernels:$maoe` | kernel selector maoe; kernel_mask bit 14 |
| `0x20000000_0005021F` | `0x0005` | `0x021F` | Sync Kernel Selectors | `$syncr_k_mesh` | `$kernels:$mesh` | kernel selector mesh; kernel_mask bit 15 |
| `0x20000000_00050220` | `0x0005` | `0x0220` | Sync Kernel Selectors | `$syncr_k_pipeline` | `$kernels:$pipeline` | kernel selector pipeline; kernel_mask bit 16 |
| `0x20000000_00050221` | `0x0005` | `0x0221` | Sync Kernel Selectors | `$syncr_k_vctrl` | `$kernels:$vctrl` | kernel selector vctrl; kernel_mask bit 17 |
| `0x20000000_00050222` | `0x0005` | `0x0222` | Sync Kernel Selectors | `$syncr_k_vetragot` | `$kernels:$vetragot` | kernel selector vetragot; kernel_mask bit 18 |
| `0x20000000_00050223` | `0x0005` | `0x0223` | Sync Kernel Selectors | `$syncr_k_vmmu` | `$kernels:$vmmu` | kernel selector vmmu; kernel_mask bit 19 |
| `0x20000000_00050224` | `0x0005` | `0x0224` | Sync Kernel Selectors | `$syncr_k_exec_sched` | `$kernels:$exec_sched` | kernel selector exec_sched; kernel_mask bit 20 |
| `0x20000000_00050225` | `0x0005` | `0x0225` | Sync Kernel Selectors | `$syncr_k_exec_steal` | `$kernels:$exec_steal` | kernel selector exec_steal; kernel_mask bit 21 |
| `0x20000000_00050226` | `0x0005` | `0x0226` | Sync Kernel Selectors | `$syncr_k_stackpointer` | `$kernels:$stackpointer` | kernel selector stackpointer; kernel_mask bit 22 |
| `0x20000000_00050227` | `0x0005` | `0x0227` | Sync Kernel Selectors | `$syncr_k_addr_trans_table` | `$kernels:$addr_trans_table` | kernel selector addr_trans_table; kernel_mask bit 23 |
| `0x20000000_00050228` | `0x0005` | `0x0228` | Sync Kernel Selectors | `$syncr_k_addr_ref_table` | `$kernels:$addr_ref_table` | kernel selector addr_ref_table; kernel_mask bit 24 |
| `0x20000000_00050230` | `0x0005` | `0x0230` | Sync Kernel Selectors | `$syncr_k_vmem_core` | `$kernels:$vmem_core` | kernel selector vmem_core; kernel_mask bit 25 |
| `0x20000000_00050231` | `0x0005` | `0x0231` | Sync Kernel Selectors | `$syncr_k_vmem_store` | `$kernels:$vmem_store` | kernel selector vmem_store; kernel_mask bit 26 |
| `0x20000000_00050232` | `0x0005` | `0x0232` | Sync Kernel Selectors | `$syncr_k_vmem_resilience` | `$kernels:$vmem_resilience` | kernel selector vmem_resilience; kernel_mask bit 27 |
| `0x20000000_00050233` | `0x0005` | `0x0233` | Sync Kernel Selectors | `$syncr_k_vmem_engine` | `$kernels:$vmem_engine` | kernel selector vmem_engine; kernel_mask bit 28 |
| `0x20000000_00050234` | `0x0005` | `0x0234` | Sync Kernel Selectors | `$syncr_k_vmem_bridge` | `$kernels:$vmem_bridge` | kernel selector vmem_bridge; kernel_mask bit 29 |
| `0x20000000_00050300` | `0x0005` | `0x0300` | Sync Wait Values | `$syncr_wait_task` | `$wait:$task` | the calling routine parks; its worker runs other routines; default |
| `0x20000000_00050301` | `0x0005` | `0x0301` | Sync Wait Values | `$syncr_wait_worker` | `$wait:$worker` | the routine keeps its worker; the carrier thread waits; wait field 2 |
| `0x20000000_00050302` | `0x0005` | `0x0302` | Sync Wait Values | `$syncr_wait_process` | `$wait:$process` | every unrelated routine of the process is quiesced; wait field 3 |
| `0x20000000_00050308` | `0x0005` | `0x0308` | Sync Yield Values | `$syncr_yield_allow` | `$yield:$allow` | cooperative yields allowed; default |
| `0x20000000_00050309` | `0x0005` | `0x0309` | Sync Yield Values | `$syncr_yield_forbid` | `$yield:$forbid` | no yield; no unrelated routine runs on the worker; axis_mask bit 0 |
| `0x20000000_00050310` | `0x0005` | `0x0310` | Sync Poll Values | `$syncr_poll_park` | `$poll:$park` | a held worker sleeps in the operating system; default |
| `0x20000000_00050311` | `0x0005` | `0x0311` | Sync Poll Values | `$syncr_poll_spin` | `$poll:$spin` | a held worker spins; axis_mask bit 1 |
| `0x20000000_00050318` | `0x0005` | `0x0318` | Sync Depth Values | `$syncr_depth_lexical` | `$depth:$lexical` | completion rules cover the statements of the region; default |
| `0x20000000_00050319` | `0x0005` | `0x0319` | Sync Depth Values | `$syncr_depth_dynamic` | `$depth:$dynamic` | completion rules also cover callees on the same routine; axis_mask bit 2 |
| `0x20000000_00050320` | `0x0005` | `0x0320` | Sync Spawn Values | `$syncr_spawn_join` | `$spawn:$join` | spawned routines run concurrently and are joined at region exit; default |
| `0x20000000_00050321` | `0x0005` | `0x0321` | Sync Spawn Values | `$syncr_spawn_inline` | `$spawn:$inline` | a spawned routine runs to completion at the spawn point; axis_mask bit 3 |
| `0x20000000_00050322` | `0x0005` | `0x0322` | Sync Spawn Values | `$syncr_spawn_detach` | `$spawn:$detach` | spawned routines may outlive the region; axis_mask bit 4 |
| `0x20000000_00050328` | `0x0005` | `0x0328` | Sync Chan Values | `$syncr_chan_wait` | `$chan:$wait` | ordinary channel semantics under the wait scope; default |
| `0x20000000_00050329` | `0x0005` | `0x0329` | Sync Chan Values | `$syncr_chan_handoff` | `$chan:$handoff` | a send completes only when a receiver has taken the value; axis_mask bit 5 |
| `0x20000000_00050330` | `0x0005` | `0x0330` | Sync Select Values | `$syncr_select_fair` | `$select:$fair` | random choice among ready arms; default |
| `0x20000000_00050331` | `0x0005` | `0x0331` | Sync Select Values | `$syncr_select_ordered` | `$select:$ordered` | first ready arm in source order; axis_mask bit 6 |
| `0x20000000_00050338` | `0x0005` | `0x0338` | Sync Order Values | `$syncr_order_program` | `$order:$program` | completion edges order the region in program order; default |
| `0x20000000_00050339` | `0x0005` | `0x0339` | Sync Order Values | `$syncr_order_seqcst` | `$order:$seqcst` | atomics and fences written in the region are sequentially consistent; axis_mask bit 7 |
| `0x20000000_0005033A` | `0x0005` | `0x033A` | Sync Order Values | `$syncr_order_fenced` | `$order:$fenced` | system fence at region entry and exit; axis_mask bit 8 |
| `0x20000000_00050340` | `0x0005` | `0x0340` | Sync Io Values | `$syncr_io_complete` | `$io:$complete` | input and output completed before the next statement; default |
| `0x20000000_00050341` | `0x0005` | `0x0341` | Sync Io Values | `$syncr_io_durable` | `$io:$durable` | writes are durable before the next statement; axis_mask bit 9 |
| `0x20000000_00050348` | `0x0005` | `0x0348` | Sync Device Values | `$syncr_device_each` | `$device:$each` | every device command completes before the next statement; default |
| `0x20000000_00050349` | `0x0005` | `0x0349` | Sync Device Values | `$syncr_device_exit` | `$device:$exit` | device commands complete at region exit or first host read; axis_mask bit 10 |
| `0x20000000_00050350` | `0x0005` | `0x0350` | Sync Preempt Values | `$syncr_preempt_allow` | `$preempt:$allow` | timer preemption stays; default |
| `0x20000000_00050351` | `0x0005` | `0x0351` | Sync Preempt Values | `$syncr_preempt_defer` | `$preempt:$defer` | no timer preemption of the routine inside the region; axis_mask bit 11 |
| `0x20000000_00050358` | `0x0005` | `0x0358` | Sync Cancel Values | `$syncr_cancel_deliver` | `$cancel:$deliver` | cancellation observed at waits; default |
| `0x20000000_00050359` | `0x0005` | `0x0359` | Sync Cancel Values | `$syncr_cancel_defer` | `$cancel:$defer` | cancellation delivered at region exit; axis_mask bit 12 |
| `0x20000000_00050360` | `0x0005` | `0x0360` | Sync Errors Values | `$syncr_errors_fail_fast` | `$errors:$fail_fast` | first child failure cancels the siblings; default |
| `0x20000000_00050361` | `0x0005` | `0x0361` | Sync Errors Values | `$syncr_errors_collect_all` | `$errors:$collect_all` | all children run to completion; axis_mask bit 13 |
| `0x20000000_00050368` | `0x0005` | `0x0368` | Sync Timeout Values | `$syncr_timeout_default` | `$timeout:$default` | default budget of the wait scope; default |
| `0x20000000_00050369` | `0x0005` | `0x0369` | Sync Timeout Values | `$syncr_timeout_none` | `$timeout:$none` | no budget; task wait scope only; timeout field 0 |
| `0x20000000_00050400` | `0x0005` | `0x0400` | Sync Targets | `$syncr_t_build` | `$target:$build` | the target of the build |
| `0x20000000_00050401` | `0x0005` | `0x0401` | Sync Targets | `$syncr_t_cpu` | `$target:$cpu` | any CPU target |
| `0x20000000_00050402` | `0x0005` | `0x0402` | Sync Targets | `$syncr_t_gpu` | `$target:$gpu` | any GPU target |
| `0x20000000_00050403` | `0x0005` | `0x0403` | Sync Targets | `$syncr_t_accel` | `$target:$accel` | any other accelerator |
| `0x20000000_00050411` | `0x0005` | `0x0411` | Sync Targets | `$syncr_t_x86_64` | `$target:$x86_64` | x86-64 |
| `0x20000000_00050412` | `0x0005` | `0x0412` | Sync Targets | `$syncr_t_aarch64` | `$target:$aarch64` | AArch64 |
| `0x20000000_00050413` | `0x0005` | `0x0413` | Sync Targets | `$syncr_t_riscv64` | `$target:$riscv64` | RISC-V 64 |
| `0x20000000_00050414` | `0x0005` | `0x0414` | Sync Targets | `$syncr_t_wasm64` | `$target:$wasm64` | Wasm64 |
| `0x20000000_00050415` | `0x0005` | `0x0415` | Sync Targets | `$syncr_t_ptx` | `$target:$ptx` | NVIDIA PTX |
| `0x20000000_00050416` | `0x0005` | `0x0416` | Sync Targets | `$syncr_t_rocm` | `$target:$rocm` | AMD CDNA and RDNA |
| `0x20000000_00050417` | `0x0005` | `0x0417` | Sync Targets | `$syncr_t_xe` | `$target:$xe` | Intel Xe and SPIR-V |
| `0x20000000_00050418` | `0x0005` | `0x0418` | Sync Targets | `$syncr_t_metal` | `$target:$metal` | Apple Metal |
| `0x20000000_00050419` | `0x0005` | `0x0419` | Sync Targets | `$syncr_t_tpu` | `$target:$tpu` | TPU |
| `0x20000000_0005041A` | `0x0005` | `0x041A` | Sync Targets | `$syncr_t_npu` | `$target:$npu` | closed neural engines |
| `0x20000000_00050500` | `0x0005` | `0x0500` | Sync Hosting Levels | `$syncr_h_any` | `$host:$any` | level computed from the constructs used |
| `0x20000000_00050501` | `0x0005` | `0x0501` | Sync Hosting Levels | `$syncr_h_hosted` | `$host:$hosted` | H0 user process |
| `0x20000000_00050502` | `0x0005` | `0x0502` | Sync Hosting Levels | `$syncr_h_driver` | `$host:$driver` | H1 user process with device grants |
| `0x20000000_00050503` | `0x0005` | `0x0503` | Sync Hosting Levels | `$syncr_h_ring0` | `$host:$ring0` | H2 supervisor mode |
| `0x20000000_00050504` | `0x0005` | `0x0504` | Sync Hosting Levels | `$syncr_h_image` | `$host:$image` | H3 bare metal image |
| `0x20000000_00050505` | `0x0005` | `0x0505` | Sync Hosting Levels | `$syncr_h_firmware` | `$host:$firmware` | H4 firmware or machine mode |
| `0x20000000_00050506` | `0x0005` | `0x0506` | Sync Hosting Levels | `$syncr_h_device` | `$host:$device` | D0 device kernel |
| `0x20000000_00050600` | `0x0005` | `0x0600` | Sync Types | `$syncr_ty_region_record` | `type region_record` | region row of section SYNC |
| `0x20000000_00050601` | `0x0005` | `0x0601` | Sync Types | `$syncr_ty_scope` | `type scope` | join scope of one region activation |
| `0x20000000_00050602` | `0x0005` | `0x0602` | Sync Types | `$syncr_ty_budget` | `type budget` | remaining time of a region in nanoseconds |
| `0x20000000_00050603` | `0x0005` | `0x0603` | Sync Types | `$syncr_ty_wait_scope` | `type wait_scope` | wait scope value 1 to 3 |
| `0x20000000_00050604` | `0x0005` | `0x0604` | Sync Types | `$syncr_ty_effect` | `type effect` | wait effect of a function |
| `0x20000000_00050605` | `0x0005` | `0x0605` | Sync Types | `$syncr_ty_mask` | `type mask` | 64 bit selector mask |
| `0x20000000_00050606` | `0x0005` | `0x0606` | Sync Types | `$syncr_ty_deadlock_report` | `type deadlock_report` | reported wait-for cycle |
| `0x20000000_00050607` | `0x0005` | `0x0607` | Sync Types | `$syncr_ty_manifest_hash` | `type manifest_hash` | 32 byte manifest digest |
| `0x20000000_00050608` | `0x0005` | `0x0608` | Sync Types | `$syncr_ty_device_fence` | `type device_fence` | outstanding device completion |
| `0x20000000_00050609` | `0x0005` | `0x0609` | Sync Types | `$syncr_ty_quarantine` | `type quarantine` | buffers held because completion is unconfirmed |
| `0x20000000_00050700` | `0x0005` | `0x0700` | Sync Lowering Operations | `$syncr_op_scope_enter` | `op scope_enter` | open the join scope and start the budget |
| `0x20000000_00050701` | `0x0005` | `0x0701` | Sync Lowering Operations | `$syncr_op_scope_spawn` | `op scope_spawn` | spawn into the join scope |
| `0x20000000_00050702` | `0x0005` | `0x0702` | Sync Lowering Operations | `$syncr_op_scope_join` | `op scope_join` | join every child at an exit edge |
| `0x20000000_00050703` | `0x0005` | `0x0703` | Sync Lowering Operations | `$syncr_op_await` | `op await` | inserted completion wait for an issued operation |
| `0x20000000_00050704` | `0x0005` | `0x0704` | Sync Lowering Operations | `$syncr_op_inline_run` | `op inline_run` | run a spawned routine to completion at the spawn point |
| `0x20000000_00050705` | `0x0005` | `0x0705` | Sync Lowering Operations | `$syncr_op_handoff_send` | `op handoff_send` | channel send that waits for the receiver |
| `0x20000000_00050706` | `0x0005` | `0x0706` | Sync Lowering Operations | `$syncr_op_select_ordered` | `op select_ordered` | select in source order |
| `0x20000000_00050707` | `0x0005` | `0x0707` | Sync Lowering Operations | `$syncr_op_device_wait` | `op device_wait` | wait for a device completion fence |
| `0x20000000_00050708` | `0x0005` | `0x0708` | Sync Lowering Operations | `$syncr_op_durable_wait` | `op durable_wait` | wait for a durability barrier |
| `0x20000000_00050709` | `0x0005` | `0x0709` | Sync Lowering Operations | `$syncr_op_hold_worker` | `op hold_worker` | keep the worker and hand its run queue to a spare carrier |
| `0x20000000_0005070A` | `0x0005` | `0x070A` | Sync Lowering Operations | `$syncr_op_release_worker` | `op release_worker` | return the held worker |
| `0x20000000_0005070B` | `0x0005` | `0x070B` | Sync Lowering Operations | `$syncr_op_stop_process` | `op stop_process` | quiesce unrelated routines |
| `0x20000000_0005070C` | `0x0005` | `0x070C` | Sync Lowering Operations | `$syncr_op_resume_process` | `op resume_process` | resume quiesced routines |
| `0x20000000_0005070D` | `0x0005` | `0x070D` | Sync Lowering Operations | `$syncr_op_preempt_off` | `op preempt_off` | defer timer preemption |
| `0x20000000_0005070E` | `0x0005` | `0x070E` | Sync Lowering Operations | `$syncr_op_preempt_on` | `op preempt_on` | restore timer preemption |
| `0x20000000_0005070F` | `0x0005` | `0x070F` | Sync Lowering Operations | `$syncr_op_cancel_defer` | `op cancel_defer` | hold cancellation |
| `0x20000000_00050710` | `0x0005` | `0x0710` | Sync Lowering Operations | `$syncr_op_cancel_deliver` | `op cancel_deliver` | deliver held cancellation |
| `0x20000000_00050711` | `0x0005` | `0x0711` | Sync Lowering Operations | `$syncr_op_timeout_check` | `op timeout_check` | test the budget |
| `0x20000000_00050712` | `0x0005` | `0x0712` | Sync Lowering Operations | `$syncr_op_fence_enter` | `op fence_enter` | system acquire fence at entry |
| `0x20000000_00050713` | `0x0005` | `0x0713` | Sync Lowering Operations | `$syncr_op_fence_exit` | `op fence_exit` | system release fence at exit |
| `0x20000000_00050714` | `0x0005` | `0x0714` | Sync Lowering Operations | `$syncr_op_boost` | `op boost` | priority inheritance to the waiter lane |
| `0x20000000_00050715` | `0x0005` | `0x0715` | Sync Lowering Operations | `$syncr_op_deadlock_check` | `op deadlock_check` | wait-for cycle search |
| `0x20000000_00050716` | `0x0005` | `0x0716` | Sync Lowering Operations | `$syncr_op_mode_set` | `op mode_set` | set the routine mode word for dynamic depth |
| `0x20000000_00050717` | `0x0005` | `0x0717` | Sync Lowering Operations | `$syncr_op_mode_restore` | `op mode_restore` | restore the routine mode word |
| `0x20000000_00050718` | `0x0005` | `0x0718` | Sync Lowering Operations | `$syncr_op_cleanup` | `op cleanup` | exit sequence of a failed region |
| `0x20000000_00050780` | `0x0005` | `0x0780` | Sync Events | `$syncr_ev_timeout` | `event timeout` | budget expired |
| `0x20000000_00050781` | `0x0005` | `0x0781` | Sync Events | `$syncr_ev_cancel` | `event cancel` | cancellation delivered |
| `0x20000000_00050782` | `0x0005` | `0x0782` | Sync Events | `$syncr_ev_deadlock` | `event deadlock` | cycle found, victim chosen |
| `0x20000000_00050783` | `0x0005` | `0x0783` | Sync Events | `$syncr_ev_stalled` | `event stalled` | watchdog report |
| `0x20000000_00050784` | `0x0005` | `0x0784` | Sync Events | `$syncr_ev_quarantine` | `event quarantine` | buffers quarantined |
| `0x20000000_00050785` | `0x0005` | `0x0785` | Sync Events | `$syncr_ev_report` | `event report` | build or run report line |

## 7.3 Duration words (parametric range)

A `$timeout:<duration>` selector is **one** word: code `0x8000 | (unit << 12) | magnitude`, unit `0` ns, `1` us, `2` ms, `3` s, magnitude `1` to `4095`. Name `$syncr_timeout_<magnitude><unit>`, one registry rule row for the range `0x8000..0xBFFF`. Magnitude `0` (codes `0x8000`, `0x9000`, `0xA000`, `0xB000`) is reserved and never emitted. Codes `0xC000..0xFFFF` of the sub-domain are reserved and never emitted.

| Duration | Word (canonical) |
| :--- | :--- |
| `$timeout:1ns` | `0x20000000_00058001` |
| `$timeout:50us` | `0x20000000_00059032` |
| `$timeout:100ms` | `0x20000000_0005A064` |
| `$timeout:250ms` | `0x20000000_0005A0FA` |
| `$timeout:1s` | `0x20000000_0005B001` |
| `$timeout:4095s` | `0x20000000_0005BFFF` |

## 7.4 Error words (enum `SyncRegionError`)

Classifier `0x00`, namespace `1`. Registry rows are pending. `E1-2472`..`E1-2479` are reserved and never emitted.

| Code | Name | 64-bit error word | Phase | Raised when |
| :--- | :--- | :--- | :--- | :--- |
| `E1-2440` | `ERR_SYNCR_TAG_MALFORMED` | `0x00000001_00000988` | build | a comment looks like a sync tag and does not match the grammar |
| `E1-2441` | `ERR_SYNCR_TAG_LOOKALIKE` | `0x00000001_00000989` | build | non-ASCII, confusable or bidirectional characters in or around a tag |
| `E1-2442` | `ERR_SYNCR_TAG_POSITION` | `0x00000001_0000098A` | build | tag not alone on its line, inside a group, or line form not at module level |
| `E1-2443` | `ERR_SYNCR_TAG_UNCLOSED` | `0x00000001_0000098B` | build | block form opened and not closed in the same block |
| `E1-2444` | `ERR_SYNCR_TAG_STRAY_CLOSE` | `0x00000001_0000098C` | build | closing tag with nothing open, or a closing tag for a line form |
| `E1-2445` | `ERR_SYNCR_TAG_MISMATCH` | `0x00000001_0000098D` | build | closing selector text differs, wrong order, or crossing a brace or a bypass region |
| `E1-2446` | `ERR_SYNCR_SELECTOR_UNKNOWN` | `0x00000001_0000098E` | build | unknown axis, value or duration |
| `E1-2447` | `ERR_SYNCR_SELECTOR_CONFLICT` | `0x00000001_0000098F` | build | duplicate or contradictory selectors, or an inner region that weakens an outer one |
| `E1-2448` | `ERR_SYNCR_NEST_LIMIT` | `0x00000001_00000990` | build | more than 8 nested regions |
| `E1-2449` | `ERR_SYNCR_NOT_IMPLEMENTED` | `0x00000001_00000991` | build | this compiler cannot generate the synchrony the tag asks for |
| `E1-2450` | `ERR_SYNCR_REFUSED` | `0x00000001_00000992` | build | a valid tag while the gate is refuse or report |
| `E1-2451` | `ERR_SYNCR_UNTRUSTED_ORIGIN` | `0x00000001_00000993` | build | tag in translated, generated, evaluated or macro produced text |
| `E1-2452` | `ERR_SYNCR_NOT_LISTED` | `0x00000001_00000994` | build | tag in a dependency file that the root manifest does not list |
| `E1-2453` | `ERR_SYNCR_MANIFEST_INVALID` | `0x00000001_00000995` | build | manifest malformed, hash mismatch, ceiling exceeded or expired |
| `E1-2454` | `ERR_SYNCR_WAIT_CEILING` | `0x00000001_00000996` | build | wait scope or hold above --sync-max-wait |
| `E1-2455` | `ERR_SYNCR_CONTEXT_FORBIDDEN` | `0x00000001_00000997` | build | a region that may wait in a context that may not wait |
| `E1-2456` | `ERR_SYNCR_RING0_LIMIT` | `0x00000001_00000998` | build | unbounded or over-long wait in ring0 or interrupt code |
| `E1-2457` | `ERR_SYNCR_FORBIDDEN_CONSTRUCT` | `0x00000001_00000999` | build | construct not allowed under the effective selectors |
| `E1-2458` | `ERR_SYNCR_BYPASS_CONFLICT` | `0x00000001_0000099A` | build | sync and bypass selectors that contradict each other |
| `E1-2459` | `ERR_SYNCR_TARGET_MISMATCH` | `0x00000001_0000099B` | build | $target selector does not include the build target |
| `E1-2460` | `ERR_SYNCR_TARGET_UNSUPPORTED` | `0x00000001_0000099C` | build | the target cannot provide the requested synchrony |
| `E1-2461` | `ERR_SYNCR_LEVEL_UNSUPPORTED` | `0x00000001_0000099D` | build | the hosting level cannot provide the requested synchrony |
| `E1-2462` | `ERR_SYNCR_TIMEOUT_INVALID` | `0x00000001_0000099E` | build | budget out of range, or $none where a finite budget is required |
| `E1-2463` | `ERR_SYNCR_VERIFY` | `0x00000001_0000099F` | build, load | section SYNC or feature bit 21 inconsistent |
| `E1-2464` | `ERR_SYNCR_LOAD_DENIED` | `0x00000001_000009A0` | load | loader ceiling below the module wait scope |
| `E1-2465` | `ERR_SYNCR_RECOVERY_MISMATCH` | `0x00000001_000009A1` | recovery | recovered tags differ from section SYNC |
| `E1-2466` | `ERR_SYNCR_TIMEOUT` | `0x00000001_000009A2` | run | the budget of a region expired |
| `E1-2467` | `ERR_SYNCR_DEADLOCK` | `0x00000001_000009A3` | run | a wait-for cycle that includes a region |
| `E1-2468` | `ERR_SYNCR_FROZEN_DEPENDENCY` | `0x00000001_000009A4` | run | a process region waits on a routine it has quiesced |
| `E1-2469` | `ERR_SYNCR_NO_CARRIER` | `0x00000001_000009A5` | run | no spare carrier is available to hold a worker |
| `E1-2470` | `ERR_SYNCR_STALLED` | `0x00000001_000009A6` | run | the watchdog found a region that neither completes nor honours cancellation |
| `E1-2471` | `ERR_SYNCR_UNCONFIRMED` | `0x00000001_000009A7` | run | device or input/output completion could not be confirmed; buffers quarantined |

## 7.5 Existing words used beside them

These keep their identity and meaning; no new word duplicates them.

| Word | Name | Use |
| :--- | :--- | :--- |
| `0x20000000_0001008E` | `$async` (`~>`) | spawn operator |
| `0x20000000_0001008F` | `$sync` (`<->`) | existing operator word; **not** used by the tag |
| `0x20000000_00010090` | `$await` | written and inserted waits |
| `0x20000000_00010066` | `$spawn` | explicit spawn |
| `0x20000000_00010067` | `$waitgroup` | routine wait group |
| `0x20000000_00010068` | `$select` | select |
| `0x20000000_00010069` | `case $timeout(d)` | select deadline arm |
| `0x20000000_0001006A` | `$yield` | cooperative yield |
| `0x20000000_0001006B` | `$par_for` | parallel loop |
| `0x20000000_00010060` | `ack` | acknowledgement |
| `0x20000000_00010061`, `0x20000000_00010062` | `clock`, `trigger` | state machine steps and events |
| `0x20000000_00010055` | `$defer` | scope cleanup |
| `0x20000000_0001005B` | `$dis_en_intr` | masking stays separate |
| `0x20000000_0001005C` | `$fence` | explicit fences |
| `0x20000000_0001005D` | `$cancel_poll` | cancellation check |
| `0x20000000_0001003C` | `$yld` | generator yield |
| `0x20000000_00020030` | `$chan[T]` | channels |
| `0x00000000_000024FB` | `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) | verifier wrapper |
| `0x00000000_000024F0`, `0x00000000_000024F1` | `ERR_EXEC_DEADLINE_EXCEEDED` (`E9456`), `ERR_EXEC_CANCELLED` (`E9457`) | engine API outcomes inside regions keep these |
| `0x03...` dunder words | kernels | listed in the bypass conventions Section 5; a selector word never grants a dunder |
| `0x02` `$vmem` words | migrate, flush, free | the operations a `$vmem` selector waits for |

## 7.6 Collision check (2026-12-03)

All words of Sections 7.2 and 7.3 (every magnitude of every unit) and the whole error slot were compared by program against `registry/words.vcf`, `operational-bytecodes.vcf`, a cell by cell extraction of `operational-bytecodes-v14.xlsx`, and every 64-bit word printed in the `.md`, `.tsv` and `.vcf` files under `docs/` (the bypass set, the translational lowering proposals and the `vndi` set included): 6,469 distinct existing words, **0** identity collisions, **0** existing `0x20` words with payload `0x0005xxxx`, **0** name clashes with `$` names of the three registry sources, **0** collisions in the error slot, and no other document claims `E1-2440`..`E1-2479`. The check must be repeated when rows are added.

# 8. Worked Examples

Sources are those of conventions Section 17. No producer exists: words and bytes are constructed from the rules above; function uids and instruction ordinals are illustrative.

## 8.1 The owner's form (`reload`)

| # | Word | Name | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `0x20130870_00050001` | `$syncr_open` | open tag, continuation follows |
| 1 | `0x20120870_00050200` | `$syncr_k_all` | `$kernels:$all`, last word of the tag |
| 2 | `0x20120870_00050007` | `$syncr_enter` | region entry |
| 3 | `0x20120870_00050700` | `$syncr_op_scope_enter` | join scope opened |
| 4 | `0x20120870_00050703` | `$syncr_op_await` | wait of `read_cfg(id)` |
| 5 | `0x20120870_00050703` | `$syncr_op_await` | inserted wait of `apply_cfg(cfg)` |
| 6 | `0x20120870_00050701` | `$syncr_op_scope_spawn` | first child |
| 7 | `0x20120870_00050701` | `$syncr_op_scope_spawn` | second child |
| 8 | `0x20120870_00050702` | `$syncr_op_scope_join` | join of both children before the exit |
| 9 | `0x20120870_00050008` | `$syncr_leave` | region exit |
| 10 | `0x20130870_00050002` | `$syncr_close` | close tag |
| 11 | `0x20120870_00050200` | `$syncr_k_all` | same selector |

Section 23 (35 bytes; one row: function 2, instructions 3 to 14, wait task, no budget):

```text
01 01 ff ff ff 3f 00 00 00 00 00 00 00 00 00 00 00 00 01 02 03 0c 00 01 00 01 00 ff ff ff ff 03 00 00 00
```

Inside the range: `call read_cfg` (or `async.spawn` and `async.await`), `async.spawn apply_cfg` followed by `async.await`, two scoped `routine.spawn`, and before the exit one join.

## 8.2 Device chain (`step`)

| # | Word | Name | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `0x20130870_00050001` | `$syncr_open` | open tag |
| 1 | `0x20130870_00050220` | `$syncr_k_pipeline` | `$kernels:$pipeline` |
| 2 | `0x20130870_00050221` | `$syncr_k_vctrl` | `$kernels:$vctrl` |
| 3 | `0x20130870_00050216` | `$syncr_k_vmem` | `$kernels:$vmem` |
| 4 | `0x20130870_00050349` | `$syncr_device_exit` | `$device:$exit` |
| 5 | `0x20120870_00050402` | `$syncr_t_gpu` | `$target:$gpu`, last word |
| 6 | `0x20120870_00050007` | `$syncr_enter` | region entry |
| 7 | `0x20120870_00050707` | `$syncr_op_device_wait` | one wait for the chain of both launches |
| 8 | `0x20120870_00050008` | `$syncr_leave` | region exit |
| 9 | `0x20130870_00050002` | `$syncr_close` | close tag |
| 10 | `0x20130870_00050220` | `$syncr_k_pipeline` | same selectors |
| 11 | `0x20130870_00050221` | `$syncr_k_vctrl` |  |
| 12 | `0x20130870_00050216` | `$syncr_k_vmem` |  |
| 13 | `0x20130870_00050349` | `$syncr_device_exit` |  |
| 14 | `0x20120870_00050402` | `$syncr_t_gpu` |  |

Section 23 (34 bytes; axis bit 10 device exit, flag bit 1, target `$gpu`):

```text
01 01 40 00 03 00 00 00 00 00 00 04 00 00 00 00 00 00 01 00 00 04 00 01 02 01 00 c0 80 0c 80 08 00 04
```

## 8.3 Line form with a held worker (`drain_log`)

| # | Word | Name | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `0x20130870_00050003` | `$syncr_line` | line form tag |
| 1 | `0x20130870_00050200` | `$syncr_k_all` | `$kernels:$all` |
| 2 | `0x20130870_00050301` | `$syncr_wait_worker` | `$wait:$worker` |
| 3 | `0x20120870_0005A0FA` | `$syncr_timeout_250ms` | `$timeout:250ms` (duration word), last word |
| 4 | `0x20120870_00050007` | `$syncr_enter` | function entry |
| 5 | `0x20120870_00050709` | `$syncr_op_hold_worker` | worker held, run queue handed to a spare carrier |
| 6 | `0x20120870_00050703` | `$syncr_op_await` | channel receive in the loop |
| 7 | `0x20120870_00050711` | `$syncr_op_timeout_check` | budget test |
| 8 | `0x20120870_0005070A` | `$syncr_op_release_worker` | worker released |
| 9 | `0x20120870_00050008` | `$syncr_leave` | function exit |
| 10 | `0x20120870_00050004` | `$syncr_eof_end` | implicit end of the line form |

Section 23 (38 bytes; whole function, wait worker, budget 250,000,000 ns):

```text
01 02 ff ff ff 3f 00 00 00 00 00 00 00 00 00 00 00 00 01 00 00 0e 00 02 01 02 00 ff ff ff ff 03 00 80 e5 9a 77 00
```

## 8.4 Inline spawn that deadlocks (`stuck`)

| # | Word | Name | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `0x20130870_00050001` | `$syncr_open` | open tag |
| 1 | `0x20120870_00050321` | `$syncr_spawn_inline` | `$spawn:$inline` |
| 2 | `0x20120870_00050007` | `$syncr_enter` | region entry |
| 3 | `0x20120870_00050701` | `$syncr_op_scope_spawn` | spawn of `produce` |
| 4 | `0x20120870_00050704` | `$syncr_op_inline_run` | runs inline, parks on the send |
| 5 | `0x20120870_00050715` | `$syncr_op_deadlock_check` | no routine can wake either side |
| 6 | `0x20120870_00050782` | `$syncr_ev_deadlock` | victim chosen |
| 7 | `0x20120870_00050718` | `$syncr_op_cleanup` | exit sequence, error raised |

At run time the search finds the cycle (child parked in send, parent waiting for the child) and the region fails with `E1-2467`, word `0x00000001_000009A3`.

## 8.5 With bypass

The module carries feature bits 20 and 21, sections 22 and 23. The tag words come from the two sub-domains:

| # | Word | Name | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `0x20330860_00040001` | `$bare_open` | bypass open |
| 1 | `0x20320860_00040301` | `$bare_checks_bounds` | bounds off |
| 2 | `0x20130870_00050001` | `$syncr_open` | sync open |
| 3 | `0x20130870_00050216` | `$syncr_k_vmem` | `$kernels:$vmem` |
| 4 | `0x20120870_0005033A` | `$syncr_order_fenced` | `$order:$fenced` |
| 5 | `0x20120870_00050007` | `$syncr_enter` | region entry |
| 6 | `0x20120870_00050712` | `$syncr_op_fence_enter` | system acquire fence |
| 7 | `0x20120870_00050703` | `$syncr_op_await` | `$vmem` work of `publish` complete |
| 8 | `0x20120870_00050713` | `$syncr_op_fence_exit` | system release fence |
| 9 | `0x20120870_00050008` | `$syncr_leave` | region exit |
| 10 | `0x20130870_00050002` | `$syncr_close` | sync close |
| 11 | `0x20130870_00050216` | `$syncr_k_vmem` | same selectors |
| 12 | `0x20120870_0005033A` | `$syncr_order_fenced` |  |
| 13 | `0x20330860_00040002` | `$bare_close` | bypass close |
| 14 | `0x20320860_00040301` | `$bare_checks_bounds` |  |

## 8.6 Rejected input

`# <ASYNC::$kernels:$all>` gives `ERR_SYNCR_TAG_MALFORMED`, word `0x00000001_00000988`; a compiler without sync code generation answers any valid tag with `ERR_SYNCR_NOT_IMPLEMENTED`, word `0x00000001_00000991`. No module is written.

# 9. Requirement Ledger

All rows: status OPEN.

| Id | Requirement |
| :--- | :--- |
| VS-01 | feature bit 21 and section 23 exactly as Sections 2 and 3 |
| VS-02 | deterministic row order, region ordinals and segmentation |
| VS-03 | lowering of Section 4; no wait or join missing on any exit edge |
| VS-04 | verifier rules V21.01 to V21.10 with a negative vector each |
| VS-05 | loader ceiling and execution behaviour of Section 6; old reader refusal vector |
| VS-06 | registry rows from the tables of 7.2, 7.3 and 7.4, with the collision check repeated |
| VS-07 | a non consuming handle wait is defined for the flow table (`R23-SYNC-02`) |
