# VBF TOOLING AND PROPOSED CLI COMMANDS

- **NOTE**: This file proposes the command-line tools around VBF: emitting a module from source, inspecting, verifying, disassembling and assembling `.vbfs`, canonicalizing, stripping, hashing, linking, lowering, diffing, patching for tests, upgrading, and the VRE rematerialization command. **Every command, option and exit mapping here is a PENDING proposal** (**PENDING CONVENTION (R8-VBF-26)**): none exists in `docs/cli`, which is owned by the CLI documentation agent and is not edited by this set. The proposals reuse the conventions of the three CLI documents so they can be integrated without conflict.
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
| `-O0` .. `-O3`, `-Os` | default per profile | target-independent optimization level applied before writing; recorded in `META.opt` |
| `--profile <name>` | `$dev` (default), `$release`, `$bootstrap`, `$baremetal` | resolves arithmetic and shift modes; recorded in `META.profile` |
| `--vbf-debug=<none\|lines\|full>` | `none` | which debug sections to emit |
| `--vbf-specialize=<erased\|auto>` | `auto` | `erased` fails if a target dependency forces `META.ptr_width` or `endian`; `auto` records the minimal assumption |
| `--vbf-prof <file.vprof>` | none | embed profile hints (`PROF`) |
| `--vbf-compress=<none\|zstd>` | `none` | compress eligible sections; default is none so output is a pure function of source and flags |
| `--deterministic` | `true` under `$bootstrap` | required for byte-reproducible output (default in `emit-vbf`) |
| `--remap-path-prefix FROM=TO` | repeatable | logical names in `SRCH` |
| `--export-only` | false | write exports as roots and drop everything unreachable (always true for canonical form; the flag exists for libraries that want an explicit root list from `--export <name>`) |
| `--emit-vbf-text` | false | also write `out.vbfs` |

`--target` is **not** accepted by `emit-vbf` for code selection; it is accepted only with `--vbf-specialize=auto` to **hint** which assumption to record when one is forced. Option names are proposals (**R8-VBF-26**).

# 3. Inspecting and Verifying

```text
vetra vbf inspect <file.vbf> [--sections] [--types] [--names] [--imports] [--exports] [--target-reqs]
                              [--hashes] [--stats] [--json]
vetra vbf verify  <file.vbf> [--level=hash|safe|canonical] [--limits <policy.yml>] [--features-allowed <list>]
                              [--skip-debug] [--json]
```

| Option | Effect |
| :--- | :--- |
| `inspect --sections` | table of kind, flags, offset, stored size, raw size |
| `inspect --stats` | per-section and per-opcode-family byte counts, instruction count, bytes per instruction, name pool symbols and saving against 8-bit names (the figures of [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 6) |
| `inspect --hashes` | leaf, core, full, interface hashes |
| `verify --level` | `hash` runs check 1 only; `safe` runs checks 1 to 17; `canonical` adds canonical checks |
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
| `dis --vir` | print the `.vir` dialect instead of `.vbfs` (lossy for ids; tooling convenience) |
| `asm --strict` | require canonical text; report the first difference |
| `asm --canonicalize` | default: renumber and sort into canonical form |
| `asm --no-verify` | skip the verifier |

# 5. Canonicalizing, Stripping, Hashing, Linking

```text
vetra vbf canon <in.vbf> -o <out.vbf> [--check]
vetra vbf strip <in.vbf> -o <out.vbf> [--keep-prof] [--drop-vendor]
vetra vbf hash  <file.vbf> [--core] [--full] [--interface] [--leaves]
vetra vbf link  <a.vbf> <b.vbf> ... -o <out.vbf> [--name <path>] [--version X.Y.Z]
                [--export <name>]... [--entry <name>] [--keep-debug] [--icf=safe]
```

| Command | Result |
| :--- | :--- |
| `canon` | rewrites to canonical form; `--check` exits non-zero if the input is not canonical and writes nothing |
| `strip` | removes kinds 32 and above; `core_hash` unchanged; `--keep-prof` keeps `PROF`; removing `PROF` changes `core_hash`; **refuses a module whose `required_features` has bit 12 `DCV` set** (it would leave bit 12 without `DCVM`; `DcvbfError` `ERR_DCV_STRIP_REFUSED` is the closest member, exit `1`; the exact message is **PENDING CONVENTION (R8-VBF-26)**, see [`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md)); the only strip of a DCVBF module is `vetra dcvbf strip-recovery` ([`../dcvbf/9-strip-recovery-and-downgrade-resistance.md`](../dcvbf/9-strip-recovery-and-downgrade-resistance.md)) |
| `hash` | prints the requested hashes in hex; with `--leaves` per section |
| `link` | the operation of [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 6 |

# 6. Diffing and Patching

```text
vetra vbf diff  <a.vbf> <b.vbf> [--level=bytes|sections|logical] [--function <name>] [--exit-code] [--json]
vetra vbf patch <in.vbf> -o <out.vbf> --set <where>=<value>... [--rehash]
```

| Level | Compares |
| :--- | :--- |
| `bytes` | the files byte by byte (offset of the first difference) |
| `sections` | per section: kind, raw size, leaf hash; reports which sections differ |
| `logical` | disassembles both and prints a unified diff of `.vbfs` with ids aligned; because operands are relative distances and ids are canonical, a local change produces a local diff |

`--exit-code`: exit `0` if equal, **4** if different (the CLI's assertion-class status), as in `git diff --exit-code` but using the unified table; without it, differences exit 0 (a report, not a failure). **PENDING CONVENTION (R8-VBF-26)**.

`patch --set` mutates a module for the negative tests of [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md): selectors `header.<field>`, `section.<kind>.<field>`, `byte.<offset>`, `section.<kind>.drop`; `--rehash` recomputes leaf, core and full hashes so structural checks beyond check 1 can be reached; without it the corruption is caught by check 1.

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
| `vetra vbf upgrade` | reads an older major with the older reader and writes the current major from the in-memory VIR; refuses when the older major is not implemented |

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

The smallest applicable class wins, as in the CLI table; signal exits always win. JSON output carries `{"command", "input", "status", "diagnostics": [{"code", "name", "check", "rule", "fn", "bb", "insn", "detail"}], "hashes": {...}, "stats": {...}}` (a proposal, **R8-VBF-26**); `--sarif` maps each verifier failure to a SARIF result with the rule id as `ruleId`. `vetra explain ERR_INTERP_BYTECODE_VERIFY` prints the long form; `vetra explain V11.02` for rule ids is a further proposal.

# 10. Examples

```text
# produce a canonical, deterministic module at -O1 for release, with remapped paths
vetrac emit-vbf demo_sum.vtra -O1 --profile=$release --deterministic --remap-path-prefix=$PWD=/src -o demo_sum.vbf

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
vetra vbf link app.vbf net.vbf util.vbf -o app.all.vbf --entry main
```

# 11. Cross-Links

[`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) · [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) · [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) · [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../vdk/2-tool-catalog-and-command-line-reference.md`](../vdk/2-tool-catalog-and-command-line-reference.md)
