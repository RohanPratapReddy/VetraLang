# VBF SECURITY CONSIDERATIONS

- **NOTE**: A VBF module (format version **2.0**) is parsed and compiled by a privileged component (the VRE's materializer inside the seal agent's worker) from bytes that may have crossed a network. This file states what VBF protects and does not protect, the attacks on the parser, verifier and lowering, the resource limits that bound them, the **VLZ decoder** limits and decompression bombs, the consequences of **nameless modules**, the **import closure** attacks, the **uid space** and its overflow, determinism-related risks, and the rule that **confidentiality comes from sealing, not from VBF**. Status: **DESIGN**.
- **NOTE (related)**: the sealing threat model is [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md); the VVM security model is [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md); the VRE security model is [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md); the recovery layer of DCVBF has its own threat model ([`../dcvbf/14-threat-model-and-limits.md`](../dcvbf/14-threat-model-and-limits.md)).
- **NOTE (what version 2 changes)**: no name exists in a module (names are a DCVBF fact), so the old rows about readable export names and name pools are gone; the identity of an import is the exporter's `core_hash`, so binding by name is gone; compression has a second codec, VLZ, whose decoder is new attack surface; ids are ASSIGNED uids with a 32-bit space that can overflow into 64 bits.

## Table of Contents

1. [What VBF Is and Is Not](#1-what-vbf-is-and-is-not)
2. [Threat Table](#2-threat-table)
3. [Malformed Input Hardening](#3-malformed-input-hardening)
4. [Decompression and Resource Attacks](#4-decompression-and-resource-attacks)
5. [Hash and Identity Considerations](#5-hash-and-identity-considerations)
6. [Information Leakage](#6-information-leakage)
7. [Nameless Modules](#7-nameless-modules)
8. [Import Closure Attacks](#8-import-closure-attacks)
9. [The uid Space and Its Overflow](#9-the-uid-space-and-its-overflow)
10. [Lowering as an Attack Surface](#10-lowering-as-an-attack-surface)
11. [Capabilities and Natives](#11-capabilities-and-natives)
12. [Recommendations](#12-recommendations)
13. [Cross-Links](#13-cross-links)

---

# 1. What VBF Is and Is Not

| Statement | Detail |
| :--- | :--- |
| VBF is **not secret** | the module is plaintext structure: types, control flow, constants, data, the identities of imported modules and the exported uids are readable by anyone who has the bytes; the absence of names makes a module harder to read for a person, which is **obscurity**, not protection |
| protection comes from sealing | a sealed container encrypts the module and signs a manifest that binds `core_hash`; at rest and in transit the module is confidential and authentic only through the seal ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) |
| VBF alone gives **integrity against accident**, not against an adversary | the hashes in the header are computed by whoever wrote the file; an attacker can recompute them; only a signature outside the module (the seal) establishes origin |
| VBF is **not** a sandbox | a verified module is well formed and type-correct; its authority comes from the capabilities of the process that runs the lowered code and the declared capability classes of native imports |
| plain VBF is not designed for source recovery | recovery data is the job of the DCVBF variant ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 10); a stripped module has no name left to recover |

# 2. Threat Table

| Threat | Vector | Defence | Residual risk |
| :--- | :--- | :--- | :--- |
| parser memory corruption | crafted lengths, counts, offsets | all offsets and counts range-checked before use; counts checked against remaining bytes before allocation; the verifier is written in the memory-safe Vetra subset; fuzzing ([`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md)) | implementation bugs |
| denial of service by size | huge counts, deep types, enormous functions | global and per-function limits ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 8, [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 5), policy overrides downwards, wall-clock budget | lowering time is not bounded by verification (Section 10) |
| decompression bomb | tiny compressed section, huge raw | ratio cap 1024, per-section and total caps, streaming decode with output bound, VLZ virtual-byte and history rules; UVCF `compressed=1` `raw_length` guard checked before allocation (Section 4) | none beyond the caps |
| `0x80 -> 0x01` privilege boundary | untrusted `0x80` User Custom IRQ (`R3<->R3`) chaining into `0x01` Ring-0<->3 Fast-Ctrl (`__pipeline__`/`__vetragot__`/`__vctrl__`) | strict Ring-3/Ring-0 capability and verifier mediation on `0x80->0x01` transitions; reserved classifiers `0x05–0x1F` rejected fail-closed (Section 11) | policy |
| VLZ decoder attack | a stream that makes the decoder read, copy or allocate beyond bounds, or that decodes differently on two decoders | the decoder checks listed in Section 4.2 (rule `V1.13`); the stream format and the normative reference encoder are byte-exact, so two decoders must agree; test vectors | implementation bugs |
| verifier algorithmic attack | irreducible CFG forcing quadratic dominance, deep type nesting | dominator pass limit 8, type depth 64, linear checks | policy must still bound function size |
| type confusion in lowering | module passes a weak verifier but violates an invariant of the back end | the verifier proves the full typing and dominance rules; the lowering re-runs the VIR verifier (`ERR_COMP_IR_VERIFY_FAILED`) after reading | gaps between the two verifiers are bugs |
| tampering | modified module | `core_hash` and `full_hash` recomputed; seal signature over the manifest | none beyond hash collision |
| downgrade or replay | an old vulnerable module | seal `release_counter` and trust-store high-water mark | seal policy |
| substitution of a dependency | a different module for an import | an import is identified by the exporter's `core_hash` in `IMPI`; a different module has a different hash and does not resolve (Section 8) | the stand-in identity of a dependency-only entry binds nothing until the imported module exists |
| name spoofing | a module that claims to be another by a name | there is no name in the module; identity is `core_hash` only (Section 7) | a policy that matches modules by a name outside the module trusts that name |
| hostile specialization | module claims `ptr_width`/`endian` to confuse lowering | assumptions are checked against the target; mismatch is refusal | none |
| side channels in lowering | secret-dependent timing in the lowering process | not in scope; the process handles no secret beyond the module itself | the module may contain secrets in data; keep it sealed |
| constant-time loss | lowering turns `ct.select` into a branch | forbidden by the operation rules ([`6-operation-set.md`](6-operation-set.md) Section 14.3); `$const_time` regions not representable in version 2 | **PENDING CONVENTION (R8-VBF-15)** |
| malicious natives | a module imports a powerful native | capability classes declared per native, checked against the session before lowering and call time | policy |
| unsafe operations | `inttoptr`, out-of-range accesses | defined traps in checking builds; the signer's trust is the boundary | an unsafe signed module can misbehave as signed code can |
| debug-data leakage | debug sections reveal paths and structure | not shipped in sealed payloads by default; no names, only uids; no host data ([`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md)) | a producer that ships debug data chooses to |
| reproducibility attacks | non-determinism hiding a malicious difference | canonical form, the VLZ reference encoder and `--verify-reproducible`; `core_hash` as identity | none |
| resource exhaustion through the seal agent | repeated rematerialization requests | seal policy and quotas; cache keyed by hashes | policy |

# 3. Malformed Input Hardening

| Rule | Detail |
| :--- | :--- |
| validate before allocate | every `vec` count is compared with the bytes remaining in the section and with the format limit before reserving memory |
| no recursion on untrusted depth | type traversal, predicate trees and control-flow analysis use explicit stacks with depth bounds (type 64, predicate 16) |
| integer overflow | offsets and sizes are checked with overflow-safe arithmetic (`96 + table_length + sum(stored_size)`); `ULEB` decoding rejects overlong forms and values above the field range |
| no trust in tables | indices are range-checked at **each** use, not only at table validation |
| no trust in order | sortedness, uniqueness and canonical numbering are checked, not assumed |
| fail closed | a verifier or parser error aborts the whole module; there is no partial lowering |
| bounded diagnostics | failure payloads contain bounded excerpts and never raw module data beyond that |
| hash before parse | parse sections only after the hashes agree ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 3) |
| memory discipline | decoded structures live in an arena freed in bulk; secrets of the container (keys) never share memory with module structures |
| reserved space | every reserved field and bit must be zero so that a future assignment cannot be abused by a downgraded reader |
| variable section table | the table has no offsets, so a gap or an overlap cannot be written; `file_size` must equal `96 + table_length + sum(stored_size)` (`V1.14`) before any payload is read |

# 4. Decompression and Resource Attacks

## 4.1 Limits

| Control | Value |
| :--- | :--- |
| per-section ratio | at most 1024 (`raw_size / stored_size`) |
| per-section raw size | at most `2^31 - 1`, subject to policy |
| total raw size | at most 2 GiB, subject to policy; the default VRE policy is much lower (a design default of tens to hundreds of MiB for rematerialization, set in the policy file) |
| output bound | the decoder stops at `raw_size` and fails if the stream would produce more or less; a stream whose `raw_len` field disagrees with `raw_size` is rejected |
| UVCF `raw_length` guard | for **UVCF** bulk segments (`compressed = 1`, `[codec:16][raw_length:64][frame]`, [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md) Section 4.1.1), the decoder bounds `raw_length` against the `1024×` ratio cap and profile/policy limits **before** allocating or decompressing, and never trusts the inner codec frame's own size field |
| nesting | no compressed section may contain a container, archive or nested VBF; sections are flat byte streams |
| time | the verifier, parser and decoders are linear; a wall-clock budget aborts with `ERR_INTERP_TIMEOUT` |
| memory | peak memory bounded by a small multiple of the module's raw size plus per-function tables; `ERR_INTERP_MEMORY_LIMIT` beyond the policy |
| zstd (method 1, legacy decode) | window bounded (8 MiB) so the decoder's memory is bounded; the frame content size must equal `raw_size` |

## 4.2 The VLZ decoder

VLZ is the single codec of the platform ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 9); its decoder reads untrusted bytes in a privileged process. Every malformed stream is the registry entry `ERR_INTERP_BYTECODE_VERIFY`, check `container`, rule `V1.13`; for a DCVBF text stream after decryption the cause is `ERR_DCV_SOURCE_INVALID` or `ERR_DCV_RESOURCE_LIMIT`; no new error code exists.

| Attack | Defence |
| :--- | :--- |
| a compression bomb (a long match repeated to a huge output) | the output length is declared first (`raw_len`) and checked against the section `raw_size`, the global caps and the ratio cap 1024 **before** any output is produced; a match that would exceed `raw_len` is rejected |
| a match distance beyond the history | rejected; the history is the dictionary followed by the output so far, and a distance larger than that is `V1.13` (this is also what a wrong dictionary produces) |
| a short stream that makes the decoder read past its input | the decoder reads `0x00` beyond the end, but fails when it has read more than **5** such virtual bytes; the encoder strips at most 5 trailing zero bytes and verifies its output by decoding, and a stored stream whose last byte is `0x00` is rejected by the canonical check unless the decoder reads exactly 5 virtual bytes on it |
| **truncation by up to 5 bytes** | the virtual-byte limit does **not** detect a stream truncated by up to 5 bytes: the decoder reads zeros and produces output of the right length with wrong content. Such a truncation is caught by the **hash** (the leaf hash of the raw payload in plain VBF) or, for DCVBF, by the AEAD tag and the segment-count rule of the text layout; the decoder must therefore never be used on bytes whose hash has not been verified for anything that matters (hash before parse) |
| `props` outside the accepted set (`lc`, `lp`, `pb`) | rejected, so the literal-context table cannot be made larger than `(0x300 << 4)` probabilities (about 50 KiB for the reference `lc 3`) |
| an unknown or disallowed `dict_id` | any `dict_id` other than 0 in a plain VBF section is `V1.13`; an unknown `dict_id` in `RTX1` or `RTX2` is `ERR_DCV_UNSUPPORTED_FEATURE` (decoding only); `dict_id 2` without `RTX1` is rejected |
| a dictionary swapped by an attacker | the dictionary is part of the format version and is **frozen by its SHA-256**; the decoder verifies the hash of its embedded copy; a different dictionary yields a distance beyond the history or garbage that fails the plaintext hash |
| memory use | the history buffer is the output plus the dictionary (at most `raw_len + 8780` bytes) and the model is about 50 KiB: no allocation depends on an unchecked field |
| two decoders that disagree | the range coder, the model and the state machine are byte-exact; the seven vectors of the specification, the stored-stream canonical rules and the reference encoder make a disagreement a conformance failure, not an ambiguity |
| a nonreproducible stored form | an encoder other than the reference writes valid but different bytes; the hashes cover raw payloads, so identity is unchanged, and a reproducible build uses the reference encoder |
| a section that does not shrink | a producer must store it raw; a VLZ section not smaller than its raw size is rejected (canonical row `V2-07`) |

**Inner compression in DCVBF.** The same decoder runs on the plaintext of `RTX1` and `RTX2` after AEAD decryption and the plaintext hash; the ratio cap, the 5 virtual bytes and the history rules apply unchanged, and a violation is `ERR_DCV_RESOURCE_LIMIT` or `ERR_DCV_SOURCE_INVALID` ([`../dcvbf/14-threat-model-and-limits.md`](../dcvbf/14-threat-model-and-limits.md)).

# 5. Hash and Identity Considerations

| Point | Statement |
| :--- | :--- |
| algorithm | SHA-256 with domain-separated inputs (tags `VBFcore`, `VBFfull`, `VBFifce`, leaf prefix `0x00`); no length-extension concern because all inputs are fixed-structure |
| collision resistance | the seal signature over `core_hash` is as strong as SHA-256 collision resistance |
| second preimage on canonical form | two different canonical modules cannot share a hash (uids and ordering are canonical); non-canonical equivalents hash differently, which is safe (identity is the bytes' hash) |
| the import closure is in the identity | `IMPI` is a core section, so the `core_hash` of every imported module is inside the importer's `core_hash`; an attacker cannot swap a dependency without changing the importer's identity |
| optional sections | included in hashes, so skipping them in a reader does not let an attacker alter them undetected |
| stripped modules | `core_hash` unchanged: an attacker who controls only debug data cannot change code but can change debug sections of an unbound module; bind `full_hash` when debug data matters |
| header consistency | header hash fields are redundant with the recomputed hashes and with the manifest; any disagreement fails |
| the compression bits | not part of the leaf hash: a module with a compressed and one with an uncompressed `FLOW` have the same leaf but different `required_features` (bit `VLZ`), hence different `core_hash` values; this is safe (two distinct canonical files) and the seal binds the one it was given |

# 6. Information Leakage

| Item | Leaks | Mitigation |
| :--- | :--- | :--- |
| exported uids and imported identities | the shape of the public interface and which modules (by hash) the module depends on | inherent; sealing hides them at rest; the uids carry no names |
| names | **none**: a module contains no export name, import name, struct name, module name or version string beyond the three numbers of `META` | by design; recovery of names is a DCVBF capability behind a key |
| data blobs | string literals, tables | seal; there is no per-blob obfuscation |
| module version | the three `META` numbers | inherent |
| function sizes and structure | an analyst can reverse the algorithms from the CFG | VBF is IR: it is analysable by anyone with the plaintext; sealing is the control |
| debug sections | structure and source positions (no names) | do not ship |
| compiler identity | none (no producer string) | by design |
| file timestamps and paths | none | by design |
| compressed size | the stored size of a VLZ section correlates with its content | inherent; sealing hides the section sizes inside the ciphertext |

# 7. Nameless Modules

| Consequence | Statement |
| :--- | :--- |
| identity is only the hash | two modules with equal code and equal imports have equal `core_hash` whatever their file names; a name seen in a file system, a registry or a manifest is **not** part of the module and an attacker can choose it freely; a trust decision must therefore bind `core_hash` (the seal manifest does), never a name |
| no name-based confusion | there is no name table to shadow, no homograph, no duplicate-name rule and no case-folding rule in plain VBF; the validated symbol set of identifiers exists only inside DCVBF and is checked there (`[A-Za-z0-9_]+`, at most 255 bytes, not starting with a digit) |
| `recovery_modules` and the like | a policy that matches a module by name (the VC constraint of the recovery set) cannot read a name from a stripped or plain module; the name comes from the seal manifest or from the DCVBF name table after a tier 1 unwrap ([`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md) Section 4, **PENDING CONVENTION (R14-DCV2-10)**) |
| identity of a library without an author name | the importer binds the exporter's `core_hash`; who signed the exporter is a seal fact; two honest rebuilds of one source give one hash only if the toolchain is deterministic |
| interface comparisons | the interface hash covers exported uids and type structure only, so a module that exports the same structural types at the same uids is interface-equal to another one regardless of purpose; the check is a link-time consistency test, not a trust statement |
| a stand-in identity | a `DEP_ONLY` entry whose imported module does not exist yet carries a flagged stand-in identity (**PENDING CONVENTION (R14-VBF2-04)**); it binds nothing and must not be accepted for a release build |

# 8. Import Closure Attacks

An import is `(identity, used ordinals)` in `IMPI`; the identity is the imported module's `core_hash` ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 8, [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md)).

| Attack | Defence |
| :--- | :--- |
| substitute a dependency with a malicious module of the same interface | the identity is a hash of the dependency's whole core (including its own imports); a different module does not resolve (`ERR_COMP_LINK_UNDEFINED_SYMBOL` at load), so the substitution requires breaking SHA-256 or re-sealing the importer |
| change a deep dependency | the `core_hash` of every module in the closure feeds the importer's identity through its `IMPI` leaf, so a change anywhere makes a different closure; the verification chain walks the closure by hash |
| a dependency that exports a different kind or type at an ordinal | `V4.05`: a resolved imported entity must agree with the importing row in kind and structural type; the check needs the imported module and is skippable only offline, never for a release |
| ordinal confusion (use an export that the importer never declared) | an import row names an ordinal of the exporter's `EXPT`; the loader resolves ordinals by the exporter's export list and `V4.06` rejects an import that is never referenced and a reference without an ordinal |
| import cycles | the import graph must be a DAG (the compiler rejects cycles, `ERR_COMP_DAG_CYCLE`); a cycle cannot be written, because a `core_hash` would have to contain itself |
| an enormous closure (a closure bomb) | limits: `2^16` `IMPI` entries and `2^22` used entities per imported module and `2^22` entity rows per module; the loader resolves a closure under the policy limits on module count and total size, and a missing or oversized module fails closed |
| unpinned or floating resolution | the package manager resolves names and versions before the build and records `core_hash` per dependency ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md)); the module itself never contains a version range |
| the ordering of `IMPI` entries and uids | sorted and unique (`V4.01`), and the uid numbering must equal the canonical traversal (`V4.07`), so an attacker cannot hide an import by reordering |
| native tables | a `NATIVE` entry is a `u32` namespace id; the table is host-defined, a policy may refuse a namespace, and the capability class of every native is checked (Section 11) |
| plugins | a plugin shares no uids with its host; the load-time map is built from the plugin's `IMPI` and the host's `EXPT` ordinals (**PENDING CONVENTION (R14-VBF2-05)**), so a plugin cannot reach an entity the host did not export |

# 9. The uid Space and Its Overflow

Every entity, type, constant, value and block of a module has a **uid** ASSIGNED by the canonical traversal; plain VBF stores only entity uids, DCVBF keys its recovery tables by the whole enumeration ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 7).

| Risk | Defence |
| :--- | :--- |
| 32-bit overflow of the enumeration | the uid is a canonical `ULEB` of a 64-bit value; the feature `UID64` is required **if and only if** the enumeration count is at least `2^32`; a 32-bit reader refuses such a module in `required_features` before parsing |
| a uid above `0xFFFFFFFF` without `UID64` | rejected; and `UID64` set with a count below `2^32` is rejected (the one feature that is set exactly when needed, so an attacker cannot use the bit to widen parser paths) |
| wraparound in index arithmetic | uids and indices are 64-bit in a verifier written with checked arithmetic; offset and delta computations (`uid_delta = uid - previous - 1`) are checked for underflow and overflow; a sparse key column must be strictly ascending |
| unbounded `ULEB` | at most 5 bytes for a `u32`-ranged field and 10 bytes for a 64-bit field; the unused bits of the last byte must be zero; overlong encodings are rejected (canonical form) |
| huge entity counts | `2^22` entity rows, `2^22` values per function and `2^20` blocks per function bound the plain-VBF uids to a small range; a count that cannot fit the remaining bytes is rejected before allocation |
| uid reuse across closures | a uid is meaningful only inside its closure; two modules never share uids, so a uid from one module must never be interpreted in another (the plugin map is explicit, Section 8) |
| cost of the 64-bit form | none for plain VBF (entity counts stay below `2^22`); only a DCVBF module with more than `2^32` enumerated things needs it, and then every recovery uid is a `ULEB` of the 64-bit value |

# 10. Lowering as an Attack Surface

The lowering pipeline (instruction selection, register allocation, emission, linking) is large, and bugs in it are triggered by crafted *valid* modules. Controls: the VIR verifier after reading and after major passes (`--verify-ir`); resource budgets (function size above 100,000 VIR instructions drops optimization as the compilation engine specifies, `W_OPT_FUNCTION_TOO_LARGE`); execution in the seal agent's protected worker with no network and a minimal file view ([`../seal/8-hardening-and-key-stores.md`](../seal/8-hardening-and-key-stores.md)); fuzzing of the lowering with verified random modules; reproducer bundles written only to protected storage and never containing plaintext the policy forbids. The compact and immediate forms of version 2 (`brcmp`, `bounds`, `load.n`) are lowered by pattern, so each form has its own lowering test and the canonical rules forbid a general form where a compact one is required (a module with both spellings would hash differently but lower the same).

# 11. Capabilities and Natives

A native import declares its capability class; the verifier's `native` check rejects classes the session does not grant, and the call is checked again at call time ([`../vvm/8-native-interface-and-system-call-bridge.md`](../vvm/8-native-interface-and-system-call-bridge.md) Section 4). VBF has no raw system call, no inline machine code and no instruction that bypasses the import table, so the set of host services a module can request is **exactly** its import table (the `NATIVE` entries of `IMPI`), which a policy can inspect before lowering.

> Implementation status (`compl`): the statement above is the design. The intermediate code that `compl` writes and reads back with `--from-vbf` admits raw loads, stores, copies and system calls, and its verifier checks only that a module is well formed. Such a module is **trusted native code**: building it grants it everything a program of the user may do, and the import table does not bound it. Where the origin matters, the module is verified against a signature (the seal tools) before it is given to the compiler; `compl` does not ask for one.

In the **Unified 64-Bit (8-Byte) Word Framing**, classifier `0x80` (User Custom IRQs) is strictly confined to `R3<->R3` user-space dispatch. Any `0x80 -> 0x01` chaining into Ring-0<->3 Fast-Ctrl (`__pipeline__`/`__vetragot__`/`__vctrl__`) crosses the Ring-3/Ring-0 privilege boundary and is gated by verifier capability checks and `__vctrl__` mediation: untrusted `0x80` words cannot forge `0x01` kernel signals, syscalls, `SIGTERM`, or wave descriptors. Reserved classifiers (`0x05–0x1F`) are rejected fail-closed at verification.

# 12. Recommendations

| For | Recommendation |
| :--- | :--- |
| producers | emit canonical modules; ship no debug data in sealed payloads; pin critical dependencies by recording their `core_hash`; bind `full_hash` when debug data is shipped; compress with the VLZ reference encoder when reproducible stored bytes matter |
| the VRE | verify at the safe level before lowering; enforce resource limits and the ratio cap; verify the hash of every section before running a decoder on it; refuse specialized modules for foreign target classes by default; record provenance; never store plaintext VBF |
| reviewers | read the `IMPI` identities and natives first; compare `interface_hash` to the expected one; check `required_features` against what the product needs; never trust a file name as identity |
| implementers | write the parser as a total function from bytes to a result; fuzz it and the VLZ decoder (including streams cut by up to 5 bytes); keep decoders free of data-dependent allocation; use checked arithmetic for every uid and offset |

# 13. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) · [`../dcvbf/14-threat-model-and-limits.md`](../dcvbf/14-threat-model-and-limits.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md)
