# VC: PROPOSED CLI COMMANDS (`vetra vc`) FOR TRANSCRIPTION BY THE CLI DOCUMENTATION

- **NOTE**: The **one file** that collects every proposed VC command, for the CLI documentation owner to transcribe into [`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md) (the `docs/cli` files are owned by the CLI agent and are **not edited here**). The DCVBF commands are in [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md). Conventions are those of the existing seal and key commands ([`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md)): global flags (`--json`, `-q`, `-v`), `<key-ref>` (alias, `key_id`, or a `.vkey`/VC file), `--dry-run`, `-o`, `--yes`, `--fingerprint` pinning, restrict-only trust files.
- **NOTE (status)**: DESIGN; CLI integration id **R10-DCV-13**. The key commands `vetra keys ...` of [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md) Section 4.2 stay; `vetra keys enroll` calls `vetra vc issue` internally.

## Table of Contents

1. [Command Overview](#1-command-overview)
2. [`vetra vc issue`](#2-vetra-vc-issue)
3. [`vetra vc verify`](#3-vetra-vc-verify)
4. [`vetra vc revoke`](#4-vetra-vc-revoke)
5. [`vetra vc show`](#5-vetra-vc-show)
6. [`vetra vc export`](#6-vetra-vc-export)
7. [`vetra vc csr`, `import`, `list`](#7-vetra-vc-csr-import-list)
8. [`vetra vc vrl`](#8-vetra-vc-vrl)
9. [Configuration Keys](#9-configuration-keys)
10. [Exit Codes and Errors](#10-exit-codes-and-errors)
11. [Examples](#11-examples)
12. [Cross-Links](#12-cross-links)

---

# 1. Command Overview

| Command | Purpose | Needs a private key | Class |
| :--- | :--- | :-: | :--- |
| `vetra vc issue` | sign a VC from a CSR (or self-issue) | issuer key | `ASYNC` |
| `vetra vc verify` | validate a VC or chain for a purpose | no | `SYNC` |
| `vetra vc revoke` | add a revocation (serial or key) and optionally build a `VRL` | issuer key | `ASYNC` |
| `vetra vc show` | print a VC in readable form | no | `SYNC` |
| `vetra vc export` | write a VC (binary or armor), or a chain | no | `SYNC` |
| `vetra vc csr` | create a certificate request | subject key | `ASYNC` |
| `vetra vc import` | install a VC into the key store or trust store | no | `ASYNC` |
| `vetra vc list` | list installed VCs with validity and status | no | `SYNC` |
| `vetra vc vrl` | build, verify, import, show revocation lists | issuer key for `build` | `ASYNC` |

# 2. `vetra vc issue`

```text
vetra vc issue (--csr=<file.vcsr> | --self) --issuer=<key-ref> [--issuer-vc=<file.vc>]
               [--scopes=<s,...>] [--constraint=<name=value>]... [--name=<text>] [--path-len=<n>]
               [--valid-from=<date|now>] [--valid-for=<dur>] [--not-after=<date>]
               [--approve-with=<approval-file>]... [--reason=<text>]
               [--format=bin|armor] [-o <out.vc>] [--dry-run] [--json]
```

| Option | Meaning |
| :--- | :--- |
| `--csr` / `--self` | the request to sign, or a self-issued VC for the issuer's own key (public bundle, `.vkey` replacement) |
| `--issuer` | the CA key (key store alias or HSM reference); the key never leaves the store |
| `--issuer-vc` | the issuer's own VC chain, so the tool checks the new VC's narrowing; optional when installed |
| `--scopes` | granted scopes (seal names or snake-case aliases); must be a subset of the request and of the issuer's |
| `--constraint` | `product_prefixes=...`, `name_permit=...`, `recovery_modules=...`, `recovery_publishers=...`, `recovery_hashes=...`, `recovery_max_tier=1\|2`, `recovery_approvals=<k>:<key_id>,...`, `recovery_approver`, `enc_key=<hex>` (repeatable) |
| `--valid-for` | duration; default per [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) Section 8 for the scope |
| `--approve-with` | the second approver's statement for `source-recovery` and sensitive scopes when policy `vc.issue.recovery: approve` |
| `--reason` | recorded in the issuer ledger and audit |

Validation: unknown scope is `ERR_CLI_BAD_FLAG`; `--csr` with `--self` is `ERR_CLI_BAD_FLAG`; policy failures are `VcError` (`ERR_VC_ISSUANCE_DENIED`, `ERR_VC_APPROVAL_REQUIRED`, `ERR_VC_CSR_INVALID`). The command prints `serial`, `cert_id`, `not_after` and the effective scopes.

# 3. `vetra vc verify`

```text
vetra vc verify <vc-file>... [--purpose=<scope>] [--module=<path>] [--publisher=<key_id>] [--plain-core-hash=<hex>]
                [--tier=1|2] [--subject=<key-ref>] [--authority=<key-ref>] [--at=<date>]
                [--trust=<file>] [--vrl=<file>]... [--revocation=strict|soft] [--chain-only]
                [--warn-separation] [--json]
```

Runs the validation algorithm of [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) Section 6 and prints the chain, the effective scopes and constraints, `valid_until`, revocation age and warnings. `--at` sets the validation time for audits (not for recovery operations, which always use the current time). `--chain-only` stops after step 8 (no revocation, no purpose). Exit `0` valid; `1` invalid with the `VcError`; `65` for signature, trust or revocation class errors (R9-CLI-14, RESOLVED).

# 4. `vetra vc revoke`

```text
vetra vc revoke (--serial=<hex> --issuer-key-id=<hex> | --key=<key-ref|hex>) --issuer=<key-ref>
                [--reason=unspecified|key_compromise|superseded|cessation|privilege_withdrawn]
                [--revoked-at=<date>] [--local-only] [--build-vrl -o <out.vrl>] [--yes]
```

`--local-only` writes only the `revoked[]` list of the installation `trust.yml` (immediate, local); without it the tool appends to the issuer ledger and, with `--build-vrl`, produces a signed `VRL` with the next `epoch` ([`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md)). Requires confirmation (`--yes` for scripts).

# 5. `vetra vc show`

```text
vetra vc show <vc-file|key_id|serial> [--json] [--raw] [--pem]
```

Prints version, serial, subject and issuer names and keys, key ids, fingerprints, validity, scopes (both spellings), `path_len`, constraints, `cert_id`, and the signature status against the store. `--raw` prints the TLV table; `--pem` prints the armor.

# 6. `vetra vc export`

```text
vetra vc export <vc-file|key_id|serial> [--format=bin|armor] [--chain] [-o <file>]
```

Writes the VC (or the whole chain leaf first with `--chain`). A VC is public data; no secret is involved.

# 7. `vetra vc csr`, `import`, `list`

```text
vetra vc csr    --key=<key-ref> --name=<text> --scopes=<s,...> [--constraint=<name=value>]... [--format=bin|armor] [-o <file.vcsr>]
vetra vc import <vc-file>... [--trust] [--alias=<name>] [--fingerprint=<hex>] [--yes]
vetra vc list   [--scope=<s>] [--expiring=<dur>] [--revoked] [--json]
```

`csr` signs with the subject key through the key store (proof of possession). `import` installs a VC next to its key; `--trust` additionally adds the **subject key as an anchor or organization** in `trust.yml` after an explicit fingerprint confirmation (the first-trust rule of [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5). `list` shows validity and `expiring` warns.

# 8. `vetra vc vrl`

```text
vetra vc vrl build  --issuer=<key-ref> [--add-serial=<hex>]... [--add-key=<key-ref|hex>]... [--next-update=<dur>] -o <out.vrl>
vetra vc vrl verify <file.vrl> [--trust=<file>] [--json]
vetra vc vrl import <file.vrl> [--trust=<file>] [--yes]
vetra vc vrl show   <file.vrl|installed> [--json]
```

`import` checks the signature, the issuer's right to revoke and that the `epoch` is not lower than the stored one.

# 9. Configuration Keys

Proposals under the `seal.yml` policy mechanism (R7-SEAL-04): `vc.default_validity.publisher|installation|ca|recovery`, `vc.issue.recovery`, `vc.issue.sensitive`, `vc.issue.recovery_unconstrained`, `vc.require_enc_key`, `vc.clock_skew`, `vc.cache_ttl`, `vc.expiry_warning`, `vc.recovery_user_presence`, `vc.approval_single_use`, `vc.ca_may_use_scopes` (defaults in the files that define them, principally [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) Section 8).

# 10. Exit Codes and Errors

| Situation | Entry | Exit |
| :--- | :--- | :-: |
| bad flag or argument | `ERR_CLI_BAD_FLAG` | `2` |
| input is not a VC, CSR or `VRL` (bad magic) | `ERR_CLI_EXEC_BINARY_INVALID` | `2` |
| `VcError` of structure, chain, validity, scope class | [`19-vc-error-enum.md`](19-vc-error-enum.md) | `1` |
| `VcError` of signature, trust, revocation class (`ERR_VC_SIGNATURE_INVALID`, `ERR_VC_ISSUER_UNKNOWN`, `ERR_VC_REVOKED`, `ERR_VC_TRUST_STORE`) | same | `65` |
| key store failure | `ERR_VC_KEY_UNAVAILABLE` | `1` |
| interrupted | none | `130` |

Rule (R9-CLI-14, RESOLVED): signature, trust and revocation failures of sealed, DCVBF and VC inputs exit with `65`, the image-launcher rejection status already used by the seal set and the CLI, because `8` is reserved for the registry and network class (registry, offline and download failures keep `8`). The smallest applicable class wins, as in the CLI table; signal exits win.

# 11. Examples

```text
# a recovery officer asks for a certificate
vetra vc csr --key=officer --name="Acme Recovery Officer" --scopes=source-recovery,seal-recipient \
             --constraint=recovery_modules=demo_sum --constraint=recovery_max_tier=2 -o officer.vcsr

# the organization CA issues it (second approval required by policy)
vetra vc issue --csr=officer.vcsr --issuer=acme-ca --valid-for=30d --approve-with=second.approval -o officer.vc

# check it for a recovery of demo_sum
vetra vc verify officer.vc --purpose=source-recovery --module=demo_sum --tier=2 --authority=acme-ca

# revoke and publish
vetra vc revoke --serial=59fe540bdd30885049529523762a84b6 --issuer-key-id=d5b55f45b90a7b2195b79877dd2c3fbe \
                --issuer=acme-ca --reason=key_compromise --build-vrl -o acme.vrl --yes
```

# 12. Cross-Links

[`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) · [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md) · [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) · [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md)
