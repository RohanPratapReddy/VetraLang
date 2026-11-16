# VETRA CODE SEALING: VERIFICATION IN THE COMPILER, INTERPRETER, EXECUTOR AND DEBUGGER; ASYNC PIPELINE; ERROR CODES

- **NOTE**: This file defines exactly **what each tool checks, in which order, and with which error**, when a sealing scope is on; the asynchronous pipeline that keeps the cost low; debugger rules (the debug grant); the behavior of checkpoints, hot reload, JIT and W^X; plugins and native libraries; and the registry enum `SealError` (`E7640..E7659`).
- **NOTE (status)**: DESIGN. The implemented VVM rejects `SIGNED` images. Cost figures are **design targets**, never measurements.
- **NOTE (when off)**: with every scope off none of this runs; the behavior is that of the existing engine documents ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md), [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md), [`../../engines/execution-engine.md`](../../engines/execution-engine.md), [`../../engines/debug-engine.md`](../../engines/debug-engine.md)).

## Table of Contents

1. [What Each Tool Checks](#1-what-each-tool-checks)
2. [The Ordered Checks](#2-the-ordered-checks)
3. [Order of Checks and the Signature Gate](#3-order-of-checks-and-the-signature-gate)
4. [The Asynchronous Verification Pipeline](#4-the-asynchronous-verification-pipeline)
5. [Strict and Streaming Order, Caching, Prefetch, Cost Targets](#5-strict-and-streaming-order-caching-prefetch-cost-targets)
6. [Time of Check to Time of Use](#6-time-of-check-to-time-of-use)
7. [Debugger Behavior and the Debug Grant](#7-debugger-behavior-and-the-debug-grant)
8. [Checkpoints, Hot Reload, JIT, W^X and Profile Data](#8-checkpoints-hot-reload-jit-wx-and-profile-data)
9. [`SealError`: the Registry Enum and Mapping](#9-sealerror-the-registry-enum-and-mapping)
10. [Plugins, Native Libraries, Reproducible Builds](#10-plugins-native-libraries-reproducible-builds)
11. [Cross-Links](#11-cross-links)

---

# 1. What Each Tool Checks

| Tool | Consumes | Checks when a scope is on | Decrypts? | Rejects with |
| :--- | :--- | :--- | :-: | :--- |
| **compiler** (`vetrac`, the compilation engine) | sealed dependencies (`.vlib` with a container, plugins, `$import`ed sealed modules); source is not sealed | V1 to V8 of Section 2 for every sealed input before reading its interface; the cleartext `INTERFACE` section (hash in the manifest) is used for type checking; implementation sections are **not** decrypted unless `--lto` of a sealed dependency is granted by its signer (`GRANT_REQUIRED` flag); on output, signs or seals per [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md) Section 2 | only with an explicit grant | `SealError` before any compile step; the build fails with exit `1` |
| **interpreter** (VVM `Session::load_module`, REPL `--load`) | a sealed `.vmar`, a container with a `.vmar` slice or VBF module | V1 to V14; the VVM 13 checks run **after** decryption on the inner image; code generated inside a session (`$inptrexec`, REPL input) is local and not sealed | yes (via the agent) | `SealError`; inner failures keep `ERR_INTERP_BYTECODE_VERIFY` |
| **executor** (`vetra run`, `vetra exec`, `vre run`; the execution engine) | a sealed native wrapper, a fat container, a sealed `.vmar` | V1 to V15; rematerialization transaction when no matching slice; execution of the **committed artifact by descriptor** | yes (via the agent) | `SealError`; exit `65`; the program is never started |
| **debugger** (`vetra debug`, the debug engine) | the same artifacts, plus processes started from them | V1 to V8 always; attach, read, symbols and stepping policy of Section 7 | symbols only with a grant | `ERR_SEAL_GRANT_REQUIRED`, `ERR_DEBUG_ATTACH_DENIED`, `ERR_DEBUG_REDACTED_REGION` |

"Signature checked first, then compile or execute" is the invariant: no stage past V8 starts before the signature gate of Section 3 has opened.

---

# 2. The Ordered Checks

| # | Check | What exactly | On failure |
| :-: | :--- | :--- | :--- |
| V1 | locate and frame | find the container (offset 0, trailer, or host section, [`3-container-format.md`](3-container-format.md) Section 8); header magic, `hdr_crc32c`; table bounds and overlaps (Section 3 of the format file) | `ERR_SEAL_CONTAINER_INVALID` |
| V2 | suite and format | `format_major` known; `suite_id` known and at least `seal.min_suite`; algorithm ids equal the suite's | `ERR_SEAL_UNSUPPORTED_SUITE` |
| V3 | manifest canonical form | tags ascending, no duplicates, no unknown critical tag, mirrors (`suite`, `flags`) equal the header, string and list limits, section entries consistent with the section table | `ERR_SEAL_CONTAINER_INVALID` |
| V4 | scope and policy | `intended_scopes` bit for each enabled scope that the load needs; floor and ceiling of `seal.yml`; the container's mode is allowed here | `ERR_SEAL_SCOPE_DENIED` |
| V5 | signature | each signature record: public key validation ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 2.4), `Eddsa::verify_strict` over `DST || manifest`; the policy's required roles are all present and valid; countersignatures bind the publisher signature | `ERR_SEAL_SIGNATURE_INVALID` (cause `InvalidSignature`, `E7003`; for an attached VC the cause is a `VcError` of validation steps 1 to 4: `ERR_VC_MALFORMED`, `ERR_VC_SIGNATURE_INVALID`, `ERR_VC_KEY_INVALID`, `ERR_VC_ALGORITHM_UNSUPPORTED`) |
| V6 | trust | each required signer's full 32-byte key is in the trust store with a matching scope, or certified by a trusted organization for that scope; validity window (local clock; notary time if present) | `ERR_SEAL_UNTRUSTED_SIGNER`, `ERR_SEAL_EXPIRED` (causes: `VcError` `ERR_VC_ISSUER_UNKNOWN`, `ERR_VC_CHAIN_INVALID`, `ERR_VC_USAGE_DENIED`, `ERR_VC_SCOPE_MISMATCH`, `ERR_VC_TRUST_STORE`, `ERR_VC_NOT_YET_VALID`, `ERR_VC_EXPIRED`; chain rules in [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md)) |
| V7 | revocation | signer and certificate not in the revocation data; freshness per `seal.revocation` | `ERR_SEAL_SIGNER_REVOKED` (causes: `VcError` `ERR_VC_REVOKED`, `ERR_VC_REVOCATION_UNAVAILABLE`; VRL rules in [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md)) |
| V8 | rollback | `release_counter` not below the store's `max_release_counter` for `(signer, product_id)`; `not_after` not passed | `ERR_SEAL_ROLLBACK`, `ERR_SEAL_EXPIRED` |
| V9 | requirements | `min_runtime`; the VBF `required_features` (the manifest `vbf_required_features`, which includes bit 12 `DCV` for a DCVBF payload) and version (major 2) are implemented by the local lowering (the version 2 bits 13 `GRAPH`, 14 `VLZ` and 15 `UID64` included); unknown **required** bits refuse, unknown `optional_features` bits are ignored ([`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) Section 7); the target or portable payload exists | `ERR_SEAL_REBUILD_FAILED` (cause names the missing item) |
| V10 | ciphertext integrity | `sha256` of each needed stored section equals `ct_sha256` | `ERR_SEAL_MANIFEST_MISMATCH` |
| V11 | recipient | find a wrap whose `recipient_key_id` matches a local key (IK, group key); none matches | `ERR_SEAL_NO_RECIPIENT` |
| V12 | key opening and commitment | agent opens the wrap (X25519, HKDF, AEAD), recomputes `key_commit`, compares in constant time | `ERR_SEAL_DECRYPT_FAILED` |
| V13 | decryption and plaintext integrity | per segment AEAD; `sha256` of the plaintext equals `pt_sha256`; lengths match | `ERR_SEAL_DECRYPT_FAILED`, `ERR_SEAL_MANIFEST_MISMATCH` |
| V14 | inner verification | for a `.vmar`: the VVM 13 checks (`ERR_INTERP_BYTECODE_VERIFY`); for a VBF module, in this order: (1) the container-level checks of V10 and V13 already passed; (2) `core_hash` (and `full_hash` when bound) **recomputed** from the plaintext (the 96-byte header and the variable section table read first; sections decoded under the ratio cap, VLZ or zstd, and hashed raw; the version 2 `core_hash` includes the import closure through the `IMPI` leaf) equals the manifest value equals the module header value (three agreeing values, [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 4.2); (3) only then the VBF verifier at the **safe** level (rule ids `Vnn.nn`, including the VLZ stream rule `V1.13` and, with the imported modules available in the module store, the import identity rule `V4.05`; [`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md)); a hash disagreement is `ERR_SEAL_MANIFEST_MISMATCH`, a verifier rejection is `ERR_SEAL_REBUILD_FAILED` with the VBF rule id as cause; for a DCVBF payload (`payload_kind` 3) also `dcvbf_extra_hash` is recomputed from `DCVM` and kinds 50 to 63 (including `RTX1` and `RTX2`, kinds 58 and 59) and compared with tag `0017`, and the `DCVM` fields are compared with the tag ([`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md) Section 3): a disagreement is `ERR_SEAL_MANIFEST_MISMATCH` (cause `ERR_DCV_BIND_MISMATCH`), a failing check 18 `recovery` is `ERR_SEAL_REBUILD_FAILED` (cause a `DcvbfError`, normally `ERR_DCV_MANIFEST_INVALID`); for source payload: the front end | `ERR_SEAL_MANIFEST_MISMATCH` (hash disagreement), `ERR_SEAL_REBUILD_FAILED` (cause: the inner error) |
| V15 | post-rebuild semantics | the rebuilt artifact's export table digest equals `abi_sha256`; its capability list digest equals `caps_sha256`; same-target same-toolchain rebuild digest equals `rebuild_sha256` when declared | `ERR_SEAL_MANIFEST_MISMATCH` |

V1 to V9 need only public data and run **in process** in every tool. V10 may also run in process. V11 to V15 involve secrets or plaintext and run inside the agent's protected region ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md)).

---

# 3. Order of Checks and the Signature Gate

1. The order V1 to V15 is fixed. A tool may run independent checks in parallel (Section 4) but **may not act on the outcome of a later check before all earlier checks of the gate have passed**.
2. **Signature gate (G1)**: V1 to V8 passed. Before G1 opens: no section bytes are read beyond what V10 needs for hashing, no key is unwrapped, no code is mapped, no compile or execute step starts.
3. **Decrypt gate (G2)**: V10 to V12 passed. Before G2 opens: no plaintext exists.
4. **Run gate (G3)**: V13 to V15 passed (and, in the transaction, the commit happened). Before G3: nothing executes.
5. Errors are reported from the **first** failing check; the tool prints one error, the cause chain, and the `container_id` and `key_id` where known. Error text never contains key bytes, plaintext or segment contents.
6. Failures are **uniform** where an oracle would leak: AEAD failures at V12 and V13 report the same outward error; the timing of key-commitment comparison is constant.
7. A container whose scope is off is handled before V5 (V4); sealed data is never silently ignored.

---

# 4. The Asynchronous Verification Pipeline

The process is mostly asynchronous so that it costs little at run time: header parsing and signature verification are microseconds and happen while the rest of the file is still being read and hashed. The execution engine's rule applies: every long operation returns a `$handle`; only the final gates are synchronization points.

```vetra
at $env:$path::$default <- "std.crypto" get .

$struct: SealVerified {
    $buf[u8, 32] manifest_sha256;
    $buf[u8, 32] signer_public;
    u64 release_counter;
    bool encrypted;
}

$async $fn: "seal_verify_public"(&$buf[u8] top_of_file, &SealPolicy policy, &TrustStore store) -> Result[SealVerified, SealError] {
    $var: ContainerView view <- parse_metadata_block(top_of_file)?;                      # V1 to V3: bounded, no allocation beyond meta_len
    $var: $handle[Result[$void, SealError]] sig_h  <- $spawn verify_signatures_async(&view, policy);       # V5
    $var: $handle[Result[$void, SealError]] trust_h <- $spawn check_trust_and_revocation_async(&view, store, policy);   # V6 V7 V8
    $var: Result[$void, SealError] scope_r <- check_scope(&view, policy);                  # V4: pure, immediate
    scope_r?;
    $await sig_h?;
    $await trust_h?;                                                                       # signature gate G1 opens here
    $ret Ok(SealVerified::from_view(&view));
}

$async $fn: "seal_open_and_check"(ContainerHandle c, &SealVerified v, &SealAgent agent) -> Result[OpenedModule, SealError] {
    $pl: (serial, SIME) {
        $stage: "hash_stored_sections" {
            # V10: SHA-256 over each needed section, windows read ASYNC from storage tiers
        }
        $stage: "open_wrap_and_commit" {
            # V11 V12: the agent unwraps K and checks key_commit; K never leaves the agent
        }
        $stage: "decrypt_segments_in_parallel" {
            # V13: independent segments fan out over the worker pool; plaintext stays in the protected region
        }
        $stage: "inner_verify" {
            # V14: VVM 13 checks or VBF verifier on the plaintext
        }
    }
    $ret agent.finish_open(c, v).await;
}
```

| Property | Statement |
| :--- | :--- |
| overlap | while V1 to V3 parse the top of the file, the reader prefetches the first section windows; V5 (Ed25519) and V6 to V8 (store lookups) run in parallel; V10 hashing streams behind the reader |
| what blocks | only gate G1 (nothing downstream may *use* data before it opens), the single agent call that opens the wrap, and the commit of the transaction |
| cancellation | a failed check cancels the outstanding handles of the same load (`ERR_EXEC_CANCELLED`-style internal cancel), wipes any buffers, reports one error |
| back-pressure | stage handles are bounded; a flood of containers is limited by the `$tc` admission of the execution engine (`ERR_EXEC_POOL_SATURATED` retryable) |
| agent calls | one request per container for V11 and V12; the agent runs V13 to V15 internally for rematerialization |
| no busy waiting | all waits are `$await` on handles, completed by `$intr` events |

Overlap does not change the outcome: a tool that ran a stage early discards the result if a gate later fails. Speculative **use** (mapping or executing) before G1 is forbidden.

---

# 5. Strict and Streaming Order, Caching, Prefetch, Cost Targets

## 5.1 Verification orders

| Order | Behavior | Default for |
| :--- | :--- | :--- |
| `strict` | V10 (whole-section ciphertext hash) completes before V13 starts decrypting that section | all sections; always for rematerialization, which commits only after everything passes |
| `streaming` | decryption of segment `i` may begin when its own AEAD tag verifies, while the whole-section hash completes; the section is not **used** past the verified prefix; the hash must still complete before G3 | optional, for sections above 64 MiB; never for rematerialization commit |

Streaming is safe against an outside attacker because each segment's AEAD tag is keyed with a secret the attacker lacks, and the manifest signature is already verified (G1). It is off by default because `strict` gives one simple invariant ("hash first").

## 5.2 Caching verified results

| Cache | Key | Value | Invalidation |
| :--- | :--- | :--- | :--- |
| in-process verified set | `(manifest_sha256, trust_epoch, policy_digest)` | `SealVerified` | any trust-store or policy change bumps `trust_epoch`; process exit |
| agent endorsement record | the same key plus `artifact_sha256` | signed local endorsement (role 4) | trust epoch, revocation epoch, toolchain change ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) Section 12) |
| VVM verified-module cache | module content hash plus `isa_rev` plus verifier build (existing, [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) Section 10) | inner verification result | unchanged; applies to the **plaintext** hash, and the cache entry is never stored on disk in clear form for sealed code |

A cache hit skips V5 to V8 but **never** skips the byte-binding of Section 6: the bytes about to run are hashed or sealed-fd bound again.

## 5.3 Prefetch

On a `vetra run` the executor starts reading the container and the trust store as soon as the path is known (before engine attach); for fat containers it reads only the manifest and the section table first, then prefetches the matching slice or the VBF module windows. The agent may be pre-spawned by the supervisor (`--seal-wait`).

## 5.4 Cost numbers (design targets)

| Step | Design target | Note |
| :--- | :--- | :--- |
| parse header and manifest (a few KiB) | at most 20 us | bounded memory |
| Ed25519 strict verify, one signature | 60 to 150 us per core | two signatures double it; batch verify is only an accelerator |
| trust and revocation lookup | at most 10 us warm | in-memory index |
| SHA-256 of sections | at least 1.5 GB/s per core with SHA instructions, at least 400 MB/s portable | streaming |
| X25519 plus HKDF plus AEAD open of one wrap | 100 to 200 us | once per container per host start |
| XChaCha20-Poly1305 decryption | at least 1 GB/s per core with AVX2 or NEON, segments in parallel | |
| a 1 MiB `.vmar` sealed, warm | verify and decrypt below 3 ms before the VVM verifier (about 10 ms target for the verifier itself, VVM file) | |
| rematerialization of a small VBF module | tens to hundreds of ms, dominated by lowering and linking | cache hit afterwards |
| cache hit launch | verify record, hash by descriptor, run: about 1 ms per MiB of artifact (hashing) | removable with filesystem-level measurement (**R7-SEAL-15**) |
| everything with all scopes off | 0 | no code on the path |

These are targets for the design to meet or be revised against measurement; none has been measured.

---

# 6. Time of Check to Time of Use

The bytes that were verified are the bytes that run; the design never verifies a **path** and then opens it again.

| Platform | Mechanism |
| :--- | :--- |
| Linux | open the file once; `fstat`; read it through the descriptor into a `memfd` created with `MFD_ALLOW_SEALING`; hash while copying; apply `F_SEAL_SHRINK | F_SEAL_GROW | F_SEAL_WRITE | F_SEAL_SEAL`; verify against the sealed copy; for a rematerialized artifact, the committed file is opened once, hashed through the descriptor and executed with `execveat`/`fexecve` on that descriptor |
| FreeBSD | `shm_open(SHM_ANON)` with the seals available, or a private mapping of a read-only descriptor, then `fexecve` |
| macOS | no anonymous executable file; map the verified bytes privately (`MAP_PRIVATE`, then `vm_protect` read-only) for VVM images; for native artifacts the agent launches the committed file from its private directory and verifies the descriptor it opened ([`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) Section 11) |
| Windows | open with `FILE_SHARE_READ` only (denies writers), verify through the handle (map a section view), and create the process from that handle's file (`CreateProcess` through the agent on behalf of the caller); the file stays locked until the process maps its image |

| Rule | Statement |
| :--- | :--- |
| single source | verification input and execution input are the same descriptor or sealed memory object |
| no re-open | after V1 the tool never reopens the path |
| directory races | the final component is never followed through symlinks (`O_NOFOLLOW`); the containing directory is opened by descriptor in the agent's private area |
| mutation after verification | writers are denied by sealing or share mode; a private copy is the fallback |

---

# 7. Debugger Behavior and the Debug Grant

Debugging reveals plaintext (registers, memory, symbols, disassembly). Therefore **debugging sealed code needs a grant**, unless the debugger's user is the signer or a recipient allowed by policy.

## 7.1 Levels

| Level | Allowed | Requires |
| :--- | :--- | :--- |
| 0 deny | nothing: `vetra debug` refuses to launch or attach with `ERR_SEAL_GRANT_REQUIRED` | default for containers signed by another party |
| 1 black box | run under supervision: stdio, signals, exit status, timing, `--time` counters; no memory, register, symbol or stepping access | policy `debug.sealed: blackbox` |
| 2 symbols off, memory on | read and write of the program's data, stepping at the machine level, no `DEBUG_SYMBOLS` decryption, code pages remain redacted (`ERR_DEBUG_REDACTED_REGION`) | grant with `memory` |
| 3 full | everything including `DEBUG_SYMBOLS` and disassembly | grant with `symbols` and `memory` and `step` |

Containers signed by the **local installation's own key**, or by a key with scope `seal-self` marked as "this developer", get level 3 by policy `seal.self_debug` (default `true`): a developer debugs what they built.

## 7.2 The grant

A **debug grant** (**R7-SEAL-14**) is a small signed document (canonical TLV, tag `vetra-seal/v1/grant\0`, Ed25519) issued by the publisher or an organization key with scope `seal-debug`:

| Field | Meaning |
| :--- | :--- |
| `subject` | `container_id`, or `product_id` with a version range, or `manifest_sha256` |
| `audience` | `key_id` of the installation key that may use it, or `*` |
| `capabilities` | subset of `attach`, `memory`, `symbols`, `step`, `export` |
| `not_before`, `not_after` | validity (short, hours to days) |
| `serial` | for revocation |
| `signer` | issuer public key and signature |

Rules: a grant never widens what the **VVM capabilities** and the debugger's own policy permit (`attach` never widens capabilities, statement 3 of the VVM policy list); the check order of Section 2 still applies; the grant is verified like any signature (V5 to V7 semantics) and logged in the audit log; `export` additionally needs policy `seal.allow_export`.

## 7.3 Process-level protection of the running program

The process of a rematerialized artifact is started with debugger-attach protection (Linux `PR_SET_DUMPABLE 0`, Yama `ptrace_scope` respected, `RLIMIT_CORE 0`; Windows protected process light where the platform allows; macOS hardened runtime without `get-task-allow`). With a level-2 or level-3 grant the agent lifts exactly the protection the grant needs for that process, for that run. Without a grant a same-user `ptrace` attach fails with the OS error and the debugger reports `ERR_DEBUG_ATTACH_DENIED`. A root user can still attach ([`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) Section 6).

## 7.4 Core dumps and traces

Core dumps, crash dumps and TTD recordings of sealed programs exclude code pages and the protected region by default (`crash.include_memory: none`, TTD `--ttd` refused below level 3). The dump records `container_id` and `manifest_sha256`.

## 7.5 Source Recovery Authorization (DCVBF Payload)

When `payload_kind` is 3 (DCVBF, [`3-container-format.md`](3-container-format.md) Section 4.4) the extra sections that permit back-conversion to Vetra source are released **only** under a Vetra Certificate chain, never by a debug grant: the requester's VC has scope `source-recovery`, chains to the manifest's `recovery_authority` (or a trusted anchor when zero), names the requesting key, is valid and unrevoked, and policy `seal.allow_source_recovery` is true ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5.1). Lowering to machine code needs none of this: the VBF part of a DCVBF is processed like plain VBF. Without authorization, `vetra seal export --what=source` and the DCVBF back-conversion tool fail with `ERR_SEAL_GRANT_REQUIRED` (cause: VC missing, wrong scope, wrong subject, chain failure or revocation). Released data goes to the requester through the agent only, never to disk in clear unless `export` rules ([`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md) Section 6) also allow it; every release is audited.

The **causes** that appear under `ERR_SEAL_GRANT_REQUIRED` here are the members of two enums declared by the VC and DCVBF sets: `VcError` (`E7660..E7679`, [`19-vc-error-enum.md`](19-vc-error-enum.md)), for the certificate checks (validation steps 1 to 14 of [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) Section 6 and the workflow of [`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md)), and `DcvbfError` (`E7680..E7699`, [`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md)), for the recovery layer (no opening wrap, key commitment, shares, audit failure, `ERR_DCV_RECOVERY_DENIED`). The standalone DCVBF tool reports `ERR_DCV_RECOVERY_DENIED` itself with the `VcError` as cause; the sealed path reports `ERR_SEAL_GRANT_REQUIRED` with the `DcvbfError` (and through it the `VcError`) as cause. Container-level recovery-wrap records ([`3-container-format.md`](3-container-format.md) Section 6.1) are read by the agent only after V1 to V8 passed; a missing or unopenable record is `ERR_DCV_NO_WRAP` as the cause, never a `SealError` of its own.

---

# 8. Checkpoints, Hot Reload, JIT, W^X and Profile Data

## 8.1 Checkpoints

| Topic | Rule |
| :--- | :--- |
| content | a checkpoint of a sealed program contains program state, not decrypted code pages; the code region is rebuilt from the sealed container at restore (the checkpoint's binding to the program is the `container_id` and `manifest_sha256`) |
| binding | the checkpoint header should carry `container_id` and `manifest_sha256`; this is a proposed field addition for the CLI owner (**R7-SEAL-02**); restore verifies the same container (or a signed successor with the same `product_id`) |
| AEAD | the checkpoint AEAD ids are shared with this design (`1` AES-256-GCM, `2` XChaCha20-Poly1305); the checkpoint key is separate from `K` and from the IK |
| restore | `ERR_CLI_CKPT_AEAD_MISMATCH` and `ERR_SEAL_MANIFEST_MISMATCH` are distinct outcomes; a restore into a different container fails closed |
| secrets | secrets stay excluded from checkpoints unless sealed by the backend AEAD, as the VVM security file states |

## 8.2 Hot reload and redefinition

`Session::load_module` redefinition ([`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) Section 12) of sealed code requires: a **new** container verified through V1 to V15; the same `product_id`; a signer permitted for the product; `release_counter` not below the loaded one; the new module committed to the protected region before the entry-cell swap. A reload is atomic with respect to the swap: failure leaves the old code running.

## 8.3 JIT and W^X

| Topic | Rule |
| :--- | :--- |
| decrypted bytecode | lives in the protected region, mapped read-only after load, `mlock`ed, excluded from dumps |
| JIT output | the code cache is derived data; W^X and constant blinding stay as in [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) Section 8; code from sealed modules is tagged and **not persisted** (`seal.persist_code_cache: false`) |
| `jit_harden` | recommended on when sealed code runs on a host the publisher does not control; policy decides |
| speculation | no new speculation rule; sealing is not a side-channel defense |
| rematerialized native artifact | normal OS executable pages; no JIT involvement |

## 8.4 Profile data

`ICHINTS` and profile-derived `OSRMAP` hints (`HAS_PROFILE_DATA`) change only performance. For sealed images the hint sections are **local state**, written to the agent-owned cache with the local endorsement, never merged back into the shared signed container (**R7-SEAL-20**, with **R6-VVM-11**).

---

# 9. `SealError`: the Registry Enum and Mapping

The error enum of the seal layer. It lives in the crypto libraries block (`CRYPTO_LIBS`, first free slot `E7640`), in the style of [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8: one `@error_band`, variants `ERR_SEAL_*` equal to their absolute discriminants. Registration of the slot in the registry tables is **PENDING CONVENTION (R7-SEAL-05)**; the band is already declared here, which is what the registry checker scans.

```vetra
@error_band("E7640..E7659")
$enum: SealError : u16 {
    ERR_SEAL_NOT_SEALED            = 7640,   # code required to be signed or sealed is plain (scope on)
    ERR_SEAL_CONTAINER_INVALID     = 7641,   # magic, CRC, bounds, canonical form, table or manifest inconsistency
    ERR_SEAL_UNSUPPORTED_SUITE     = 7642,   # suite or algorithm id unknown or below seal.min_suite
    ERR_SEAL_SIGNATURE_INVALID     = 7643,   # a required signature does not verify
    ERR_SEAL_UNTRUSTED_SIGNER      = 7644,   # signer key not in the trust store for the needed scope
    ERR_SEAL_SIGNER_REVOKED        = 7645,   # signer or certificate revoked, or revocation data required but unavailable
    ERR_SEAL_NO_RECIPIENT          = 7646,   # no wrap record opens with a key of this installation
    ERR_SEAL_DECRYPT_FAILED        = 7647,   # key commitment or AEAD failure (uniform, no oracle)
    ERR_SEAL_MANIFEST_MISMATCH     = 7648,   # a section, plaintext or rebuilt artifact differs from the signed manifest
    ERR_SEAL_EXPIRED               = 7649,   # outside the validity window of a key or the container
    ERR_SEAL_ROLLBACK              = 7650,   # release counter below the accepted high-water mark
    ERR_SEAL_SCOPE_DENIED          = 7651,   # a scope, mode, target or action is not allowed by flags or policy
    ERR_SEAL_KEYSTORE_UNAVAILABLE  = 7652,   # installation key or signing key cannot be loaded or fails its self-check
    ERR_SEAL_STAGING_UNPROTECTED   = 7653,   # the protected staging area or process protections could not be established
    ERR_SEAL_REBUILD_FAILED        = 7654,   # VBF verify, lowering, assembly or linking failed (cause: the inner error)
    ERR_SEAL_COMMIT_FAILED         = 7655,   # atomic commit or its fsync failed; nothing is visible
    ERR_SEAL_JOURNAL_CORRUPT       = 7656,   # the transaction journal is damaged and cannot be recovered automatically
    ERR_SEAL_GRANT_REQUIRED        = 7657,   # debug or export grant missing, invalid or insufficient
    ERR_SEAL_LOCK_TIMEOUT          = 7658,   # concurrent rematerialization of the same input did not finish within seal.wait
    ERR_SEAL_INTERNAL              = 7659    # invariant violation inside the seal layer
}
```

The enum is complete in its band (20 of 20). Every outward failure of the seal layer is exactly one `SealError`; the lower-level error is the **cause** in the `ErrorGroup`/cause chain of the diagnostic (`--json` shows both):

| Outward `SealError` | Typical causes (reused registry entries) |
| :--- | :--- |
| `ERR_SEAL_SIGNATURE_INVALID` | `InvalidSignature` (`E7003`), `DhEccError::InvalidSignature` (`E7471`), `VcError::ERR_VC_SIGNATURE_INVALID` (`E7662`), `ERR_VC_MALFORMED` (`E7660`), `ERR_VC_ALGORITHM_UNSUPPORTED` (`E7675`) for an attached VC |
| `ERR_SEAL_DECRYPT_FAILED` | `CipherError::TagMismatch` (`E7422`), `InvalidTag` (`E7002`), `CryptoError::ERR_CRYPTO_VERIFICATION_FAILED` (`E7021`), `DhEccError::SmallSubgroup` (`E7472`) |
| `ERR_SEAL_KEYSTORE_UNAVAILABLE` | `CryptoEnclaveError::ERR_CRYPTO_ENCLAVE_KEYSTORE_LOCKED` (`E7083`), `ERR_CRYPTO_ENCLAVE_KEYSTORE_NO_ENTRY` (`E7084`), `ERR_CRYPTO_ENCLAVE_KEY_NOT_USABLE` (`E7075`), `ERR_CRYPTO_ENCLAVE_KEY_NOT_EXTRACTABLE` (`E7085`); `VcError::ERR_VC_KEY_UNAVAILABLE` (`E7678`) |
| `ERR_SEAL_STAGING_UNPROTECTED` | `CryptoError::ERR_CRYPTO_MLOCK_FAILED` (`E7023`), `ERR_CRYPTO_TIER_FORBIDDEN` (`E7024`) |
| `ERR_SEAL_REBUILD_FAILED` | `ERR_INTERP_BYTECODE_VERIFY` (`E9467`), `CompileError::ERR_COMP_IR_VERIFY_FAILED` (`E9221`), `ERR_COMP_LINK_UNDEFINED_SYMBOL` (`E9224`), `ERR_COMP_RELOC_OVERFLOW` (`E9226`), `ERR_COMP_UNSUPPORTED_TARGET` (`E9223`), VBF errors (owned by the VBF set); `DcvbfError::ERR_DCV_MANIFEST_INVALID` (`E7681`) when check 18 `recovery` fails on a DCVBF payload |
| `ERR_SEAL_MANIFEST_MISMATCH` (DCVBF payload) | `DcvbfError::ERR_DCV_BIND_MISMATCH` (`E7689`: `DCVM` disagrees with tag `0017`, or the extra hash differs) |
| `ERR_SEAL_UNTRUSTED_SIGNER`, `ERR_SEAL_EXPIRED` (certificate) | `VcError`: `ERR_VC_ISSUER_UNKNOWN` (`E7663`), `ERR_VC_CHAIN_INVALID` (`E7664`), `ERR_VC_USAGE_DENIED` (`E7669`), `ERR_VC_SCOPE_MISMATCH` (`E7670`), `ERR_VC_TRUST_STORE` (`E7676`) for the first; `ERR_VC_NOT_YET_VALID` (`E7665`), `ERR_VC_EXPIRED` (`E7666`) for the second ([`19-vc-error-enum.md`](19-vc-error-enum.md) Section 3); `X509PkiError::ChainNotFound` (`E7403`), `ExpiredOrNotYetValid` (`E7404`) only if an X.509 interoperability profile is added (R7-SEAL-21) |
| `ERR_SEAL_SIGNER_REVOKED` | `VcError::ERR_VC_REVOKED` (`E7667`), `ERR_VC_REVOCATION_UNAVAILABLE` (`E7668`) |
| `ERR_SEAL_GRANT_REQUIRED` | `DebugError::ERR_DEBUG_ATTACH_DENIED` (`E9400`), `ERR_DEBUG_REDACTED_REGION` (`E9411`); for source recovery (Section 7.5) **any `VcError`** (`E7660..E7679`: wrong scope `ERR_VC_USAGE_DENIED`, wrong subject `ERR_VC_SUBJECT_MISMATCH`, constraint `ERR_VC_SCOPE_MISMATCH`, chain, expiry, revocation) **or any `DcvbfError`** (`E7680..E7699`, normally `ERR_DCV_RECOVERY_DENIED` `E7691`, also `ERR_DCV_NO_WRAP` `E7684`, `ERR_DCV_SHARE_INSUFFICIENT` `E7698`, `ERR_DCV_AUDIT_FAILED` `E7692`) |
| `ERR_SEAL_LOCK_TIMEOUT` | `ExecEngineError::ERR_EXEC_DEADLINE_EXCEEDED` (`E9456`) |
| any cancelled load | `ExecEngineError::ERR_EXEC_CANCELLED` (`E9457`) |

Rules: one error per failed operation; the audit record carries the `SealError` code, the check number (V1 to V15) or transaction step, `container_id` and `key_id`, **no secrets**; the std enums keep their bands (they are not copied or renumbered); `VcError` (`E7660..E7679`) and `DcvbfError` (`E7680..E7699`) are sibling enums in the two bands that follow `SealError` and appear here only as causes; `vetra explain E7640` prints the Section 2 row for the code.

---

# 10. Plugins, Native Libraries, Reproducible Builds

| Topic | Rule |
| :--- | :--- |
| plugins loaded by the VRE module loader (`modules.allow_dynamic`) | may be fully sealed; the VRE loads them from the protected region with its own loader; policy `natives.require_signed` and the trust scope `native` apply |
| native libraries loaded by foreign loaders (`dlopen`, `LoadLibrary`) | **detached signature only** (`.vsig`, mode `sign`); confidentiality is not offered because the foreign loader needs clear machine code; the Vetra side checks the signature before it hands the path to the loader, and binds the check to the opened descriptor ([Section 6](#6-time-of-check-to-time-of-use)) |
| `.dll`, `.so`, `.dylib` built by `--emit=dll` | produced as a signed library with its `.vsig` when `seal` scopes are on; `cdylib` exports are unchanged |
| native bridge ids | unchanged; a sealed module's `CALL_NATIVE` table is part of the signed manifest through `caps_sha256` |
| reproducible builds | the sealed container is not byte-reproducible across runs unless `--seal-deterministic`; the reproducibility check (`ERR_CLI_NONDETERMINISTIC_BUILD`) compares **plaintext** hashes ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 9) |
| bootstrap | the bootstrap stages (`Stage 2 == Stage 3`) run with all scopes off; sealing is never part of the bootstrap fixed point |
| the standard library as shipped | covered by `release.sums` and the release signature; per-module `.vlib` sealing is not applied to `$std` |

---

# 11. Cross-Links

[`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) · [`19-vc-error-enum.md`](19-vc-error-enum.md) · [`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md) · [`2-cryptographic-design.md`](2-cryptographic-design.md) · [`3-container-format.md`](3-container-format.md) · [`5-cli-commands-and-toggles.md`](5-cli-commands-and-toggles.md) · [`7-rematerialization-transaction.md`](7-rematerialization-transaction.md) · [`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) · [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) · [`../../engines/execution-engine.md`](../../engines/execution-engine.md) · [`../../engines/debug-engine.md`](../../engines/debug-engine.md) · [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md)
