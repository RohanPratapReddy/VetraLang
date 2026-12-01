# DCVBF: PROPOSED CLI COMMANDS (`vetra dcvbf`) FOR TRANSCRIPTION BY THE CLI DOCUMENTATION

- **NOTE**: This is the **one file** that collects every proposed DCVBF command, for the CLI documentation owner to transcribe into [`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md) (the `docs/cli` files are owned by the CLI agent and are **not edited here**). The commands of the VC (`vetra vc ...`) are in [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md). Option conventions are those of the existing CLI: global flags (`--json`, `--message-format`, `-q`, `-v`, `--profile`, `--target`), `--dry-run`, `-o`, key references (`<key-ref>` = alias, `key_id` or `.vkey`/VC file), the seal options of [`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) and the exit-code classes of the CLI architecture document.
- **NOTE (status)**: DESIGN; ids `R10-DCV-nn` and `R14-DCV2-nn` ([`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md)); proposed CLI integration id: **R10-DCV-13** (CLI transcription).
- **NOTE (version 2)**: the commands work on DCVBF 2.0: a module has **no names** in its core, so every name the commands print comes from the recovery sections (the name table `RNAM` keyed by uid and the tier 1 text stream `RTX1`); `emit` writes the sections `RSRC` to `RTX2` (kinds 50 to 59), the two text streams always with VLZ; sizes in the examples are those measured by the prototype ([`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md)). The prototype toolchain implements no `vetra` command: the commands below are design.

## Table of Contents

1. [Command Overview](#1-command-overview)
2. [`vetra dcvbf emit`](#2-vetra-dcvbf-emit)
3. [`vetra dcvbf decompile`](#3-vetra-dcvbf-decompile)
4. [`vetra dcvbf inspect`](#4-vetra-dcvbf-inspect)
5. [`vetra dcvbf verify`](#5-vetra-dcvbf-verify)
6. [`vetra dcvbf strip-recovery`](#6-vetra-dcvbf-strip-recovery)
7. [`vetra dcvbf rewrap` and `approve`](#7-vetra-dcvbf-rewrap-and-approve)
8. [Seal Option Additions](#8-seal-option-additions)
9. [Configuration Keys and Policy](#9-configuration-keys-and-policy)
10. [Exit Codes and Errors](#10-exit-codes-and-errors)
11. [Examples](#11-examples)
12. [Cross-Links](#12-cross-links)

---

# 1. Command Overview

| Command | Purpose | Needs a key | Execution class |
| :--- | :--- | :-: | :--- |
| `vetra dcvbf emit` | compile sources into a DCVBF module with recovery sections | no (wraps to public keys) | `ASYNC` |
| `vetra dcvbf decompile` | back-convert a DCVBF module or sealed container to source | **yes**, plus a VC | `ASYNC` |
| `vetra dcvbf inspect` | print the cleartext structure | no | `SYNC` |
| `vetra dcvbf verify` | verify structure, hashes, check 18; optionally decrypt and verify fidelity | only for `--decrypt` | `ASYNC` |
| `vetra dcvbf strip-recovery` | convert to plain VBF, irreversibly | no | `SYNC` |
| `vetra dcvbf rewrap` | add or remove recovery recipients | yes (key material holder) | `ASYNC` |
| `vetra dcvbf approve` | an approver contributes a share (dual control) | yes (approver) | `ASYNC` |

Reference compiler (`compl`): `--ssa` promotes the frame slots whose address is never taken to values with block parameters (the module is smaller; off by default); the tree sections are written by default with `--emit-dcvbf` (`--no-tree` leaves them out; `--emit-tree` is the old spelling of the default), the source tree sections `RMAP`, `RTRV`, `RLIT`, `RAST`, `RIMP`, `RRES`; `--tree-check FILE...` round trips files through the classifier, the tree, the canonical printer, the layout script, the sections and the decoder, and prints the schema each file got (`--print` shows the canonical text). See [`26-compl-implementation-decisions.md`](26-compl-implementation-decisions.md) Section 5.

Compiler front door equivalent: `vetrac emit-dcvbf` (same options as `emit`), analogous to `vetrac emit-vbf` ([`../vbf/19-tooling-and-cli-commands.md`](../vbf/19-tooling-and-cli-commands.md)). File extension for DCVBF modules: `.vbf` is valid (format identity is bit 12, not the extension); the conventional extension `.dcvbf` is **PENDING CONVENTION (R10-DCV-07)**.

# 2. `vetra dcvbf emit`

```text
vetra dcvbf emit <source|package>... [-o <out.dcvbf>] [-O<n>] [--profile=<p>] [--deterministic]
                 [--fidelity=semantic|canonical|byte_identical] [--policy=recoverable|never]
                 [--recipient=<vc-file>[:tier=1|2]]... [--author-recipient=<auto|none>]
                 [--share-recipient=<vc-file>]... [--threshold=<k>] [--service-recipient=<vc-file>]
                 [--authority=<key-ref>] [--trust=<file>] [--revocation=strict|soft]
                 [--seg-size-log2=<12..24>] [--inner-compress=on|off] [--text-dictionary=1|0]
                 [--remap-path-prefix=<from>=<to>] [--dry-run] [--json]
```

| Option | Type | Default | Meaning |
| :--- | :--- | :-: | :--- |
| `--fidelity` | enum | `semantic` until `fmt_ident` exists (R10-DCV-02), then `canonical` | the level the writer claims **and verifies** ([`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md)) |
| `--policy` | enum | `recoverable` | `DCVM.recovery_policy` (`never` = 0) |
| `--recipient` | VC file with optional tier | none | a direct recovery wrap; the VC is validated at emission ([`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) Section 2 step 9); tier defaults to the VC `recovery_max_tier` |
| `--author-recipient` | enum | `auto` | add the signer's own VC key as a tier 2 recipient (recommended; `none` makes loss of all other keys fatal) |
| `--share-recipient`, `--threshold` | VC files, integer | none | dual control: tier 2 key split in `n` shares for the given approvers, `k` needed |
| `--service-recipient` | VC file | none | a service wrap |
| `--authority` | key-ref | `seal.recovery_authority` | `DCVM.recovery_authority` |
| `--trust` | path | `conf/policy/trust.yml` | trust file for validating recipient VCs |
| `--seg-size-log2`, `--inner-compress` | integer, enum | `16`, `on` | segmenting; `--inner-compress` applies to the structure sections (`RAST`, `RMAP` and the others: VLZ with `props 0x00`, stored only when smaller than the raw bytes, [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) Section 6); the text streams `RTX1` and `RTX2` are **always** VLZ |
| `--text-dictionary` | `1` or `0` | `1` | VLZ `dict_id` of `RTX1` (`1`: the frozen public-names dictionary; `0`: none; the tier 1 stream of `convert.vtra` is then 338 instead of 308 bytes); `RTX2` follows (`dict_id 2` or `0`) |
| `--remap-path-prefix` | `from=to` | none | same meaning as for VBF; logical file names only, no host path is recorded |

Rules: a policy `recoverable` with no recipient and `--author-recipient=none` is `ERR_DCV_NO_WRAP`; `--recipient` without `source-recovery` scope is refused (`ERR_DCV_RECOVERY_DENIED`, cause `ERR_VC_USAGE_DENIED`); the command prints the `plain_core_hash`, the DCVBF `core_hash`, the `dcvbf_extra_hash`, the claimed fidelity, the `core_uid_count` and the plaintext and stored size of every recovery section (for the `demo_sum` example: 384 bytes of recovery plaintext for a 156-byte core, [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md)). A source that uses alias spellings (`i32`, `while`) needs `--fidelity=byte_identical` to get the original text back, because the canonical formatter normalizes them (11 layout operations for `demo_sum`); `--fidelity=canonical` returns the normalized text.

# 3. `vetra dcvbf decompile`

```text
vetra dcvbf decompile <module|container> -o <dir> [--vc=<file>]... [--chain=<file>]...
                      [--key=<key-ref>] [--tier=1|2] [--print=source|names|map]
                      [--verify=full|skip] [--accept-lower-level] [--approval=<file>]...
                      [--trust=<file>] [--revocation=strict|soft] [--audit-log=<path>]
                      [--seal-grant=<file>] [--stdout] [--json]
```

| Option | Meaning |
| :--- | :--- |
| `--vc`, `--chain` | the presenter's VC and intermediate certificates (optional when installed in the key store) |
| `--key` | the private key reference; the key itself never leaves the key store or the agent ([`../seal/8-hardening-and-key-stores.md`](../seal/8-hardening-and-key-stores.md)) |
| `--tier` | highest tier requested (default: the highest the VC allows) |
| `--print` | `source` writes files under `-o`; `names` prints the name table from tier 1 as `uid role name` rows (the names are keyed by **uid**: `0 function sum_to`, `3 value n`, `5 value acc`, `6 value i`, `13 module-segment demo_sum` for the example module), with positions from `RMAP`; `map` prints the source map |
| `--verify` | `full` runs the checks of [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) Section 5 (default); `skip` skips recompilation and fidelity checks and says so in the output header and the audit entry |
| `--accept-lower-level` | permit output at a lower fidelity than claimed (header in every file) |
| `--approval` | approval files from `vetra dcvbf approve` (dual control) |
| `--audit-log` | local audit log path when no seal agent is present; with the agent the seal audit log is used |
| `--stdout` | print to standard output instead of files (single file only) |

For a sealed container the command goes through the seal agent; `-o` is honoured only when the export rules allow writing recovered source to disk ([`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 7.5). **There is no option to skip authorization or auditing.**

# 4. `vetra dcvbf inspect`

```text
vetra dcvbf inspect <module|container> [--json] [--wraps] [--sections]
```

Prints the cleartext `DCVM` (versions, suite, policy, fidelity, features including `INNER_VLZ`, `rec_id`, `plain_core_hash`, `recovery_authority`, sections with kind, tier, `inner_comp`, `enc_len`, `raw_len`; the text streams `RTX1` and `RTX2` appear as kinds 58 and 59 with their lengths), the wrap records' `recipient_key_id`, tier and kind (never key material), the three hashes, and findings such as "policy 1 but no wraps". Never prints plaintext or keys: a name of the module is not available without a tier 1 key, because the core holds none.

When inspecting or emitting modules under the **Unified 64-Bit (8-Byte) Word Framing** (`[Byte 7 MSB Classifier:8 | Bytes 6..4 Header:24 | Bytes 3..0 Payload/IDs:32]`), `inspect` and `verify` also recognize the `0x81` (DCVBF comments/docstrings/trivia: `RTRV`/`RLIT`/`RSRC`/`RTX2`), `0x82` (dynamic packages), `0x83` (dynamic imports), and `0x84` (dynamic modules & containers) word classifiers alongside UVCF bulk storage and compression wrappers (`domain 26 subtype 3`, `N = 64` for `INOD`/`ELNK` DAG arrays, `CNST`/`DATA`, and `RTX1`/`RTX2` text runs under `compressed=1`/`encrypted=1`/`sealed=1`; see [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)).

# 5. `vetra dcvbf verify`

```text
vetra dcvbf verify <module|container> [--level=hashes|structure|recovery] [--decrypt --key=<key-ref> --vc=<file>] [--json]
```

| Level | Runs |
| :--- | :--- |
| `hashes` | VBF check 1 only plus the leaf hashes of 48 to 63 |
| `structure` | VBF checks 1 to 17 |
| `recovery` (default) | checks 1 to 18 |
| with `--decrypt` | additionally steps 4 to 11 of the decompiler without writing output (including the decode of both VLZ text streams, the segment counts of the text layout and the uid-keyed consistency rules of [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 11); audited like `decompile` |

# 6. `vetra dcvbf strip-recovery`

```text
vetra dcvbf strip-recovery <in.dcvbf> -o <out.vbf> [--keep-debug] [--json]
```

Produces the plain projection ([`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md)); irreversible; prints `plain_core_hash` and confirms the output `core_hash` equals it. `vetra vbf strip` refuses DCVBF modules.

# 7. `vetra dcvbf rewrap` and `approve`

```text
vetra dcvbf rewrap  <module|container> (--add-recipient=<vc-file>[:tier=1|2] | --remove-recipient=<key_id>)
                    --key=<key-ref> [--vc=<file>] [-o <out>] [--trust=<file>]
vetra dcvbf approve <module|container> --key=<key-ref> --vc=<file> --for=<requester-vc-file> -o <approval-file>
```

`rewrap` edits only unsigned wrap records (container records for sealed payloads, `DCVW` otherwise); the new recipient's VC is validated exactly as at emission. `approve` is the approver's step in dual control: the share the approver can open is re-wrapped to the requester; its file format is **PENDING CONVENTION (R10-DCV-04)**.

# 8. Seal Option Additions

| Option | Meaning |
| :--- | :--- |
| `vetra seal ... --seal-payload=dcvbf` | already defined by the seal set; the payload must be a DCVBF module (`--payload-from <file.dcvbf>`) |
| `--seal-recovery-authority=<key-ref>` | already defined; must equal `DCVM.recovery_authority` or zero |
| `vetra seal rewrap --recovery ...` | requested in [`11-relation-to-sealing.md`](11-relation-to-sealing.md) Section 8: edit container recovery-wrap records |

# 9. Configuration Keys and Policy

| Key | Type | Default | Meaning |
| :--- | :--- | :-: | :--- |
| `dcvbf.default_fidelity` | enum | `semantic` | default for `--fidelity` |
| `dcvbf.require_author_recipient` | bool | `true` | refuse emission without an author recipient |
| `dcvbf.audit_log` | path | `SEALROOT/audit/seal.log` with the agent, else `.vetra/dcvbf-audit.log` | where recovery entries go |
| `dcvbf.verify_recompile` | bool | `true` | recompilation check on `decompile` |
| `seal.allow_source_recovery` | bool | `false` | already defined by the seal set |

These keys are proposals under R7-SEAL-04's `seal.yml` mechanism ([`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) Section 5).

# 10. Exit Codes and Errors

| Situation | Entry | Exit |
| :--- | :--- | :-: |
| bad flag or argument | `ERR_CLI_BAD_FLAG` | `2` |
| input is not a VBF or DCVBF container | `ERR_CLI_EXEC_BINARY_INVALID` | `2` |
| `DcvbfError` of any kind | [`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md) | `1` |
| `VcError` of signature, trust or revocation class as cause (`ERR_VC_SIGNATURE_INVALID`, `ERR_VC_ISSUER_UNKNOWN`, `ERR_VC_REVOKED`, `ERR_VC_TRUST_STORE`) | [`../seal/19-vc-error-enum.md`](../seal/19-vc-error-enum.md) | `65` |
| `VcError` of structure, chain, validity or scope class as cause | [`../seal/19-vc-error-enum.md`](../seal/19-vc-error-enum.md) | `1` |
| `inspect` finding "recovery policy 1 without wraps" with `--exit-code` | none | `4` |
| interrupted | none | `130` |

Rule (R9-CLI-14, RESOLVED): signature, trust and revocation failures of sealed, DCVBF and VC inputs exit with `65`, the image-launcher rejection status already used by the seal set and the CLI, because `8` is reserved for the registry and network class (registry, offline and download failures keep `8`). The smallest applicable class wins, as in the CLI table; signal exits win.

# 11. Examples

```text
# emit for an author and an auditor (tier 2) and a debugger service (tier 1)
vetra dcvbf emit demo_sum.vtra -O1 --profile=$release --deterministic \
   --recipient=auditor.vc:tier=2 --recipient=symbols.vc:tier=1 --fidelity=byte_identical -o demo_sum.dcvbf

# lower it like any VBF module (no VC)
vetra vbf lower demo_sum.dcvbf --target aarch64-apple-darwin --emit=bin -o demo_sum.arm64

# back-convert with a certificate
vetra dcvbf decompile demo_sum.dcvbf --vc=auditor.vc --key=auditor -o recovered/

# give a plain module to a registry (the output is the 156-byte plain module, core_hash fe299cd4...)
vetra dcvbf strip-recovery demo_sum.dcvbf -o demo_sum.vbf
```

# 12. Cross-Links

[`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md) · [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md) · [`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) · [`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md)
