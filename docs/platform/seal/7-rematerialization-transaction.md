# VETRA CODE SEALING: THE ATOMIC REMATERIALIZATION TRANSACTION

- **NOTE**: A sealed container built for another OS or CPU runs on this host through **rematerialization**: decrypt, verify, verify the VBF module, lower, assemble, link, check against the manifest, then commit and run a local artifact. This file specifies the whole sequence as **one atomic transaction**: all-or-nothing, staged in a protected area, with a single linearization point, a write-ahead journal, crash recovery, idempotence, an execution gate without time-of-check to time-of-use gaps, a cache, and a defined failure behavior.
- **NOTE (status)**: DESIGN; nothing is implemented. The VBF module is the portable payload defined by the VBF set ([`../vbf/`](../vbf/1-overview-and-goals.md), entry [`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md)); this file only uses its verify and lower entry points by name.
- **NOTE (what atomicity gives)**: atomicity gives **consistency and crash safety**: either a verified local artifact is committed or nothing observable remains. It does **not** give secrecy against a privileged administrator of the executing host, who can read the worker's memory, the key store and the committed artifact ([`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) Section 6).
- **NOTE (VRE boundary)**: the VRE document says the launcher "runs images and libraries, never compiles". Rematerialization needs a lowering back end, assembler and linker. They are packaged as an **internal materializer component** of the VRE (no user-facing compiler, no flags, not invocable by users), running only inside the seal agent's worker. This exception is **PENDING CONVENTION (R7-SEAL-08)**; its contents come from the VDK back end libraries.

## Table of Contents

1. [Requirements Restated as Invariants](#1-requirements-restated-as-invariants)
2. [Actors, Regions and the On-Disk Layout](#2-actors-regions-and-the-on-disk-layout)
3. [The Steps](#3-the-steps)
4. [The State Machine](#4-the-state-machine)
5. [Protected Staging](#5-protected-staging)
6. [The Journal and Recovery](#6-the-journal-and-recovery)
7. [The Linearization Point: Commit Per Platform](#7-the-linearization-point-commit-per-platform)
8. [Crash and Power-Loss Analysis](#8-crash-and-power-loss-analysis)
9. [Idempotence and Concurrency](#9-idempotence-and-concurrency)
10. [The Execution Gate](#10-the-execution-gate)
11. [Running the Committed Artifact Per Platform](#11-running-the-committed-artifact-per-platform)
12. [The Cache](#12-the-cache)
13. [Failure Semantics and Audit](#13-failure-semantics-and-audit)
14. [Cross-Links](#14-cross-links)

---

# 1. Requirements Restated as Invariants

| # | Invariant | Where enforced |
| :-: | :--- | :--- |
| A1 | **all or nothing**: the final artifact is committed, or nothing observable remains: no plaintext file, no intermediate object, no half-installed binary, no cached partial state | Sections 5, 6, 7 |
| A2 | **protected staging**: a private area (separate identity and namespace, memory-backed, locked and zeroized, no core dumps, no `ptrace`); plaintext VBF and intermediate objects never leave the protected region | Section 5 |
| A3 | **single linearization point**: one atomic step after which the artifact is visible and executable; before it, nothing is | Section 7 |
| A4 | **crash safety**: a write-ahead intent record, recovery on restart (roll back the uncommitted, resume or discard), power-loss analysis | Sections 6 and 8 |
| A5 | **idempotence**: the same input gives the same cache entry; concurrent rematerializations of one input coordinate through a lock and deduplicate | Section 9 |
| A6 | **execution gate**: only a committed artifact whose manifest-bound hash and signature were verified **in the same transaction** runs, and the verified bytes are the executed bytes | Section 10 |
| A7 | **cache coherence**: committed artifacts are keyed by `(VBF hash, target, toolchain, policy)` with the same atomic commit and with invalidation on revocation | Section 12 |
| A8 | **one error**: any step failure maps to one registry error, the transaction aborts, staging is wiped, an audit record without secrets is written | Section 13 |

---

# 2. Actors, Regions and the On-Disk Layout

| Actor | Role |
| :--- | :--- |
| **caller** | the tool that wants an artifact (executor, `vetra seal materialize`); untrusted by the agent |
| **seal agent** | the long-lived protected service; re-verifies everything itself; owns the journal, locks, cache and the key store connection |
| **worker** | a short-lived child process of the agent, created per transaction, holding plaintext and keys; dies at the end of the transaction |
| **materializer** | the VBF verifier, lowering back end, assembler and linker library running inside the worker |

The agent **never trusts a "verified" claim from the caller**: V1 to V15 ([`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 2) are rerun inside the transaction.

```text
SEALROOT/                              agent-owned, mode 0700, local filesystem only
  journal/<txid>.wal                   write-ahead journal, one file per transaction
  stage/<txid>/                        persistent staging: ONLY the finished artifact and its record
  objects/<aa>/<cache_key_hex>/        committed entries (directory: artifact + record)
      artifact                         the local executable, library or .vmar
      record                           signed cache record (Section 12)
  objects/.dead/                       invalidated entries awaiting deletion
  locks/<cache_key_hex>.lock           advisory lock files
  index/cache.idx                      lookup hint, rebuildable, never authoritative
  audit/seal.log                       JSON lines, no secrets
RAM (worker only)                      plaintext VBF, key material, intermediate objects: anonymous locked
                                       pages, or a private tmpfs mounted inside the worker's mount namespace
```

`SEALROOT` and the staging directory are on **the same filesystem** (required for the atomic rename). The only plaintext that ever reaches persistent storage is the **final local artifact** (a normal OS executable of this host), because it must exist to be executed; it appears inside `stage/<txid>/` (agent-private, not traversable by users) and becomes visible only after the commit rename. Plaintext VBF, key material and intermediate objects never touch persistent storage.

Per-user installations ([`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 2): the agent runs as the user, so `SEALROOT` is protected only against **other** users, not against the user. This is a weaker guarantee that `vetra keys show` reports as `isolation: user`.

---

# 3. The Steps

| Step | Name | Action | Journal | Async or parallel |
| :-: | :--- | :--- | :--- | :--- |
| T0 | `ADMIT` | policy and scope check (V4), derive `cache_key` from `vbf_core_hash` (the module's `core_hash`), target, toolchain id, policy digest; take the per-key lock; cache lookup; a valid hit jumps to the **execution gate** | none | lookup async |
| T1 | `BEGIN` | create `stage/<txid>/`; write and `fsync` the `BEGIN` record; spawn the worker with the protections of Section 5 | `BEGIN` (fsync) | worker spawn async |
| T2 | `VERIFY` | V1 to V9 inside the agent: framing, suite, signature, trust, revocation, rollback, requirements | `STEP verify` | signatures parallel |
| T3 | `DECRYPT` | V10 to V13: hash ciphertext, open the wrap, check `key_commit`, decrypt the VBF module (and any needed section) into worker memory, check `pt_sha256` | `STEP decrypt` (hashes only) | hash and decrypt segments parallel |
| T4 | `VBF_VERIFY` | V14: the VBF verifier of the VBF set on the plaintext module; `core_hash` and `full_hash` recomputed and compared with the manifest and the module header, then the verifier at the safe level; version and `required_features` equal the manifest; the module is read as a 96-byte header, a variable-length section table (offsets implicit) and the section payloads; sections are decompressed (VLZ or zstd) under the ratio cap before hashing, and the `IMPI` entries are resolved by `core_hash` against the module store | `STEP vbf_verify` | per-function parallel where the VBF set allows |
| T5 | `LOWER` | lower the VBF module to the local target (OS, CPU, `isa_level`, `cpu_features`) through the materializer; the bytecode target (`vmar`) is a fallback **only for modules within the VM's profile mask** (the implemented VVM builds the integer profile only, so a module needing floats, vectors, atomics or `$async` cannot be lowered to it; [`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md)) | `STEP lower` | per-function `$pl` fan-out |
| T6 | `ASSEMBLE` | emit relocatable objects in memory | `STEP assemble` | per-object parallel |
| T7 | `LINK` | link into the final image (PE, ELF, Mach-O or `.vmar`); no on-disk objects | `STEP link` | serial after objects |
| T8 | `CHECK` | V15: export table digest equals `abi_sha256`; capability list digest equals `caps_sha256`; same-target rebuild digest equals `rebuild_sha256` when declared; image self-verification (the VVM 13 checks for `.vmar`; the loader checks for native images) | `STEP check` | checks parallel |
| T9 | `PREPARE` | write the artifact and the record into `stage/<txid>/` through the descriptor, `fsync` the files and the directory; compute `artifact_sha256`; append and `fsync` `PREPARE{artifact_sha256, final_path, revocation_epoch, trust_epoch}` | `PREPARE` (fsync) | file write async |
| T10 | `COMMIT` | **atomic rename** of `stage/<txid>/` to `objects/<aa>/<cache_key>/` without replacing; `fsync` the parent; this is the linearization point | `COMMIT` (fsync) | none (single syscall) |
| T11 | `PUBLISH` | update the lookup index (a hint), notify waiters | `STEP publish` | async |
| T12 | `CLEANUP` | zeroize and exit the worker; delete any stage remains; release the lock; append `END` | `END` | async |
| T13 | `EXEC` | the execution gate of Section 10 (separate from the transaction but bound to it by `artifact_sha256`) | none | |

Steps T2 to T8 are pure computation inside protected memory: failing any of them aborts with nothing on disk but the journal and an empty or absent stage directory.

---

# 4. The State Machine

## 4.1 States

```vetra
$struct: $state_tx_idle           { $id: 0;  $name: "IDLE"; }
$struct: $state_tx_admitted       { $id: 1;  $name: "ADMITTED"; }
$struct: $state_tx_staged         { $id: 2;  $name: "STAGED"; }
$struct: $state_tx_verified       { $id: 3;  $name: "VERIFIED"; }
$struct: $state_tx_decrypted      { $id: 4;  $name: "DECRYPTED"; }
$struct: $state_tx_vbf_ok         { $id: 5;  $name: "VBF_OK"; }
$struct: $state_tx_lowered        { $id: 6;  $name: "LOWERED"; }
$struct: $state_tx_assembled      { $id: 7;  $name: "ASSEMBLED"; }
$struct: $state_tx_linked         { $id: 8;  $name: "LINKED"; }
$struct: $state_tx_checked        { $id: 9;  $name: "CHECKED"; }
$struct: $state_tx_prepared       { $id: 10; $name: "PREPARED"; }
$struct: $state_tx_committed      { $id: 11; $name: "COMMITTED"; }
$struct: $state_tx_published      { $id: 12; $name: "PUBLISHED"; }
$struct: $state_tx_aborting       { $id: 13; $name: "ABORTING"; $error_code: u32; }
$struct: $state_tx_aborted        { $id: 14; $name: "ABORTED"; $error_code: u32; }

$stmac: ($name <- "rematerialize_tx"; $model <- "finite-state-machines"){
    $current_state: &$state_tx_idle;
    $transition: ($from <- &$state_tx_idle, $to <- &$state_tx_admitted, $guard <- (policy_ok == true)){ $current_state <- &$state_tx_admitted; }
    $transition: ($from <- &$state_tx_admitted, $to <- &$state_tx_staged, $guard <- (begin_durable == true)){ $current_state <- &$state_tx_staged; }
    $transition: ($from <- &$state_tx_prepared, $to <- &$state_tx_committed, $guard <- (rename_ok == true)){ $current_state <- &$state_tx_committed; }
    $transition: ($from <- &$state_tx_committed, $to <- &$state_tx_published, $guard <- (cleanup_done == true)){ $current_state <- &$state_tx_published; }
    $transition: ($from <- &$state_tx_staged, $to <- &$state_tx_aborting, $guard <- (step_failed == true)){ $current_state <- &$state_tx_aborting; }
    $transition: ($from <- &$state_tx_aborting, $to <- &$state_tx_aborted, $guard <- (wiped == true)){ $current_state <- &$state_tx_aborted; }
}
```

(The remaining forward edges `STAGED -> VERIFIED -> ... -> PREPARED` follow the table below; every non-terminal state before `COMMITTED` has an edge to `ABORTING`.)

## 4.2 Transition table (the observable timeline)

| From | To | Trigger | Async or parallel | On abort from this state |
| :--- | :--- | :--- | :--- | :--- |
| `IDLE` | `ADMITTED` | request received, V4 passed, lock taken, cache miss | lookup async | release lock |
| `ADMITTED` | `STAGED` | `BEGIN` durable, worker running | worker spawn async | kill worker, remove empty stage dir, `ABORT` record |
| `STAGED` | `VERIFIED` | V1 to V9 passed (gate G1) | signatures and store lookups parallel | cancel verification handles |
| `VERIFIED` | `DECRYPTED` | V10 to V13 passed (gate G2) | hashing and segment decryption parallel | cancel handles, zeroize plaintext and key |
| `DECRYPTED` | `VBF_OK` | V14 passed | per-function parallel | zeroize plaintext |
| `VBF_OK` | `LOWERED` | all functions lowered | `$pl` fan-out over the worker pool | cancel pending lowerings, free |
| `LOWERED` | `ASSEMBLED` | all objects emitted | per-object parallel | free |
| `ASSEMBLED` | `LINKED` | link done | serial | free |
| `LINKED` | `CHECKED` | V15 passed (gate G3) | parallel checks | free |
| `CHECKED` | `PREPARED` | files durable, `PREPARE` durable | async writes | delete `stage/<txid>/`, `ABORT` record |
| `PREPARED` | `COMMITTED` | rename and parent `fsync` succeeded | single call | (rename failed:) delete stage, `ABORT` |
| `COMMITTED` | `PUBLISHED` | index updated, worker gone, lock released, `END` | async | none: a commit is never undone |
| any before `COMMITTED` | `ABORTING` | any step failure, cancellation, timeout, signal | cancels everything outstanding | n/a |
| `ABORTING` | `ABORTED` | memory zeroized, worker dead, stage deleted, `ABORT` appended, audit written | async cleanup | n/a |

**What abort cancels**: every outstanding `$handle` of the transaction (hashing, decryption, lowering, assembly, file writes), the worker process (killed after a bounded grace period), the lock. **What abort guarantees**: no entry in `objects/`, no stage directory, no plaintext in persistent storage, journal terminated by `ABORT`.

---

# 5. Protected Staging

| Protection | Linux | Windows | macOS | FreeBSD |
| :--- | :--- | :--- | :--- | :--- |
| separate identity | dedicated service user and group, `SEALROOT` mode `0700` | virtual service account, directory ACL deny users | `_vetraseal` role user | dedicated user |
| separate namespace | new mount, PID, IPC and network namespaces; private tmpfs for intermediates (`nosuid,nodev,noexec`, size limit) | job object, restricted token, no network access | sandbox profile (`sandbox_init` successor) | jail or `capsicum` |
| no `ptrace` | `PR_SET_DUMPABLE 0`, Yama `ptrace_scope >= 2`, no `CAP_SYS_PTRACE` in the worker, seccomp allow-list | protected process (light) where the OS permits, deny `PROCESS_VM_READ` to others | hardened runtime without `get-task-allow`, `PT_DENY_ATTACH` | `procctl` protections |
| no core dumps | `RLIMIT_CORE 0`, `MADV_DONTDUMP` on every secret mapping | WER exclusion, `SetErrorMode` | `RLIMIT_CORE 0` | `RLIMIT_CORE 0` |
| locked memory | `mlock` of every secret and plaintext buffer, `RLIMIT_MEMLOCK` raised for the agent, `MADV_WIPEONFORK` | `VirtualLock` | `mlock` | `mlock` |
| zeroization | `Zeroizing` on keys and plaintext; wipe on every exit path including abort; compiler-proof `secure_zero_slice` | same | same | same |
| swap and hibernation | locked pages are not swapped; hibernation images may contain RAM: the transaction refuses to start while hibernation is imminent only if the platform exposes it (otherwise documented limit) | same | same | same |
| temp artifacts | none on disk except the final artifact in `stage/<txid>/` | same | same | same |
| audit | an entry at start and at end of every transaction | same | same | same |

Failure to establish any required protection is `ERR_SEAL_STAGING_UNPROTECTED` with the missing item named; policy may allow a documented **degraded** profile (`seal.degraded_staging: allow`, default `deny`) that the audit log marks; `--strict` forbids it.

Plaintext VBF and intermediate objects live only in the worker's locked anonymous memory or its private tmpfs; the **agent** (outside the worker) never holds them, and the **caller** never receives them.

---

# 6. The Journal and Recovery

## 6.1 Journal record

A journal file is a sequence of fixed-header records, appended with `O_APPEND` and `fsync` at the marked points.

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 4 | `rec_len` |
| 4 | 1 | `kind`: 1 `BEGIN`, 2 `STEP`, 3 `PREPARE`, 4 `COMMIT`, 5 `END`, 6 `ABORT` |
| 5 | 1 | `step_id` (T-number) |
| 6 | 2 | reserved, zero |
| 8 | 16 | `txid` |
| 24 | 8 | `monotonic_ns` |
| 32 | 32 | `prev_hash`: SHA-256 of the previous record (the first has 32 zero bytes) |
| 64 | `payload_len` | payload (`BEGIN`: `cache_key`, `manifest_sha256`, pid, `SEALROOT` generation; `PREPARE`: `artifact_sha256`, stage and final paths, `trust_epoch`, `revocation_epoch`; `ABORT`: `SealError` code) |
| end | 32 | `self_hash`: SHA-256 of this record (header and payload) |

The chain makes a torn or reordered journal detectable. A journal holds **hashes and paths only**: no keys, no plaintext, no recipient secrets. `payload` strings are length-prefixed and bounded.

## 6.2 Write protocol

1. Append `BEGIN`; `fsync` the file and the journal directory; only then create the stage directory.
2. `STEP` records are not individually synced (they are progress hints); a crash may lose them.
3. Append `PREPARE` after the artifact and record are durable; `fsync`.
4. After the commit rename and parent `fsync`, append `COMMIT`; `fsync`.
5. Append `END` after cleanup; the journal file may then be deleted (retained per `seal.audit.retention` as an audit aid).

## 6.3 Recovery on restart

The agent scans `journal/` before serving requests:

| Journal state | Evidence | Action |
| :--- | :--- | :--- |
| `BEGIN` only (no `PREPARE`) | any stage content is partial | **roll back**: delete `stage/<txid>/`, append `ABORT` (reason: recovery rollback), audit |
| `PREPARE`, no `COMMIT`, final directory absent | stage directory present | verify `artifact_sha256` of the stage artifact; if it matches and `trust_epoch` and `revocation_epoch` equal the current ones and the lock is free: **resume** (perform the rename, fsync, append `COMMIT`); otherwise **discard** (delete the stage, append `ABORT`) |
| `PREPARE`, no `COMMIT`, final directory present | the rename completed before the crash | verify `artifact_sha256` of the committed artifact; match: append `COMMIT` (roll forward); mismatch: move to `objects/.dead/`, append `ABORT`, audit as anomaly |
| `COMMIT`, no `END` | commit durable | finish cleanup, append `END` |
| `END` or `ABORT` | finished | delete or archive |
| broken hash chain or torn record at the tail | storage damage | truncate at the last valid record and treat as the state above; if a record in the middle is invalid: `ERR_SEAL_JOURNAL_CORRUPT`, quarantine the journal and its stage directory, the cache entry (if any) is revalidated by hash |

Recovery is **idempotent**: running it twice has the same effect. It never decrypts anything and never needs a key (it works from hashes), so it can run before the key store is unlocked. Orphan `stage/` directories without a journal are deleted. Orphan `objects/` entries without a valid `record` are moved to `.dead/`.

---

# 7. The Linearization Point: Commit Per Platform

The **linearization point** is the atomic directory rename of `stage/<txid>/` to `objects/<aa>/<cache_key>/` that **does not replace** an existing entry. Before it succeeds nothing is visible; after it succeeds the artifact is visible and executable. The caller is told "committed" only after the **durability** step (the parent directory flush) returned.

| Platform | Preparing files | Atomic no-replace rename | Durability |
| :--- | :--- | :--- | :--- |
| Linux | create files with `open(O_CREAT|O_EXCL|O_WRONLY|O_CLOEXEC)` (or `O_TMPFILE` plus `linkat`), write, `fchmod`, `fsync(fd)`; `fsync(stage dir fd)` | `renameat2(old, new, RENAME_NOREPLACE)` on the directory (kernel 3.15 or newer on ext4, XFS, btrfs, tmpfs); if the filesystem lacks it, `rename` under the held exclusive lock plus a prior `fstatat` existence check (safe because every writer uses the lock) | `fsync(parent dir fd)`; mounts with `nobarrier` or volatile caches are refused by a startup self-test (`ERR_SEAL_STAGING_UNPROTECTED`) |
| FreeBSD | as Linux | `renameat` under the lock with existence check (no `RENAME_NOREPLACE`) | `fsync(parent fd)` |
| macOS | as Linux | `renamex_np(old, new, RENAME_EXCL)` | `fcntl(fd, F_FULLFSYNC)` on files and on the parent directory descriptor (plain `fsync` does not flush the drive cache) |
| Windows | `CreateFileW` with `FILE_FLAG_WRITE_THROUGH`, `WriteFile`, `FlushFileBuffers` on each file | `MoveFileExW(stage, final, MOVEFILE_WRITE_THROUGH)` **without** `MOVEFILE_REPLACE_EXISTING` (fails if the target exists, giving no-replace semantics) | `MOVEFILE_WRITE_THROUGH` returns after the metadata is flushed; NTFS journals metadata; a volume flush via `FlushFileBuffers` on a volume handle is the fallback. Replacing an existing **file** atomically is `ReplaceFileW` (used only for the lookup index hint, never for entries). **Transactional NTFS** (`MoveFileTransactedW`, `CreateTransaction`) is deprecated by the platform and is **not relied on** |
| network and removable filesystems | refused: `SEALROOT` must be on a local filesystem whose rename and flush semantics pass the startup self-test (create, rename-no-replace, kill, verify) | n/a | `ERR_SEAL_STAGING_UNPROTECTED` |

A replacement of an **invalid** entry never overwrites: the invalid directory is first renamed into `objects/.dead/` (atomic, under the lock), then the new entry is committed with the no-replace rename. Between the two renames a concurrent lookup sees "absent" and waits on the lock, never a partial entry.

---

# 8. Crash and Power-Loss Analysis

The table lists every point at which the process or the machine may stop and the observable state after recovery.

| Cut point | State on disk | After recovery | Observable result |
| :--- | :--- | :--- | :--- |
| before `BEGIN` is durable | nothing, or a torn journal head | journal discarded | nothing happened |
| after `BEGIN`, in T2 to T8 | journal, empty or absent stage dir | roll back | nothing happened; the caller retries |
| during the artifact write (T9) | partial files in `stage/<txid>/` | roll back, directory deleted | nothing happened |
| after files durable, before `PREPARE` durable | complete stage, journal lacks `PREPARE` | roll back | nothing happened (the work is redone on retry) |
| after `PREPARE` durable, before the rename | complete stage, `PREPARE` | resume if hash and epochs match, else discard | either committed or nothing; never partial |
| rename done, parent not yet flushed, power loss | the directory entry may or may not survive the loss | if absent: as the previous row; if present: hash check then roll forward | either state is **consistent**; the caller was not yet told "committed" |
| parent flushed, `COMMIT` not appended | entry durable | roll forward, append `COMMIT` | committed |
| `COMMIT` appended, cleanup interrupted | entry durable, maybe worker residue gone with the process | finish cleanup | committed |
| torn write of the artifact inside a committed directory after the fact (media failure, not crash) | artifact bytes differ | the execution gate's hash check fails; entry moved to `.dead/` | `ERR_SEAL_MANIFEST_MISMATCH`, rebuild on next run |
| ENOSPC at the journal | no `BEGIN` | abort with `ERR_SEAL_COMMIT_FAILED` | nothing happened |
| ENOSPC while writing the stage | partial stage | abort, delete stage | nothing happened |
| ENOSPC at `fsync` of the parent after a successful rename | entry present, durability unknown | treated as **not committed to the caller**: the transaction rolls forward on recovery if the hash matches; the caller got `ERR_SEAL_COMMIT_FAILED` and may retry, which finds the committed entry (idempotent) | consistent |

Disk-write ordering relies on the platform's `fsync` semantics; drives that acknowledge flushes they have not performed can violate any journaling scheme (a stated limit). SSD and copy-on-write filesystems may retain the deleted bytes of **rolled-back stage artifacts** (machine code, never the VBF module or keys) until overwritten; mitigation is a private volume with encryption at rest (`seal.cache.encrypt_at_rest`, **PENDING**, then the executor decrypts into the sealed memory object).

---

# 9. Idempotence and Concurrency

| Mechanism | Rule |
| :--- | :--- |
| cache key | `cache_key = SHA-256("vetra-seal/v1/cachekey\0" || vbf_core_hash || len(triple) || triple || u64le(cpu_features) || toolchain_build_id || policy_digest)`; the same inputs give the same key |
| single winner | the per-key lock (`flock(LOCK_EX)` on Linux, FreeBSD, macOS; `LockFileEx` on Windows) serializes rematerializations of one key; the OS releases it if the holder dies (crash safe) |
| waiters | the second request finds the lock held, then `$await`s a directory event for `objects/<aa>/<key>` (inotify, kqueue, `ReadDirectoryChangesW`) or lock release, up to `seal.wait`; then re-checks the cache; on timeout `ERR_SEAL_LOCK_TIMEOUT` |
| duplicate work | if two agents race without the lock (a crashed lock service), the no-replace rename lets exactly one commit; the other gets `EEXIST`, discards its stage, and uses the winner's entry after the execution-gate checks |
| DCVBF payloads | the `core_hash` of a DCVBF module differs from that of its plain projection (`required_features` bit 12 is inside `core_hash`), so a DCVBF and the plain module built from the same source have **different cache keys** and separate entries |
| same input, same output | with `--deterministic` toolchains the committed bytes are identical; otherwise the entries are **equivalent** (same declared semantics, V15 passed), not necessarily byte-identical |
| different inputs | different keys, no interaction |
| retry after failure | safe at any point; recovery has cleaned up |

---

# 10. The Execution Gate

The executor may run only an artifact that satisfies all of:

1. it is a **committed** entry (a record and an artifact inside `objects/<aa>/<key>/`);
2. the record's signature (role 4, by the installation key) verifies and its `manifest_sha256`, `artifact_sha256`, `trust_epoch`, `revocation_epoch` are current: the epochs equal the present values, otherwise the entry is revalidated (signer still trusted and not revoked) or dropped;
3. the bytes about to run hash to `artifact_sha256`, **computed over the same descriptor that will be executed** (Section 11);
4. the `manifest_sha256` of the container being run equals the record's.

On a cache **miss** the gate is the end of the transaction: the committed bytes were verified in the same transaction (T8, T9 hashes) and the same descriptor discipline applies from T9 on. On a **hit** a "lookup transaction" performs checks 1 to 4 under a shared lock; it has no journal records because it writes nothing.

| Rule | Statement |
| :--- | :--- |
| no TOCTOU | verification and execution share one descriptor or one sealed memory object (Section 6 of the verification file); the path is never reopened |
| no path trust | the index is a hint; authority is the record and the hash |
| revocation applies | a revoked signer's entries fail check 2 at the next run; running processes are not killed (policy `seal.kill_on_revoke`, default `false`) |
| the process cannot swap its own image | the entry's files are not writable by the user; the running image is a private mapping |

---

# 11. Running the Committed Artifact Per Platform

The committed artifact is a normal local executable (or library or `.vmar`). It must be started **from the verified descriptor**, without exposing the cache directory to users.

| Platform | Mechanism | Plain statement of limits |
| :--- | :--- | :--- |
| Linux | the agent opens the entry file once, copies it while hashing into a `memfd` (sealed with `F_SEAL_*`), passes the descriptor to the executor over a Unix socket (`SCM_RIGHTS`); the executor calls `execveat(fd, "", ..., AT_EMPTY_PATH)`; for libraries the VRE loader maps from the descriptor | the process image is an anonymous file; `/proc/<pid>/exe` shows it; a root user can read it |
| FreeBSD | as Linux with `shm_open(SHM_ANON)` and `fexecve` | same |
| macOS | no executable from an anonymous object; the agent starts the artifact from its private directory on behalf of the caller after verifying the opened descriptor, and keeps the file locked from replacement | the file exists on disk in the agent-private directory (not visible to users) |
| Windows | no `fexecve`; the agent calls `CreateProcessAsUserW` on the entry file with the caller's token, with the file opened `FILE_SHARE_READ` only; the directory ACL denies users | same: a file in an agent-private directory |
| `.vmar` | the VVM loads from the sealed memory object; no file is executed | no limit beyond memory access |

Where a platform lacks anonymous executable objects, "no intermediate files" holds for **plaintext VBF and objects** (never on disk), while the **committed artifact itself** exists as a private file; this is the artifact the owner's requirement asks to commit.

---

# 12. The Cache

| Aspect | Rule |
| :--- | :--- |
| key | `cache_key` of Section 9 (VBF hash, target triple, `cpu_features`, lowering and compiler build id, policy digest) |
| entry | directory with `artifact` and `record` |
| record (signed by the installation key, tag `vetra-seal/v1/endorse\0`) | `cache_key`, `manifest_sha256`, `container_id`, `signer` public key, `release_counter`, `artifact_sha256`, `trust_epoch`, `revocation_epoch`, `toolchain_build_id`, `created`, `last_used` |
| commit | exactly the atomic commit of Section 7; entries are immutable once committed |
| invalidation triggers | the signer or its certificate is revoked; the trust entry is removed or its scope narrowed; the container's `not_after` passes; the toolchain or the materializer is upgraded (the build id changes the key, so old entries are not hit and are pruned); `seal.min_suite` or the policy digest changes (the key changes); `vetra seal cache purge` |
| lazy and eager | a trust or revocation change bumps the epochs; entries are revalidated lazily at the next use (check 2) and eagerly by `vetra seal cache verify` |
| deletion | invalid entries move to `.dead/` (atomic), then are deleted; deletion is best-effort wiping (unlink; see the SSD limit of Section 8) |
| size and age | `seal.cache.max_size`, `seal.cache.max_age`; least recently used first; never deletes an entry held by a running process |
| sharing between users | one cache per `SEALROOT`; entries are equivalent for all users of that installation; per-user policy differences are in `policy_digest` |
| offline | no network needed; the revocation epoch is the last known one |

---

# 13. Failure Semantics and Audit

| Step | Failure | Registry error (outward) | After |
| :--- | :--- | :--- | :--- |
| T0 | scope or policy forbids | `ERR_SEAL_SCOPE_DENIED` | nothing created |
| T0 | lock wait expired | `ERR_SEAL_LOCK_TIMEOUT` | nothing created |
| T1 | protections unavailable | `ERR_SEAL_STAGING_UNPROTECTED` | abort |
| T1 | journal or stage creation failed | `ERR_SEAL_COMMIT_FAILED` | abort |
| T2 | any of V1 to V9 | `ERR_SEAL_CONTAINER_INVALID`, `ERR_SEAL_UNSUPPORTED_SUITE`, `ERR_SEAL_SIGNATURE_INVALID`, `ERR_SEAL_UNTRUSTED_SIGNER`, `ERR_SEAL_SIGNER_REVOKED`, `ERR_SEAL_EXPIRED`, `ERR_SEAL_ROLLBACK`, `ERR_SEAL_REBUILD_FAILED` | abort |
| T3 | V10 to V13 | `ERR_SEAL_MANIFEST_MISMATCH`, `ERR_SEAL_NO_RECIPIENT`, `ERR_SEAL_DECRYPT_FAILED`, `ERR_SEAL_KEYSTORE_UNAVAILABLE` | abort, keys and plaintext zeroized |
| T4 to T7 | VBF verify, lowering, assembly, link | `ERR_SEAL_REBUILD_FAILED` with the inner error as cause | abort |
| T8 | semantics differ from the manifest | `ERR_SEAL_MANIFEST_MISMATCH` | abort |
| T9 | write or flush failed (ENOSPC, EIO) | `ERR_SEAL_COMMIT_FAILED` | abort, stage deleted |
| T10 | rename failed | `ERR_SEAL_COMMIT_FAILED` (an `EEXIST` is not a failure: the existing entry is used after the gate checks) | abort |
| recovery | damaged journal | `ERR_SEAL_JOURNAL_CORRUPT` | quarantine |
| any | invariant broken | `ERR_SEAL_INTERNAL` | abort |

The caller sees **one** error. The audit record (JSON line) holds: `txid`, timestamps, step reached, outcome, `SealError` code and cause codes, `container_id`, `manifest_sha256`, signer `key_id`, cache key, durations. It holds **no** key, plaintext, VBF byte, or recipient secret. On abort the sequence is: cancel handles, stop the worker, zeroize, delete stage, append `ABORT`, write the audit record, release the lock, return the error.

The transaction relies on the same registry style as the rest of the platform: no private codes; [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) Section 9 lists the enum and the cause mapping.

---

# 14. Cross-Links

[`1-overview-goals-and-threat-model.md`](1-overview-goals-and-threat-model.md) · [`3-container-format.md`](3-container-format.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`6-verification-pipeline-and-error-codes.md`](6-verification-pipeline-and-error-codes.md) · [`8-hardening-and-key-stores.md`](8-hardening-and-key-stores.md) · [`10-conformance-failure-modes-and-pending.md`](10-conformance-failure-modes-and-pending.md) · [`../vre/2-launcher-command-line-and-environment.md`](../vre/2-launcher-command-line-and-environment.md) · [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md)
