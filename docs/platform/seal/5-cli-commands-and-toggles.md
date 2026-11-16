# VETRA CODE SEALING: CLI COMMANDS, TOGGLES, CONFIGURATION AND POLICY (COMPLETE PROPOSED SURFACE)

- **NOTE**: This file is the **single complete list** of the command-line surface proposed for code sealing, written so that the owner of `docs/cli/` can transcribe it exactly: commands, options, configuration keys, environment variables, exit statuses, registry codes and examples. The seal set does **not** edit `docs/cli/`; nothing here is defined in the CLI documents yet, so every item is **PENDING CONVENTION (R7-SEAL-02 commands and flags, R7-SEAL-03 environment variables, R7-SEAL-04 configuration and policy keys)**.
- **NOTE (conventions reused)**: option grammar, flag resolution order, repeatable list flags, `--json`, `--offline`, `--strict` and exit-status rules are those of [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Sections 1, 5 and 6 and [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) Sections 1, 2 and 7. A flag given twice is `ERR_CLI_BAD_FLAG` (exit `2`) except list flags; unknown flags are never ignored.
- **NOTE (status)**: DESIGN. Nothing here exists in the implemented tools; `vmtool rehash` of the VVM slice is a different command (Section 10).
- **NOTE (defaults)**: **everything is off by default.** No flag, key or environment variable of this file is needed for ordinary local work.

## Table of Contents

1. [The Three Scopes and the Toggle Flag](#1-the-three-scopes-and-the-toggle-flag)
2. [Producer Options (Build Side)](#2-producer-options-build-side)
3. [Consumer Options (Run, Debug, Load Side)](#3-consumer-options-run-debug-load-side)
4. [Commands](#4-commands)
5. [Configuration Keys](#5-configuration-keys)
6. [Policy File and the Floor Rule](#6-policy-file-and-the-floor-rule)
7. [Environment Variables](#7-environment-variables)
8. [Resolution Order and Toggling Rules](#8-resolution-order-and-toggling-rules)
9. [Exit Statuses and Registry Codes](#9-exit-statuses-and-registry-codes)
10. [Name Clashes and Notes for the CLI Owner](#10-name-clashes-and-notes-for-the-cli-owner)
11. [Examples](#11-examples)
12. [Cross-Links](#12-cross-links)

---

# 1. The Three Scopes and the Toggle Flag

| Flag | Values | Default | Meaning |
| :--- | :--- | :-: | :--- |
| **`--seal=<list>`** | `off`, or a comma list of `internal`, `share`, `cross` (repeatable, merged) | `off` | switches the scopes of [`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) Section 4.2 on for this invocation; `off` cannot be combined with other values (`ERR_CLI_BAD_FLAG`) |
| **`--no-seal`** | boolean | n/a | same as `--seal=off`; allowed only where policy permits (Section 6) |

| Scope | What it switches on | Producer side | Consumer side |
| :--- | :--- | :--- | :--- |
| `internal` | signature (and, if a mode requires it, encryption) between components of one installation | `vetra build` signs with the installation key (mode `sign` unless `--seal-mode=seal`) | compiler, interpreter, executor and debugger require a valid signature from a local trusted signer |
| `share` | creation of artifacts for other installations; refusal of unsigned foreign code | `vetra build` produces sealed containers for named recipients (needs `--seal-recipient` or a configured default) | tools refuse unsigned artifacts that did not originate locally (`ERR_SEAL_NOT_SEALED`) |
| `cross` | acceptance of containers built for another OS or CPU | fat containers with a portable payload (`--seal-targets`) | the VRE rematerializes a container whose target list lacks the local target |

Rules specific to the toggles:

1. The three scopes are independent; `--seal=internal` does not imply `share`.
2. **Turning on `share` or `cross` must be explicit**: only the flag `--seal=...`, the configuration key, or the environment variable can do it; a build file, a package manifest or an artifact **cannot** switch them on by itself (`ERR_CLI_BAD_FLAG` if `registrar.pkg.yml` attempts it; the project may only *request* via `seal.require` that the CI invocation set the flag).
3. A flag can turn a scope on but cannot turn it off below the **policy floor** (Section 6).
4. `--seal` on a command that has no seal behavior (`vetra fmt`) is accepted and ignored with the warning `W_CLI_SEAL_IGNORED`.

---

# 2. Producer Options (Build Side)

For `vetra build`, `vetra run` (implicit build), `vetrac compile`, `vetrac link`, and `vetra make` rules. (`vetra` options below also accepted by `vetrac` where noted.)

| Option | Type and values | Default | Meaning |
| :--- | :--- | :-: | :--- |
| `--seal-mode=<sign\|seal>` | enum | `seal` when `share` or `cross` is on, `sign` when only `internal` is on | artifact mode ([`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) Section 4.1) |
| `--seal-sign-with=<key-ref>` | key reference (Section 4.3): `ik` (installation key), a `key_id` hex prefix, an alias, or `pkcs11:<uri>` | `ik` | the publisher key |
| `--seal-recipient=<key-ref>` | repeatable; alias, `key_id`, `group:<id>`, or a `.vkey` path | none; the signer is always added | who can decrypt; required with `share` unless `seal.default_recipients` is set |
| `--seal-recovery=<key-ref>` | alias or `.vkey` | `seal.recovery_recipient` | adds a recovery wrap |
| `--seal-targets=<triple[,triple...]>` | list of target triples | the build target | machine slices embedded in the fat container |
| `--seal-payload=<vbf\|dcvbf\|source\|none>` | enum | `vbf` | portable payload: a VBF module (default, no source recovery), a DCVBF module (VBF plus sections recoverable to source only with a Vetra Certificate), embedded source, or none (then the container runs only on the listed targets) |
| `--seal-expire=<dur\|date>` | duration (`90d`) or RFC 3339 date | none | manifest `not_after` |
| `--seal-recovery-authority=<key-ref>` | alias, `key_id` or `.vkey` | `seal.recovery_authority` | with `--seal-payload=dcvbf`: the organization whose VC chain may authorize source recovery (manifest tag `0017`) |
| `--seal-counter=<u64\|auto>` | integer | `auto` | `release_counter`; `auto` takes the next value of the signer and product |
| `--seal-deterministic` | boolean | off | deterministic sealing ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 9); the VBF payload must use the VLZ reference encoder (`--compress=vlz`) or no compression, so that the stored module bytes are reproducible ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 5.4) |
| `--seal-stub=<auto\|none>` | enum | `auto` | native wrapper stub for PE, ELF, Mach-O outputs (`none` produces a `.vseal` file) |
| `--seal-interface` | boolean | off | embed a cleartext `INTERFACE` section for dependents |
| `--seal-symbols=<none\|granted\|clear>` | enum | `granted` | `DEBUG_SYMBOLS`: omit, encrypted with `GRANT_REQUIRED`, or cleartext |
| `-o <path>` | path | usual output | output path; with `--seal-stub=none` the extension `.vseal` is added |

Validation: `--seal-recipient` with `--seal-mode=sign` is `ERR_CLI_BAD_FLAG`; `--seal-targets` without `cross` or `share` is a warning; unknown triple is `ERR_CLI_BAD_TARGET_TRIPLE`; an unwritable output is `ERR_CLI_OUTPUT_PATH_INVALID`; a missing signing key is `ERR_SEAL_KEYSTORE_UNAVAILABLE`.

---

# 3. Consumer Options (Run, Debug, Load Side)

For `vetra run`, `vetra exec`, `vetra debug`, `vetra load_from checkpoint`, `vre run`, `vmtool`-style launchers, `vetra repl --load`.

| Option | Type and values | Default | Meaning |
| :--- | :--- | :-: | :--- |
| `--seal=<list>` | as Section 1 | `off` | scopes enforced when loading |
| `--seal-trust=<file>` | path | `conf/policy/trust.yml` | alternate trust file; **restrict-only** (cannot add trust above the installation file unless `seal.allow_user_trust`) |
| `--seal-revocation=<strict\|soft>` | enum | `soft` | see [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 8 |
| `--seal-verify-order=<strict\|streaming>` | enum | `strict` | `streaming` starts decrypting segments while the whole-section hash completes (for sections larger than 64 MiB; [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 5) |
| `--seal-cache=<on\|off\|readonly>` | enum | `on` | use or bypass the rematerialization cache ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) Section 12); `off` rebuilds every run |
| `--seal-grant=<file>` | path | none | a debug or export grant ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 7) |
| `--seal-wait=<dur>` | duration | `30s` | how long to wait for a concurrent rematerialization of the same input before `ERR_SEAL_LOCK_TIMEOUT` |

There is **no option to skip verification** when a scope is on, consistent with the VVM statement that no `no-verify` flag exists ([`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) Section 11, statement 2). `--require-signed` of the VVM launcher is equivalent to `--seal=internal` for images and remains as its VVM-level spelling.

---

# 4. Commands

All commands accept the global flags of the CLI architecture document and, where useful, `--json`. Execution class: `ASYNC` (the CLI awaits a `$handle`).

## 4.1 `vetra seal`

```text
vetra seal <artifact> [-o <out>] [--seal-mode=sign|seal] [--seal-sign-with=<key-ref>]
           [--seal-recipient=<key-ref>]... [--seal-targets=<t>,...] [--seal-payload=vbf|dcvbf|source|none]
           [--seal-expire=<dur|date>] [--seal-counter=<u64|auto>] [--seal-deterministic] [--dry-run]
vetra seal verify  <artifact|container> [--plaintext-hashes] [--seal-trust=<file>] [--seal-revocation=strict|soft] [--json]
vetra seal inspect <artifact|container> [--json]          # prints metadata only; never keys, never plaintext
vetra seal rewrap  <container> (--add-recipient <key-ref> | --replace-recipient <old> <new>) [-o <out>]
vetra seal rewrap  <container> --recovery (--add-recipient <vc-file>[:tier=1|2] | --remove-recipient <key_id>) --key=<key-ref> [--vc=<file>] [--trust=<file>] [-o <out>]
vetra seal materialize <container> [--target=<triple>] [--seal-cache=on|off] [--dry-run]
vetra seal cache   (list | verify | prune [--older-than <dur>] [--invalid] | purge)
vetra seal audit   [--since <dur>] [--json]
vetra seal export  <container> [--what=payload|source] --seal-grant=<file> -o <out>   # gated; `source` needs a VC (verification file Section 7.5)
```

| Subcommand | Behavior | Needs the agent |
| :--- | :--- | :-: |
| `vetra seal <artifact>` | seals an existing build output (a `.vmar`, an executable, a library) without rebuilding; the portable payload must be supplied by the build (`--payload-from <vbf-file>`) or the command refuses a `cross` target | signing: yes |
| `verify` | structure, signature, trust, expiry, rollback, scope; with `--plaintext-hashes` and a key, also decrypts and compares `pt_sha256`; prints the checked facts | no (public), yes for `--plaintext-hashes` |
| `inspect` | cleartext manifest fields, targets, sections, signers, recipients' `key_id`s, flags | no |
| `rewrap` | adds or replaces a recipient wrap; atomic file rewrite | yes |
| `rewrap --recovery` | edits the **container-level recovery-wrap records** of a sealed DCVBF container (`payload_kind` 3, [`3-container-format.md`](3-container-format.md) Section 6.1): adds a recipient (its VC is validated exactly as at emission, scope `source-recovery`) or removes a record; only the unsigned records and the `rwrap_count` header field change, so the signature stays valid and the publisher key is not needed; the caller must hold the recovery key material (`--key`, a key store reference, never a file with a private key); refused on a container whose flag `RECOVERY_WRAPS` is clear (`ERR_SEAL_CONTAINER_INVALID`) or whose payload is not DCVBF; the same command for an unsealed module is `vetra dcvbf rewrap` ([`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) Section 7); definition of the option set: **PENDING CONVENTION (R7-SEAL-03, CLI transcription R10-DCV-13)** | yes |
| `materialize` | runs the rematerialization transaction and commits the local artifact to the cache without running it; prints the cache key | yes |
| `cache` | lists entries with key, target, signer, size, age, validity; `verify` re-checks records; `prune` and `purge` delete | yes |
| `audit` | prints the audit log (no secrets) | yes |
| `export` | decrypts the portable payload to a file in clear, requires an explicit export grant and policy `seal.allow_export` | yes |

Plain **unseal back to a normal artifact** is deliberately not a command: `export` of the portable payload under a grant is the only decrypt-to-disk path ([Section 6](#6-policy-file-and-the-floor-rule)).

## 4.2 `vetra keys`

```text
vetra keys init            [--scope system|user] [--backend auto|tpm|enclave|dpapi|cng|keyring|file]   # normally done by the installer
vetra keys show            [--json]                       # installation key: key_id, fingerprint, backend, guarantee level, created
vetra keys list            [--purpose seal-sign|seal-recipient|native|image] [--json]
vetra keys export-public   [-o <file.vkey>] [--name <text>]
vetra keys import-public   <file.vkey> --purpose <p> [--alias <name>] [--fingerprint <hex>]
vetra keys trust           <file.vkey|key_id> --purpose seal-sign|native|image [--fingerprint <hex>] [--yes]
vetra keys untrust         <key_id>
vetra keys revoke          <key_id> --reason <text> [--revoked-at <date>]
vetra keys rotate          (--installation | --publisher <alias>) [--sign-with <old>] 
vetra keys retire          <key_id>
vetra keys enroll          <member.vkey> --group <id>     # administrator action
vetra keys backup          -o <file> [--shares <k>:<n>]   # only when seal.allow_key_backup
vetra keys restore         <file|shares...>
vetra keys fingerprint     <file.vkey|key_id>
vetra keys sync-revocations [--url <feed>] [--offline]
```

Rules: `trust` prints the fingerprint and, without `--yes`, asks for confirmation on a terminal; scripts must pass `--fingerprint <hex>` together with `--yes` (otherwise `ERR_CLI_BAD_FLAG`); `export-private` **does not exist**; the installation key is never printable; `backup`/`restore` exist only when policy allows.

## 4.3 Key references (`<key-ref>`)

| Form | Meaning |
| :--- | :--- |
| `ik` | the installation key |
| `<alias>` | an alias set by `import-public` or `keys list` |
| `<hex>` | a `key_id` prefix of at least 8 hex digits, must be unambiguous |
| `group:<id>` | a group recipient from `trust.yml` |
| `pkcs11:<uri>` | an HSM key (the std `Pkcs11Mechanism` family; signing only) |
| path ending `.vkey` | a public bundle (recipient use) |

## 4.4 Existing commands gaining behavior

| Command | Added behavior (only when a scope is on) |
| :--- | :--- |
| `vetra build`, `vetrac compile`, `vetrac link` | Section 2 options; sealing happens after linking |
| `vetra run`, `vetra exec`, `vre run` | verify (and rematerialize) before executing; `exec` accepts sealed wrappers |
| `vetra debug` | verify; attach and read policy of [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 7 |
| `vetra pkg publish` | publishes sealed or signed artifacts as opaque files; registry signatures are separate |
| `vetra checkpoint inspect` | shows `container_id` and `manifest_sha256` of the sealed program of a slot, never code |
| `vetra explain` | knows the `SealError` codes |
| `vetra env` | prints seal scopes in effect and the key backend (no secrets) |

---

# 5. Configuration Keys

Layers and precedence are those of the CLI document Section 6.2 (`$VETRA_HOME/config.yml`, project `.vetra/config.yml`, `registrar.pkg.yml` profiles, environment, flags). An unknown `seal.*` key is `W_CLI_UNKNOWN_CONFIG` in a file and `ERR_CLI_BAD_FLAG` via `--config`.

| Key | Type | Default | Meaning |
| :--- | :--- | :-: | :--- |
| `seal.internal` | bool | `false` | scope `internal` |
| `seal.share` | bool | `false` | scope `share` |
| `seal.cross` | bool | `false` | scope `cross` |
| `seal.mode` | `sign\|seal` | derived (Section 2) | default `--seal-mode` |
| `seal.sign_with` | key-ref | `ik` | default publisher key |
| `seal.default_recipients` | list of key-refs | empty | recipients when `--seal-recipient` is absent |
| `seal.recovery_recipient` | key-ref | none | recovery wrap added to every sealed output |
| `seal.payload` | `vbf\|dcvbf\|source\|none` | `vbf` | default payload |
| `seal.allow_source_recovery` | bool | `false` | release DCVBF source-recovery sections to holders of a VC with scope `source-recovery` |
| `seal.recovery_authority` | key-ref | none | default `recovery_authority` written into DCVBF containers |
| `seal.targets` | list of triples | build target | default fat targets |
| `seal.verify_order` | `strict\|streaming` | `strict` | as the flag |
| `seal.revocation` | `strict\|soft` | `soft` | as the flag |
| `seal.revoke_mode` | `exact\|since\|all` | `exact` | handling of backdating risk ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 8.2) |
| `seal.min_suite` | u16 | `1` | floor for accepted suites |
| `seal.cache` | `on\|off\|readonly` | `on` | rematerialization cache |
| `seal.cache.max_size` | size | `4GiB` | cache cap before pruning |
| `seal.cache.max_age` | duration | `90d` | entry lifetime |
| `seal.wait` | duration | `30s` | concurrent rematerialization wait |
| `seal.persist_code_cache` | bool | `false` | allow the VVM to persist JIT output and profile hints of sealed code ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 8) |
| `seal.allow_rewrap` | bool | `true` | honor re-sharing |
| `seal.allow_user_trust` | bool | `false` | users may add trust entries above the installation file |
| `seal.allow_key_backup` | bool | `false` | enables `keys backup` |
| `seal.allow_export` | bool | `false` | enables `vetra seal export` |
| `seal.require` | list of scopes | empty | the project asks the invoking CI to run with these scopes; mismatch is a warning locally and an error under `--strict` |
| `seal.audit.path` | path | agent default | audit log location |
| `seal.audit.retention` | duration | `365d` | audit retention |

---

# 6. Policy File and the Floor Rule

Administrators set `conf/policy/seal.yml` (**R7-SEAL-04**), root-owned and readable by all tools:

```yaml
version: 1
floor:                       # scopes that users cannot turn off
  internal: false
  share: true                # for example: a production server always refuses unsigned foreign code
  cross: false
ceiling:                     # restrict-only limits on what flags may enable
  allow_cross: true
  allow_export: false
  allow_key_backup: false
  allow_no_seal_flag: false  # whether --no-seal is honored
min_suite: 1
revocation: soft
recovery_recipient: "pubkey-alias"
```

| Rule | Statement |
| :--- | :--- |
| floor | a scope with `floor: true` is on for every invocation; `--no-seal` and `--seal=off` do not lower it |
| ceiling | a flag cannot enable something the ceiling forbids: `--seal=cross` under `allow_cross: false` is `ERR_SEAL_SCOPE_DENIED` |
| precedence | the policy file outranks configuration, environment and flags in the restrictive direction only (the same rule as `capabilities.yml`, restrict-only above the ceiling) |
| export and unseal | `vetra seal export` needs `ceiling.allow_export`, `seal.allow_export`, a grant file signed by a key with scope `seal-export`, and writes an audit entry; no flag combination bypasses these |
| sandboxed builds | inside `__mk_shell_sandbox__` environment variables of this family are ignored unless allow-listed (`VETRAC_FLAGS` rule) |

---

# 7. Environment Variables

| Variable | Equivalent | Notes |
| :--- | :--- | :--- |
| `VETRA_SEAL` | `--seal` | `off` or a comma list of `internal`, `share`, `cross`; invalid value raises `ERR_CLI_BAD_FLAG`; explicit flag wins |
| `VETRA_SEAL_MODE` | `--seal-mode` | `sign` or `seal` |
| `VETRA_SEAL_TRUST` | `--seal-trust` | path; ignored when it would add trust above the installation file |
| `VETRA_SEAL_CACHE` | `--seal-cache` | `on`, `off`, `readonly` |
| `VETRA_SEAL_DIR` | none | directory of the public data (bundles, audit pointer, cache index); **never** contains private keys; default `$VETRA_HOME/seal` |
| `VETRA_SEAL_GRANT` | `--seal-grant` | path |

No variable can hold a private key, a passphrase or a grant secret; the agent never reads secrets from the environment. Variables set by the launcher for the program: none (the program must not learn seal state beyond `container_id` through the checkpoint header).

---

# 8. Resolution Order and Toggling Rules

Flag resolution is the CLI order (flag, `__mk_*__` where applicable, `VETRA_*`, `registrar.pkg.yml` profile, built-in default) **intersected with the policy file**:

```text
effective_scopes = floor  UNION  resolve(flag, env, config)        clipped to  ceiling
```

| Situation | Result |
| :--- | :--- |
| nothing set anywhere | all off; zero cost |
| `--seal=share` on a build | produces a sealed container; fails without recipients (`ERR_CLI_BAD_FLAG`: "share needs a recipient") |
| `VETRA_SEAL=internal` and `--seal=off` | the flag wins: `off`, unless the policy floor says otherwise |
| policy `floor.share: true` and `--seal=off` | still on; a notice names the policy |
| a sealed container loaded with its scope off | rejected with `ERR_SEAL_SCOPE_DENIED` naming the scope; **never** silently executed and never silently downgraded |
| an unsigned image loaded with `internal` on | `ERR_SEAL_NOT_SEALED` |
| toggling at run time of a long session | scopes are fixed at session start (the policy freeze rule); changing them needs a new session |
| `vetra repl` and `vetra test` | follow the same rules; test fixtures may build sealed fixtures with `--seal=internal` and the test key (a separate throwaway store, [`10-conformance-failure-modes-and-pending.md`](10-conformance-failure-modes-and-pending.md) Section 4) |

---

# 9. Exit Statuses and Registry Codes

No new process exit status is introduced; existing classes are reused.

| Situation | Registry entry | Exit | Note |
| :--- | :--- | :-: | :--- |
| bad flag, bad value, flag twice, forbidden combination | `ERR_CLI_BAD_FLAG` | `2` | existing |
| bad target triple, bad output path | `ERR_CLI_BAD_TARGET_TRIPLE`, `ERR_CLI_OUTPUT_PATH_INVALID` | `2` | existing |
| not a runnable binary | `ERR_CLI_EXEC_BINARY_INVALID` | `2` | existing |
| build-time sealing failure (signing key missing, no recipient, write failure) | `SealError` member | `1` | compile class, like other build failures |
| a launcher rejects a container or sealed image before running | `SealError` member | `65` | the VVM and VRE "image rejected" status; overlap with the CLI-reserved `64`-`78` range is recorded in `R6-VRE-02` and applies unchanged |
| `vetra seal verify` negative result | `SealError` member | `65` | `0` when valid |
| `vetra seal verify`, `inspect`, `cache`, `audit` on a file that is not a container | `ERR_SEAL_CONTAINER_INVALID` | `65` | |
| debugger denied by the seal policy | `ERR_SEAL_GRANT_REQUIRED` (with `ERR_DEBUG_ATTACH_DENIED` as cause when the attach itself is denied) | `1` | debug class |
| revocation or registry feed unreachable in `strict` | `ERR_SEAL_SIGNER_REVOKED` (cause: data unavailable) | `65` | the feed fetch itself in `keys sync-revocations` is `ERR_CLI_REGISTRY_UNREACHABLE`, exit `8` |
| entropy failure at key creation | `ERR_CRYPTO_ENTROPY_FAILURE` | `1` | std code |
| timeout waiting for a concurrent rematerialization | `ERR_SEAL_LOCK_TIMEOUT` | `1` | |
| `vetra seal rewrap --recovery` refused or failed | a `DcvbfError` member (`E7680..E7699`) or a `VcError` member of the new recipient's VC (`E7660..E7679`) | `1` (`65` for a `VcError` of signature, trust or revocation class, as in [`22-vc-cli-commands.md`](22-vc-cli-commands.md) Section 10) | no new status |
| source recovery denied inside a seal operation (`vetra seal export --what=source`) | `ERR_SEAL_GRANT_REQUIRED` with a `VcError` or `DcvbfError` as cause ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 7.5) | `1` | debug and export class |
| signals | POSIX signal | `128 + signo` | unchanged |

The new numeric enum `SealError` (`E7640..E7659`) is defined in [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 9. The CLI owner should register it in `vetra explain` and mention it in the CLI error tables as a library error enum surfaced by these commands. New warnings (names, not registry codes, in the style of `W_CLI_*`): `W_CLI_SEAL_IGNORED`, `W_CLI_SEAL_POLICY_FLOOR` (a scope is on because of policy), `W_CLI_SEAL_REVOCATION_STALE`.

The **VC** and **DCVBF** command families (`vetra vc ...`, `vetra dcvbf ...`) have their own proposal files, [`22-vc-cli-commands.md`](22-vc-cli-commands.md) and [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md); they reuse the exit classes above. Their enums are `VcError` (`E7660..E7679`, [`19-vc-error-enum.md`](19-vc-error-enum.md)) and `DcvbfError` (`E7680..E7699`, [`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md)); like `SealError` they are library enums of the crypto block, not `CliToolError` members. The option `--seal-payload=dcvbf` above is the same option the DCVBF file lists in its Section 8 (the CLI document must therefore spell it `vbf|dcvbf|source|none`).

---

# 10. Name Clashes and Notes for the CLI Owner

| Item | Note |
| :--- | :--- |
| `vmtool rehash in out` (VVM slice) | recomputes the **checksums** of an edited `.vmar` ([`../vvm/12-launcher-command-line-and-environment.md`](../vvm/12-launcher-command-line-and-environment.md) Section 9). That is "checksum sealing"; `vetra seal` is **code sealing**. The VVM tool is not part of the `vetra` CLI, so there is no command clash, but documentation should say "checksum reseal" for the VVM tool; renaming the VVM subcommand to `rehash` is suggested (**R7-SEAL-02**) |
| `vetra install` | unrelated to key creation; key creation is part of the runtime installer, `vetra keys init` exists for repair |
| `--require-signed` (VVM launcher, `verify.require_signed`) | stays; equals `--seal=internal` restricted to images |
| `--verify` (VRE launcher `--verify always\|cached\|off`) | unchanged; `off` remains refused unless signed or local; sealing does not widen it |
| `--strict` | turns degradations of sealing (for example key store fallback to a weaker backend, stale revocation data) into errors |
| CLI error table | `E9230..E9269` plus overflow is full; the seal codes live in the crypto block `E7640..E7659`, not in `CliToolError`; no new `ERR_CLI_*` entries are required |
| `$std::devtools::cli` `ExitCode` | no change |
| Completions | add `seal` and `keys` to the completion generators |

---

# 11. Examples

```text
# default: nothing sealed, nothing checked
vetra build --release && vetra run

# a developer shares a Windows+Linux build with one server
vetra keys import-public server.vkey --purpose seal-recipient --alias prod-1
vetra build --release --seal=share,cross --seal-recipient prod-1 \
      --seal-targets x86_64-pc-windows-msvc,x86_64-unknown-linux-gnu -o dist/app

# on the server: trust the publisher once, enable acceptance, run
vetra keys trust publisher.vkey --purpose seal-sign --fingerprint 7f3a... --yes
vetra config set seal.share true
vetra config set seal.cross true
vre run dist/app.exe

# inspect and verify without running
vetra seal inspect dist/app.exe --json
vetra seal verify dist/app.exe

# warm the cache ahead of time, then list it
vetra seal materialize dist/app.exe --target x86_64-unknown-linux-gnu
vetra seal cache list

# internal release gate: sign only, no encryption
vetra build --seal=internal --seal-mode=sign
vetra run --seal=internal

# debugging a sealed program needs a grant
vetra debug dist/app.exe --seal-grant dev.grant
```

---

# 12. Cross-Links

[`22-vc-cli-commands.md`](22-vc-cli-commands.md) · [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) · [`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) · [`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) · [`../vre/2-launcher-command-line-and-environment.md`](../vre/2-launcher-command-line-and-environment.md)
