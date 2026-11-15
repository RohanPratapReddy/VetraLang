# VBF SECURITY CONSIDERATIONS

- **NOTE**: A VBF module is parsed and compiled by a privileged component (the VRE's materializer inside the seal agent's worker) from bytes that may have crossed a network. This file states what VBF protects and does not protect, the attacks on the parser, verifier and lowering, the resource limits that bound them, decompression and size attacks, determinism-related risks, and the rule that **confidentiality comes from sealing, not from VBF**. Status: **DESIGN**.
- **NOTE (related)**: the sealing threat model is [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md); the VVM security model is [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md); the VRE security model is [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md).

## Table of Contents

1. [What VBF Is and Is Not](#1-what-vbf-is-and-is-not)
2. [Threat Table](#2-threat-table)
3. [Malformed Input Hardening](#3-malformed-input-hardening)
4. [Decompression and Resource Attacks](#4-decompression-and-resource-attacks)
5. [Hash and Identity Considerations](#5-hash-and-identity-considerations)
6. [Information Leakage](#6-information-leakage)
7. [Lowering as an Attack Surface](#7-lowering-as-an-attack-surface)
8. [Capabilities and Natives](#8-capabilities-and-natives)
9. [Recommendations](#9-recommendations)
10. [Cross-Links](#10-cross-links)

---

# 1. What VBF Is and Is Not

| Statement | Detail |
| :--- | :--- |
| VBF is **not secret** | the module is plaintext structure: types, control flow, constants, data and the names of exports and imports are all readable by anyone who has the bytes; the 6-bit name alphabet and name erasure reduce readability but are **obscurity**, not protection |
| protection comes from sealing | a sealed container encrypts the module and signs a manifest that binds `core_hash`; at rest and in transit the module is confidential and authentic only through the seal ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) |
| VBF alone gives **integrity against accident**, not against an adversary | the hashes in the header are computed by whoever wrote the file; an attacker can recompute them; only a signature outside the module (the seal) establishes origin |
| VBF is **not** a sandbox | a verified module is well formed and type-correct; its authority comes from the capabilities of the process that runs the lowered code and the declared capability classes of native imports |
| plain VBF is not designed for source recovery | recovery data is the job of the DCVBF variant ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 10) |

# 2. Threat Table

| Threat | Vector | Defence | Residual risk |
| :--- | :--- | :--- | :--- |
| parser memory corruption | crafted lengths, counts, offsets | all offsets and counts range-checked before use; counts checked against remaining bytes before allocation; the verifier is written in the memory-safe Vetra subset; fuzzing ([`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md)) | implementation bugs |
| denial of service by size | huge counts, deep types, enormous functions | global and per-function limits ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 8, [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 5), policy overrides downwards, wall-clock budget | lowering time is not bounded by verification (Section 7) |
| decompression bomb | tiny compressed section, huge raw | ratio cap 1024, per-section and total caps, streaming decode with output bound | none beyond the caps |
| verifier algorithmic attack | irreducible CFG forcing quadratic dominance, deep type nesting | dominator pass limit 8, type depth 64, linear checks | policy must still bound function size |
| type confusion in lowering | module passes a weak verifier but violates an invariant of the back end | the verifier proves the full typing and dominance rules; the lowering re-runs the VIR verifier (`ERR_COMP_IR_VERIFY_FAILED`) after reading | gaps between the two verifiers are bugs |
| tampering | modified module | `core_hash` and `full_hash` recomputed; seal signature over the manifest | none beyond hash collision |
| downgrade or replay | an old vulnerable module | seal `release_counter` and trust-store high-water mark | seal policy |
| substitution of a dependency | different module for an import | `PINNED` imports compare `core_hash`; `$std` digest check of the VRE | unpinned imports bind by name and type |
| hostile specialization | module claims `ptr_width`/`endian` to confuse lowering | assumptions are checked against the target; mismatch is refusal | none |
| side channels in lowering | secret-dependent timing in the lowering process | not in scope; the process handles no secret beyond the module itself | the module may contain secrets in data; keep it sealed |
| constant-time loss | lowering turns `ct.select` into a branch | forbidden by the operation rules ([`6-operation-set.md`](6-operation-set.md) Section 14.3); `$const_time` regions not representable in v1 | **PENDING CONVENTION (R8-VBF-15)** |
| malicious natives | a module imports a powerful native | capability classes declared per native, checked against the session before lowering and call time | policy |
| unsafe operations | `inttoptr`, out-of-range accesses | defined traps in checking builds; the signer's trust is the boundary | an unsafe signed module can misbehave as signed code can |
| debug-data leakage | debug sections reveal names and paths | not shipped in sealed payloads by default; only logical names; no host data ([`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md)) | a producer that ships debug data chooses to |
| reproducibility attacks | non-determinism hiding a malicious difference | canonical form and `--verify-reproducible`; `core_hash` as identity | none |
| resource exhaustion through the seal agent | repeated rematerialization requests | seal policy and quotas; cache keyed by hashes | policy |

# 3. Malformed Input Hardening

| Rule | Detail |
| :--- | :--- |
| validate before allocate | every `vec` count is compared with the bytes remaining in the section and with the format limit before reserving memory |
| no recursion on untrusted depth | type traversal, predicate trees and name paths use explicit stacks with depth bounds (type 64, predicate 16, path 64 segments) |
| integer overflow | offsets and sizes are checked with overflow-safe arithmetic (`offset + stored_size`); `ULEB` decoding rejects overlong forms and values above the field range |
| no trust in tables | indices are range-checked at **each** use, not only at table validation |
| no trust in order | sortedness, uniqueness and canonical numbering are checked, not assumed |
| fail closed | a verifier or parser error aborts the whole module; there is no partial lowering |
| bounded diagnostics | failure payloads contain bounded excerpts and never raw module data beyond that |
| hash before parse | parse sections only after the hashes agree ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 3) |
| memory discipline | decoded structures live in an arena freed in bulk; secrets of the container (keys) never share memory with module structures |
| reserved space | every reserved field and bit must be zero so that a future assignment cannot be abused by a downgraded reader |

# 4. Decompression and Resource Attacks

| Control | Value |
| :--- | :--- |
| per-section ratio | at most 1024 (`raw_size / stored_size`) |
| per-section raw size | at most `2^31 - 1`, subject to policy |
| total raw size | at most 2 GiB, subject to policy; the default VRE policy is much lower (a design default of tens to hundreds of MiB for rematerialization, set in the policy file) |
| output bound | the decoder stops at `raw_size` and fails if the frame continues; a frame whose content size field disagrees with `raw_size` is rejected |
| window size | zstd window bounded (8 MiB) so the decoder's memory is bounded |
| nesting | no compressed section may contain a container, archive or nested VBF; sections are flat byte streams |
| time | the verifier and parser are linear; a wall-clock budget aborts with `ERR_INTERP_TIMEOUT` |
| memory | peak memory bounded by a small multiple of the module's raw size plus per-function tables; `ERR_INTERP_MEMORY_LIMIT` beyond the policy |

# 5. Hash and Identity Considerations

| Point | Statement |
| :--- | :--- |
| algorithm | SHA-256 with domain-separated inputs (tags `VBFcore`, `VBFfull`, leaf prefix `0x00`, interface tag); no length-extension concern because all inputs are fixed-structure |
| collision resistance | the seal signature over `core_hash` is as strong as SHA-256 collision resistance |
| second preimage on canonical form | two different canonical modules cannot share a hash (ids and ordering are canonical); non-canonical equivalents hash differently, which is safe (identity is the bytes' hash) |
| optional sections | included in hashes, so skipping them in a reader does not let an attacker alter them undetected |
| stripped modules | `core_hash` unchanged: an attacker who controls only debug data cannot change code but can change debug sections of an unbound module; bind `full_hash` when debug data matters |
| header consistency | header hash fields are redundant with the recomputed hashes and with the manifest; any disagreement fails |

# 6. Information Leakage

| Item | Leaks | Mitigation |
| :--- | :--- | :--- |
| exported and imported names | the public interface and dependencies | inherent; sealing hides them at rest |
| struct names with RTTI | type names | omit RTTI (`$rtti: false`) |
| data blobs | string literals, tables | seal; there is no per-blob obfuscation |
| module name and version | identity of the product | inherent |
| function sizes and structure | an analyst can reverse the algorithms from the CFG | VBF is IR: it is analysable by anyone with the plaintext; sealing is the control |
| debug sections | everything source-level | do not ship |
| compiler identity | none (no producer string) | by design |
| file timestamps and paths | none | by design |

# 7. Lowering as an Attack Surface

The lowering pipeline (instruction selection, register allocation, emission, linking) is large, and bugs in it are triggered by crafted *valid* modules. Controls: the VIR verifier after reading and after major passes (`--verify-ir`); resource budgets (function size above 100,000 VIR instructions drops optimization as the compilation engine specifies, `W_OPT_FUNCTION_TOO_LARGE`); execution in the seal agent's protected worker with no network and a minimal file view ([`../seal/8-hardening-and-key-stores.md`](../seal/8-hardening-and-key-stores.md)); fuzzing of the lowering with verified random modules; reproducer bundles written only to protected storage and never containing plaintext the policy forbids.

# 8. Capabilities and Natives

A native import declares its capability class; the verifier's `native` check rejects classes the session does not grant, and the call is checked again at call time ([`../vvm/8-native-interface-and-system-call-bridge.md`](../vvm/8-native-interface-and-system-call-bridge.md) Section 4). VBF has no raw system call, no inline machine code and no instruction that bypasses the import table, so the set of host services a module can request is **exactly** its import table, which a policy can inspect before lowering.

# 9. Recommendations

| For | Recommendation |
| :--- | :--- |
| producers | emit canonical modules; ship no debug data in sealed payloads; omit RTTI names when not needed; pin critical imports; bind `full_hash` when debug data is shipped |
| the VRE | verify at the safe level before lowering; enforce resource limits; refuse specialized modules for foreign target classes by default; record provenance; never store plaintext VBF |
| reviewers | read the import table and natives first; compare `interface_hash` to the expected one; check `required_features` against what the product needs |
| implementers | write the parser as a total function from bytes to a result; fuzz it; keep decoders free of data-dependent allocation |

# 10. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md)
