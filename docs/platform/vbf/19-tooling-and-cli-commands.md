# VBF TOOLING AND PROPOSED CLI COMMANDS

- **NOTE**: This file proposes the command-line tools around VBF: emitting a module from source, inspecting, verifying, disassembling and assembling `.vbfs`, canonicalizing, stripping, hashing, linking, lowering, diffing, patching for tests, upgrading, and the VRE rematerialization command. **Every command, option and exit mapping here is a PENDING proposal** (**PENDING CONVENTION (R8-VBF-26)**): none exists in `docs/cli`, which is owned by the CLI documentation agent and is not edited by this set. The proposals reuse the conventions of the three CLI documents so they can be integrated without conflict.
- **NOTE (version 2)**: the tools read and write VBF **2.0**, a nameless format: no command prints, accepts or stores a module, export, import, function or variable name in a plain module (a module is selected by file, an entity by **uid** or **export ordinal**); names appear only with DCVBF ([`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md)). The new compression option is `--compress=vlz` (method 2, the normative reference encoder, [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 9). For Unified 64-Bit (8-Byte) Word Framing (`0xCC_HHHHHH_PPPPPPPP`) and UVCF bulk segments (`Domain 26` subtype `3`, `N=64`), `inspect`, `verify`, `dis`, `asm`, `canon`, and `upgrade` support 64-bit word-framed sections and UVCF `compressed=1` (`[codec:16][raw_length:64][frame]`, `1024×` cap) payloads ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)). Normative source: `.dmp/.oth/round4/vbf-v2-format-contract.md` Sections 1.6, 5.7, 8 and 11.1.
- **NOTE (conventions reused)**: grammar and global flags (`--target`, `--mcpu`, `--profile`, `-j`, `--json`, `--sarif`, `--message-format`, `--color`, `-q`, `-v`, `-C`, `--offline`, `--config`, `--`) and the unified exit-code table: [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Sections 1.1 and 1.2; `--emit` kinds, `-O`, `--deterministic`, `--remap-path-prefix`, `emit-ir`: [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) Section 3; run and checkpoint conventions: [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md). The VDK tool catalog [`../vdk/2-tool-catalog-and-command-line-reference.md`](../vdk/2-tool-catalog-and-command-line-reference.md) must list the tools of this file (Section 1).

## Table of Contents

1. [Command Overview](#1-command-overview)
2. [Emitting a Module](#2-emitting-a-module)
3. [Inspecting and Verifying](#3-inspecting-and-verifying)
4. [Text Form: `dis` and `asm`](#4-text-form-dis-and-asm)
5. [Canonicalizing, Stripping, Hashing, Linking](#5-canonicalizing-stripping-hashing-linking)
6. [Diffing and Patching](#6-diffing-and-patching)
7. [Lowering](#7-lowering)
8. [VRE Command and Upgrade](#8-vre-command-and-upgrade)
9. [Exit Codes, Errors and Output Contract](#9-exit-codes-errors-and-output-contract)
10. [Examples](#10-examples)
11. [Cross-Links](#11-cross-links)

---

# 1. Command Overview

| Command | Purpose | Backing file |
| :--- | :--- | :--- |
| `vetrac compile --emit=vbf`, `vetrac emit-vbf` | produce a canonical VBF module from source | Section 2 |
| `vetra vbf inspect` | print structure, sections, tables, hashes | Section 3 |
| `vetra vbf verify` | run the verifier (hash-only, safe, canonical) | Section 3, [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) |
| `vetra vbf dis` | module to `.vbfs` | Section 4, [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) |
| `vetra vbf asm` | `.vbfs` to module | Section 4 |
| `vetra vbf canon` | rewrite in canonical form | Section 5 |
| `vetra vbf strip` | remove debug (and optionally profile and vendor) sections | Section 5 |
| `vetra vbf hash` | print leaf, core, full, interface hashes | Section 5 |
| `vetra vbf link` | merge modules | Section 5, [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) |
| `vetra vbf diff` | compare two modules | Section 6 |
| `vetra vbf patch` | mutate bytes for negative tests | Section 6 |
| `vetra vbf lower` | lower to object, executable, `.vmar` or text for a target | Section 7, [`14-lowering-to-backends.md`](14-lowering-to-backends.md) |
| `vetra vbf upgrade` | rewrite an old major into the current one | Section 8 |
| `vre rematerialize` | VRE: rebuild a local binary from a sealed portable payload | Section 8, [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) |

`vetra vbf <sub>` follows the grammar `vetra [GLOBAL_FLAGS] <COMMAND> [SUBCOMMAND] [COMMAND_FLAGS] [TARGET_OR_FILE...]`. The tools are implemented as library calls shared by `vetra`, the VRE and the seal agent's materializer; the VVM launcher gets read-only `vvm vbf-verify` only if **R8-VBF-22** is accepted.

# 2. Emitting a Module

```text
vetrac emit-vbf  <INPUT.vtra | --workspace registrar.pkg.yml> [-o out.vbf] [FLAGS]
vetrac compile   <INPUT.vtra | ...> --emit=vbf [-o out.vbf] [FLAGS]      # same pipeline, driver-level
```

| Option | Values / default | Effect |
| :--- | :--- | :--- |
| `-O0` .. `-O3`, `-Os` | default per profile | target-independent optimization level applied before writing; recorded in the optimization bits of `META.pof` (`0` now means "no pass beyond the front end's constant folding") |
| `--profile <name>` | `$dev` (default), `$release`, `$bootstrap`, `$baremetal` | resolves arithmetic and shift modes; recorded in the profile bits of `META.pof` |
| `--vbf-debug=<none\|lines\|full>` | `none` | which debug sections to emit |
| `--vbf-specialize=<erased\|auto>` | `auto` | `erased` fails if a target dependency forces `META.ptr_width` or the endian bits; `auto` records the minimal assumption |
| `--vbf-prof <file.vprof>` | none | embed profile hints (`PROF`, including the cold block hints) |
| `--compress=<none\|zstd\|vlz>` (alias `--vbf-compress`) | `none` | compress eligible sections: `vlz` is method 2 with the **reference encoder** (`props 0x00`, `dict_id 0`; sets required feature `VLZ`), `zstd` is method 1 (feature `ZSTD`; not byte-reproducible without a pinned library). A section is stored compressed only when smaller than raw. Default is none so output is a pure function of source and flags; with `vlz` it is still a pure function, because the reference encoder fixes the bytes |
| `--deterministic` | `true` under `$bootstrap` | required for byte-reproducible output (default in `emit-vbf`) |
| `--remap-path-prefix FROM=TO` | repeatable | logical names in `SRCH` |
| `--export-only` | false | write exports as roots and drop everything unreachable (always true for canonical form; the flag exists for libraries that want an explicit root list from `--export <name>`, where the source-level `<name>` is resolved by the front end into the export set: the module stores only uids) |
| `--emit-vbf-text` | false | also write `out.vbfs` |
| `--vbf-nominal` | false | mark structs `NOMINAL` (never merged by structural uniqueness; costs entries, the 40-byte ESTIMATE for the five nominal structs of `convert.vtra`) |

`--target` is **not** accepted by `emit-vbf` for code selection; it is accepted only with `--vbf-specialize=auto` to **hint** which assumption to record when one is forced. Option names are proposals (**R8-VBF-26**).

# 3. Inspecting and Verifying

```text
vetra vbf inspect <file.vbf> [--sections] [--types] [--entities] [--imports] [--exports] [--target-reqs]
                              [--hashes] [--stats] [--json]
vetra vbf verify  <file.vbf> [--level=hash|safe|canonical] [--limits <policy.yml>] [--features-allowed <list>]
                              [--skip-debug] [--json]
```

| Option | Effect |
| :--- | :--- |
| `inspect --sections` | table of kind, section name (`META`, `IMPI`, `FLOW`, ...), flags, the **computed** offset (the table stores none), stored size, raw size, and the compression method (`none`, `zstd`, `vlz`) |
| `inspect --entities` | the `ENTY` rows: uid, entity kind (`FUNC`, `GLOBAL`, `VARSET`, `IMP_FUNC`, `IMP_DATA`, `IMP_NATIVE`), `KEEP`, `ext` flags, type id; uids only, **no names** (the option `--names` of the first draft is gone) |
| `inspect --imports` | the `IMPI` entries: identity (`core_hash` or native namespace id), `NATIVE` and `DEP_ONLY` flags, used ordinals |
| `inspect --exports` | the `EXPT` runs and the expanded exported uids |
| `inspect --stats` | per-section and per-opcode-family byte counts, instruction and block count, bytes per instruction, the `body_size` prefixes, stored against raw size per compressed section (the figures of [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 6); for 64-bit word-framed modules, includes per-classifier breakdown (`0x00` `err.vrg`, `0x01` Fast-Ctrl/IRQs, `0x02–0x04`, `0x20–0x24` System Domains, `0x80–0xFF` Dynamic/DCVBF) and UVCF header-factoring savings |
| `inspect --hashes` | leaf, core, full, interface hashes; the `core_hash` includes the import closure |
| `verify --level` | `hash` runs check 1 only; `safe` runs checks 1 to 17 (including 64-bit word classifier bounds, `0x05–0x1F` reserved rejection, `0x80->0x01` privilege boundary, and UVCF `raw_length` `1024×` cap); `canonical` adds canonical checks (including the VLZ rows `V2-07` and the non-compact-form rows) |
| `verify --limits` | a policy file overriding limits downwards (never above the format limits) |
| `verify --skip-debug` | skip check 17 |
| `verify` on a DCVBF module | **accepted** (R10-DCV-13): a module with bit 12 `DCV` is verified exactly like a plain one (checks 1 to 17 on the core; the content of kinds 48 to 63 is ignored by `safe`), and `safe` additionally runs check 18 `recovery` for it, which `--skip-debug` does not skip and `vetra dcvbf verify --level=structure` omits ([`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) Section 5) |

Outputs: human text by default, JSON with `--json`/`--message-format=json` (Section 9).

# 4. Text Form: `dis` and `asm`

```text
vetra vbf dis <file.vbf> [-o out.vbfs] [--no-debug] [--vir]
vetra vbf asm <file.vbfs> [-o out.vbf] [--strict] [--no-verify] [--canonicalize]
```

| Option | Effect |
| :--- | :--- |
| `dis` output | the SDO form `(sources) -> dest : op` of [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md): a header without a module name, `type %tN`, `entity @eN : kind ...`, `import module 0x<hex> { used ... }`, `export @eA .. @eB`, blocks printed with their **derived** parameters, compact and fused forms (`brcmp.slt`, `add.i`, `ret.i`); entities are `@eN`, never names; with `--word64` (or on 64-bit word-framed sections), also prints `0xCC_HHHHHH_PPPPPPPP` words and `uvcf(...)` bulk literals |
| `dis --vir` | print the `.vir` dialect instead of `.vbfs` (lossy for ids; tooling convenience) |
| `asm --strict` | require canonical text; report the first difference |
| `asm --canonicalize` | default: renumber (the canonical traversal assigns the uids) and sort into canonical form; derives block parameters and picks the compact and immediate forms |
| `asm --no-verify` | skip the verifier |

Round trip: `assemble(print(m)) == m` byte for byte.

# 5. Canonicalizing, Stripping, Hashing, Linking

```text
vetra vbf canon <in.vbf> -o <out.vbf> [--check] [--compress=<none|zstd|vlz>]
vetra vbf strip <in.vbf> -o <out.vbf> [--keep-prof] [--drop-vendor]
vetra vbf hash  <file.vbf> [--core] [--full] [--interface] [--leaves]
vetra vbf link  <a.vbf> <b.vbf> ... -o <out.vbf> [--version X.Y.Z]
                [--export <ordinal>]... [--entry <ordinal>] [--keep-debug] [--icf=safe] [--compress=<none|zstd|vlz>]
```

| Command | Result |
| :--- | :--- |
| `canon` | rewrites to canonical form (the sorted arrays, the canonical uid numbering, the compact and immediate forms, the maximal `EXPT` runs, the VLZ reference encoding when `--compress=vlz`); `--check` exits non-zero if the input is not canonical and writes nothing |
| `strip` | removes kinds 32 and above; **no `DBGN` exists** (names are never in a plain module, so strip never removes a name); `core_hash` unchanged; `--keep-prof` keeps `PROF`; removing `PROF` changes `core_hash`; the section table is rewritten and the compression of the remaining sections is kept; **refuses a module whose `required_features` has bit 12 `DCV` set** (it would leave bit 12 without `DCVM`; `DcvbfError` `ERR_DCV_STRIP_REFUSED` is the closest member, exit `1`; the exact message is **PENDING CONVENTION (R8-VBF-26)**, see [`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md)); the only strip of a DCVBF module is `vetra dcvbf strip-recovery` ([`../dcvbf/9-strip-recovery-and-downgrade-resistance.md`](../dcvbf/9-strip-recovery-and-downgrade-resistance.md)) |
| `hash` | prints the requested hashes in hex; with `--leaves` per section (the `IMPI` leaf is the import closure); `--interface` is over exported uids and type structure, no names |
| `link` | the operation of [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 6: every `IMPI` entry is resolved against the supplied modules by `core_hash`, the uids are renumbered by the canonical traversal on the merged set, resolved entries are dropped and unresolved ones kept; the result is a **new module with a new `core_hash`** and no name (the first-draft `--name` option is gone); `--export` and `--entry` take export ordinals of the inputs |

# 6. Diffing and Patching

```text
vetra vbf diff  <a.vbf> <b.vbf> [--level=bytes|sections|logical] [--function <uid>] [--exit-code] [--json]
vetra vbf patch <in.vbf> -o <out.vbf> --set <where>=<value>... [--rehash]
```

| Level | Compares |
| :--- | :--- |
| `bytes` | the files byte by byte (offset of the first difference) |
| `sections` | per section: kind, raw size, leaf hash; reports which sections differ |
| `logical` | disassembles both and prints a unified diff of `.vbfs` with ids aligned; because operands are relative distances and uids are assigned canonically, a local change produces a local diff (an added entity may renumber later discovered uids; the diff reports the renumbering once) |

`--exit-code`: exit `0` if equal, **4** if different (the CLI's assertion-class status), as in `git diff --exit-code` but using the unified table; without it, differences exit 0 (a report, not a failure). **PENDING CONVENTION (R8-VBF-26)**.

`patch --set` mutates a module for the negative tests of [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md): selectors `header.<field>`, `section.<kind>.<field>`, `byte.<offset>`, `section.<kind>.drop`; `--rehash` recomputes leaf, core and full hashes (and, because offsets are implicit, rewrites `file_size` and the stored sizes in the section table) so structural checks beyond check 1 can be reached; without it the corruption is caught by check 1. A VLZ negative test patches a stream (`props`, `dict_id`, `raw_len`, a trailing zero byte) and expects rule `V1.13`.

# 7. Lowering

```text
vetra vbf lower <file.vbf> --target <triple> [--mcpu <cpu>] [--emit=obj|bin|asm|vmar|ir]
                [-o <out>] [--lib <dir-or-.vbf>]... [--pgo-use <file>]
                [--deterministic] [--verify-reproducible] [--print-provenance]
```

| Option | Effect |
| :--- | :--- |
| `--emit` | `obj` object, `bin` linked executable (default), `asm` assembly text for inspection (`vetrac emit-asm` convention), `vmar` the VM lowering, `ir` the VIR after step 2 of the pipeline |
| `--lib` | libraries to bind imports against (VBF modules or lowered objects) |
| `--mcpu native` | **forbidden** with `--deterministic` (the CLI rule) |
| `--verify-reproducible` | lowers twice (in different thread orders) and requires byte-identical output; exit `7`-class style failure is **not** reused: failure is exit 1 with the first differing offset |
| `--print-provenance` | prints the provenance record of [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 6 |

`lower` **accepts DCVBF modules** (R10-DCV-13): it needs no certificate and no key, ignores the content of kinds 48 to 63 and lowers the core exactly as for plain VBF ([`../dcvbf/8-emission-and-back-conversion-procedures.md`](../dcvbf/8-emission-and-back-conversion-procedures.md); example in [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) Section 11).

Targets accepted are those of `vetrac print target-list` (`--target` grammar of the global flags).

# 8. VRE Command and Upgrade

```text
vre rematerialize <container.sealed> [--target <triple>] [--policy <file>] [--cache <dir>] [--no-cache]
                  [--json] [--dry-run]
vetra vbf upgrade <in.vbf> -o <out.vbf>
```

| Command | Notes |
| :--- | :--- |
| `vre rematerialize` | runs the procedure of file 15 and installs the result; `--dry-run` runs steps 1 to 5 and stops (reports features, target compatibility and the verifier verdict); the seal toggle `cross` must be on; runs inside the seal agent's protected worker ([`../seal/7-rematerialization-transaction.md`](../seal/7-rematerialization-transaction.md)) |
| `vetra vbf upgrade` | reads an older major with the older reader and writes the current major from the in-memory VIR (and can repack legacy variable-length sections into 64-bit word-framed UVCF `Domain 26` subtype `3` `N=64` segments); **refuses a major 1 input**: version 2 replaces the first draft outright and no major 1 module exists in the wild, so no reader for it is built ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) Section 7) |

# 9. Exit Codes, Errors and Output Contract

| Situation | Registry entry | Exit |
| :--- | :--- | :-: |
| bad flag or argument | `ERR_CLI_BAD_FLAG` | `2` |
| input is not a VBF module (bad magic) | `ERR_CLI_EXEC_BINARY_INVALID` | `2` |
| verifier rejection | `ERR_INTERP_BYTECODE_VERIFY` | `1` |
| unsupported target or feature | `ERR_COMP_UNSUPPORTED_TARGET` | `1` |
| link errors | `ERR_COMP_LINK_*` | `1` |
| internal error during lowering | `ERR_COMP_IR_VERIFY_FAILED` / `ERR_COMP_ICE` | `1` |
| seal or signature failure in `vre rematerialize` | seal set entries (`ERR_SEAL_REBUILD_FAILED` for the inner failures) | `8` for signature and registry class, `1` otherwise |
| `diff --exit-code` with differences | none | `4` |
| `canon --check` non-canonical | none | `4` |
| interrupted | none | `130` |

The smallest applicable class wins, as in the CLI table; signal exits always win. JSON output carries `{"command", "input", "status", "diagnostics": [{"code", "name", "check", "rule", "fn", "bb", "insn", "detail"}], "hashes": {...}, "stats": {...}}` (a proposal, **R8-VBF-26**; `fn` is the function entity uid, never a name); `--sarif` maps each verifier failure to a SARIF result with the rule id as `ruleId`. `vetra explain ERR_INTERP_BYTECODE_VERIFY` prints the long form; `vetra explain V11.02` for rule ids is a further proposal.

# 10. Examples

```text
# produce a canonical, deterministic module at -O1 for release, with remapped paths
vetrac emit-vbf demo_sum.vtra -O1 --profile=$release --deterministic --remap-path-prefix=$PWD=/src --compress=vlz -o demo_sum.vbf

# check it
vetra vbf verify demo_sum.vbf --level=canonical
vetra vbf hash demo_sum.vbf --core --full

# look at it, edit the text, put it back
vetra vbf dis demo_sum.vbf -o demo_sum.vbfs
vetra vbf asm demo_sum.vbfs --strict -o roundtrip.vbf
vetra vbf diff demo_sum.vbf roundtrip.vbf --level=bytes --exit-code

# drop debug data before sealing, then lower for another machine
vetra vbf strip demo_sum.vbf -o demo_sum.min.vbf
vetra vbf lower demo_sum.min.vbf --target aarch64-apple-darwin --emit=bin -o demo_sum.arm64 --deterministic

# merge three modules into one payload
vetra vbf link app.vbf net.vbf util.vbf -o app.all.vbf
```

# 11. Cross-Links

[`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) · [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) · [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) · [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../vdk/2-tool-catalog-and-command-line-reference.md`](../vdk/2-tool-catalog-and-command-line-reference.md)
