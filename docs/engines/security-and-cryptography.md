# END-TO-END SECURITY, CRYPTOGRAPHY & HARDWARE ENCLAVES SPECIFICATION

- **NOTE**: This specification defines the language- and runtime-level security machinery of **Vetra**: the threat model, side-channel resistant arithmetic (`$const_time`), secure memory zeroization (`$secure_zero`), secret-memory pinning, entropy and CSPRNG gates, hardware cryptographic acceleration, speculative-execution and control-flow hardening, capability sandboxes, hardware security enclaves, and the asynchronous crypto offload engine. For the full 8-file `$std::crypto` APIs (hashes/`hashlib`/XOF/KDF/`HOTP`/`TOTP`, Fernet/AEAD/Cipher/Modes/KeyWrap, Diffie-Hellman/ECC/BLS, Post-Quantum `ML-KEM`/`ML-DSA`/`FN-DSA`/RSA/DSA/Noise/TLS 1.3, X.509/PKI/OCSP/PKCS#12/Verification, and ZK/MPC/FHE) see [`$std::crypto`](../std/crypto/std-crypto-library.md), and for Python `ssl` (`SSLContext`/`SSLSocket`/`MemoryBIO`), `pyOpenSSL`, and CA trust stores see [`$std::ssl`](../std/crypto/std-crypto-secure-transport-library.md). Confidential-computing lifecycle and attestation APIs are in [`$lib::virt::enclave`](../non-std/virt/lib-virt-enclave-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; engine-only `__xxx__` dunders (`__pipeline__`, `__vetragot__`, `__addr_trans_table__`, ...) are **never** written in user or library code of this document except where the text *names* them as engine objects ([`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: Division of labour with `$std::crypto`. This *engine* document owns what the **compiler and runtime guarantee** (what `$const_time` means and how it is verified, that `$secure_zero` is never elided, how secret memory is pinned and wiped, how the CSPRNG is seeded and fork-safe, how the offload engine schedules cipher work, what an enclave boundary is). The *library* owns algorithms and protocol APIs (`AesGcm::seal/open`, `OsCsprng`, `CipherError`, `CryptoError`). Rows in the Section 9 tables that older revisions presented as new engine functions (`aead_seal`, `csprng_fill`) are now mapped onto the library symbols that implement them.
- **NOTE**: Execution classes. `ASYNC` = returns `$handle[T]` or completes through `$intr`/`$intr_cycle`; `COMPUTE` = bounded straight-line CPU work on the caller that never parks the routine; `SYNC-GATE` = only the minimal gates enumerated in Section 10.7 (constant-time zeroization, capability/ECC/tamper trap, TLB/page-table commit for secret pages, atomic `__pipeline__` slot commit, strict durability fence). Everything not in that list is `ASYNC` or `COMPUTE`.
- **NOTE**: Error enums of this document carry `@error_band("E9860..E9879")` (`SecurityEngineError`); the cipher/AEAD/tag errors live in the library enums `CipherError` (`E7420..E7439`) and `CryptoError` (`E7020..E7039`). Band request recorded as gap `R2-B4-05`.

## Table of Contents

1. Threat model & security properties
2. Side-channel resistant arithmetic (`$const_time`): 2.1 invariant, 2.2 rules, 2.3 constant-time primitive library, 2.4 hardware caveats, 2.5 verification tooling
3. Hardware cryptographic acceleration: 3.1 intrinsic catalog (x86-64, AArch64, RISC-V), 3.2 runtime dispatch, 3.3 fallbacks
4. Secure memory: 4.1 `$secure_zero`, 4.2 pinned pages (`mlock`), 4.3 `$tier1_secure_sram`, 4.4 dump/fork/swap policy, 4.5 key lifecycle
5. Entropy, CSPRNG & fork safety
6. Speculative-execution, memory-safety and control-flow hardening
7. Hardware security enclaves & sandboxes: 7.1 enclave targets, 7.2 attestation & sealing, 7.3 capability sandboxes (WASM/eBPF/seccomp/landlock), 7.4 side-channel notes
8. Key-exchange session state machine
9. Pipelined cryptographic verification (`$pl`, `$@`)
10. Asynchronous cryptographic offloading, Ring-0 `__pipeline__`, predictive key staging & tamper fallback
11. Reference supplement: contracts, invariants, failure modes, parity, tests
12. Error band `SecurityEngineError`
13. Migration table
14. Cross-links and `$export`

---

# 1. THREAT MODEL & SECURITY PROPERTIES

| Asset | Adversary capability (in scope) | Vetra mechanism | Out of scope / residual risk |
| :--- | :--- | :--- | :--- |
| Secret keys, tokens, passwords | co-resident process, timing/cache observer (Flush+Reload, Prime+Probe), same-core SMT sibling | `$const_time` (no secret-dependent branch/index/variable-latency op), `$tier1_secure_sram` placement, optional SMT-sibling exclusion (Section 6.3) | physical power/EM analysis; fault injection beyond ECC/parity detection |
| Key residue in memory | memory scraper, core dump, swap, hibernation image, cold boot, crash reporter | `$secure_zero` (never elided), `mlock`/`VirtualLock`, `MADV_DONTDUMP`/`PR_SET_DUMPABLE=0`, `MADV_WIPEONFORK`, `memfd_secret` where available | cold-boot of un-zeroed DRAM after power loss (mitigated only with memory encryption: SME/TME/TDX) |
| Untrusted plugin / third-party code | arbitrary code in same process | capability sandboxes (WASM, eBPF-verified, `landlock`, `seccomp`), CFI, shadow stack | microarchitectural leaks across a *same-process* boundary are mitigated, not eliminated (Section 6) |
| Untrusted OS / hypervisor | privileged software reading enclave memory | TEEs (SGX, TDX, SEV-SNP, TrustZone, CCA) + remote attestation | TEE side channels (controlled-channel, page-fault, `AEPIC`); availability |
| Integrity of compiler output | trojaned compiler ("trusting trust") | bit-identical self-hosting, diverse double-compiling ([`compilation-engine.md`](compilation-engine.md) Section 11) | compromised hardware |
| Entropy | VM snapshot/rollback, fork, early boot | seed gate + fork epoch (Section 5) | broken hardware RNG with no OS pool |

Security properties the engine **guarantees** (and the verification obligation for each):

1. **P1 No secret-dependent control flow or addressing** in `$const_time` code - enforced by the type/taint checker, re-checked on VIR and on emitted machine code (Section 2.5).
2. **P2 No elision of secure wipes** - `$secure_zero` lowers to a volatile/non-temporal store sequence plus a compiler barrier; no pass may delete, hoist or merge it (the VIR instruction `mem.wipe` has the `side_effect=always` attribute, [`compilation-engine.md`](compilation-engine.md) Section 3.4).
3. **P3 No plaintext on authentication failure** - AEAD `open` wipes its output buffer before returning an error.
4. **P4 No secret swap/dump** - pinned pages are excluded from swap and core files.
5. **P5 Fresh entropy** - no random bytes are emitted before the seed gate has passed, and no random state is shared across `fork`/VM-snapshot clones.
6. **P6 Fail-closed on tamper** - a tamper/ECC/capability trap wipes key slots synchronously before any other work resumes.

---

# 2. SIDE-CHANNEL RESISTANT ARITHMETIC ($const_time)

To protect cryptographic keys, MAC authenticators, and password verifiers against timing and cache side-channel attacks, Vetra introduces the `$const_time` attribute (on functions, blocks and operand types; the type tag is defined in [`containers-and-constants.md`](../conventions/containers-and-constants.md) Section 4.1 and [`constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md) Section on wide integers).

## 2.1 Constant-Time Execution Invariant
- Functions and blocks tagged with `$const_time` enforce:
  1. **Zero Secret-Dependent Branching**: secret conditions are consumed only by the VIR operation `ct.select` (lowered to `CMOV`/mask arithmetic on x86-64, `CSEL`/`CSETM` on ARM64), which **no optimization pass may turn into a branch** (the generic `select -> branch` rewrite of the mid-end is disabled for `ct.select`).
  2. **Zero Secret-Dependent Memory Lookups**: disallows indexing arrays with secret data, completely eliminating cache-timing attacks (Prime+Probe, Flush+Reload); a lookup whose index is secret must scan the whole table with `ct_lookup` (Section 2.3).
  3. **Zero Secret-Dependent Variable-Latency Instructions**: no secret operand reaches an instruction whose latency depends on its operand values (Section 2.4).
  4. **Public loop bounds**: every loop trip count, `$for` range and early-exit condition is *public*; a secret loop bound is the compile error `ERR_SECENG_SECRET_LOOP_BOUND`.

```vetra
$fn:"constant_time_equals"[$const_time](Arr[uint8:32] a, Arr[uint8:32] b) -> bool {
    $var: uint8 accumulator <- 0;
    $for ($var: int32 i in 0..32) {
        accumulator |= (a[i] ^ b[i]);
    }
    $ret (accumulator == 0);          # evaluates in identical clock cycles regardless of match
}
```

## 2.2 Rules enforced by the `$const_time` checker

The checker propagates a *secrecy label* (`public` < `secret`) through the typed AST. Parameters of type `Zeroizing[T]`, `SecretKey`, `AeadKey`, `$buf` regions placed in `$tier1_secure_sram`, and anything explicitly typed `$const_time T` start as `secret`; values derived from secret values stay secret (arithmetic, loads from secret addresses, results of comparisons).

| Construct on a `secret` operand | Verdict | Required rewrite |
| :--- | :--- | :--- |
| `$if (s)`, `$match (s)`, `while (s)`, `s ? a : b`, short-circuit `&&`/`||` with `s` on the left | **error** `ERR_SECENG_SECRET_BRANCH` | `ct_select(mask, a, b)`; evaluate both arms |
| `arr[s]`, `ptr + s` dereferenced, table lookup, `switch` jump table | **error** `ERR_SECENG_SECRET_INDEX` | `ct_lookup(table, s)` (full scan) or bitslicing |
| `s / d`, `s % d` (hardware divide) | **error** `ERR_SECENG_VARIABLE_LATENCY` | Barrett/Montgomery reduction with a public modulus, `divstep` inversion |
| `s << n`, `s >> n` with secret *count* `n` | **error** | barrel shifter via `ct_select` ladder; shifts by public counts are fine |
| `s * t` on targets flagged `variable_mul` (Cortex-M3/M4 without DSP single-cycle `MUL`, some soft cores) | **warning** `W_SECENG_VAR_MUL` -> **error** under `--strict-ct` | use the 16x16 split multiplier of `$std::crypto::ct::mul_split` |
| float arithmetic on secrets (denormals, `sqrt`, division are variable-latency) | **error** | integer fixed-point or FTZ/DAZ-enabled fenv scope; never for keys |
| calling a non-`$const_time` function with a secret argument | **error** `ERR_SECENG_CALLS_VARIABLE_TIME` | mark the callee `$const_time` (and re-verify) or `$declassify` the argument (below) |
| secret passed to `$panic`/format/logging | **error** `ERR_SECENG_SECRET_LEAK_SINK` | print redacted form (`Debug` of secret types prints `<redacted>`) |
| comparison result `s1 == s2` used as `bool` branch | **error** unless via `ct_eq(...)` returning a `CtChoice` mask | `CtChoice::is_true()` only at a declassification point |
| early `$ret` / `?` depending on a secret condition | **error** | compute a mask and return after the full computation |
| `$declassify(expr, reason: "...")` | explicit escape hatch: label becomes `public`, reason is mandatory and recorded in the SBOM/audit log | use for outputs that are public by protocol (a ciphertext, a verification verdict) |

> **PENDING CONVENTION (R2-B4-04)**: the conventions define `$const_time` only as an attribute/type tag. The secrecy-label rules above, the diagnostics `ERR_SECENG_SECRET_*`, `CtChoice`, and `$declassify(expr, reason: ...)` are proposed here. Upstream: Rust `subtle` (`Choice`, `ConditionallySelectable`), C `ct-verif`/`FaCT`, Jasmin `#secret`/`#public`, Go `crypto/subtle`, Java none. See `gaps/B4.md`.

## 2.3 Constant-Time Primitive Library (`$std::runtime::security::ct`)

All are `COMPUTE`, `$const_time`, allocation-free, and inline on every target.

| Symbol | Signature | Semantics | Lowering x86-64 / AArch64 |
| :--- | :--- | :--- | :--- |
| `CtChoice` | `$struct: CtChoice { uint64 mask; }` (all-ones or zero) | opaque boolean that cannot be branched on | register mask |
| `ct_eq` | `$fn:"ct_eq"[$const_time]($ref Slice[uint8] a, $ref Slice[uint8] b) -> CtChoice` | equality over `min(len)` bytes **and** length (length is public) | `xor`/`or` accumulate, `neg`+`sbb` / `cmp`+`csetm` |
| `ct_eq_scalar` | `[T: Int]($const_time T a, T b) -> CtChoice` | `a == b` as mask | `xor; neg; sbb` / `eor; cmp; csetm` |
| `ct_lt` / `ct_ge` | `[T: UInt](T a, T b) -> CtChoice` | unsigned compare via borrow of `a - b` | `cmp; sbb` / `cmp; cset` mask |
| `ct_is_zero` | `[T: Int](T a) -> CtChoice` | `a == 0` | `neg; sbb` / `cmp; csetm` |
| `ct_select` | `[T: Int](CtChoice c, T if_true, T if_false) -> T` | `(c & a) | (!c & b)` | `cmov` (never a `jcc`) / `csel` |
| `ct_cond_swap` | `[T: Int](CtChoice c, $mut_ref T a, $mut_ref T b)` | swap iff `c` | masked `xor` triple |
| `ct_cond_copy` | `(CtChoice c, $mut_ref Slice[uint8] dst, $ref Slice[uint8] src)` | copy iff `c`, always touches all bytes | vector blend (`vpblendvb`/`bsl`) |
| `ct_lookup` | `[T](Slice[T] table, usize secret_idx) -> T` | scans every entry, ORs the matching one | `vpcmpeqq`+`vpand` scan / `cmeq`+`and` |
| `ct_memcmp` | `-> int32` | sign-correct compare without early exit (for sorting secrets) | byte-wise borrow chain |
| `ct_u64_div_pub` | `(uint64 a, uint64 public_d) -> uint64` | division by a *public* divisor via precomputed reciprocal (Granlund-Montgomery) | `mulx`/`umulh` + corrections |
| `secure_zero` | `$fn:"secure_zero"($mut_ref Slice[uint8] buf) -> $void` | non-elidable wipe (Section 4.1) | `rep stosb` / vector stores + barrier, or `DC ZVA` + stores |

```vetra
# Constant-time table lookup, e.g. an S-box without cache timing: every entry is read, only one survives.
$fn:"sbox_lookup"[$const_time]($ref Arr[uint8:256] sbox, uint8 secret_in) -> uint8 {
    $var: uint8 out <- 0;
    $for ($var: uint32 i in 0..256) {
        $var: CtChoice hit <- ct_eq_scalar(secret_in as uint32, i);
        out |= ct_select(hit, sbox[i], 0);
    }
    $ret out;
}

# Constant-time conditional negate of a limb vector used by scalar multiplication ladders.
$fn:"cond_negate_limbs"[$const_time](CtChoice neg, $mut_ref Arr[uint64:4] x) {
    $var: uint64 carry <- ct_select(neg, 1, 0);
    $for ($var: uint32 i in 0..4) {
        $var: uint64 flipped <- x[i] ^ neg.mask;
        $var: (uint64, bool) s <- flipped.overflowing_add(carry);
        x[i] = s.0;
        carry = s.1 as uint64;
    }
}

$test: "ct_eq_and_select_agree_with_reference" {
    $var: Arr[uint8:16] a <- [7; 16];
    $var: Arr[uint8:16] b <- [7; 16];
    assert_true(ct_eq(a.as_slice(), b.as_slice()).is_true());          # declassification point in a test
    b[15] = 8;
    assert_false(ct_eq(a.as_slice(), b.as_slice()).is_true());
    assert_eq(ct_select(CtChoice::from_bool(true), 5u32, 9u32), 5);
}
```

## 2.4 Hardware Caveats the Compiler Accounts For

| Hazard | Where | Vetra response |
| :--- | :--- | :--- |
| Data-dependent `DIV`/`IDIV` latency | Intel pre-Ice Lake, AMD pre-Zen 3, Arm Cortex-A | forbid on secrets (Section 2.2); use reciprocal multiplication |
| Data-dependent early-out multiplier | Arm Cortex-M3, some embedded cores | `W_SECENG_VAR_MUL`, split-multiplier helper |
| `DOIT` / `DIT` data-independent-timing modes | Intel (`IA32_UARCH_MISC_CTL.DOITM`, Raptor Lake+), Arm (`PSTATE.DIT`, ARMv8.4) | `$const_time` function prologue sets DIT / enables DOITM when the CPU advertises it and restores on exit (balanced, `$drop`-safe); absent feature = relies on instruction selection only |
| Compiler-introduced branches | any optimizer | `ct.select` never lowered to branches; the verifier re-checks emitted code (Section 2.5) |
| Speculative leaks of secret-dependent *addresses* | all OoO cores | secret addresses are forbidden outright, so no speculative gadget has a secret index |
| Subnormal FP slow path | x86 SSE/AVX, Arm | secrets never enter FP; `$fenv` FTZ/DAZ for non-secret numerics only |
| `rep movs`/`rep stos` length-dependent timing | x86 | length is public by definition |
| Cache-line splits / 4K aliasing on secret *values* | x86 | value-dependent only through addresses, which are public |
| Transient secret in stack/register spills | all | spills of secret values go to the secret-tagged stack arena that is wiped on function exit (Section 4.1) |

## 2.5 Verification Tooling
1. **Static (compile time)**: the secrecy-label checker of Section 2.2 on the AST; re-run on VIR so optimizations cannot introduce a secret branch (`vetra check --ct`; `--strict-ct` promotes warnings).
2. **Binary (post-link)**: `vetra audit ct <binary>` disassembles every `$const_time` symbol and rejects any conditional branch, indirect jump or memory access whose operand is data-derived from a secret parameter (taint over machine code; the analogue of `ct-verif`/`CT-Fuzz`/`binsec/rel`).
3. **Dynamic statistical**: `dudect`-style fixed-vs-random class timing with Welch's t-test (`|t| > 4.5` fails) as a `$bench` ([`testing-and-benchmarking.md`](testing-and-benchmarking.md) Section 2); and `ctgrind`-style test: run the function with the secret region marked *uninitialized* under the `memory` sanitizer - any secret-dependent branch/address is reported as a use of uninitialized memory.
4. **Formal**: `$verify` obligations with the product-program construction (two executions agree on public inputs, differ on secrets, must follow the same control flow and access the same addresses) discharged by SMT ([`testing-and-benchmarking.md`](testing-and-benchmarking.md) Section 4).

---

# 3. HARDWARE CRYPTOGRAPHIC ACCELERATION (AES-NI, SHA-NI)

Vetra natively exposes hardware instruction set extensions for high-throughput symmetric ciphers and hashing engines. Intrinsics are reached through `$std::crypto` implementations; the *engine* guarantees the lowering and the feature-gated dispatch.

## 3.1 Native Hardware Crypto Intrinsic Catalog

| Primitive | x86-64 | AArch64 | RISC-V | Notes |
| :--- | :--- | :--- | :--- | :--- |
| AES round (enc / last) | `AESENC` / `AESENCLAST` (`VAESENC` 256/512-bit with `VAES`) | `AESE` + `AESMC` (fused pair on most cores) | `aes64es/aes64esm` (Zkne) | AES-NI round latency is `~3-4` cycles on recent cores with throughput of `1-2` rounds/cycle per vector unit (VAES widens each instruction to 256/512 bits) |
| AES round (dec / last) | `AESDEC` / `AESDECLAST` | `AESD` + `AESIMC` | `aes64ds/aes64dsm` (Zknd) | equivalent-inverse-cipher key schedule uses `AESIMC` |
| AES key expansion | `AESKEYGENASSIST` (+ shuffles), `AESIMC` | software with `AESE` on a zero state | `aes64ks1i/aes64ks2` | `AESKEYGENASSIST` leaks no more than the key schedule itself; keep keys in registers |
| Carry-less multiply (GHASH, CRC, GF(2^m)) | `PCLMULQDQ` / `VPCLMULQDQ` | `PMULL` / `PMULL2` (64x64->128, `FEAT_PMULL`) | `clmul/clmulh` (Zbc/Zbkc) | aggregated reduction over 4/8 blocks hides latency |
| SHA-1 | `SHA1RNDS4`, `SHA1NEXTE`, `SHA1MSG1`, `SHA1MSG2` | `SHA1C/P/M`, `SHA1H`, `SHA1SU0/1` | none | legacy only (HMAC-SHA1 compat) |
| SHA-256 | `SHA256RNDS2`, `SHA256MSG1`, `SHA256MSG2` | `SHA256H`, `SHA256H2`, `SHA256SU0`, `SHA256SU1` | `sha256sig0/1`, `sha256sum0/1` (Zknh) | 2 rounds per instruction on x86 |
| SHA-512 | `VSHA512RNDS2`, `VSHA512MSG1/2` (Arrow Lake, Lunar Lake) | `SHA512H`, `SHA512H2`, `SHA512SU0/1` (`FEAT_SHA512`, v8.2) | `sha512sig0/1`, `sha512sum0/1` | else AVX2 multi-buffer |
| SHA-3 / Keccak | none (AVX-512 `VPTERNLOGQ` ladder) | `EOR3`, `RAX1`, `XAR`, `BCAX` (`FEAT_SHA3`) | `ZvkKeccak` (draft) | |
| SM3 / SM4 | `VSM3RNDS2`, `VSM3MSG1/2`, `VSM4KEY4`, `VSM4RNDS4` (Sierra Forest+) | `SM3SS1`, `SM3TT1A/B`, `SM3TT2A/B`, `SM3PARTW1/2`, `SM4E`, `SM4EKEY` | Zksed/Zksh | |
| GF(2^8) affine (bitsliced AES, Reed-Solomon) | `GF2P8AFFINEQB`, `GF2P8MULB` (`GFNI`) | `TBL`/`PMULL` | none | |
| CRC32 / CRC32C | `CRC32` (SSE4.2), `PCLMULQDQ` folding | `CRC32{B,H,W,X}`, `CRC32C*` (`FEAT_CRC32`) | `Zbc` folding | non-cryptographic |
| Hardware RNG | `RDRAND` (DRBG output), `RDSEED` (entropy) | `RNDR`, `RNDRRS` (`FEAT_RNG`) | `seed` CSR (Zkr) | Section 5 |
| 128/256-bit wide integer add-carry | `ADCX`/`ADOX` (ADX), `MULX` (BMI2) | `ADCS`/`UMULH` | `mulhu` | big-integer cores for RSA/ECC; `MULX` does not touch flags |
| Memory encryption control | `PCONFIG`, TME-MK key programming (ring 0 only) | MTE tags, `RNDR` | n/a | hypervisor/kernel plane only |

```vetra
# Hardware-accelerated AES-256-GCM block encryption through the library AEAD (dispatches to AES-NI/VAES or ARMv8-CE)
$var: AeadKey master_key <- AeadKey::generate(&mut OsCsprng::default());
$var: Result[$buf[u8], CipherError] sealed <- AesGcm::new(&master_key).seal(&iv_nonce, &raw_data, &aad);
```

## 3.2 Runtime Dispatch (`HardwareCryptoCaps`)
- At process start the runtime reads `CPUID` leaves `1`, `7.0`, `7.1`, `0x80000001`, `0x19` (x86-64) or `ID_AA64ISAR0_EL1`/`ID_AA64ISAR1_EL1`/`ID_AA64PFR0_EL1` through `HWCAP`/`HWCAP2` (AArch64 Linux), `getauxval`/`sysctl` on macOS, into the immutable `HardwareCryptoCaps` record (`std-crypto`, Section 2). Selection is **per symbol, once**, through the dynamic-dispatch table patched under the SYNC-GATE-free atomic pointer swap (`$lazy`/ifunc analogue, [`imports-and-exports.md`](../conventions/imports-and-exports.md) Section 4.5); there is no per-call branch.
- Dispatch preference order for AEAD bulk: `VAES+VPCLMULQDQ (AVX-512)` > `VAES (AVX2)` > `AES-NI+PCLMULQDQ (AVX)` > `ARMv8-CE (AESE+PMULL)` > constant-time bitsliced software. A feature bit that is advertised but disabled by the OS (XCR0 missing AVX state, hypervisor masking) is treated as absent.

## 3.3 Constant-Time Software Fallbacks
Without hardware AES, the fallback is **bitsliced** (no S-box table, no secret-indexed memory) - 8-block parallel Boyar-Peralta circuit, `~3x`-`10x` slower than AES-NI but obeying P1. Table-based AES (T-tables) is **never** shipped; it is rejected by the `$const_time` checker. ChaCha20-Poly1305 is the recommended AEAD on CPUs lacking AES instructions (vectorised, add-rotate-xor, constant time by construction).

---

# 4. SECURE MEMORY SANITIZATION ($secure_zero, mlock)

## 4.1 Guaranteed Memory Zeroization ($secure_zero)
- In standard compilers, clearing a buffer before it goes out of scope (`memset(&key, 0, 32)`) is frequently eliminated by Dead Code Elimination (DCE) because the buffer is dead afterwards.
- Vetra provides `$secure_zero`: emits a volatile store sequence (or `DC ZVA`/non-temporal stores for large regions) followed by a compiler memory barrier, lowered from the VIR operation `mem.wipe` whose side effect is *unconditional*: DCE, store-forwarding, store merging and tail-duplication may not remove, reorder across, or coalesce it. It **cannot be optimized away** at any `-O` level, guaranteeing that cryptographic keys and secret tokens are sanitized from `$vmem`:

```vetra
$fn:"process_private_key"() {
    $own Arr[uint8:32] private_key = derive_ephemeral_key();

    sign_transaction(private_key);

    # Guaranteed sanitization from memory
    $secure_zero(&private_key);
}
```

- **What is wiped**: the object bytes *and* known copies: the compiler tracks values of `Zeroizing[T]`/secret-labelled type that were spilled to the stack or copied into temporaries and emits wipes of those spill slots at function exit (the *secret stack arena*; analogue of `-fzero-call-used-regs` plus `explicit_bzero` of locals). Registers holding secret values are cleared on `$ret` (`xor reg, reg` / `movi v, #0`) when the function is `$const_time`.
- **Automatic**: `Zeroizing[T]` (library) calls `secure_zero` in `$drop`, on normal return, on `?`, and on `$panic` unwind; abort-strategy builds wipe in the panic hook before `abort`.
- **Execution class**: `secure_zero` of a key slot is a **SYNC-GATE (constant-time zeroization)** - the gate is only the zeroization itself, a bounded constant-time store loop (`O(len)` with no data dependence); it never waits for I/O. Zeroizing a `PageLockedBuffer` larger than `64 KiB` is split into chunks, each a gate, so a long wipe cannot starve `__pipeline__`.
- Limits (honest): wipes do not reach copies the program made into *non-secret-labelled* memory (e.g., `Vec[uint8]` copy of a key, a formatted string), kernel socket buffers, GPU memory the program did not wipe, or CPU caches (use `CLFLUSHOPT`/`DC CIVAC` after wiping when cache-resident residue matters).

## 4.2 Pinned Non-Swappable Memory Pages (mlock)
- Protects sensitive keys from being swapped out to disk or storage-converted RAM:
  - Calls OS kernel `mlock` / `VirtualLock` directly on the designated `$vmem` page; on Linux additionally `madvise(MADV_DONTDUMP)` (omit from core dumps) and `madvise(MADV_WIPEONFORK)` (zero in child after `fork`); where available `memfd_secret(2)` (pages removed from the kernel direct map) is preferred; `mseal(2)` seals the mapping's protections after initialisation.

```vetra
$vmem_page: ($name <- "enclave_key_page"; $size <- 4KB; $mlock <- true);
```

> **PENDING CONVENTION (R2-B4-06)**: `$vmem_page: (...)` with `$mlock`, `$dontdump`, `$wipe_on_fork`, `$seal` is not defined in the conventions (they define `$page`/`$vpage`, `$tier1_secure_sram` and `mlock` semantics in prose). Proposed here as the declarative form; the library form is `Zeroizing[T]`/`SecretVault`. See `gaps/B4.md`.

- Resource limits: `RLIMIT_MEMLOCK` bounds locked memory; exhausting it fails the allocation with `ERR_SECENG_MLOCK_LIMIT` (never silently degrading to unlocked memory - fail-closed); Windows `SetProcessWorkingSetSize` is raised to accommodate `VirtualLock`. Transparent huge pages are disabled for locked secret regions (`MADV_NOHUGEPAGE`) so a 2 MiB page is not pinned for a 32-byte key.

## 4.3 `$tier1_secure_sram` Placement
`$tier1_secure_sram` is an **alias** of the secure region of `$tier1_vram` ([`containers-and-constants.md`](../conventions/containers-and-constants.md) tier alias table): hardware-isolated secret region with `mlock`/zeroize-on-drop semantics, accessed by `$const_time` code only. Mapping per platform:

| Platform | Backing of `$tier1_secure_sram` |
| :--- | :--- |
| x86-64 server with SGX | EPC pages (hardware-encrypted, integrity-protected) |
| x86-64 with TME-MK / AMD SME | DRAM pages tagged with a per-region key / C-bit |
| AArch64 with MTE + `memfd_secret` | tagged locked pages removed from the direct map |
| GPU | the driver's protected/"secure" VRAM allocation when the device supports it; else `$tier2_dram` locked pages (documented downgrade, `W_SECENG_TIER_DOWNGRADE`) |
| Generic | locked, dump-excluded `$tier2_dram` pages |

Page-table commit of a secret mapping (TLB/page-table commit) is the **SYNC-GATE (TLB/page-table commit)** of [`memory-safety.md`](memory-safety.md); populating/zero-filling the page is lazy and asynchronous.

## 4.4 Dump, Fork, Swap & Hibernate Policy
| Event | Policy |
| :--- | :--- |
| core dump / crash reporter | secret pages excluded (`MADV_DONTDUMP`, `PR_SET_DUMPABLE=0` while a vault is open); panic payloads never contain secret-typed values (`ERR_SECENG_SECRET_LEAK_SINK`) |
| `fork` | secret pages `WIPEONFORK` (child sees zeros); child CSPRNG state is wiped and reseeded (Section 5) |
| swap / zswap / zram | `mlock` prevents swap; `$tier4_zram` placement of secrets is rejected at compile time (`ERR_SECENG_SECRET_TIER`) |
| hibernation (S4) | vault registers a pre-hibernate hook that wipes and records `needs_rekey`; resume re-derives from the sealed root |
| `ptrace`/debugger attach | `PR_SET_DUMPABLE=0` + Yama `ptrace_scope` check at vault open (warning `W_SECENG_PTRACE_OPEN` if relaxed); the debug engine refuses to read secret-labelled regions ([`debug-engine.md`](debug-engine.md)) |
| VM snapshot/migration | key slots wiped on `pre_snapshot` hook where the hypervisor supports quiesce notification; otherwise rely on VMGenID reseed (Section 5) |

## 4.5 Key Lifecycle
Generate (CSPRNG, Section 5) -> *use* in `$tier1_secure_sram` -> *rotate* by epoch (`$state_key_rotated`, Section 8) -> *revoke/zeroize* (constant-time wipe) -> *destroy*. A key's metadata (id, algorithm, creation epoch, usage counter, `max_invocations`) is public and may be logged; key bytes never leave secret-labelled memory except through an explicit export into a wrapped form (`KeyWrap`, [`std-crypto-primitives-library.md`](../std/crypto/std-crypto-primitives-library.md)) or into an enclave/HSM handle.

---

# 5. ENTROPY, CSPRNG & FORK SAFETY

| Layer | Source | Notes |
| :--- | :--- | :--- |
| Kernel pool | `getrandom(2)` (Linux 3.17+, blocks only before the pool is initialised - the seed gate waits asynchronously), `getentropy` (BSD/macOS), `BCryptGenRandom(BCRYPT_USE_SYSTEM_PREFERRED_RNG)` (Windows) | never `/dev/random` polling, never `rand()` |
| CPU | `RDSEED` (conditioned entropy; retry up to `10x` with `PAUSE`), `RDRAND` (DRBG; Intel SDE advises treating failure as non-fatal and falling back), `RNDR`/`RNDRRS` (Arm), `seed` CSR (RISC-V Zkr) | CPU output is *mixed with* the kernel pool, never trusted alone (history: AMD Zen 2 (2019) `RDRAND` returned constant values after suspend/resume until a microcode fix; the Linux kernel's own pool never trusts it alone) |
| DRBG | per-core ChaCha20 fast-key-erasure generator (Bernstein): after each request the key is overwritten with the first 32 bytes of output; reseeded from the kernel pool every `1 MiB` or `60 s` | lock-free per-core state in `$tier0_cache`-resident, `WIPEONFORK` memory |
| NIST DRBGs | `CTR_DRBG(AES-256)`, `HMAC_DRBG(SHA-512)`, `Hash_DRBG` per SP 800-90A for FIPS profiles ([`std-crypto-primitives-library.md`](../std/crypto/std-crypto-primitives-library.md)) | selected by `--cfg fips` |

**Seed gate** (precondition of every random byte): the first use per process waits - **asynchronously**, parking only the caller - until `getrandom` reports the pool initialised; this wait is `ASYNC` (`$handle[$void]`) and is *not* a SYNC-GATE. Reading the fork epoch (`got_epoch` of the engine's sealed offset table, `E8308` `GotEpochExpiredError` if stale) is a wait-free atomic load (`COMPUTE`).

**Fork/clone safety** (P5): a child process is detected by (1) `MADV_WIPEONFORK` zeroing the DRBG page - the generator sees an all-zero state and reseeds, (2) `pthread_atfork`-free design: PID comparison on every request is *not* used alone (PID reuse, containers), (3) VM snapshot/rollback via the VMGenID/`vmgenid` ACPI device (Linux 5.18+ exposes it through the kernel pool; user space sees a reseed through `getrandom`) and a periodic `RDSEED` mix. Result: two clones of one process never emit the same bytes.

```vetra
$fn:"fresh_nonce_96"() -> Result[Arr[uint8:12], SecurityEngineError] {
    $var: Arr[uint8:12] n <- [0; 12];
    $var: Result[$void, CryptoRngError] r <- OsCsprng::default().fill_bytes(&mut n);    # COMPUTE after the one-time ASYNC seed gate
    $match (r) {
        Ok(_)  => $ret Ok(n),
        Err(_) => $ret Err(SecurityEngineError::ERR_SECENG_ENTROPY_UNAVAILABLE)
    }
}
```

Deterministic RNGs (`ChaCha20Rng::from_seed`) exist for simulation and tests only; the test harness may *inject* a seeded generator for **KAT/regression tests** via `$std::testing::rng::SeededRng` ([`testing-and-benchmarking.md`](testing-and-benchmarking.md) Section 12.3); production profiles reject linking the injection hook (`ERR_SECENG_TEST_RNG_IN_RELEASE`).

---

# 6. SPECULATIVE-EXECUTION, MEMORY-SAFETY & CONTROL-FLOW HARDENING

## 6.1 Spectre-class mitigations the compiler can emit (profile `$hardened`)
| Vulnerability class | Mitigation emitted | ISA | Cost |
| :--- | :--- | :--- | :--- |
| Spectre v1 (bounds-check bypass) | index masking after bounds check (`idx & mask` / `CSEL` clamp) on public-array accesses reachable from untrusted input; `LFENCE` / `CSDB` barrier before dependent load in sandbox boundaries | x86-64 `LFENCE`; AArch64 `CSDB`+`CSEL` | `<2%` typical |
| Spectre v2 (indirect branch injection) | retpolines (`call`/`ret` trampoline) or `IBRS`/`eIBRS` + `STIBP`; AArch64 `BTI` landing pads + `CSV2`; indirect calls through type-checked tables | both | `~5-10%` on indirect-heavy code |
| Spectre v4 (store bypass) | `SSBD` toggled for sandboxed code (`prctl`) | both | high; opt-in |
| Meltdown / MDS / TAA / RIDL | kernel-side (KPTI, `VERW`) - user code relies on OS; `$hardened` emits `VERW` at privilege transitions only in Ring-0 plane | x86-64 | OS |
| Return-address prediction attacks (RSB) | `RSB stuffing`, `RETBleed` mitigations; shadow stack (`CET_SS`) | x86-64 | small |
| L1TF/Foreshadow | EPT + L1D flush on VM entry (hypervisor plane) | x86-64 | hypervisor |
| SMT sibling leakage (PortSmash, MDS) | `$const_time` secret code can request an exclusive core: the `$tc` pins the routine and parks or offlines the sibling hardware thread while a `$secret_critical` region runs (`$tc` `exclusive_core` hint) | both | throughput |

## 6.2 Memory-safety enforcement
`$borrow_checker` (compile time) + `E0401`/`E8316` runtime checks cover spatial/temporal safety in safe code. For `$unsafe`/FFI regions and `$translate` bridges: guard pages around secret and stack arenas, `W^X` for all JIT output (map RW -> write -> `mprotect` RX; never RWX), ASLR/PIE by default, stack canaries (per-routine random, seeded from the DRBG), `MTE` (Arm) / `LAM` (Intel) pointer tagging where present, `$vmem` ECC and tier-tag checks (`vmem` sanitizer, [`testing-and-benchmarking.md`](testing-and-benchmarking.md) Section 14).

## 6.3 Control-flow integrity
- **Forward edge**: indirect calls and `dyn Trait` vtable dispatch carry a type-hash check (`cfi`), x86-64 `ENDBR64` (IBT) at every legal indirect target, AArch64 `BTI c/j`.
- **Backward edge**: x86-64 CET shadow stack (`CET_SS`: `INCSSP`, `RDSSP`, `WRSS` privileged), AArch64 `PACIASP`/`AUTIASP` (`-mbranch-protection=standard`); routine stack switching updates the shadow-stack pointer atomically with the routine context.
- Flag spelling: `--sanitize=cfi,shadow-stack` (build doc); profile `$hardened` enables all of Section 6.

---

# 7. HARDWARE SECURITY ENCLAVES & ISOLATED SANDBOXES

Vetra natively compiles and dispatches workloads into hardware-isolated Trusted Execution Environments (TEEs).

## 7.1 Hardware Enclave Targets (Intel SGX, Intel TDX, AMD SEV-SNP, ARM TrustZone / CCA)
- Secure execution blocks are protected from untrusted operating system kernels, hypervisors, and unauthorized host processes:

| TEE | Isolation unit | Memory protection | Attestation evidence | Entry/exit | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Intel SGX (DCAP) | process enclave (EPC pages) | MEE encryption + integrity (client) / TME-MK (SGX2 server) | EREPORT -> quote signed by PCE/QE (ECDSA P-256), `MRENCLAVE`, `MRSIGNER`, `ISVPRODID`, `ISVSVN` | `EENTER`/`EEXIT`/`ERESUME`, OCALL/ECALL bridge | EPC size limits (paging `EWB`/`ELDU`); `EDMM` dynamic pages (SGX2) |
| Intel TDX | confidential VM (TD) | MKTME per-TD key + integrity | TDREPORT -> TD quote (`MRTD`, `RTMR[0..3]`) via QE | `TDCALL`, `SEAMCALL` (host) | `VMM` untrusted; shared pages explicit |
| AMD SEV-SNP | confidential VM | SME-style AES per-VM key + RMP (reverse map) integrity | attestation report signed by VCEK (chip-unique, chained to ASK/ARK), `MEASUREMENT`, `REPORT_DATA` | `GHCB` protocol, VMPL levels | SEV, SEV-ES are weaker (no integrity) - rejected by default (`ERR_SECENG_TEE_TOO_OLD`) |
| ARM TrustZone | secure world | TZASC/TZPC partition | vendor-specific (OP-TEE PTA, `psa_initial_attest`) | `SMC` | trusted apps (TA) in secure EL0/EL1 |
| ARM CCA | realm | GPC (granule protection) + MEC | realm token (CCA token, CBOR/COSE) | RMM `RSI`/`RMI` calls | v9.2+ |
| AWS Nitro Enclaves | VM carved from parent instance | Nitro hypervisor isolation | COSE-signed attestation document (PCRs) | `vsock` only | no persistent storage, no network |
| RISC-V (Keystone / Penglai) | PMP-isolated enclave | PMP regions | SM-signed report | SBI calls | research-grade; support level `experimental` |

- Vetra's *source-level* entry is the library API ([`$lib::virt::enclave`](../non-std/virt/lib-virt-enclave-library.md): `EnclaveInitConfig`, `EnclaveMeasurement`, `AttestationQuote`, `SealedDataEnvelope`, lifecycle `confidential_enclave_lifecycle_fsm`). The declarative block below is the proposed sugar over it:

```vetra
$enclave: ($name <- "secure_auth_enclave"; $target <- "intel_sgx"){
    $entry: $fn:"verify_biometric_signature"(Arr[uint8:64] sig) -> bool {
        $ret cryptographic_verify(sig);
    };
}
```

> **PENDING CONVENTION (R2-B4-07)**: `$enclave: (...) { $entry: $fn ... }` is not defined in the conventions. The same effect through defined constructs: put the secure code in a separate package built with `--target-profile enclave:<tee>` and call it through `$lib::virt::enclave::EnclaveSession::call` (an `ASYNC` ECALL returning `$handle[T]`; the enclave boundary is a typed `$extern` interface with copy-in/copy-out marshaling). Upstream: Intel SGX SDK EDL, Open Enclave `.edl`, Rust Fortanix EDP, Google Asylo. See `gaps/B4.md`.

- **ECALL/OCALL rules (apply to every TEE)**: arguments are *copied* across the boundary (no raw pointers into untrusted memory, no TOCTOU: validate after copy); returned buffers are allocated by the caller; an `OCALL` is `ASYNC` (the enclave routine parks while untrusted code runs); enclave code never trusts lengths from outside; `$const_time` is mandatory for code touching secrets inside the enclave because the OS controls scheduling and page faults (controlled-channel attacks).
- **Execution class**: enclave creation/measurement/attestation are `ASYNC` (`$handle[T]`; they involve the hypervisor/PCE/network). The only SYNC-GATEs are the hardware instructions themselves (`EENTER`, `TDCALL`, `SMC`) which the runtime wraps; the caller never spins.

## 7.2 Attestation & Sealing
1. **Measurement**: hash of code + initial data (`MRENCLAVE`, `MRTD`, SNP launch digest) computed by hardware during load; locked before first entry (`$state_enclave_measurement_locked`).
2. **Quote**: signed by hardware key chain; verifier checks (a) signature chain to the vendor root (Intel PCS/ AMD KDS / Arm vendor), (b) TCB level against revocation (`TCBInfo`, `CRL`), (c) measurement equals the expected allow-list, (d) `REPORT_DATA` = hash(nonce || channel public key) to bind the session key to the enclave (**attested TLS / RA-TLS**).
3. **Sealing**: data key derived from the CPU root key bound to `MRENCLAVE` (strict) or `MRSIGNER` (upgrade-friendly); sealed blobs are AEAD (AES-GCM, `SealedDataEnvelope`) with the policy in the AAD. Rollback of sealed state requires a monotonic counter (TPM NV counter, SGX PSE replacement, SNP RMP) - without it, sealing alone does not prevent replay (documented limitation).
4. **Freshness & revocation**: quotes carry a verifier nonce; verifiers cache TCB info with a TTL; a quote older than `max_age` is rejected (`ERR_SECENG_ATTEST_STALE`).

```vetra
$async $fn:"attest_and_derive_channel_key"(EnclaveSession s, $ref Slice[uint8] verifier_nonce) -> Result[AeadKey, SecurityEngineError] {
    $var: Arr[uint8:32] rd <- sha256_concat(verifier_nonce, s.channel_public_key().as_slice());
    $var: AttestationQuote q <- await s.quote(report_data <- rd)?;                       # ASYNC: PCE/QE or SNP guest request
    $var: Verdict v <- await verify_quote(&q, expected_measurement <- PINNED_MEASUREMENT, max_age <- 60s)?;
    $if (!v.trusted) { $ret Err(SecurityEngineError::ERR_SECENG_ATTEST_UNTRUSTED); }
    $ret Ok(derive_channel_key(&q, &s.channel_secret()));
}
```

## 7.3 Capability-Based Sandboxing (WASM / eBPF / seccomp / landlock)
- Code imported from untrusted third parties can be isolated inside capability-bounded sandboxes with restricted memory access and zero I/O permissions.

| Sandbox | Isolation model | Capability grant | Cost | Vetra binding |
| :--- | :--- | :--- | :--- | :--- |
| WebAssembly (wasmtime/Cranelift AOT, WASI) | linear memory + typed imports; software fault isolation | per-import capability handles (`fd`, directory preopens, sockets), fuel/epoch limits | `~1.1-1.5x` | `$lang: "wasm"` bridge `vm_bridge` mode ([`translational-engine.md`](translational-engine.md)) |
| eBPF (verified) | in-kernel verifier proves termination and memory safety | helper functions allow-list, map access | near native | observability/network filters (`$std::systems`) |
| `seccomp-bpf` | syscall filter per thread/process | allow-list of syscalls + argument filters; `SECCOMP_RET_USER_NOTIF` for supervised calls | ~0 | `Sandbox::process(policy)` of `$std::process` |
| `landlock` (Linux 5.13+) | unprivileged filesystem/network scope rules | path-beneath and port rules | ~0 | `Sandbox::fs_scope` |
| `pledge`/`unveil` (OpenBSD), Capsicum (FreeBSD), App Sandbox (macOS) | OS capability modes | promises/rights lists | ~0 | mapped per OS in `Sandbox` |
| Namespaces + cgroups v2 + `seccomp` | container isolation | see [`non-std/virt`](../non-std/virt/lib-virt-enclave-library.md) siblings | small | `$lib::virt` |
| Intel MPK (`PKRU`) / Arm POE | intra-process page-key domains | per-domain read/write masks, switched with `WRPKRU` | cycles | secret arenas and sealed engine tables |

Capability rules: a sandboxed component starts with *no* capabilities; capabilities are unforgeable handles passed explicitly (object-capability model); revocation is immediate (`handle.revoke()`), and a revoked handle faults on use rather than failing silently. A capability/ECC violation trap is the **SYNC-GATE (capability/ECC trap)**: the trapping routine is isolated synchronously, then supervision (`$recover`/restart) proceeds asynchronously.

## 7.4 TEE side-channel and availability notes
Enclaves do not protect against: controlled-channel (page-fault) and cache attacks on enclave code (mitigate with `$const_time`, oblivious data structures, page-granular access padding), speculative attacks (`Foreshadow`, `Plundervolt` voltage faulting, `CacheOut`, `AEPIC Leak`, `SQUIP`), rollback, or denial of service by the host. TCB-recovery events (microcode updates) change quote validity: verifiers must pin a minimum `TCB` and re-fetch `TCBInfo`.

---

# 8. CRYPTOGRAPHIC KEY EXCHANGE STATE MACHINE ($stmac)

Cryptographic authentication sessions and TLS handshakes are orchestrated through state machines:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

**Built form (`vdk/tools/vetrac/engines/security`).** A session and a key exchange are handles to states held in tables of the package (64 sessions, 32 exchanges; a full table refuses, after taking over revoked sessions or wiped exchanges). A copy of a handle is the same state: revocation, rotation, the invocation limit and the single hand over of the session key bind every copy, and a slot that is set up again refuses the old handles. One gate serialises the operations. The guarantee is that of the public functions; code that reaches the tables or raw memory inside `$unsafe` is outside it.

```vetra
# Definition of individual state structs
$struct: $state_uninitialized {
    $id: 0;
    $name: "UNINITIALIZED";
}

$struct: $state_authenticated {
    $id: 1;
    $name: "AUTHENTICATED";
    $session_id: uint64;
}

$struct: $state_revoked {
    $id: 2;
    $name: "REVOKED";
}

$struct: $state_enclave_attested {
    $id: 3;
    $name: "ENCLAVE_ATTESTED";
    $quote_verified: bool;
}

$struct: $state_key_rotated {
    $id: 4;
    $name: "KEY_ROTATED";
    $epoch: uint64;
}

$struct: $state_zeroized_halted {
    $id: 5;
    $name: "ZEROIZED_HALTED";
    $scrub_verified: bool;
}

# Cryptographic session state machine
$stmac: ($name <- "crypto_session_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_uninitialized;

    $transition: ($from <- &$state_uninitialized, $to <- &$state_authenticated, $guard <- (handshake_valid == true)){
        $current_state <- &$state_authenticated;
    }

    $transition: ($from <- &$state_authenticated, $to <- &$state_enclave_attested, $guard <- (tee_quote_ok == true)){
        $current_state <- &$state_enclave_attested;
    }

    $transition: ($from <- &$state_enclave_attested, $to <- &$state_key_rotated, $guard <- (rekey_epoch_due == true)){
        $current_state <- &$state_key_rotated;
    }

    $transition: ($from <- &$state_authenticated, $to <- &$state_revoked, $guard <- (key_expired == true)){
        $current_state <- &$state_revoked;
        $secure_zero(&session_key_buffer); # clean sensitive memory on revocation
    }

    $transition: ($from <- &$state_revoked, $to <- &$state_zeroized_halted, $guard <- (memory_scrubbed == true)){
        $current_state <- &$state_zeroized_halted;
    }
}
```

Transition table and invariants:

| From | To | Guard | Side effect | Class |
| :--- | :--- | :--- | :--- | :--- |
| `UNINITIALIZED` | `AUTHENTICATED` | `handshake_valid` (TLS 1.3 `Finished` verified in constant time) | session keys installed in `$tier1_secure_sram` | `ASYNC` handshake; verify is `COMPUTE` |
| `AUTHENTICATED` | `ENCLAVE_ATTESTED` | `tee_quote_ok` | binds session to measurement | `ASYNC` |
| `ENCLAVE_ATTESTED` | `KEY_ROTATED` | `rekey_epoch_due` (bytes sent `>= 2^32`/AEAD limit, or `T` elapsed) | new keys derived (HKDF `KeyUpdate`), old keys wiped | wipe = SYNC-GATE (constant-time zeroization) |
| `AUTHENTICATED` | `REVOKED` | `key_expired` / explicit revoke | wipe `session_key_buffer` | SYNC-GATE (zeroization) |
| `REVOKED` | `ZEROIZED_HALTED` | `memory_scrubbed` verified by readback of the *wiped* region (must read all-zero) | terminal | `COMPUTE` |

Invariants: no transition leaves a state holding live key bytes that the target state does not own; `ZEROIZED_HALTED` is absorbing; checkpointing a machine in this family stores the active state struct only - never key bytes (`ERR_SECENG_SECRET_IN_CHECKPOINT` if a secret-labelled field is found in a state struct).

---

# 9. PIPELINED CRYPTOGRAPHIC VERIFICATION & HARDWARE DECORATORS (`$pl` / `$@`)

```vetra
$pl: EnclaveCryptoPipeline ($mode: $serial, $topology: $SIME, $tc: "crypto_enclave_tc") {
    $stage: QuoteVerifyStage ($routine: $nano_routine) -> bool;
    $stage: ConstantTimeMacStage ($routine: $pico_routine) -> bool;
    $stage: AeadDecryptStage ($routine: $micro_routine) -> Arr[uint8:64];
}
```

- **Stage placement**: `QuoteVerifyStage` is a `$nano_routine` (short, register-only ECDSA verify, but the *quote fetch* before it is an `ASYNC` step outside the stage); `ConstantTimeMacStage` as `$pico_routine` runs a lane-parallel HMAC/GHASH (`SIME`, one lane per message) with masked tails; `AeadDecryptStage` as `$micro_routine` suspends only at the I/O boundary.
- **Ordering**: stage `k+1` consumes `k`'s result only after the `$latch` commit; a failed MAC discards the in-flight ciphertext lane and *never* forwards plaintext (P3).
- **Decorators**: `$@ ConstantTime` marks a function `$const_time` for the checker; `$@ Zeroize(args)` wraps with wipe-on-exit; `$@ RateLimit(...)` attaches the autonomous limiter of Section 10.4 ([`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md)).

---

# 10. ASYNCHRONOUS CRYPTOGRAPHIC OFFLOADING, RING-0 `__pipeline__`, PREDICTIVE KEY STAGING & TAMPER FALLBACK

The Vetra Security & Cryptography Engine executes cryptographic ciphers, hashing, and attestation across a non-blocking asynchronous hardware offloading architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)).

## 10.1 Zero-Wait Asynchronous Cryptographic Offloading
- **Non-Blocking Accelerator Dispatch**: Encryption, decryption, AEAD authentication, and signature verification dispatch asynchronously to hardware security modules (HSMs, TPM 2.0, Intel QAT, AWS Nitro, AES-NI/VAES cores, ARM Cryptography extensions) without halting caller threads. Short messages (`< 1 KiB`) run inline on the caller (`COMPUTE`) because accelerator round-trips cost more than the work; bulk requests batch through a submission ring.
- **Immediate Async Crypto Handles**: Cryptographic operations return asynchronous token handles (`$handle[T]`) immediately, allowing parallel computational streams to proceed in lock-free concurrency.
- **Offload backends**: (1) in-core ISA extensions (Section 3), (2) PCIe accelerators (Intel QAT, Marvell/Cavium NITROX, AMD CCP/PSP via `ccp`, Nvidia BlueField DPU crypto, AWS Nitro Card), (3) HSM/KMS over PKCS#11 / KMIP, (4) GPU batch (NTT/MSM for ZK/FHE workloads, [`std-crypto-advanced-schemes-library.md`](../std/crypto/std-crypto-advanced-schemes-library.md)). Backend selection is by capability + queue depth; a backend failure re-queues the work item to the next backend (software constant-time fallback last).

## 10.2 Ring-0 `__pipeline__` Cryptographic Waitlist Coordination
- When massive encrypted stream surges occur, pending cipher blocks awaiting accelerator execution are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor domain, distinct from silicon crypto coprocessor queues and distinct from userland `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as predecessor cryptographic key schedules finalize. Priority classes: `p0` handshake/key-derivation (latency critical), `p1` interactive AEAD records, `p2` bulk/background (backup encryption, hashing of large files).
- The slot commit into `__pipeline__` is the atomic `cmpxchg16b`/`ldaxp` commit (SYNC-GATE); the queue itself is never reachable from user code.

## 10.3 Asynchronous Multi-Step Lookahead Key Pre-Staging (`$spec_predict`)
- Anticipates cryptographic protocol handshakes K steps in advance:
  - **Key Schedule Pre-Arming**: Derives ephemeral session keys and pre-loads them into hardware key registers before packet payloads arrive (AES round-key expansion for the *predicted* next key; TLS 1.3 traffic-key derivation after `ServerHello` while certificates are still in flight).
  - **Memory Pre-Staging in Free `$vmem`**: Allocates zero-copy decrypted destination buffers exclusively in verified-free physical RAM/SRAM (`E8316` guards against overlapping allocated space).
  - **Zero-Loss Near-Miss Locality Retention**: If a TLS handshake negotiates an alternate cipher suite or rekeys, the pre-allocated buffer memory and entropy blocks are immediately repurposed with zero allocation waste.
  - **Security constraint**: speculative key material is derived from *already authenticated* inputs only and stays in `$tier1_secure_sram`; speculatively staged keys that are not used are wiped (constant-time) at the end of the lookahead window - speculation must never extend a key's lifetime.

## 10.4 Autonomous Crypto Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter senses hardware cryptographic queue occupancies, entropy pool depletion, and thermal limits.
- Meters bulk crypto dispatch dynamically via non-blocking token buckets, preventing coprocessor thrashing.
- Security role: also bounds **attacker-controlled work** (handshake floods, signature-verification DoS, decryption oracles) with per-peer buckets; a limited request fails fast with `ERR_SECENG_RATE_LIMITED` rather than queueing unboundedly.

> **PENDING CONVENTION (R2-B4-08)**: `$rate_limiter` and `$spec_predict` appear as engine-level behaviours (the latter only as a Phase-0 knob in the dunder document); no user-level declaration syntax is defined for `$rate_limiter`. This document treats both as engine behaviours configured through the engine's Phase-0 configuration (owned by the engine documents, not user code) and the `$@ RateLimit` decorator. See `gaps/B4.md`.

## 10.5 Catastrophic Tamper Interception & Synchronous Zeroization Fallback
- If a side-channel attack, memory integrity violation, or hardware enclave tamper is detected:
  1. The Security Engine catches the intrusion trap and halts all asynchronous cryptographic pipelines immediately.
  2. Degrades to a **deterministic synchronous emergency fallback mode**: executes an immediate, synchronous constant-time memory zeroization across all key registers and cache lines (`SYNC-GATE`: constant-time zeroization + capability/ECC trap).
  3. Quarantines the affected enclave, revokes active session handles in lock-step, and safely restarts the cryptographic subsystem.
- Detection sources: ECC uncorrectable (`E8312`), enclave integrity failure / TCB change, failed CRC32C+TMR parity of Ring-0 tables (`E8306` family), sensor-triggered (Ring-0 tamper pin on HSM), repeated MAC failures above a threshold (active forgery attempt).

## 10.6 Formal Asynchronous Cryptographic State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Crypto State Machine Phase (E4001 compliance)
$struct: $state_acrypto_idle {
    uint64 timestamp;
}

$struct: $state_acrypto_waitlisted {
    uint64 operation_id;
    uint8 priority_tier;
    uint32 waitlist_depth;
}

$struct: $state_acrypto_lookahead_prearmed {
    uint64 operation_id;
    uint32 key_schedule_id;
}

$struct: $state_acrypto_rate_throttled {
    float32 coprocessor_utilization;
    uint32 entropy_tokens;
}

$struct: $state_acrypto_async_encrypting {
    uint64 operation_id;
    uint32 stream_id;
}

$struct: $state_acrypto_near_miss_reused {
    uint64 operation_id;
    uint32 reused_entropy_bytes;
}

$struct: $state_acrypto_catastrophic_tamper_fault {
    uint32 tamper_code;
    uint32 enclave_id;
}

$struct: $state_acrypto_sync_zeroization_fallback {
    uint64 zeroized_bytes;
    bool lock_step_active;
}

$stmac: ($name <- "AsyncCryptoEngineFSM"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_acrypto_idle,
        $struct:$state_acrypto_waitlisted,
        $struct:$state_acrypto_lookahead_prearmed,
        $struct:$state_acrypto_rate_throttled,
        $struct:$state_acrypto_async_encrypting,
        $struct:$state_acrypto_near_miss_reused,
        $struct:$state_acrypto_catastrophic_tamper_fault,
        $struct:$state_acrypto_sync_zeroization_fallback
    ];
    $init: $struct:$state_acrypto_idle;

    $transition: (from: $state_acrypto_idle, to: $state_acrypto_waitlisted, on: crypto_surge);
    $transition: (from: $state_acrypto_waitlisted, to: $state_acrypto_lookahead_prearmed, on: lookahead_prearm);
    $transition: (from: $state_acrypto_lookahead_prearmed, to: $state_acrypto_rate_throttled, on: coprocessor_saturated);
    $transition: (from: $state_acrypto_lookahead_prearmed, to: $state_acrypto_async_encrypting, on: tokens_available);
    $transition: (from: $state_acrypto_rate_throttled, to: $state_acrypto_async_encrypting, on: coprocessor_ready);
    $transition: (from: $state_acrypto_async_encrypting, to: $state_acrypto_near_miss_reused, on: cipher_suite_negotiated_adjacent);
    $transition: (from: $state_acrypto_near_miss_reused, to: $state_acrypto_async_encrypting, on: adjacent_key_reused);
    $transition: (from: $state_acrypto_async_encrypting, to: $state_acrypto_catastrophic_tamper_fault, on: tamper_detected);
    $transition: (from: $state_acrypto_catastrophic_tamper_fault, to: $state_acrypto_sync_zeroization_fallback, on: engage_sync_zeroization);
    $transition: (from: $state_acrypto_sync_zeroization_fallback, to: $state_acrypto_idle, on: zeroization_complete_isolated);
}
```

## 10.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

Vetra's cryptographic runtime follows the **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture: **only** required, necessary, and important Vetra-internal and backend-necessary security gates execute synchronously so key material and enclave invariants never leak or corrupt, while **everything else** executes asynchronously via `$intr` / `$intr_cycle` interrupts and non-blocking `$async` / `$handle[T]` calls, or as short non-parking `COMPUTE`.

| Cryptographic Operation | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| First-use entropy seed wait (`getrandom` pool init) | **ASYNC** (`$handle[$void]`, parks only the caller) | kernel pool readiness via `$netpoller`-style event | no random byte before pool init; not a gate |
| Fork epoch / VM-generation check | **COMPUTE** (wait-free atomic load) | `got_epoch` read | detects clones before emitting bytes |
| Constant-time key zeroization (`$secure_zero`) on `$drop`/tamper | **SYNC-GATE (constant-time zeroization)** | volatile `$const_time` scrub | key slots in `$tier1_secure_sram` are wiped before memory is freed |
| Secret-page mapping commit | **SYNC-GATE (TLB/page-table commit)** | atomic PTE install with `mlock` flag | no window where a secret page is swappable |
| Tamper / ECC / capability trap | **SYNC-GATE (capability/ECC trap)** | top-half trap handler | isolates the faulting domain, then wipes |
| Ring-0 `__pipeline__` slot commit | **SYNC-GATE (atomic `__pipeline__` slot commit)** | `cmpxchg16b`/`ldaxp` | orders accelerator work items |
| Emergency checkpoint of authenticated state | **SYNC-GATE (strict durability fence)** | flush + fence of the AEAD-sealed checkpoint record (`E8312`-`E8314` family) | preserves authenticated state on catastrophic fault |
| Constant-time AEAD tag verification | **COMPUTE** | branchless compare (`CMOV`/`CSEL`), mask applied to the output | wipes plaintext immediately if the tag fails; never leaks partial bytes |
| Bulk AEAD / PQ (`ML-KEM`, `ML-DSA`) pipelines | **ASYNC** | `$async` + `$intr_cycle` AES/SHA completion | offloads bulk cipher streams to AES-NI/VAES/QAT via `$handle[T]` |
| X.509 / OCSP chain verification & TLS 1.3 handshakes | **ASYNC** | `$micro_routine` + `$netpoller` | executes network-bound PKI & handshake state machines non-blockingly |
| Enclave create/attest/seal | **ASYNC** | hypervisor/PCE/QE interaction | long-latency, never blocks a worker |
| ZK / MPC / FHE coprocessor offload | **ASYNC** | `$async` + `$intr` completion | streams polynomial/NTT workloads to accelerators without blocking CPU |

### Pure-Vetra Sync-Gate + Async-Crypto Pipeline Example

```vetra
$async $fn:"encrypt_bulk_with_seed_gate"($ref AeadKey key, $ref Arr[uint8:12] nonce, $mut_ref Slice[uint8] buf) -> Result[Arr[uint8:16], CipherError] {
    # 1. Entropy/seed gate is ASYNC (parks only this routine); the fork-epoch check inside OsCsprng is COMPUTE.
    await OsCsprng::ready()?;

    # 2. Bulk seal dispatched to the best backend; completion arrives via $intr_cycle.
    $var: $handle[Arr[uint8:16]] h_aead <- AesGcm::new(key).seal_in_place_detached_async(nonce, &[], buf);

    # 3. `await` parks only this routine; on Err the library has already wiped `buf`'s ciphertext lane.
    $ret await h_aead;
}
```

### Failure & Stability Invariants
- **Zero Plaintext Exposure on Tag Failure**: `open` runs `$secure_zero` on the output buffer before returning `Err(CipherError::TagMismatch)` (`E7422`).
- **Immediate Tamper Quarantine**: Any enclave/side-channel trap transitions `AsyncCryptoEngineFSM` to `$state_acrypto_sync_zeroization_fallback` synchronously, wiping `$tier1_secure_sram` key slots before resuming async work.
- **No Cross-Session Key Reuse**: key slots are never shared between sessions; a slot is wiped before reuse.

---

# 11. REFERENCE SUPPLEMENT: CRYPTOGRAPHIC API CONTRACTS, SIDE-CHANNEL INVARIANTS, FAILURE MODES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md); the security primitives of this document live in `$std::runtime::security` (and `::security::ct`).

## 11.1 Cross-Language Security & Cryptography Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`$const_time` / `$secure_zero`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Constant-time compare | `CRYPTO_memcmp` / `sodium_memcmp` | `CryptoPP::VerifyBufsEqual` | `hmac.compare_digest` | `subtle::ConstantTimeEq` | `MessageDigest.isEqual` | `$const_time` block + `ct_eq` (compiler-verified branchless) |
| Constant-time select/swap | `sodium_*`, hand-written masks | Botan `CT::Mask` | none | `subtle::ConditionallySelectable` | none | `ct_select`, `ct_cond_swap`, `ct_lookup` |
| Secure zeroization | `explicit_bzero` / `memset_s` / `OPENSSL_cleanse` | `OPENSSL_cleanse`, `std::fill` + barrier (fragile) | `ctypes.memset` (fragile; immutable `bytes` cannot be wiped) | `zeroize::ZeroizeOnDrop` | `Arrays.fill` (not guaranteed; GC copies) | `$secure_zero` + automatic `$drop` zeroization on `Zeroizing[T]` |
| Non-swappable keys | `mlock` / `VirtualLock` / `sodium_mlock` | same | `ctypes` `mlock` | `memsec::mlock`, `secrecy` | off-heap native | `mlock` + `$tier1_secure_sram` + MPK (`PKRU`) + `memfd_secret` |
| Secret-typed values | none | none | none | `secrecy::Secret<T>` | none | secrecy labels + `Zeroizing[T]` (Section 2.2) |
| AEAD & hashing | OpenSSL / libsodium | Crypto++ / Botan | `cryptography` | `ring` / `aes-gcm` / `blake3` | `javax.crypto.Cipher` | AES-NI / SHA-NI / ARMv8 Crypto hardware intrinsics via `$std::crypto` |
| CSPRNG | `getrandom` / `BCryptGenRandom` | `RAND_bytes` | `secrets` | `rand_core` / `getrandom` | `SecureRandom` | Hardware `RDSEED`/`RNDR` + OS CSPRNG seeded ChaCha20 DRBG |
| Spectre mitigations | `-mretpoline`, `-mspeculative-load-hardening` | same | none | `-Z` retpoline / `-C target-feature` | JIT-internal | profile `$hardened` (Section 6) |
| CFI / shadow stack | `-fsanitize=cfi`, CET | same | none | `-Zsanitizer=cfi`, `-Z cf-protection` | none | `--sanitize=cfi,shadow-stack` |
| Hardware enclaves | SGX SDK / SEV | SGX SDK / Open Enclave | bindings | Fortanix EDP / Sev | Confidential JVM | `$lib::virt::enclave` (SGX, TDX, SEV-SNP, TrustZone, CCA) & WASM/eBPF sandbox |
| Not provided | N-A: `setjmp`-based cleanup of secrets; JVM `SecurityManager` (deprecated); Python `ssl.RAND_*` global state; T-table AES |  |  |  |  |  |

## 11.2 Cryptographic & Enclave API Reference & Contracts

| Symbol | Signature (normative) | Exec class | Complexity | Thread-Safety | Memory Ownership |
| :--- | :--- | :--- | :---: | :--- | :--- |
| `OsCsprng::fill_bytes` (library; engine row formerly `csprng_fill`) | `$fn:"fill_bytes"($mut_ref Slice[uint8] out) -> Result[$void, CryptoRngError]` | COMPUTE after one-time ASYNC seed gate | `O(N)` | Lock-free per-core ChaCha20 DRBG | Writes in-place into caller `out`; wipes/reseeds on fork |
| `ct_eq` | `$const_time $fn:"ct_eq"($ref Slice[uint8] a, $ref Slice[uint8] b) -> CtChoice` | COMPUTE | `O(N)` | Pure stateless | Reads only; zero secret-dependent branches or cache loads |
| `AesGcm::seal` (library; engine row formerly `aead_seal`) | `$fn:"seal"($ref Slice[uint8] nonce, $ref Slice[uint8] pt, $ref Slice[uint8] aad) -> Result[$buf[u8], CipherError]` / `seal_in_place_detached(...) -> Result[Arr[uint8:16], CipherError]` | COMPUTE (`< 1 KiB`), ASYNC (bulk, `*_async` form returns `$handle[T]`) | `O(N)` | read-only operation: safe to share if nonces unique per call | `AeadKey` pinned in `$tier1_secure_sram`; `NonceGuard` rejects reuse (`CipherError::NonceReuse`) |
| `AesGcm::open` | `$const_time $fn:"open"($ref Slice[uint8] nonce, $ref Slice[uint8] ct_tag, $ref Slice[uint8] aad) -> Result[Zeroizing[$buf[u8]], CipherError]` | COMPUTE / ASYNC (bulk) | `O(N)` | Stateless | Zeroizes output buffer on tag mismatch (`CipherError::TagMismatch`, `E7422`) |
| `secure_zero` | `$fn:"secure_zero"($mut_ref Slice[uint8] buf) -> $void` | **SYNC-GATE (constant-time zeroization)** | `O(N)` | Volatile compiler barrier | Guaranteed not elided by DCE (`-O3` safe) |
| `SecretVault::open` | `$fn:"open"(usize bytes, VaultPolicy p) -> Result[SecretVault, SecurityEngineError]` | ASYNC (pinning may fault); page-table commit is SYNC-GATE | `O(pages)` | Single owner | Owns locked pages; `$drop` wipes then unpins |
| `Tamper::on_trap` | `$intr:"on_tamper"(uint32 code, uint32 domain) -> $void` | SYNC-GATE (capability/ECC trap) | `O(slots)` | Top-half only | Wipes registered slots |
| `EnclaveSession::call` | `$async $fn:"call"[A, R](Ecall id, A args) -> Result[R, SecurityEngineError]` | ASYNC | `O(copy)` | per-enclave TCS pool | args copied in, results copied out |

## 11.3 Side-Channel Invariants, Failure Modes & Edge Cases

> **Convention (`ERR-RANGE`)**: Engine diagnostics occupy `E9200`-`E9899` (`E9200`-`E9299` compiler/driver/test toolchain, `E9300`-`E9399` bootstrap targets, `E9500`-`E9599` accelerator gates, `E9600`-`E9699` ML/DL runtime, `E9700`-`E9899` network/process/security) as defined in §8 of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md); any engine `$enum` MUST carry `@error_band(...)`. The security engine enum is `SecurityEngineError` (`E9860..E9879`, Section 12).

1. **Secret in a branch/index/division**: compile error `ERR_SECENG_SECRET_BRANCH` / `ERR_SECENG_SECRET_INDEX` / `ERR_SECENG_VARIABLE_LATENCY`; never a silent downgrade.
2. **AEAD tag verification failure**: `open` MUST verify the 128-bit GHASH/Poly1305 tag in constant time AND `$secure_zero` the plaintext slice before returning `Err(CipherError::TagMismatch)` so unauthenticated bytes are never exposed (decrypt-then-verify is forbidden; implementations either verify-then-decrypt or decrypt into a buffer that is wiped on failure).
3. **Nonce reuse / counter wrap**: `NonceGuard` rejects repetition (`CipherError::NonceReuse`) and `NonceCounter` rejects wraparound at `2^64 - 1` (`CipherError::CounterExhausted`), forcing key rotation; AES-GCM per-key limits (`2^32` random 96-bit nonces; `2^36 - 32` bytes per message) are enforced by the library.
4. **Fork / VM snapshot rollback**: the DRBG reseeds when the fork epoch changes (the engine's `got_epoch`) and mixes fresh `RDSEED`/`RNDR` entropy before emitting bytes (Section 5).
5. **Tamper / speculative fault**: `AsyncCryptoEngineFSM` transitions immediately to `$state_acrypto_sync_zeroization_fallback` and clears all `$tier1_secure_sram` key slots.
6. **`mlock` limit exhausted**: `ERR_SECENG_MLOCK_LIMIT`, fail-closed (no unlocked fallback).
7. **Hardware feature advertised but unusable** (hypervisor masks AES-NI): feature probing executes a known-answer instruction test once; failure selects the next backend and records `W_SECENG_HW_PROBE_FAILED`.
8. **Zero-length input**: AEAD over empty plaintext with non-empty AAD is valid and authenticated; empty AAD with empty plaintext still produces a tag; `ct_eq` of two empty slices is true.
9. **Unequal lengths in `ct_eq`**: returns false without comparing contents; the *length is public* (leaking length is acceptable and documented).
10. **Secret in a log/panic/checkpoint**: refused at compile time (`ERR_SECENG_SECRET_LEAK_SINK`, `ERR_SECENG_SECRET_IN_CHECKPOINT`).
11. **Test RNG linked into release**: link error `ERR_SECENG_TEST_RNG_IN_RELEASE`.

## 11.4 Pure-Vetra Worked Example: Constant-Time AEAD Seal & Verify

```vetra
$struct: $state_aead_sealed {
    uint64 seq_no;
    bool tag_valid;
}

$struct: $state_aead_zeroized {
    uint64 seq_no;
}

$stmac: ($name <- "aead_session_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_aead_sealed;
    $transition: ($from <- &$state_aead_sealed, $to <- &$state_aead_zeroized, $guard <- (tamper_or_drop == true)) {
        $current_state <- &$state_aead_zeroized;
    }
}

$fn:"seal_and_verify_frame"($ref AeadKey key, $ref Arr[uint8:12] nonce, $ref Slice[uint8] payload) -> Result[$buf[u8], CipherError] {
    $var: AesGcm ctx <- AesGcm::new(key);
    $var: $buf[u8] sealed <- ctx.seal(nonce, payload, &[])?;               # ciphertext || 16-byte tag
    $var: Zeroizing[$buf[u8]] opened <- ctx.open(nonce, &sealed, &[])?;     # constant-time tag check; wiped on failure
    assert_eq(opened.borrow().as_slice(), payload);
    $ret Ok(sealed);
}

$test: "tampered_tag_releases_no_plaintext" {
    $var: AeadKey key <- AeadKey::generate(&mut OsCsprng::default());
    $var: Arr[uint8:12] n <- [1; 12];
    $var: $buf[u8] sealed <- AesGcm::new(&key).seal(&n, b"attack at dawn", &[])?;
    sealed[sealed.len() - 1] ^= 0x01;                                       # flip one tag bit
    $var: Result[Zeroizing[$buf[u8]], CipherError] r <- AesGcm::new(&key).open(&n, &sealed, &[]);
    assert_matches(r, Err(CipherError::TagMismatch));
}
```

## 11.5 Performance, Platform & Test Guidance

- **Performance notes**: Use AES-256-GCM with AES-NI + PCLMULQDQ (`> 10 GB/s/core` with VAES-512 on server cores; `~3-6 GB/s` AES-NI AVX) or ChaCha20-Poly1305 on CPUs without AES instructions (`~1.5-3 GB/s/core` AVX2); keep `AeadKey` objects in `mlock`ed `$tier1_secure_sram` to avoid page-fault timing spikes; batch small records to amortise accelerator submission.
- **Platform notes**: x86-64 lowers to `VAES`/`VPCLMULQDQ`/`SHA256RNDS2`; ARM64 lowers to `AESE`/`PMULL`/`SHA256H`; SGX/SEV-SNP enclaves use hardware-encrypted EPC/C-bit pages; macOS has no `mlock` limit bypass and no user PMU; Windows uses `VirtualLock`, `CryptGenRandom` is deprecated in favour of `BCryptGenRandom`.
- **Test & benchmark guidance**: Validate constant-time execution with Dudect-style statistical timing tests in `$bench`; run NIST CAVP (`$kat` with `.rsp` vectors) / Wycheproof vectors in `$test` (including tampered tags, zero-length AAD, and truncated ciphertexts); run `vetra audit ct` in CI on every release binary; fuzz parsers of attestation quotes and certificates with `$fuzz`.

---

# 12. ERROR BAND `SecurityEngineError` (`E9860..E9879`)

> **PENDING CONVENTION (R2-B4-05)**: the registry gives `E9700`-`E9899` to network/process/security engines (`E9701` fixed) without per-enum slots. This document requests `E9860..E9879` (20 codes, 16 variants) for `SecurityEngineError`; the translational engine requests `E9880..E9899` (`TranslateError`). Controller to confirm in registry Section 8.12. See `gaps/B4.md`.

```vetra
@error_band("E9860..E9879")
$enum: SecurityEngineError : uint16 {
    ERR_SECENG_SECRET_BRANCH = 9860,             # secret-labelled value controls a branch
    ERR_SECENG_SECRET_INDEX = 9861,              # secret-labelled value used as address/index
    ERR_SECENG_VARIABLE_LATENCY = 9862,          # secret operand reaches a variable-latency operation
    ERR_SECENG_SECRET_LOOP_BOUND = 9863,         # secret loop bound / early exit
    ERR_SECENG_CALLS_VARIABLE_TIME = 9864,       # secret passed to a non-$const_time callee
    ERR_SECENG_SECRET_LEAK_SINK = 9865,          # secret reaches log/panic/format
    ERR_SECENG_SECRET_IN_CHECKPOINT = 9866,      # secret field in a checkpointed state struct
    ERR_SECENG_SECRET_TIER = 9867,               # secret placed in a swap-backed tier ($tier4_zram, $tier5_storage)
    ERR_SECENG_MLOCK_LIMIT = 9868,               # RLIMIT_MEMLOCK exhausted, no unlocked fallback
    ERR_SECENG_ENTROPY_UNAVAILABLE = 9869,       # all entropy sources failed
    ERR_SECENG_TEST_RNG_IN_RELEASE = 9870,       # deterministic test RNG linked into a release profile
    ERR_SECENG_TEE_TOO_OLD = 9871,               # TEE generation without integrity protection (SEV/SEV-ES)
    ERR_SECENG_ATTEST_UNTRUSTED = 9872,          # quote verification failed (measurement/TCB/signature)
    ERR_SECENG_ATTEST_STALE = 9873,              # quote older than max_age
    ERR_SECENG_RATE_LIMITED = 9874,              # crypto rate limiter rejected the request
    ERR_SECENG_TAMPER = 9875                     # tamper trap raised the fallback state
}
```

`W_SECENG_*` identifiers are warnings (symbolic, no registry number).

---

# 13. MIGRATION TABLE

| Source construct | Language | Vetra |
| :--- | :--- | :--- |
| `CRYPTO_memcmp(a, b, n)` / `sodium_memcmp` | C | `ct_eq(a.as_slice(), b.as_slice()).is_true()` at a declassification point, or `$std::crypto::constant_time_compare` |
| `explicit_bzero(p, n)` / `memset_s` | C | `$secure_zero(&buf)` / `Zeroizing[T]` |
| `mlock(p, n)` + `madvise(MADV_DONTDUMP)` | C/POSIX | `SecretVault` / `$vmem_page: (... $mlock <- true)` |
| `__attribute__((target("aes,pclmul")))` + `_mm_aesenc_si128` | C/C++ | `HardwareCryptoCaps` dispatch inside `$std::crypto` (no user intrinsics) |
| `-mretpoline`, `-mspeculative-load-hardening` | clang | profile `$hardened` |
| `subtle::Choice` / `ConditionallySelectable` | Rust | `CtChoice` / `ct_select` |
| `zeroize::Zeroizing<T>` | Rust | `Zeroizing[T]` |
| `secrecy::SecretBox<T>` | Rust | secrecy-labelled `Zeroizing[T]` |
| `hmac.compare_digest` | Python | `ct_eq` / `constant_time_compare` |
| `secrets.token_bytes(n)` | Python | `OsCsprng::default().fill_bytes` |
| `MessageDigest.isEqual` | Java | `ct_eq` |
| `SecureRandom.getInstanceStrong()` | Java | `OsCsprng` |
| SGX EDL `enclave { trusted { public void f(...) } }` | C | typed enclave interface + `EnclaveSession::call` (Section 7.1) |
| `libseccomp` filter | C | `Sandbox::process(policy)` |
| `wasmtime::Store` + `Linker` | Rust | `$lang: "wasm"` bridge, `vm_bridge` mode |

---

# 14. CROSS-LINKS AND `$export`
[`memory-safety.md`](memory-safety.md) · [`network-engine.md`](network-engine.md) · [`compilation-engine.md`](compilation-engine.md) · [`testing-and-benchmarking.md`](testing-and-benchmarking.md) · [`translational-engine.md`](translational-engine.md) · [`debug-engine.md`](debug-engine.md) · [`../std/crypto/std-crypto-library.md`](../std/crypto/std-crypto-library.md) · [`../non-std/virt/lib-virt-enclave-library.md`](../non-std/virt/lib-virt-enclave-library.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md)

```vetra
$export: {
    CtChoice, ct_eq, ct_eq_scalar, ct_lt, ct_ge, ct_is_zero, ct_select, ct_cond_swap, ct_cond_copy, ct_lookup,
    ct_memcmp, ct_u64_div_pub, secure_zero, SecretVault, VaultPolicy, SecurityEngineError,
    $state_uninitialized, $state_authenticated, $state_revoked, $state_enclave_attested,
    $state_key_rotated, $state_zeroized_halted
}
```
