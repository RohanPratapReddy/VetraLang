# VVM SECURITY, SANDBOXING & THE CAPABILITY MODEL

- **NOTE**: This file defines the VVM security model: the trust boundaries, what the verifier guarantees, the capability model and sandbox limits of sessions, the threat model for generated (JIT) code, signed images, secrets handling, and the relation to the platform-level isolation mechanisms. It is the analogue of the JVM's bytecode verifier plus security manager (deprecated in Java) plus modern module and sandbox practice. Sources: [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Sections 6, 23.5, 25, `docs/.vetra/platform/vvm/interpreter/spec/verifier.md`, [`../engines/security-and-cryptography.md`](../../engines/security-and-cryptography.md), [`../engines/memory-safety.md`](../../engines/memory-safety.md).
- **NOTE (status marks)**: **IMPLEMENTED**: verifier, capability classes at load, bounds-checked arena, read-only data, fuel; **DESIGN**: scoped capabilities, session limits, JIT hardening, signatures, enclaves; **PLATFORM**: policy statements of Section 11.
- **NOTE**: no error code is invented; violations map to `ERR_INTERP_SANDBOX_VIOLATION` (`E9463`), `ERR_INTERP_BYTECODE_VERIFY` (`E9467`), `ERR_INTERP_WX_VIOLATION` (`E9470`) and the `E83xx` memory codes.

## Table of Contents

1. [Security Goals and Non-Goals](#1-security-goals-and-non-goals)
2. [Trust Boundaries](#2-trust-boundaries)
3. [Layers of Defence](#3-layers-of-defence)
4. [The Verifier as the Primary Gate](#4-the-verifier-as-the-primary-gate)
5. [The Capability Model](#5-the-capability-model)
6. [Sandbox Limits of a Session](#6-sandbox-limits-of-a-session)
7. [Reduced Trust for Untrusted Code](#7-reduced-trust-for-untrusted-code)
8. [Threat Model for Generated Code](#8-threat-model-for-generated-code)
9. [Image Integrity and Signatures](#9-image-integrity-and-signatures)
10. [Secrets, Side Channels and Isolation Hardware](#10-secrets-side-channels-and-isolation-hardware)
11. [Platform Policy Statements](#11-platform-policy-statements)
12. [Comparison With the JVM Security Model](#12-comparison-with-the-jvm-security-model)
13. [Test Strategy](#13-test-strategy)
14. [Worked Examples](#14-worked-examples)
15. [Cross-Links](#15-cross-links)

---

# 1. Security Goals and Non-Goals

| Goal | Mechanism |
| :--- | :--- |
| untrusted bytecode cannot corrupt the host | verifier, bounds-checked arena, closed native table, capability classes |
| untrusted bytecode cannot exceed its resources | arena size, frame limit, fuel and step budget, time budget, memory limit |
| untrusted bytecode cannot read what it was not granted | capability checks before and at calls, scoped paths |
| generated code cannot become an attack tool | W^X, constant blinding, layout randomization, control-flow integrity landing pads |
| tampering is detectable | CRC per section, SHA-256 digests, signature chain (design) |
| secrets do not leak through the VM | secure-tier values never cached in inline caches, zeroized on pop |

Non-goals: protection against a malicious *host*, against hardware side channels beyond the listed mitigations, or against foreign code the program itself loads through `$translate` with a granted capability.

---

# 2. Trust Boundaries

| Boundary | Inside | Outside | Crossing |
| :--- | :--- | :--- | :--- |
| image | verified bytecode | the file's bytes | verifier |
| guest memory | the arena | host memory | bridge with range check |
| session | one capability set and limit set | other sessions and the host | channels only; capability intersection for derived sessions |
| tier | verified, guarded compiled code | speculation assumptions | guards, deoptimization |
| tenant | one `task_namespace_id` | other tenants of the host `$vmem` | key domains, ownership check |
| foreign code | the VVM's proof | the foreign library | trampoline, carrier thread, capability set |

---

# 3. Layers of Defence

| Layer | Mechanism | Status |
| :-: | :--- | :-: |
| 1 | language: ownership, borrow checking, no raw physical pointers | DESIGN (compiler) |
| 2 | image: verifier (13 checks), integrity digests | IMPLEMENTED |
| 3 | machine: bounds-checked access, read-only data, frame and fuel limits, exact traps | IMPLEMENTED |
| 4 | bridge: closed native table, class check at load and call | IMPLEMENTED (classes); DESIGN (scopes) |
| 5 | tiers: guards plus deoptimization, W^X, hardening | DESIGN |
| 6 | memory: guard pages, protection keys, tagging, sanitizers | DESIGN |
| 7 | host: seccomp, landlock, namespaces, enclaves | DESIGN (outside the VVM; see Section 10) |

---

# 4. The Verifier as the Primary Gate

The verifier is the contract of Section 3 of [`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md). Security-relevant properties it establishes:

| Property | Check |
| :--- | :--- |
| every register access is inside the frame | `regbounds` |
| every jump lands on an instruction start inside the function; loops enter through `OSR_ENTRY` | `branch` |
| constants are used with the kind they have; strings are NUL terminated and inside `DATA` | `consts` |
| registers are read only when defined on every path, with a matching kind | `typestate` |
| moved registers are not used | `ownmove` |
| frames and call windows are bounded | `stack` |
| exception ranges nest, handlers are valid | `exc` |
| native calls need granted classes | `native` |
| content digests match | `header` |

The kind lattice differs deliberately from the design text because the design order would make a register defined on only one path readable (unsound); the implementation lets `BOT` absorb. Verified code is *trusted by the tiers*: Tier 2 and Tier 3 assume it and add only guards for their own speculation.

**Soundness test**: accepted mutants of valid images run with files denied must never crash the host or leave the arena (fuzz layer).

---

# 5. The Capability Model

## 5.1 Object-capability principles

| Principle | VVM expression |
| :--- | :--- |
| start with nothing | a sandboxed component begins with no capabilities |
| unforgeable handles | capabilities are handles passed explicitly; guest code cannot construct one |
| immediate revocation | `handle.revoke()`; a revoked handle faults on use, never fails silently |
| attenuation only | derived sessions and snippets narrow by set intersection |
| auditable | each `$unsafe` block carries a `$safety:` string and is an audit point |

## 5.2 Capability grammar

`kind[:action[:scope...]]`, kinds `fs, net, process, ffi, env`. Examples: `fs:read:/data`, `fs:write:/tmp/out`, `net:connect:*.example.org:443`, `process:spawn:/usr/bin/cc`, `ffi:*`, `env:read:HOME`. A capability set is immutable for the session lifetime.

## 5.3 Implemented classes

`files (1)`, `memory (2)`, `exit (3)`, selected with `--caps LIST` (`none all fs mem exit`); the `native` check rejects images whose natives need ungranted classes. Scope grammar and the other classes are DESIGN.

## 5.4 Enforcement points

| Point | When |
| :--- | :--- |
| `native` verifier check | load |
| `CALL_NATIVE` | call time, with the actual arguments (path canonicalisation, anchored glob match) |
| `$translate` import | needs `allow_foreign` and the process capability for the compiler |
| environment access | only through session natives |

---

# 6. Sandbox Limits of a Session

Enforced, not advisory (design):

| Limit | Key | Default | Enforcement | Violation |
| :--- | :--- | :--- | :--- | :--- |
| memory | `max_memory_mb` | 512 | allocation accounting at the allocator hook (arena plus heap objects) | `ERR_INTERP_MEMORY_LIMIT` (evaluation aborted, session survives) |
| wall time | `timeout_ms` | 1000 per evaluation | checked at safepoints and by the rate limiter; hung natives interrupted through the bridge cancellation hook | `ERR_INTERP_TIMEOUT` |
| steps | `max_steps` | 0 (unlimited) | abstract step budget (bytecodes retired; fuel units) | `ERR_INTERP_TIMEOUT` |
| frames | `max_stack_frames` | 1,000,000 | frame count | `ERR_INTERP_STACK_DEPTH` |
| capabilities | `capabilities` | empty list | Section 5 | `ERR_INTERP_SANDBOX_VIOLATION` (names the capability) |
| foreign code | `allow_foreign` | false | `$translate` imports rejected | `ERR_INTERP_FOREIGN_SNIPPET` or `ERR_INTERP_SANDBOX_VIOLATION` |

In the implemented tool the equivalents are `--arena-mb`, `--stack-mb`, `--max-frames`, `--max-steps` and `--caps`.

---

# 7. Reduced Trust for Untrusted Code

Untrusted evaluation additionally runs with: no Tier 3 (fewer speculative compiled primitives), constant blinding on, code-layout randomization, masked indices after range guards, no `$translate`, and a `$vmem` namespace without the secure-SRAM capability. `jit_harden: true` is the default for evaluation of untrusted input.

---

# 8. Threat Model for Generated Code

| Threat | Mitigation |
| :--- | :--- |
| code injection through writable and executable pages | strict W^X; `ERR_INTERP_WX_VIOLATION` on any attempt; dual mapping avoided where per-thread write protection suffices |
| JIT spraying, constant smuggling | immediate constant blinding with a per-function random key; random inter-function padding of 0 to 4 KiB; random stencil ordering within a function |
| speculative-execution leaks (Spectre classes) | no serializing fences by default; masked index arithmetic after range guards on untrusted evaluation; retpoline-style indirect-call thunks on x86-64 or branch-target landing pads with speculation barriers on AArch64 when `jit_harden` is on |
| control-flow hijack | `endbr64` at indirect targets (x86-64), BTI landing pads (AArch64); shadow-stack friendly (no non-call/return stack pivoting; deopt uses explicit frame rewriting) |
| type confusion from wrong speculation | every speculation is a guard; the verifier prevents forged type tags; Tier 3 assumes only what the engine-written feedback vector says |
| bytecode tampering | verifier plus digests plus signature chain |
| leakage through inline caches or deopt frames | secure-tier values are never cached; secret-bearing frames are zeroized on pop and on deopt (constant-time gate) |
| resource exhaustion | sandbox budgets, code-cache cap, compile budget (hard cap 250 ms or 32 MiB) |

---

# 9. Image Integrity and Signatures

| Mechanism | Status |
| :--- | :-: |
| CRC-32C per section, `code_sha256`, `content_sha256` | IMPLEMENTED |
| `SIGNED` flag and `SIG` section | DESIGN; the implemented build rejects `SIGNED` images ("no signature verifier") |
| signature chain format (algorithm, certificate encoding, trust anchor store, revocation) | **PENDING CONVENTION (R6-VVM-06)** |
| platform signing of the standard library images | VRE concern, same convention |

Requirements proposed for the convention: the signature covers `content_sha256` (which excludes `SIG`); verification happens in the `header` check before any other check treats the content as meaningful; a missing or invalid signature on a `SIGNED` image is a verifier rejection, never a warning; verification keys are never taken from the image itself.

**Design for the pending convention (code sealing set)**: the requirements above are met by the seal design: Ed25519 pure (strict verification) signatures in a `SIG` metadata block over `content_sha256`; trust anchors and revocation in the extended `trust.yml` (scopes `image`, `native`, `seal-sign`), release counters against rollback; verification before the other `header` checks; a missing or invalid signature on a `SIGNED` image is a rejection. Optional encryption, per-recipient key wrapping and cross-platform rematerialization are specified in [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md), with the byte layout in [`../seal/3-container-format.md`](../seal/3-container-format.md) Section 8.1 and key handling in [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md). The convention id `R6-VVM-06` stays open until the seal ids `R7-SEAL-17` (ratification of the `SIG` payload) and `R7-SEAL-10` (certificate and revocation formats, now specified for the VC, the `VRL` and the CSR in `seal/11` to `seal/22`) are accepted.

---

# 10. Secrets, Side Channels and Isolation Hardware

| Topic | Rule |
| :--- | :--- |
| secure tier | secret material lives only in the secure region; never swapped, compressed, deduplicated or paged to storage |
| zeroization | popped frames holding secrets are wiped in constant time (gate bounded by `max_secret_frame_bytes`, default 4096; larger regions are quarantined at the gate and wiped asynchronously) |
| inline caches | secure-tier values are never stored in inline caches |
| constant time | the `$const_time` checker and primitive library live above the VVM; the VVM never reassociates or specializes constant-time code in a data-dependent way |
| dumps and checkpoints | secrets are redacted from dumps (reported in the dump info) and excluded from checkpoints unless sealed by the backend AEAD |
| enclaves | SGX, TDX, SEV-SNP and TrustZone targets are described in the security engine; the VVM runs unmodified inside an enclave process but gains no attestation by itself |
| host sandboxes | seccomp filters, landlock scopes, namespaces and cgroups wrap the *process*; the VVM's own capabilities are inside that wrapper, not a replacement |
| protection keys | intra-process key domains guard sealed engine tables and secret arenas |

---

# 11. Platform Policy Statements

| # | Statement |
| :-: | :--- |
| 1 | the VRE ships the VVM with `--caps all` only for trusted launchers; launchers for untrusted input must set an explicit capability list |
| 2 | no API exists to disable the verifier; there is no "no-verify" flag (unlike `java -Xverify:none`, removed for safety) |
| 3 | a debugger attach never widens capabilities; it can only read what the target could read, with redaction of secrets |
| 4 | foreign code is off by default in sessions that evaluate untrusted input |
| 5 | signature verification, when implemented, is mandatory for images flagged `SIGNED` |

These are platform policy (PLATFORM); they impose no new registry codes.

---

# 12. Comparison With the JVM Security Model

| Topic | JVM | VVM |
| :--- | :--- | :--- |
| bytecode verification | type-checking verifier (StackMapTable) | 13-check verifier with typestate dataflow and recomputed reference maps |
| sandbox policy | `SecurityManager` (deprecated, removed path), module system encapsulation | capability classes and scoped capabilities; sessions |
| class loader isolation | loader namespaces | tenants and sessions |
| native code | JNI unrestricted | closed native table, foreign code behind a trampoline and capability |
| JIT hardening | limited (constant blinding in some VMs, none in HotSpot by default) | W^X strict, blinding, randomization, landing pads |
| signed code | `jarsigner` | signature chain (design) |
| bytecode checksum | none in `.class` | per-section CRC plus SHA-256 |
| resource limits | `-Xmx`, `-Xss`, no step budget | arena, stack, frames, step and time budgets |

---

# 13. Test Strategy

| Test | Detail |
| :--- | :--- |
| verifier reject corpus | 149 cases, exact payload comparison |
| verifier fuzz | mutation fuzzing, accepted mutants run with files denied |
| capability matrix | every capability key with an allowed and a denied case; derived-session narrowing |
| sandbox escape tests | one per limit; timeout, memory, frames, steps |
| W^X tests | attempts to create a W and X page, code-cache exhaustion, redefinition while running |
| JIT hardening | constant blinding on and off yields identical results; layout randomization changes bytes but not behavior |
| secrets | frame zeroization on pop and on deopt; inline caches never hold secure values |

---

# 14. Worked Examples

## 14.1 Evaluating an untrusted expression

```vetra
$async $fn:"evaluate_untrusted"(&mut Session s, str expr) -> Result[f64, InterpError] {
    $var: $handle[Result[Value, InterpError]] h <- s.eval_async(expr);
    $match await h {
        Result::Ok(v)  => { $ret Result::Ok(v.as_f64()?); }
        Result::Err(e) => {
            if (e == InterpError::ERR_INTERP_TIMEOUT || e == InterpError::ERR_INTERP_MEMORY_LIMIT) {
                log("rejected untrusted expression: ", e.error_id());
            }
            $ret Result::Err(e);
        }
    }
}
```

The session was created with a short timeout, a small memory limit, an empty capability list and foreign code disabled; a timeout or memory failure leaves the session usable.

## 14.2 Tool-level capability check (prose)

`vmtool verify --caps none image.vmar` is the quickest audit of "does this image touch the outside world": it prints `ok` only for images without native calls.

---

# 15. Cross-Links

[`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md) · [`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md) · [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) · [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md) · [`../engines/security-and-cryptography.md`](../../engines/security-and-cryptography.md)
