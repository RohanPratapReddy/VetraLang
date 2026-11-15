# VETRA SEAL, KEYS, VBF & RUNTIME FRONT-DOOR COMMAND REFERENCE (`vetra seal` / `vetra keys` / `vetra vbf` / `vvm` / `vre`)

- **NOTE**: This is the command-line reference for **code protection** (signing and sealing build outputs, per-installation keys, trust, cross-platform rematerialization), for the **Vetra Bytecode Format (VBF)** tools and for the runtime front doors **`vvm`** and **`vre`**. It transcribes the proposals of the seal set ([`../platform/seal/5-cli-commands-and-toggles.md`](../platform/seal/5-cli-commands-and-toggles.md)) and of the VBF set ([`../platform/vbf/19-tooling-and-cli-commands.md`](../platform/vbf/19-tooling-and-cli-commands.md)) into the grammar of the `vetra` CLI and adds the integration points the CLI owns. It is part of the CLI family with [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) (grammar, global flags, exit statuses, Sections 7 to 9 are the integration summary), [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) (run, debug, checkpoints, Section 11 is the sealed-code behaviour) and [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md) (build stages, bundles, publishing).
- **NOTE (status)**: **everything here is DESIGN**; nothing is implemented. The implemented VVM build rejects every image with the `SIGNED` flag, and `vmtool` is the only existing image tool. Command names, flags, configuration keys and environment variables are **PENDING CONVENTION** under the ids of their owners (`R7-SEAL-02/03/04` seal, `R8-VBF-nn` VBF) and of this integration (`R9-CLI-nn`, Section 10).
- **NOTE (rules)**: shell command lines are shown in `text` fences or tables (the convention of the CLI documents); `vetra` fences contain pure Vetra with `$xxx` syntax. Options follow the grammar of the architecture document Section 1: `--flag value` or `--flag=value`, a flag given twice is `ERR_CLI_BAD_FLAG` (exit `2`) except list flags, unknown flags are never ignored, `--` ends flag parsing. Every command accepts the global flags of architecture document Section 1.1 and `--json`. **Execution class of every command: `ASYNC`**; the only `SYNC-GATE`s are the signature gate before any compile/execute step and the atomic commit points owned by the seal agent.
- **NOTE (defaults)**: **everything is off by default.** No flag, key or variable of this file is needed for ordinary local work; with every scope off the compiler, interpreter, executor and debugger behave exactly as the other CLI documents describe.

## Table of Contents

1. [Scope, Vocabulary and Command Map](#1-scope-vocabulary-and-command-map)
2. [Toggles and Producer Options (Build Side)](#2-toggles-and-producer-options-build-side)
3. [Consumer Options and Cross-Platform Execution Control](#3-consumer-options-and-cross-platform-execution-control)
4. [Commands: `vetra seal`, `vetra keys`](#4-commands-vetra-seal-vetra-keys)
5. [Configuration, Policy, Environment and Non-Interactive (CI) Key Use](#5-configuration-policy-environment-and-non-interactive-ci-key-use)
6. [VBF Commands: `vetra vbf`](#6-vbf-commands-vetra-vbf)
7. [Runtime Front Doors: `vvm` and `vre` (Command Reference)](#7-runtime-front-doors-vvm-and-vre-command-reference)
8. [Exit Statuses, Diagnostics and `--json` Shapes](#8-exit-statuses-diagnostics-and---json-shapes)
9. [Worked Examples](#9-worked-examples)
10. [Pending Conventions, Conflicts and Cross-Links](#10-pending-conventions-conflicts-and-cross-links)

---

# 1. SCOPE, VOCABULARY AND COMMAND MAP

| Term | Meaning (CLI view) |
| :--- | :--- |
| **sign** (mode `sign`) | attach a signature to a normal artifact (the `.vmar` `SIG` section, or a detached `.vsig`); no encryption |
| **seal** (mode `seal`) | produce a sealed container (`.vseal` file, native wrapper stub, or a sealed `.vmar`): signed manifest, encrypted sections, wrapped content key, **metadata block at the top** carrying public key(s), signature and manifest |
| **scope** | where protection is enforced: `internal` (one installation), `share` (other installations), `cross` (other OS or CPU) |
| **installation key (IK)** | the per-installation Ed25519 key generated at install, held by the seal agent; 64-byte `seed || public` secret form; never printed, never exported; reference `ik` |
| **publisher key** | an Ed25519 key that signs containers for others (the IK, an organization key, an HSM key) |
| **recipient** | a public key a content key is wrapped to |
| **portable payload** | an encrypted VBF module inside a container |
| **rematerialization** | the VRE step that decrypts the portable payload, rebuilds for the local OS and CPU and commits the result atomically |
| **VBF** | Vetra Bytecode Format (`.vbf`, text form `.vbfs`), the platform-independent intermediate shipped instead of source |

The "512-bit key" of the owner requirement is the 64-byte secret form `seed || public`; Ed25519 provides about 128 bits of security (seal set Section 3). Ed25519 only signs: confidentiality uses a per-container content key and an AEAD wrapped to recipients.

| Family | Commands | Section | Owner document |
| :--- | :--- | :-: | :--- |
| toggles and options | `--seal`, `--no-seal`, `--seal-*`, `--no-rematerialize` | 2, 3 | seal file 5 |
| sealing and inspection | `vetra seal [<artifact>]`, `seal verify`, `seal inspect`, `seal rewrap`, `seal materialize`, `seal cache`, `seal audit`, `seal export` | 4.1 | seal file 5 Section 4.1 |
| keys | `vetra keys {init,show,list,export-public,import-public,trust,untrust,revoke,rotate,retire,enroll,backup,restore,fingerprint,sync-revocations}` | 4.2 | seal file 5 Section 4.2 |
| VBF | `vetra vbf ...`, `vetrac emit-vbf` | 6 | VBF file 19 |
| front doors | `vvm ...`, `vre ...`, `vetra {vvm,vre} ...`, `vetra inspect` | 7 | VVM file 12, VRE file 2, architecture document Sections 7 and 9.2 |

---

# 2. TOGGLES AND PRODUCER OPTIONS (BUILD SIDE)

## 2.1 The Toggle Flag and the Three Scopes

| Flag | Values | Default | Meaning |
| :--- | :--- | :-: | :--- |
| **`--seal=<list>`** | `off`, or a comma list of `internal`, `share`, `cross` (repeatable, merged) | `off` | switches the scopes on for this invocation; `off` cannot be combined with other values (`ERR_CLI_BAD_FLAG`) |
| **`--no-seal`** | boolean | n/a | same as `--seal=off`; allowed only where policy permits (`ceiling.allow_no_seal_flag`) |

| Scope | What it switches on | Producer side | Consumer side |
| :--- | :--- | :--- | :--- |
| `internal` | signature (and, if the mode requires it, encryption) between components of one installation | `vetra build` signs with the installation key (mode `sign` unless `--seal-mode=seal`) | compiler, interpreter, executor and debugger require a valid signature from a local trusted signer |
| `share` | creation of artifacts for other installations; refusal of unsigned foreign code | `vetra build` produces sealed containers for named recipients (needs `--seal-recipient` or `seal.default_recipients`) | tools refuse unsigned artifacts that did not originate locally (`ERR_SEAL_NOT_SEALED`) |
| `cross` | acceptance of containers built for another OS or CPU | fat containers with a portable payload (`--seal-targets`) | the VRE rematerializes a container whose target list lacks the local target |

Rules:

1. The three scopes are independent; `--seal=internal` does not imply `share`.
2. **Turning on `share` or `cross` must be explicit**: only the flag, the configuration key or the environment variable can do it; a build file, a package manifest or an artifact **cannot** (`ERR_CLI_BAD_FLAG` if `registrar.pkg.yml` attempts it; a project may only *request* through `seal.require` that the invoking CI sets the flag).
3. A flag can turn a scope on but cannot turn it off below the **policy floor** (Section 5.2).
4. `--seal` on a command without seal behavior (`vetra fmt`) is accepted and ignored with the warning `W_CLI_SEAL_IGNORED`.
5. Resolution: `effective_scopes = floor UNION resolve(flag, env, config), clipped to ceiling` (Section 5.3).

## 2.2 Producer Options

For `vetra build`, `vetra run` (implicit build), `vetrac compile`, `vetrac link` and `vetra make` rules (the `vetrac` forms accept the same options).

| Option | Type and values | Default | Meaning |
| :--- | :--- | :-: | :--- |
| `--seal-mode=<sign\|seal>` | enum | `seal` when `share` or `cross` is on, `sign` when only `internal` is on | artifact mode |
| `--seal-sign-with=<key-ref>` | key reference (Section 2.3): `ik`, a `key_id` hex prefix, an alias, or `pkcs11:<uri>` | `ik` | the publisher key |
| `--seal-recipient=<key-ref>` | repeatable; alias, `key_id`, `group:<id>`, or a `.vkey` path | none; the signer is always added | who can decrypt; required with `share` unless `seal.default_recipients` is set |
| `--seal-recovery=<key-ref>` | alias or `.vkey` | `seal.recovery_recipient` | adds a recovery wrap |
| `--seal-targets=<triple[,triple...]>` | list of target triples | the build target | machine slices embedded in the fat container |
| `--seal-payload=<vbf\|source\|none>` | enum | `vbf` | portable payload: a VBF module, embedded source, or none (then the container runs only on the listed targets) |
| `--seal-expire=<dur\|date>` | duration (`90d`) or RFC 3339 date | none | manifest `not_after` |
| `--seal-counter=<u64\|auto>` | integer | `auto` | `release_counter`; `auto` takes the next value of the signer and product |
| `--seal-deterministic` | boolean | off | deterministic sealing (ciphertext reproducible; seal file 2 Section 9) |
| `--seal-stub=<auto\|none>` | enum | `auto` | native wrapper stub for PE, ELF, Mach-O outputs (`none` produces a `.vseal` file) |
| `--seal-interface` | boolean | off | embed a cleartext `INTERFACE` section for dependents |
| `--seal-symbols=<none\|granted\|clear>` | enum | `granted` | `DEBUG_SYMBOLS`: omit, encrypted with `GRANT_REQUIRED`, or cleartext |
| `-o <path>` | path | usual output | output path; with `--seal-stub=none` the extension `.vseal` is added |

Validation: `--seal-recipient` with `--seal-mode=sign` is `ERR_CLI_BAD_FLAG`; `--seal-targets` without `cross` or `share` is a warning; an unknown triple is `ERR_CLI_BAD_TARGET_TRIPLE`; an unwritable output is `ERR_CLI_OUTPUT_PATH_INVALID`; a missing signing key is `ERR_SEAL_KEYSTORE_UNAVAILABLE` (build-time sealing failures exit `1`).

## 2.3 Key References (`<key-ref>`)

| Form | Meaning |
| :--- | :--- |
| `ik` | the installation key |
| `<alias>` | an alias set by `import-public` or shown by `keys list` |
| `<hex>` | a `key_id` prefix of at least 8 hex digits, must be unambiguous |
| `group:<id>` | a group recipient from `trust.yml` |
| `pkcs11:<uri>` | an HSM key (signing only) |
| path ending `.vkey` | a public bundle (recipient use) |

---

# 3. CONSUMER OPTIONS AND CROSS-PLATFORM EXECUTION CONTROL

## 3.1 Consumer Options

For `vetra run`, `vetra exec`, `vetra debug`, `vetra profile`, `vetra load_from checkpoint`, `vre run`, `vvm run` and `vetra repl --load`.

| Option | Type and values | Default | Meaning |
| :--- | :--- | :-: | :--- |
| `--seal=<list>` | as Section 2.1 | `off` | scopes enforced when loading |
| `--seal-trust=<file>` | path | `conf/policy/trust.yml` | alternate trust file; **restrict-only** (cannot add trust above the installation file unless `seal.allow_user_trust`) |
| `--seal-revocation=<strict\|soft>` | enum | `soft` | handling of missing or stale revocation data |
| `--seal-verify-order=<strict\|streaming>` | enum | `strict` | `streaming` starts decrypting segments while the whole-section hash completes (sections above 64 MiB) |
| `--seal-cache=<on\|off\|readonly>` | enum | `on` | use or bypass the rematerialization cache; `off` rebuilds every run |
| `--seal-grant=<file>` | path | none | a debug or export grant |
| `--seal-wait=<dur>` | duration | `30s` | wait for a concurrent rematerialization of the same input before `ERR_SEAL_LOCK_TIMEOUT` |

There is **no option to skip verification** when a scope is on. `--require-signed` of the VVM launcher is equivalent to `--seal=internal` for images and remains as its VVM-level spelling.

## 3.2 What a Cross-Platform Run Does (CLI Contract)

Running a sealed binary built on another OS or CPU (for example a Windows-built `app.exe` on a Linux server) with `cross` on makes the VRE: verify the signature and trust, unwrap the content key in the seal agent, decrypt the portable payload, verify the VBF module, lower it for the local target, assemble and link, check the result against the signed manifest, and **commit atomically**, then execute the committed artifact by file descriptor. This is the VRE's **internal, atomic materializer** for sealed foreign-platform inputs, not a user-invokable compile step: `vre` has no compile flags, only the options of this section. The transaction is all-or-nothing, staged in agent-private directories, with a single commit point and a crash-safe journal; the result is cached under the key `SHA-256(VBF hash, target triple, CPU features, toolchain build id, policy digest)`.

| CLI visibility | Rule |
| :--- | :--- |
| status | `-v` prints one `stderr` line per phase (`verifying`, `unwrapping`, `lowering`, `linking`, `committing`, `cache hit`); phases only, never content, paths of staging, hashes of plaintext or key ids of recipients |
| error | exactly one `SealError` per failed run (exit `65`, or `1` for `ERR_SEAL_LOCK_TIMEOUT`); the lower-level cause is in the cause chain (`--json` `related`) |
| control | `--seal-cache`, `--seal-wait`, `--no-rematerialize` (Section 3.3), policy `ceiling.allow_cross` |
| management | `vetra seal materialize`, `vetra seal cache`, `vetra seal audit` (Section 4.1) |
| not available | any command printing, copying or opening staging data, decrypted VBF or intermediate objects; cache commands operate on **records and artifacts**, never on plaintext intermediates |

## 3.3 `--no-rematerialize`

| Flag | Default | Meaning |
| :--- | :-: | :--- |
| `--no-rematerialize` | off | **PENDING CONVENTION (R9-CLI-05)**: never rebuild for the local OS and CPU. A container with no machine slice for the local target fails with `ERR_SEAL_SCOPE_DENIED` ("rematerialization disabled") instead of starting the transaction. Honored by `vetra run`, `vetra exec`, `vre run`; combinable with `--seal-cache=readonly` to run only from slices or from a cache entry already committed |

The flag can only *restrict*: it cannot turn on `cross`, and it is the CLI spelling of the policy `ceiling.allow_cross: false` for one invocation.

---

# 4. COMMANDS: `vetra seal`, `vetra keys`

## 4.1 `vetra seal`

```text
vetra seal <artifact> [-o <out>] [--seal-mode=sign|seal] [--seal-sign-with=<key-ref>]
           [--seal-recipient=<key-ref>]... [--seal-targets=<t>,...] [--seal-payload=vbf|source|none]
           [--seal-expire=<dur|date>] [--seal-counter=<u64|auto>] [--seal-deterministic] [--payload-from <file.vbf>] [--dry-run]
vetra seal verify  <artifact|container> [--plaintext-hashes] [--seal-trust=<file>] [--seal-revocation=strict|soft] [--json]
vetra seal inspect <artifact|container> [--json]          # metadata only; never keys, never plaintext
vetra seal rewrap  <container> (--add-recipient <key-ref> | --replace-recipient <old> <new>) [-o <out>]
vetra seal materialize <container> [--target=<triple>] [--seal-cache=on|off] [--dry-run]
vetra seal cache   (list | verify | prune [--older-than <dur>] [--invalid] | purge)
vetra seal audit   [--since <dur>] [--json]
vetra seal export  <container> --seal-grant=<file> -o <out>        # gated; writes the portable payload in clear
```

| Subcommand | Behavior | Needs the agent |
| :--- | :--- | :-: |
| `vetra seal <artifact>` | seals an existing build output (a `.vmar`, an executable, a library) without rebuilding; the portable payload must come from the build (`--payload-from <vbf-file>`) or the command refuses a `cross` target | signing: yes |
| `verify` | structure, signature, trust, expiry, rollback, scope; with `--plaintext-hashes` and a key, also decrypts and compares `pt_sha256`; prints the checked facts | no (public); yes for `--plaintext-hashes` |
| `inspect` | cleartext manifest fields, targets, sections, signers, recipients' `key_id`s, flags | no |
| `rewrap` | adds or replaces a recipient wrap (the wrap records are outside the signed bytes, so the signature stays valid); atomic file rewrite | yes |
| `materialize` | runs the rematerialization transaction and commits the local artifact to the cache **without running it**; prints the cache key | yes |
| `cache` | `list` shows key, target, signer, size, age and validity; `verify` re-checks records; `prune` and `purge` delete; no subcommand exposes plaintext | yes |
| `audit` | prints the audit log (transaction id, step, outcome, `SealError`, `container_id`, signer `key_id`, cache key, durations; **no secrets**) | yes |
| `export` | decrypts the portable payload to a file in clear; requires an explicit export grant, `ceiling.allow_export`, `seal.allow_export` and writes an audit entry | yes |

Plain **unseal back to a normal artifact is deliberately not a command**: `vetra seal export` of the portable payload under a signed grant is the only decrypt-to-disk path. (The owner's "seal/unseal" pair is therefore `vetra seal` and, for gated recovery of the payload, `vetra seal export`; running a sealed artifact never needs an unseal step.)

Additional behaviours of existing commands when a scope is on:

| Command | Added behavior |
| :--- | :--- |
| `vetra build`, `vetrac compile`, `vetrac link` | Section 2.2 options; sealing happens after linking |
| `vetra run`, `vetra exec`, `vre run` | verify (and rematerialize) before executing; `exec` accepts sealed wrappers |
| `vetra debug` | verify; attach and read policy of the debug document Section 11.3 |
| `vetra pkg publish` | publishes sealed or signed artifacts as opaque files; registry signatures are separate |
| `vetra checkpoint inspect` | shows `container_id` and `manifest_sha256` of the sealed program of a slot, never code |
| `vetra explain` | knows the `SealError` codes |
| `vetra env` | prints seal scopes in effect and the key backend (no secrets) |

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

| Owner capability | Command | Notes |
| :--- | :--- | :--- |
| generate | `keys init` | at install the installer creates the per-installation Ed25519 key in the strongest available backend; `init` repairs or creates a user-scope key; the 64-byte `seed || public` form is checked at load (the second half must equal the public key derived from the seed) |
| list | `keys list`, `keys show` | `show` prints `key_id`, fingerprint, backend, guarantee level, creation time; never the secret |
| export public | `keys export-public` | writes a `.vkey` public bundle |
| import trusted | `keys import-public`, `keys trust` | `trust` prints the fingerprint and asks for confirmation on a terminal |
| rotate | `keys rotate --installation\|--publisher` | publisher: new bundle certified by the old key, overlap window with two signature records; installation: succession statements, old IK kept for decryption until `keys retire` |
| revoke | `keys revoke`, `keys untrust` | revocation reaches only hosts that consult it (`keys sync-revocations`, `seal.revocation`) |
| backup / recover | `keys backup`, `keys restore` | only when `seal.allow_key_backup`; encrypted under a memory-hard KDF (`Argon2`) plus an AEAD, optionally split `--shares k:n` (Shamir); restore re-derives and checks the public half; recovery recipients (`--seal-recovery`, `seal.recovery_recipient`) are the preferred mechanism |
| inspect / verify sealed artifacts | `vetra seal inspect`, `vetra seal verify` | Section 4.1 |

Rules: `trust` without `--yes` asks on a terminal; scripts must pass `--fingerprint <hex>` together with `--yes` (otherwise `ERR_CLI_BAD_FLAG`); **`export-private` does not exist**; the installation key is never printable; `backup`/`restore` exist only when policy allows. If the IK is lost with no backup, escrow or other recipient wrap, every container wrapped only to it is permanently unreadable.

---

# 5. CONFIGURATION, POLICY, ENVIRONMENT AND NON-INTERACTIVE (CI) KEY USE

## 5.1 Configuration Keys

Layers and precedence are those of the architecture document Section 6.2. An unknown `seal.*` key is `W_CLI_UNKNOWN_CONFIG` in a file and `ERR_CLI_BAD_FLAG` via `--config`.

| Key | Type | Default | Meaning |
| :--- | :--- | :-: | :--- |
| `seal.internal` | bool | `false` | scope `internal` |
| `seal.share` | bool | `false` | scope `share` |
| `seal.cross` | bool | `false` | scope `cross` |
| `seal.mode` | `sign\|seal` | derived (Section 2.2) | default `--seal-mode` |
| `seal.sign_with` | key-ref | `ik` | default publisher key |
| `seal.default_recipients` | list of key-refs | empty | recipients when `--seal-recipient` is absent |
| `seal.recovery_recipient` | key-ref | none | recovery wrap added to every sealed output |
| `seal.payload` | `vbf\|source\|none` | `vbf` | default payload |
| `seal.targets` | list of triples | build target | default fat targets |
| `seal.verify_order` | `strict\|streaming` | `strict` | as the flag |
| `seal.revocation` | `strict\|soft` | `soft` | as the flag |
| `seal.revoke_mode` | `exact\|since\|all` | `exact` | handling of backdating risk |
| `seal.min_suite` | u16 | `1` | floor for accepted suites |
| `seal.cache` | `on\|off\|readonly` | `on` | rematerialization cache |
| `seal.cache.max_size` | size | `4GiB` | cache cap before pruning |
| `seal.cache.max_age` | duration | `90d` | entry lifetime |
| `seal.wait` | duration | `30s` | concurrent rematerialization wait |
| `seal.persist_code_cache` | bool | `false` | allow the VVM to persist JIT output and profile hints of sealed code |
| `seal.allow_rewrap` | bool | `true` | honor re-sharing |
| `seal.allow_user_trust` | bool | `false` | users may add trust entries above the installation file |
| `seal.allow_key_backup` | bool | `false` | enables `keys backup` |
| `seal.allow_export` | bool | `false` | enables `vetra seal export` |
| `seal.require` | list of scopes | empty | the project asks the invoking CI to run with these scopes; mismatch is a warning locally and an error under `--strict` |
| `seal.audit.path` | path | agent default | audit log location |
| `seal.audit.retention` | duration | `365d` | audit retention |
| `seal.self_debug` | bool | `true` | the local installation's own builds get debug level 3 (debug document Section 11.3) |

## 5.2 Policy File and the Floor Rule

Administrators set `conf/policy/seal.yml` (root-owned, readable by all tools):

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
| floor | a scope with `floor: true` is on for every invocation; `--no-seal` and `--seal=off` do not lower it (`W_CLI_SEAL_POLICY_FLOOR` names the policy) |
| ceiling | a flag cannot enable what the ceiling forbids: `--seal=cross` under `allow_cross: false` is `ERR_SEAL_SCOPE_DENIED` |
| precedence | the policy file outranks configuration, environment and flags in the restrictive direction only |
| export and unseal | `vetra seal export` needs `ceiling.allow_export`, `seal.allow_export`, a grant signed by a key with scope `seal-export`, and writes an audit entry |
| sandboxed builds | inside `__mk_shell_sandbox__` the variables of this family are ignored unless allow-listed (the `VETRAC_FLAGS` rule) |

## 5.3 Environment Variables and Resolution

| Variable | Equivalent | Notes |
| :--- | :--- | :--- |
| `VETRA_SEAL` | `--seal` | `off` or a comma list of `internal`, `share`, `cross`; invalid value raises `ERR_CLI_BAD_FLAG`; explicit flag wins |
| `VETRA_SEAL_MODE` | `--seal-mode` | `sign` or `seal` |
| `VETRA_SEAL_TRUST` | `--seal-trust` | path; ignored when it would add trust above the installation file |
| `VETRA_SEAL_CACHE` | `--seal-cache` | `on`, `off`, `readonly` |
| `VETRA_SEAL_DIR` | none | directory of public data (bundles, audit pointer, cache index); **never** private keys; default `$VETRA_HOME/seal` |
| `VETRA_SEAL_GRANT` | `--seal-grant` | path |

No variable can hold a private key, a passphrase or a grant secret; the agent never reads secrets from the environment. The launcher sets no seal variable for the program. Resolution is the architecture document Section 5.1 chain intersected with the policy file:

```text
effective_scopes = floor  UNION  resolve(flag, env, config)        clipped to  ceiling
```

| Situation | Result |
| :--- | :--- |
| nothing set anywhere | all off; zero cost |
| `--seal=share` on a build | sealed container; fails without recipients (`ERR_CLI_BAD_FLAG`: "share needs a recipient") |
| `VETRA_SEAL=internal` and `--seal=off` | the flag wins: `off`, unless the policy floor says otherwise |
| policy `floor.share: true` and `--seal=off` | still on; a notice names the policy |
| a sealed container loaded with its scope off | rejected with `ERR_SEAL_SCOPE_DENIED` naming the scope; never silently executed or downgraded |
| an unsigned image loaded with `internal` on | `ERR_SEAL_NOT_SEALED` |
| toggling during a long session | scopes are fixed at session start; changing them needs a new session |

## 5.4 Per-Project and Per-Installation Policy Summary

| Level | How to toggle | Example |
| :--- | :--- | :--- |
| installation | `conf/policy/seal.yml` `floor`/`ceiling` (administrator) | `floor.share: true` on production servers |
| user | `vetra config set seal.share true` (writes `$VETRA_HOME/config.yml`) | a developer enabling acceptance of shared code |
| project | `.vetra/config.yml` non-scope keys; `seal.require: [share]` in the manifest profile | CI must run with `--seal=share` |
| environment | `VETRA_SEAL=share,cross` | container image of a server |
| invocation | `--seal=...`, `--config seal.share=true` | one-off build |

## 5.5 Non-Interactive Use: CI and Headless Hosts (PENDING CONVENTION R9-CLI-07)

The seal set requires explicit trust decisions and forbids secrets in the environment; a CI job therefore uses these providers and rules (the seal set's own commands are unchanged; the options marked **new** are CLI additions):

| Need | Provider | Rule |
| :--- | :--- | :--- |
| sign with the runner's installation or imported publisher key | `--seal-sign-with=ik` or an alias held by the **runner-local seal agent** | the key is provisioned once (`vetra keys restore` from an encrypted backup, passphrase through `--passphrase-fd <n>`, **new**); never a key file in the job workspace |
| sign with an HSM or a KMS bridge | `--seal-sign-with=pkcs11:<uri>` | the PIN is read from an inherited descriptor `--seal-pin-fd=<n>` (**new**); there is no PIN in arguments or in the environment |
| establish trust on a fresh runner | `vetra keys trust <file.vkey> --purpose seal-sign --fingerprint <hex> --yes` | the fingerprint is pinned in the pipeline definition; without both flags a non-terminal run is `ERR_CLI_BAD_FLAG` |
| reproducible, stateless releases | `--seal-deterministic --seal-counter=<build number>` | `auto` counter state lives in the agent; a stateless runner passes an explicit monotone counter |
| require the right scopes | manifest `seal.require: [share, cross]` | a mismatch is a warning locally and an error under `--strict` |
| tests | a separate throwaway key store (`vetra keys init --scope user --backend file` in a temporary `VETRA_SEAL_DIR`) | never the installation key |

Prompts are never issued when `stdin` is not a terminal: an operation that would need a confirmation fails with `ERR_CLI_BAD_FLAG` and names the missing flag.

---

# 6. VBF COMMANDS: `vetra vbf`

- **NOTE**: transcribed from [`../platform/vbf/19-tooling-and-cli-commands.md`](../platform/vbf/19-tooling-and-cli-commands.md) (**PENDING CONVENTION R8-VBF-27**; CLI integration ids R9-CLI-01 and R9-CLI-12). The grammar is `vetra [GLOBAL_FLAGS] vbf <SUBCOMMAND> [FLAGS] <file...>`; the tools are library calls shared by `vetra`, the VRE and the seal agent's materializer. The byte format, header fields and canonical form are owned by the VBF set and are **not restated** here.

## 6.1 Command Overview

| Command | Purpose |
| :--- | :--- |
| `vetrac compile --emit=vbf`, `vetrac emit-vbf` | produce a canonical VBF module from source |
| `vetra vbf inspect` | print structure, sections, tables, hashes |
| `vetra vbf verify` | run the verifier (hash-only, safe, canonical) |
| `vetra vbf dis` / `vetra vbf asm` | module to `.vbfs` / `.vbfs` to module |
| `vetra vbf canon` | rewrite in canonical form |
| `vetra vbf strip` | remove debug (and optionally profile and vendor) sections |
| `vetra vbf hash` | print leaf, core, full, interface hashes |
| `vetra vbf link` | merge modules |
| `vetra vbf diff` | compare two modules |
| `vetra vbf patch` | mutate bytes for negative tests |
| `vetra vbf lower` | lower to object, executable, `.vmar` or text for a target |
| `vetra vbf upgrade` | rewrite an old major into the current one |
| `vre rematerialize` | VRE: rebuild a local binary from a sealed portable payload (Section 6.7) |

The owner's list maps as: emit = `emit-vbf`; inspect = `vbf inspect`; verify = `vbf verify`; lower = `vbf lower`; diff = `vbf diff`; strip-debug = **`vbf strip`** (the VBF set's name; `strip` removes the strippable debug sections, `core_hash` unchanged).

## 6.2 Emitting a Module

```text
vetrac emit-vbf  <INPUT.vtra | --workspace registrar.pkg.yml> [-o out.vbf] [FLAGS]
vetrac compile   <INPUT.vtra | ...> --emit=vbf [-o out.vbf] [FLAGS]      # same pipeline, driver-level
```

| Option | Values / default | Effect |
| :--- | :--- | :--- |
| `-O0` .. `-O3`, `-Os` | default per profile | target-independent optimization level applied before writing |
| `--profile <name>` | the profile union of the architecture document Section 1.1.2 (default `$dev`) | resolves arithmetic and shift modes |
| `--vbf-debug=<none\|lines\|full>` | `none` | which debug sections to emit |
| `--vbf-specialize=<erased\|auto>` | `auto` | `erased` fails if a target dependency forces a layout assumption; `auto` records the minimal assumption |
| `--vbf-prof <file.vprof>` | none | embed profile hints |
| `--vbf-compress=<none\|zstd>` | `none` | compress eligible sections; default none so output is a pure function of source and flags |
| `--deterministic` | `true` under `$bootstrap` (default in `emit-vbf`) | required for byte-reproducible output |
| `--remap-path-prefix FROM=TO` | repeatable | logical names in the source-hint section |
| `--export-only` | false | write exports as roots and drop everything unreachable |
| `--emit-vbf-text` | false | also write `out.vbfs` |

`--target` is not accepted by `emit-vbf` for code selection; it is accepted only with `--vbf-specialize=auto` to hint which assumption to record when one is forced.

## 6.3 Inspecting and Verifying

```text
vetra vbf inspect <file.vbf> [--sections] [--types] [--names] [--imports] [--exports] [--target-reqs]
                              [--hashes] [--stats] [--json]
vetra vbf verify  <file.vbf> [--level=hash|safe|canonical] [--limits <policy.yml>] [--features-allowed <list>]
                              [--skip-debug] [--json]
```

`inspect --sections` prints kind, flags, offset, stored and raw size; `--hashes` prints leaf, core, full and interface hashes; `--stats` prints per-section and per-opcode-family byte counts. `verify --level`: `hash` runs the hash check only, `safe` runs the structural and type checks, `canonical` adds the canonical-form checks; `--limits` overrides limits downwards only; `--skip-debug` skips the debug-section check. Output is human text, or JSON with `--json` / `--message-format=json`.

## 6.4 Text Form, Canonicalizing, Stripping, Hashing, Linking

```text
vetra vbf dis   <file.vbf> [-o out.vbfs] [--no-debug] [--vir]
vetra vbf asm   <file.vbfs> [-o out.vbf] [--strict] [--no-verify] [--canonicalize]
vetra vbf canon <in.vbf> -o <out.vbf> [--check]
vetra vbf strip <in.vbf> -o <out.vbf> [--keep-prof] [--drop-vendor]
vetra vbf hash  <file.vbf> [--core] [--full] [--interface] [--leaves]
vetra vbf link  <a.vbf> <b.vbf> ... -o <out.vbf> [--name <path>] [--version X.Y.Z]
                [--export <name>]... [--entry <name>] [--keep-debug] [--icf=safe]
```

`dis --vir` prints the `.vir` dialect (lossy for ids); `asm --strict` requires canonical text, `--canonicalize` (default) renumbers and sorts, `--no-verify` skips the verifier; `canon --check` exits `4` if the input is not canonical and writes nothing; `strip` removes the strippable sections (the core hash is unchanged, removing profile data changes it); `hash` prints the requested hashes in hex; `link` merges modules.

## 6.5 Diffing and Patching

```text
vetra vbf diff  <a.vbf> <b.vbf> [--level=bytes|sections|logical] [--function <name>] [--exit-code] [--json]
vetra vbf patch <in.vbf> -o <out.vbf> --set <where>=<value>... [--rehash]
```

`diff` levels: `bytes` (offset of the first difference), `sections` (kind, raw size, leaf hash per section), `logical` (unified diff of `.vbfs` with aligned ids). `--exit-code`: `0` if equal, `4` if different; without it differences exit `0` (a report). `patch --set` mutates a module for negative tests (selectors `header.<field>`, `section.<kind>.<field>`, `byte.<offset>`, `section.<kind>.drop`); `--rehash` recomputes the hashes so deeper checks are reachable.

## 6.6 Lowering

```text
vetra vbf lower <file.vbf> --target <triple> [--mcpu <cpu>] [--emit=obj|bin|asm|vmar|ir]
                [-o <out>] [--lib <dir-or-.vbf>]... [--pgo-use <file>]
                [--deterministic] [--verify-reproducible] [--print-provenance]
```

| Option | Effect |
| :--- | :--- |
| `--emit` | `obj` object, `bin` linked executable (default), `asm` assembly text, `vmar` the VM lowering (target `vvm`), `ir` the VIR after the target-independent step |
| `--lib` | libraries to bind imports against (VBF modules or lowered objects) |
| `--mcpu native` | **forbidden** with `--deterministic` (the CLI rule) |
| `--verify-reproducible` | lowers twice in different thread orders and requires byte-identical output; failure is exit `1` with the first differing offset |
| `--print-provenance` | prints the provenance record of the cross-platform procedure |

`vetra vbf lower` is the VDK-side use of the same lowering that the VRE's internal materializer runs during rematerialization; `--target` accepts the values of `vetrac print target-list` including the virtual target `vvm` (architecture document Section 7.4).

## 6.7 `vre rematerialize` and `vetra vbf upgrade`

```text
vre rematerialize <container.vseal> [--target <triple>] [--policy <file>] [--cache <dir>] [--no-cache]
                  [--json] [--dry-run]
vetra vbf upgrade <in.vbf> -o <out.vbf>
```

`vre rematerialize` invokes the **atomic materializer** of the seal set (the transaction of [`../platform/seal/7-rematerialization-transaction.md`](../platform/seal/7-rematerialization-transaction.md)) on a container and installs the result into the cache; it is the VBF set's spelling of `vre seal materialize` / `vetra seal materialize` (Section 4.1) and has the same cross-platform guarantees (private staging, single commit point, crash-safe journal, cache key by VBF hash, target, compiler version and policy). **It is not a user-invokable compiler**: it accepts no optimization level, codegen option, `--emit` kind or linker flag, only `--target`, `--policy`, `--cache`/`--no-cache` (equivalent to `--seal-cache=on|off`), `--json` and `--dry-run` (runs the verification steps and stops, reporting features, target compatibility and the verifier verdict). The seal scope `cross` must be on. `vetra vbf upgrade` reads an older major with the older reader and writes the current major; it refuses when the older major is not implemented.

## 6.8 Exit Statuses and Output

| Situation | Registry entry | Exit |
| :--- | :--- | :-: |
| bad flag or argument | `ERR_CLI_BAD_FLAG` | `2` |
| input is not a VBF module (bad magic) | `ERR_CLI_EXEC_BINARY_INVALID` | `2` |
| verifier rejection | `ERR_INTERP_BYTECODE_VERIFY` | `1` |
| unsupported target or feature | `ERR_COMP_UNSUPPORTED_TARGET` | `1` |
| link errors | `ERR_COMP_LINK_*` | `1` |
| internal error during lowering | `ERR_COMP_IR_VERIFY_FAILED` / `ERR_COMP_ICE` | `1` |
| `diff --exit-code` with differences; `canon --check` non-canonical | none | `4` |
| seal or signature failure in `vre rematerialize` | `SealError` member (`ERR_SEAL_REBUILD_FAILED` for inner failures) | `65` (`1` for build-time failures, `ERR_SEAL_LOCK_TIMEOUT`); **the VBF set's proposal of `8` for the signature class is not adopted** because `8` is the registry/network class of the CLI table and the seal set maps rejections to `65` |
| interrupted | none | `130` |

The smallest applicable class wins; signal exits always win. JSON output carries `{"command", "input", "status", "diagnostics": [{"code", "name", "check", "rule", "fn", "bb", "insn", "detail"}], "hashes": {...}, "stats": {...}}` (proposal, R8-VBF-27); `--sarif` maps each verifier failure to a SARIF result with the rule id as `ruleId`.

```text
# produce a canonical, deterministic module, check it, strip debug data, lower for another machine
vetrac emit-vbf demo_sum.vtra -O1 --profile=release --deterministic --remap-path-prefix=$PWD=/src -o demo_sum.vbf
vetra vbf verify demo_sum.vbf --level=canonical
vetra vbf strip demo_sum.vbf -o demo_sum.min.vbf
vetra vbf lower demo_sum.min.vbf --target aarch64-apple-darwin --emit=bin -o demo_sum.arm64 --deterministic
vetra vbf diff demo_sum.vbf demo_sum.min.vbf --level=sections --exit-code
```

---

# 7. RUNTIME FRONT DOORS: `vvm` AND `vre` (COMMAND REFERENCE)

The option tables are owned by [`../platform/vvm/12-launcher-command-line-and-environment.md`](../platform/vvm/12-launcher-command-line-and-environment.md) and [`../platform/vre/2-launcher-command-line-and-environment.md`](../platform/vre/2-launcher-command-line-and-environment.md); they are not restated. This section fixes how the seal and VBF features appear on those front doors.

| Front door | Seal and VBF behavior |
| :--- | :--- |
| `vvm run`, `vvm verify`, `vvm debug` | accept the consumer options of Section 3.1; `--require-signed` is the VVM spelling of `--seal=internal`; `vvm verify` additionally verifies the `SIG` section of a signed `.vmar` before the 13 verifier checks (exit `65` on rejection); a **sealed container** is not a `.vmar` and is rejected by `vvm` with `ERR_SEAL_SCOPE_DENIED` ("use `vre run`"): rematerialization needs the VRE |
| `vre run` | all consumer options, `--no-rematerialize`, cross-platform rematerialization on `cross`; accepts `.vmar`, `.vcnt`, sealed containers and wrappers |
| `vre seal`, `vre keys` | **PENDING CONVENTION (R9-CLI-02)**: the consumer-side subset on a runtime-only install: `vre seal {verify,inspect,materialize,cache,audit,rewrap,export}` and `vre keys {init,show,list,export-public,import-public,trust,untrust,revoke,rotate,retire,fingerprint,sync-revocations,backup,restore}`, same grammar and statuses as the `vetra` forms; the producer commands (`vetra seal <artifact>`, `--seal-*` build options) exist only under `vetra` |
| `vre info` | adds the scopes in effect and the key backend (never secrets); `--json` keys `seal_scopes` (array), `seal_backend` (string) are additive |
| `vre check-policy <image>` | additionally reports whether the image or container would be accepted under the current scopes and trust |
| `vetra vvm <sub>`, `vetra vre <sub>` | delegation of the same subcommands (architecture document Section 7.5) |
| `vetra inspect <file>` | type-sniffing front (architecture document Section 9.2) |

---

# 8. EXIT STATUSES, DIAGNOSTICS AND `--json` SHAPES

## 8.1 Exit Statuses

**No new process exit status is introduced.** Existing classes are reused (architecture document Section 1.2 and 1.2.2):

| Situation | Registry entry | Exit |
| :--- | :--- | :-: |
| bad flag, bad value, flag twice, forbidden combination, headless prompt | `ERR_CLI_BAD_FLAG` | `2` |
| bad target triple; bad output path | `ERR_CLI_BAD_TARGET_TRIPLE`; `ERR_CLI_OUTPUT_PATH_INVALID` | `2` |
| not a runnable binary or container | `ERR_CLI_EXEC_BINARY_INVALID` | `2` |
| build-time sealing failure (signing key missing, no recipient, write failure) | a `SealError` member | `1` |
| a launcher rejects a container or sealed image before running | a `SealError` member | `65` |
| `vetra seal verify` negative result (`0` when valid) | a `SealError` member | `65` |
| `seal verify`, `inspect`, `cache`, `audit` on a file that is not a container | `ERR_SEAL_CONTAINER_INVALID` | `65` |
| unreadable container file | `ERR_CLI_EXEC_BINARY_INVALID` or the OS error | `66` |
| debugger denied by the seal policy | `ERR_SEAL_GRANT_REQUIRED` (cause `ERR_DEBUG_ATTACH_DENIED` when the attach itself is denied) | `1` |
| revocation or registry feed unreachable in `strict` | `ERR_SEAL_SIGNER_REVOKED` (cause: data unavailable) | `65` |
| `keys sync-revocations` feed fetch failure | `ERR_CLI_REGISTRY_UNREACHABLE` | `8` |
| entropy failure at key creation | `ERR_CRYPTO_ENTROPY_FAILURE` (std) | `1` |
| timeout waiting for a concurrent rematerialization | `ERR_SEAL_LOCK_TIMEOUT` | `1` |
| checkpoint bound to another container | `ERR_SEAL_MANIFEST_MISMATCH` | `6` |
| signals | POSIX signal | `128 + signo` |

## 8.2 Diagnostics

`SealError` is a library-level numeric enum of the crypto block (seal file 6 Section 9), **not** a `CliToolError` member; `CliToolError` is full (60 of 60 conditions), and **no `ERR_CLI_*` condition is added** by this document. `vetra explain <ERR_SEAL_*>` prints the long text. Warning names (not registry codes): `W_CLI_SEAL_IGNORED`, `W_CLI_SEAL_POLICY_FLOOR`, `W_CLI_SEAL_REVOCATION_STALE`. The `--json` diagnostic record uses the architecture document Section 6.3 shape; the outward `SealError` name is `code`, the lower-level cause is in `related`, and the audit record is never merged into it.

## 8.3 `--json` Shapes (PENDING CONVENTION R9-CLI-12)

`vetra seal inspect --json` (cleartext manifest fields only; never keys or plaintext):

```json
{ "container_id": "9f2c...", "mode": "seal", "suite": 1, "product_id": "app", "version": "1.4.0",
  "release_counter": 17, "not_after": null,
  "targets": ["x86_64-pc-windows-msvc", "x86_64-unknown-linux-gnu"], "payload": "vbf",
  "signers": [{ "key_id": "7f3a...", "role": "publisher" }],
  "recipients": [{ "key_id": "c01d..." }], "flags": ["FAT"] }
```

`vetra seal verify --json`: `{ "valid": true, "checks": ["structure","signature","trust","expiry","rollback","scope"], "signer": "7f3a...", "scope_needed": "share" }`; on failure `valid` is `false` and the record carries the diagnostic. `vetra seal cache list --json`: `{ "entries": [ { "cache_key": "...", "target": "...", "signer": "...", "bytes": 0, "age_secs": 0, "valid": true } ] }`.

---

# 9. WORKED EXAMPLES

```text
# default: nothing sealed, nothing checked
vetra build --profile=release && vetra run

# a developer shares a Windows+Linux build with one server
vetra keys import-public server.vkey --purpose seal-recipient --alias prod-1
vetra build --profile=release --seal=share,cross --seal-recipient prod-1 \
      --seal-targets x86_64-pc-windows-msvc,x86_64-unknown-linux-gnu -o dist/app

# on the server: trust the publisher once, enable acceptance, run (cross-platform: the VRE rematerializes atomically)
vetra keys trust publisher.vkey --purpose seal-sign --fingerprint 7f3a... --yes
vetra config set seal.share true
vetra config set seal.cross true
vre run dist/app.exe

# inspect and verify without running
vetra seal inspect dist/app.exe --json
vetra seal verify dist/app.exe

# warm the cache ahead of time, then list it; refuse rebuilds afterwards
vetra seal materialize dist/app.exe --target x86_64-unknown-linux-gnu
vetra seal cache list
vre run dist/app.exe --no-rematerialize --seal-cache=readonly

# internal release gate: sign only, no encryption
vetra build --seal=internal --seal-mode=sign
vetra run --seal=internal

# debugging a sealed program needs a grant
vetra debug dist/app.exe --seal-grant dev.grant

# CI: pinned trust, HSM signing, deterministic stateless release
vetra keys trust publisher.vkey --purpose seal-sign --fingerprint 7f3a... --yes
vetra build --profile=release --seal=share --seal-recipient group:fleet --seal-sign-with 'pkcs11:token=ci;object=rel' \
      --seal-pin-fd 3 --seal-deterministic --seal-counter 1042 3< /run/secrets/pin
```

```vetra
$enum: ScopeBit : u8 { Internal = 1, Share = 2, Cross = 4 }

$fn:"effective_scopes"(u8 floor, u8 requested, u8 ceiling_mask) -> u8 {
    $ret (floor | requested) & ceiling_mask | floor;
}

$test: "floor_cannot_be_lowered_and_ceiling_clips" {
    assert_eq(effective_scopes(2, 0, 7), 2);
    assert_eq(effective_scopes(0, 4, 3), 0);
    assert_eq(effective_scopes(0, 6, 7), 6);
    assert_eq(effective_scopes(2, 4, 3), 2);
}
```

---

# 10. PENDING CONVENTIONS, CONFLICTS AND CROSS-LINKS

## 10.1 Pending Conventions

| Id | Subject |
| :--- | :--- |
| R7-SEAL-02 / -03 / -04 | seal commands and flags, environment variables, configuration and policy keys (owner: seal set; transcribed in Sections 2 to 5) |
| R8-VBF-nn | VBF commands (owner: VBF set; transcribed in Section 6) |
| R9-CLI-01 | `vetra vbf` family naming and the `vetrac emit-vbf` spelling |
| R9-CLI-02 | `vre seal` / `vre keys` consumer subset; front-door names of the architecture document Section 7 |
| R9-CLI-05 | `--no-rematerialize` |
| R9-CLI-07 | non-interactive key providers (`--passphrase-fd`, `--seal-pin-fd`, headless rules) |
| R9-CLI-08 | checkpoint header binding fields |
| R9-CLI-11 | profiling of sealed code by debug level |
| R9-CLI-12 | `--json` shapes of seal, keys and VBF commands and the `seal` object of run records |

The complete list of `R9-CLI-nn` is architecture document Section 9.3.

## 10.2 Conflicts Recorded

| # | Conflict | Resolution |
| :-: | :--- | :--- |
| 1 | the image-checksum tool was named `seal` (`vmtool seal`, `vvm seal`), clashing with code sealing | **RESOLVED (owner decision)**: renamed `rehash` (`vmtool rehash`, `vvm rehash`); `vetra image finalize` maps to it; `vetra seal` is code sealing only (R9-CLI-03) |
| 2 | the VVM option `--require-signed` and the VRE key `verify.require_signed` | kept; equal to `--seal=internal` for images |
| 3 | `--verify off` of the VRE launcher | unchanged; sealing never widens it |
| 4 | `CliToolError` is full | no `ERR_CLI_*` added; `SealError` is a separate enum |
| 5 | the seal set maps launcher rejection to `65`, inside the range the CLI reserved for embedders | resolved by assigning `65`–`67` to the image-launcher family (architecture document Section 1.2.2) |

## 10.3 Cross-Links

[`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) · [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) · [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md) · [`../platform/seal/1-overview-goals-and-threat-model.md`](../platform/seal/1-overview-goals-and-threat-model.md) · [`../platform/seal/5-cli-commands-and-toggles.md`](../platform/seal/5-cli-commands-and-toggles.md) · [`../platform/seal/6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) · [`../platform/seal/7-rematerialization-transaction.md`](../platform/seal/7-rematerialization-transaction.md) · [`../platform/vbf/1-overview-and-goals.md`](../platform/vbf/1-overview-and-goals.md) · [`../platform/vvm/12-launcher-command-line-and-environment.md`](../platform/vvm/12-launcher-command-line-and-environment.md) · [`../platform/vre/2-launcher-command-line-and-environment.md`](../platform/vre/2-launcher-command-line-and-environment.md) · [`../platform/vdk/2-tool-catalog-and-command-line-reference.md`](../platform/vdk/2-tool-catalog-and-command-line-reference.md)
