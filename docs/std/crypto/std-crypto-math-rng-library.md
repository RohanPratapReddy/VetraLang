# STANDARD CRYPTOGRAPHIC MATH, FINITE FIELDS & CSPRNG LIBRARY ($std::crypto::math, rng)

- **NOTE**: This specification defines **`$std::crypto::math`** and **`$std::crypto::rng`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides constant-time (`$const_time`) fixed-width multi-precision integers `CtBigUint<LIMBS>`, **Montgomery CIOS** & **Barrett** modular reduction, **Montgomery ladder `pow_mod`**, Bernstein–Yang (`divstep`) constant-time modular inverse, Prime Fields $\mathbb{F}_p$ (generic and fixed-modulus specialisations for the curve/PQ/ZK primes), Tower Extension Fields ($\mathbb{F}_{p^2}$, $\mathbb{F}_{p^6}$, $\mathbb{F}_{p^{12}}$), binary fields $\mathbb{F}_{2^m}$ (`GF(2^128)` CLMUL), Number-Theoretic Transforms (Kyber / Dilithium / Goldilocks / BabyBear), primality (Baillie–PSW, safe primes), plus NIST SP 800-90A/B/C CSPRNGs (`CTR_DRBG`, `HMAC_DRBG`, `Hash_DRBG`), `ChaCha20Rng`, entropy sources and health tests, and Python `secrets` parity.
- **NOTE (execution model)**: all arithmetic in `::math` is `COMPUTE` (pure local, never blocks, no gate). In `::rng`, generating bytes from a seeded generator is `COMPUTE`; anything that may *wait for entropy* (`from_entropy`, first `OsCsprng` use during early boot, `reseed_from_os`, jitter-entropy collection, `generate_safe_prime` and other long searches) is `ASYNC` and returns `$handle[...]` completing via `$intr` / `$intr_cycle`. The only SYNC-GATE is *constant-time zeroization* of generator state at `$drop` (see [`std-crypto-library.md`](std-crypto-library.md) §2.2). Execution class is stated per API group below.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (memory)**: DRBG state `(K, V)`, field-element secrets and exponents live in `$tier1_secure_sram` (alias) or `mlock`-ed `$tier2_dram` through `Zeroizing`; they are never placed on `$tier3_cxl`, `$tier4_zram` or `$tier5_storage`. Public precomputation (NTT twiddles, Barrett constants, small-prime tables) may live on any tier and defaults to `$tier2_dram`; plans smaller than 64 KiB stay resident in `$tier0_cache`.

## Table of contents

1. Constant-time BigInt & modular arithmetic (`::math`): 1.1 `CtBigUint`, 1.2 Montgomery/Barrett contexts, 1.3 inversion & exponentiation, 1.4 text/shift helpers, 1.5 worked example
2. Finite fields: 2.1 `PrimeField`, 2.2 named fields table, 2.3 extension towers, 2.4 binary fields, 2.5 batch inversion & hash-to-field, 2.6 NTT, 2.7 primality & prime generation
3. Python `secrets` parity
4. CSPRNGs (`::rng`): 4.1 traits, 4.2 `OsCsprng`, 4.3 DRBGs (SP 800-90A), 4.4 `ChaCha20Rng`/`ReseedingCsprng`, 4.5 entropy sources & SP 800-90B health tests, 4.6 SP 800-90C construction, 4.7 distributions, 4.8 DRBG lifecycle `$stmac`, 4.9 pipeline example
5. `$export` manifest
6. Errors (`MathRngError`)
7. Ownership, edge cases, platform notes
8. Cross-language mapping & migration
9. Tests and benchmarks

---

# 1. CONSTANT-TIME BIGINT & MODULAR ARITHMETIC (`$std::crypto::math`)

## 1.1 Fixed-Width `CtBigUint<LIMBS>` & Side-Channel-Free Montgomery Arithmetic

```vetra
# 64-bit limb count compile-time constant (e.g., 4=256-bit, 8=512-bit, 32=2048-bit, 64=4096-bit)
$struct: CtBigUint<const LIMBS: u32> {
    $arr[u64, LIMBS]: limbs_le; # Little-endian u64 limbs

    # --- construction / conversion (COMPUTE) ---
    $fn:"zero"() -> CtBigUint<LIMBS>;
    $fn:"one"() -> CtBigUint<LIMBS>;
    $fn:"from_u64"(u64 v) -> CtBigUint<LIMBS>;
    $fn:"from_be_bytes"(&$buf[u8] be) -> Result[CtBigUint<LIMBS>, MathRngError];     # ERR_MATH_RNG_INVALID_LENGTH when len > LIMBS*8; leading zeros accepted
    $fn:"from_le_bytes"(&$buf[u8] le) -> Result[CtBigUint<LIMBS>, MathRngError];
    $fn:"to_be_bytes"(&self) -> $buf[u8];                          # always LIMBS*8 bytes (fixed width, no length leak)
    $fn:"to_le_bytes"(&self) -> $buf[u8];
    $fn:"widen"<const N: u32>(&self) -> CtBigUint<N>;              # zero-extend (N >= LIMBS)
    $fn:"narrow"<const N: u32>(&self) -> Result[CtBigUint<N>, MathRngError];   # fails (public) if high limbs non-zero

    # --- constant-time predicates (secret inputs allowed) ---
    $fn:"ct_eq"[$const_time](&self, &Self other) -> bool;
    $fn:"ct_is_zero"[$const_time](&self) -> bool;
    $fn:"ct_lt"[$const_time](&self, &Self other) -> bool;
    $fn:"ct_gt"[$const_time](&self, &Self other) -> bool;
    $fn:"ct_is_odd"[$const_time](&self) -> bool;
    $fn:"ct_bit"[$const_time](&self, u32 index) -> u64;            # secret value, public index

    # --- constant-time arithmetic (COMPUTE) ---
    $fn:"ct_cswap"[$const_time](bool swap, &mut Self a, &mut Self b) -> void;
    $fn:"ct_select"[$const_time](bool choice, &Self a, &Self b) -> Self;
    $fn:"adc"[$const_time](&self, &Self rhs) -> (Self, u64); # (sum, carry)
    $fn:"sbb"[$const_time](&self, &Self rhs) -> (Self, u64); # (diff, borrow)
    $fn:"mul_wide"[$const_time](&self, &Self rhs) -> CtBigUint<{LIMBS * 2}>;
    $fn:"square_wide"[$const_time](&self) -> CtBigUint<{LIMBS * 2}>;      # ~1.5x faster than mul_wide
    $fn:"reduce_mod_ct"[$const_time](&self, &Self modulus) -> Self;       # a mod m for a secret a and secret odd m (fixed-iteration shift-subtract)
    $fn:"mul_low"[$const_time](&self, &Self rhs) -> Self;                 # wrapping product mod 2^(64*LIMBS)
    $fn:"shl_ct"[$const_time](&self, u32 bits) -> Self;                    # public shift count
    $fn:"shr_ct"[$const_time](&self, u32 bits) -> Self;
    $fn:"barrett_reduce"[$const_time](&CtBigUint<{LIMBS * 2}> wide, &Self modulus, &Self mu) -> Self;
    $fn:"montgomery_mul"[$const_time](&self, &Self rhs, &Self modulus, u64 n0_inv) -> Self;
    $fn:"pow_mod_ladder"[$const_time](&self, &Self exp, &Self modulus) -> Self; # Always runs full bit-loop
    $fn:"inv_mod_divstep"[$const_time](&self, &Self modulus) -> Option[Self];     # Bernstein-Yang

    # --- variable-time helpers (PUBLIC inputs only; lint $lint_secret_eq-style taint rejects secret arguments) ---
    $fn:"bits_vartime"(&self) -> u32;
    $fn:"cmp_vartime"(&self, &Self other) -> i8;
    $fn:"div_rem_vartime"(&self, &Self divisor) -> Result[(Self, Self), MathRngError];   # Knuth D; ERR_MATH_RNG_DIVIDE_BY_ZERO
    $fn:"gcd_vartime"(&self, &Self other) -> Self;                          # binary GCD
    $fn:"random_below"(&Self bound, &mut $dyn CryptoRngCore rng) -> Result[Self, MathRngError];   # rejection sampling on top-bit mask; ERR_MATH_RNG_BOUND_ZERO
}
```

Execution class: **COMPUTE** for every method. Complexity: `adc`/`sbb`/`ct_*`/`shl_ct` `O(L)`; `mul_wide` `O(L²)` (schoolbook; Karatsuba is used above `L >= 24` limbs in the *public-input* variants only: Karatsuba has data-independent control flow so it is also used in `mul_wide` for `L >= 24` and verified constant-time by the harness); `square_wide` `≈ L²/2 + L`; `pow_mod_ladder` `O(bits · L²)`.

Fixed-width contract: limb arrays never shrink (the value `1` in a 2048-bit integer still occupies 32 limbs), so no operation reveals the *magnitude* of a secret through its length. Values that must be normalised for output (DER INTEGER, PEM) go through `to_be_bytes` followed by the (public-length) encoder in [`std-crypto-x509-pki-library.md`](std-crypto-x509-pki-library.md).

## 1.2 Montgomery & Barrett contexts (`ModCtx`)

```vetra
# Precomputed Montgomery context: n0_inv = -m^-1 mod 2^64, R^2 mod m, so callers need not pass n0_inv manually
$class: "ModCtx<const LIMBS: u32>" {
    $field: CtBigUint<LIMBS> modulus;
    $field: CtBigUint<LIMBS> r2;          # R^2 mod m, R = 2^(64*LIMBS)
    $field: CtBigUint<LIMBS> one_mont;    # R mod m
    $field: u64 n0_inv;

    $fn:"new"(CtBigUint<LIMBS> modulus) -> Result[ModCtx<LIMBS>, MathRngError];                 # ERR_MATH_RNG_EVEN_MODULUS; public modulus, variable-time precompute
    $fn:"new_secret"(&Zeroizing[CtBigUint<LIMBS>] modulus) -> Result[ModCtx<LIMBS>, MathRngError]; # secret modulus (RSA p, q): precompute is constant-time (Newton iteration on n0, R^2 by 2*64*L doublings)
    $fn:"to_mont"[$const_time](&self, &CtBigUint<LIMBS> x) -> CtBigUint<LIMBS>;
    $fn:"from_mont"[$const_time](&self, &CtBigUint<LIMBS> x) -> CtBigUint<LIMBS>;
    $fn:"add"[$const_time](&self, &CtBigUint<LIMBS> a, &CtBigUint<LIMBS> b) -> CtBigUint<LIMBS>;
    $fn:"sub"[$const_time](&self, &CtBigUint<LIMBS> a, &CtBigUint<LIMBS> b) -> CtBigUint<LIMBS>;
    $fn:"neg"[$const_time](&self, &CtBigUint<LIMBS> a) -> CtBigUint<LIMBS>;
    $fn:"mul"[$const_time](&self, &CtBigUint<LIMBS> a, &CtBigUint<LIMBS> b) -> CtBigUint<LIMBS>;
    $fn:"square"[$const_time](&self, &CtBigUint<LIMBS> a) -> CtBigUint<LIMBS>;
    $fn:"pow"[$const_time](&self, &CtBigUint<LIMBS> base, &CtBigUint<LIMBS> exp) -> CtBigUint<LIMBS>;
    $fn:"pow_window"[$const_time](&self, &CtBigUint<LIMBS> base, &CtBigUint<LIMBS> exp, u8 window <- 4u8) -> CtBigUint<LIMBS>;   # fixed 2^w table, scatter/gather full-table scan (cache-timing safe)
    $fn:"inv"[$const_time](&self, &CtBigUint<LIMBS> a) -> Option[CtBigUint<LIMBS>];               # divstep (any odd modulus); Fermat for prime moduli via inv_prime
    $fn:"inv_prime"[$const_time](&self, &CtBigUint<LIMBS> a) -> CtBigUint<LIMBS>;                # a^(m-2): modulus must be prime (public contract)
}

# Barrett context for even or special moduli (and for reduction where R-conversions cost more than they save)
$class: "BarrettCtx<const LIMBS: u32>" {
    $fn:"new"(CtBigUint<LIMBS> modulus) -> Result[BarrettCtx<LIMBS>, MathRngError];             # mu = floor(2^(128*LIMBS) / m)
    $fn:"reduce"[$const_time](&self, &CtBigUint<{LIMBS * 2}> wide) -> CtBigUint<LIMBS>;          # at most two conditional subtractions
    $fn:"mul"[$const_time](&self, &CtBigUint<LIMBS> a, &CtBigUint<LIMBS> b) -> CtBigUint<LIMBS>;
}
```

Montgomery CIOS (Coarsely Integrated Operand Scanning): per limb `i`, accumulate `a_i · b`, compute `m = t_0 · n0_inv mod 2^64`, add `m · modulus`, shift one limb; one final **constant-time conditional subtraction** (`sbb` then `ct_select`). x86-64 uses `MULX`/`ADCX`/`ADOX` (dual carry chains) when `HardwareCryptoCaps::adx_bmi2`; AArch64 uses `MUL`/`UMULH` + `ADCS`; portable fallback uses `u128`-free 32×32 partial products.

## 1.3 Inversion & exponentiation algorithms

| Algorithm | API | Time | Secret-safe | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Bernstein–Yang `divstep` (safegcd) | `inv_mod_divstep`, `ModCtx::inv` | fixed `⌈(49·d+57)/17⌉` iterations for `d ≥ 46` bits (`⌈(49·d+80)/17⌉` below), `d` = modulus bit length | yes | any odd modulus; returns `None` iff `gcd != 1`; branch-free `matrix 2×2` update on 62-bit batches |
| Fermat `a^(m-2)` | `ModCtx::inv_prime` | `O(bits)` squarings + multiplies | yes | fixed addition chains for secp256k1/P-256/Curve25519 (e.g. 255 squarings + 11 multiplies for Curve25519) |
| Binary exponent ladder | `pow_mod_ladder` | `bits(exp_width)` iterations of (square, mul) with `ct_cswap` | yes | Montgomery ladder; exponent bit never selects a branch |
| Fixed window | `pow_window` | `ceil(bits/w)` rounds | yes | table scan touches all `2^w` entries each round (no secret-indexed load) |
| Extended Euclid | `gcd_vartime` / `ModCtx::inv_vartime` | data dependent | **no** | public inputs only (verification keys) |
| CRT exponent | `PrimeGen::mod_exp_crt` | 2 half-size exponentiations | yes | Garner recombination + fault check `(s^e == m)` (Bellcore-attack defence) |

## 1.4 Text helpers

```vetra
$class: "CtBigUintText" {
    $static $fn:"from_hex"(string hex) -> Result[CtBigUint<8>, MathRngError];   # variable-time parse: public input only
    $static $fn:"to_hex"[$const_time](&CtBigUint<8> v) -> Zeroizing[string];
    $static $fn:"shl_ct"[$const_time](&CtBigUint<8> v, u32 bits) -> CtBigUint<8>;
    $static $fn:"shr_ct"[$const_time](&CtBigUint<8> v, u32 bits) -> CtBigUint<8>;
    $static $fn:"from_decimal"(string s) -> Result[CtBigUint<8>, MathRngError]; # public input only; ERR_MATH_RNG_NON_CANONICAL on bad digit
}
```

## 1.5 Worked example — RSA-style modular exponentiation with a secret modulus and CRT

```vetra
at $env:$path::$default <- "std.crypto.math" get { "CtBigUint", "ModCtx", "PrimeGen" }

$fn:"rsa_crt_decrypt"(&CtBigUint<16> c, &Zeroizing[CtBigUint<16>] p, &Zeroizing[CtBigUint<16>] q,
                      &Zeroizing[CtBigUint<16>] dp, &Zeroizing[CtBigUint<16>] dq, &Zeroizing[CtBigUint<16>] qinv)
    -> Result[CtBigUint<32>, MathRngError] {
    $var: ModCtx<16> cp <- ModCtx::new_secret(p)?;
    $var: ModCtx<16> cq <- ModCtx::new_secret(q)?;
    $var: CtBigUint<16> c_p <- cp.to_mont(&c.reduce_mod_ct(p.borrow()));
    $var: CtBigUint<16> c_q <- cq.to_mont(&c.reduce_mod_ct(q.borrow()));
    $var: CtBigUint<16> m_p <- cp.from_mont(&cp.pow(&c_p, dp.borrow()));
    $var: CtBigUint<16> m_q <- cq.from_mont(&cq.pow(&c_q, dq.borrow()));
    # Garner: h = qinv * (m_p - m_q) mod p ; m = m_q + h * q
    $var: CtBigUint<16> diff <- cp.sub(&m_p, &m_q.reduce_mod_ct(p.borrow()));
    $var: CtBigUint<16> h <- cp.from_mont(&cp.mul(&cp.to_mont(&diff), &cp.to_mont(qinv.borrow())));
    $ret Ok(m_q.widen::<32>().adc(&h.mul_wide(q.borrow())).0);
}
```

---

# 2. FINITE FIELDS, NTT & PRIMALITY

## 2.1 `PrimeField`

```vetra
$struct: PrimeField<const MOD_HEX: string> {
    CtBigUint<8> mont_rep;
    $fn:"from_u64"(u64 v) -> PrimeField<MOD_HEX>;
    $fn:"from_be_bytes_reduced"(&$buf[u8] be) -> PrimeField<MOD_HEX>;           # wide reduction (e.g. 64 bytes -> field): hash-to-scalar
    $fn:"from_be_bytes_canonical"(&$buf[u8] be) -> Result[PrimeField<MOD_HEX>, MathRngError];   # ERR_MATH_RNG_NON_CANONICAL when >= p
    $fn:"to_be_bytes"(&self) -> $buf[u8];
    $fn:"add"[$const_time](&self, &Self rhs) -> Self;
    $fn:"sub"[$const_time](&self, &Self rhs) -> Self;
    $fn:"neg"[$const_time](&self) -> Self;
    $fn:"mul"[$const_time](&self, &Self rhs) -> Self;
    $fn:"square"[$const_time](&self) -> Self;
    $fn:"double"[$const_time](&self) -> Self;
    $fn:"inv"[$const_time](&self) -> Option[Self];
    $fn:"pow"[$const_time](&self, &CtBigUint<8> e) -> Self;
    $fn:"ct_eq"[$const_time](&self, &Self o) -> bool;
    $fn:"is_zero"[$const_time](&self) -> bool;
    $fn:"sqrt_tonelli_shanks"(&self) -> Option[Self];          # variable-time: public inputs only
    $fn:"sqrt_ct"[$const_time](&self) -> Option[Self];         # constant-time: p = 3 mod 4 (a^((p+1)/4)) or p = 5 mod 8 (Atkin); Tonelli-Shanks with fixed 2-adicity loop otherwise
    $fn:"legendre_symbol"[$const_time](&self) -> i8; # +1, -1, 0
    $fn:"random"(&mut $dyn CryptoRngCore rng) -> Self;         # uniform: rejection sampling or 64 extra bits then reduce (bias < 2^-64)
}
```

Execution class: COMPUTE. `PrimeField` is `Copy`; its `Drop` does not wipe (wrap in `Zeroizing` for secrets).

## 2.2 Named fields (specialisations with hand-tuned reduction)

| Name | Modulus | Bits / limbs | Reduction used | Used by |
| :--- | :--- | :--- | :--- | :--- |
| `FpSecp256k1` | `2^256 − 2^32 − 977` | 256 / 4 | pseudo-Mersenne folding (`2^256 ≡ 2^32 + 977`) | secp256k1 |
| `FnSecp256k1` | group order `n = FFFFFFFF…BAAEDCE6AF48A03BBFD25E8CD0364141` | 256 / 4 | Montgomery | ECDSA scalars |
| `FpP256` | `2^256 − 2^224 + 2^192 + 2^96 − 1` | 256 / 4 | Solinas (NIST FIPS 186-5 D.2.3) | P-256 |
| `FpP384` | `2^384 − 2^128 − 2^96 + 2^32 − 1` | 384 / 6 | Solinas | P-384 |
| `FpP521` | `2^521 − 1` | 521 / 9 | Mersenne fold | P-521 |
| `Fp25519` | `2^255 − 19` | 255 / 4 (radix-2^51 optional) | pseudo-Mersenne ×19 fold | X25519 / Ed25519 |
| `Fp448` | `2^448 − 2^224 − 1` | 448 / 7 | Goldilocks-448 fold | X448 / Ed448 |
| `Fq25519` (`ScalarEd25519`) | `2^252 + 27742317777372353535851937790883648493` | 253 / 4 | Montgomery | Ed25519 scalars |
| `FpBls12_381` | 381-bit prime `p` | 381 / 6 | Montgomery | BLS12-381 base field |
| `FrBls12_381` | 255-bit prime `r` (`r−1` has 2-adicity 32) | 255 / 4 | Montgomery | scalar field, KZG/Groth16, NTT domains up to `2^32` |
| `FpBn254` / `FrBn254` | BN254 base/scalar prime | 254 / 4 | Montgomery | EVM-compatible pairing |
| `FpKyber` | `3329 = 13·2^8 + 1` | 12 / 1 (`u16` lanes) | signed Montgomery (`R = 2^16`) + Barrett | ML-KEM |
| `FpDilithium` | `8380417 = 2^23 − 2^13 + 1` | 23 / 1 (`u32`) | Montgomery (`R = 2^32`) | ML-DSA |
| `FpGoldilocks` | `2^64 − 2^32 + 1` | 64 / 1 | `2^64 ≡ 2^32 − 1` fold | Plonky2, FRI |
| `FpBabyBear` | `2^31 − 2^27 + 1 = 2013265921` | 31 / 1 | Montgomery 32-bit | FRI / STARK (RISC Zero, SP1) |
| `FpMersenne31` | `2^31 − 1` | 31 / 1 | add-with-carry fold | Circle STARKs |

Each named field provides the `PrimeField` API plus `MODULUS`, `TWO_ADICITY`, `ROOT_OF_UNITY` and `GENERATOR` constants (needed by `NttPlan`).

## 2.3 Extension towers

```vetra
# Towering extensions for BLS12-381 & BN254 bilinear pairings
$struct: Fp2  { $arr[CtBigUint<6>, 2]: c;  $fn:"mul"[$const_time](&self, &Fp2 rhs) -> Fp2;
                $fn:"square"[$const_time](&self) -> Fp2;  $fn:"inv"[$const_time](&self) -> Option[Fp2];
                $fn:"conjugate"[$const_time](&self) -> Fp2;  $fn:"mul_by_nonresidue"[$const_time](&self) -> Fp2;   # u^2 = -1, xi = 1 + u (BLS12-381)
                $fn:"frobenius_map"[$const_time](&self, u8 power) -> Fp2; }
$struct: Fp6  { $arr[Fp2, 3]: c;           $fn:"mul"[$const_time](&self, &Fp6 rhs) -> Fp6;        # v^3 = xi
                $fn:"mul_by_01"[$const_time](&self, &Fp2 c0, &Fp2 c1) -> Fp6;                     # sparse mul in the Miller loop
                $fn:"inv"[$const_time](&self) -> Option[Fp6]; }
$struct: Fp12 { $arr[Fp6, 2]: c;           $fn:"cyclotomic_exp"[$const_time](&self, &$buf[u8] scalar) -> Fp12;   # w^2 = v
                $fn:"cyclotomic_square"[$const_time](&self) -> Fp12;
                $fn:"mul_by_014"[$const_time](&self, &Fp2 c0, &Fp2 c1, &Fp2 c4) -> Fp12;
                $fn:"frobenius_map"[$const_time](&self, u8 power) -> Fp12;
                $fn:"final_exponentiation"[$const_time](&self) -> Fp12; }          # (p^12 - 1)/r: easy part + hard part (x-chain)
```

`Fp2`/`Fp6`/`Fp12` are COMPUTE and `Send + Sync`. BN254 uses `xi = 9 + u`; BLS12-381 uses `xi = 1 + u`; `mul_by_nonresidue` dispatches on the curve selected at the type level.

## 2.4 Binary fields

```vetra
$class: "GaloisBinaryField" {
    # Carry-less PCLMULQDQ / ARM PMULL GF(2^128) & GF(2^m) polynomial multiplication
    $fn:"gf128_mul_clmul"[$const_time](u128 a, u128 b) -> u128;       # GHASH polynomial x^128 + x^7 + x^2 + x + 1 (reflected)
    $fn:"gf128_mul_polyval"[$const_time](u128 a, u128 b) -> u128;     # POLYVAL for AES-GCM-SIV (RFC 8452)
    $fn:"gf256_inv"[$const_time](u8 x) -> u8; # AES S-Box field inverse (poly 0x11B)
    $fn:"gf256_mul"[$const_time](u8 a, u8 b) -> u8;
    $fn:"gf2m_mul"[$const_time](&Gf2mPoly a, &Gf2mPoly b, &Gf2mPoly irreducible) -> Gf2mPoly;   # SECT163..SECT571 curve fields
    $fn:"gf2m_inv"[$const_time](&Gf2mPoly a, &Gf2mPoly irreducible) -> Option[Gf2mPoly];        # Itoh-Tsujii
}
$struct: Gf2mPoly { $arr[u64, 9]: words_le; u16 degree_m; }          # 9 words = up to 576 bits (SECT571)
```

The GHASH fallback without CLMUL is a bit-sliced 4-bit Shoup table-free multiply (constant-time, ≈ 8× slower).

## 2.5 Batch inversion & hash-to-field

```vetra
$fn:"batch_invert"[F](&mut $list[F] elements) -> Option[$void];                 # Montgomery's trick: 3(n-1) multiplications + 1 inversion; None if any element is zero (list untouched)
$fn:"hash_to_field_xmd"[F](&$buf[u8] msg, &$buf[u8] dst, u8 count, HashAlgorithm h <- HashAlgorithm::SHA256) -> $list[F];   # RFC 9380 expand_message_xmd, L = ceil((ceil(log2 p) + k)/8)
$fn:"hash_to_field_xof"[F](&$buf[u8] msg, &$buf[u8] dst, u8 count, XofAlgorithm x <- XofAlgorithm::SHAKE256) -> $list[F];   # expand_message_xof
```

## 2.6 Number-Theoretic Transform

```vetra
$class: "NttPlan" {
    # Fast O(N log N) Number-Theoretic Transform over friendly prime Z_q (Kyber 3329, Dilithium 8380417, Goldilocks)
    $fn:"new"(u32 degree_pow2, u64 prime_q, u64 primitive_root) -> Result[NttPlan, MathRngError];   # ERR_MATH_RNG_BAD_NTT_PARAMS
    $fn:"forward_ntt"(&self, &mut $list<u64> coeffs) -> void;          # Cooley-Tukey, bit-reversed output (no explicit permutation)
    $fn:"inverse_ntt"(&self, &mut $list<u64> evals) -> void;           # Gentleman-Sande, scaled by N^-1
    $fn:"pointwise_poly_mul"(&self, &$list<u64> a_hat, &$list<u64> b_hat) -> $list<u64>;
    $fn:"negacyclic_mul"(&self, &$list<u64> a, &$list<u64> b) -> $list<u64>;   # mod x^N + 1 via psi-twisted NTT (Kyber/Dilithium rings)
    $fn:"forward_ntt_batch"(&self, &mut $list<$list<u64>> polys) -> $handle[$void];   # ASYNC: >= 64 polynomials are split across $routine workers / SIMD lanes (AVX2: 16 u16 lanes for q=3329)
}
```

Normative parameters: Kyber `N=256, q=3329`, root of unity `ζ = 17` of order 256 (incomplete NTT, 7 layers, degree-2 base-case products); Dilithium `N=256, q=8380417`, `ζ = 1753` of order 512 (8 layers); Goldilocks `q = 2^64 − 2^32 + 1` supports `N` up to `2^32`; BabyBear supports `N ≤ 2^27`. Twiddle tables are public and stored in `$tier0_cache` for `N ≤ 4096`. The transform loops use only data-independent indexing (secret polynomials allowed): `forward_ntt` and `inverse_ntt` are marked `[$const_time]` for `q < 2^32` via Montgomery/Barrett lane arithmetic with no `%` operator on secret data.

## 2.7 Primality & prime generation

```vetra
$class: "PrimeGen" {
    $fn:"is_probable_prime_bpsw"(&CtBigUint<16> n) -> bool; # Baillie-PSW (Miller-Rabin base 2 + strong Lucas); no known counterexample
    $fn:"is_probable_prime_mr"(&CtBigUint<16> n, u32 rounds, &mut $dyn CryptoRngCore rng) -> bool;   # random bases; error <= 4^-rounds; FIPS 186-5 Table B.1 (e.g. 4 rounds for 2048-bit with p,q generation)
    $fn:"generate_prime"(u32 bit_length, &mut $dyn CryptoRngCore rng) -> $handle[Result[CtBigUint<16>, MathRngError]];   # ASYNC: trial division by primes < 2^16 then MR; sieved incremental search
    $fn:"generate_safe_prime"(u32 bit_length, &mut OsCsprng rng) -> $handle[Result[CtBigUint<32>, MathRngError]];   # ASYNC: p = 2q+1 both prime
    $fn:"generate_rsa_prime"(u32 bit_length, &CtBigUint<16> e, &mut $dyn CryptoRngCore rng) -> $handle[Result[CtBigUint<16>, MathRngError]];   # FIPS 186-5 B.9: gcd(p-1, e) = 1, p >= sqrt(2)*2^(n/2-1)
    $fn:"next_prime"(&CtBigUint<16> start) -> CtBigUint<16>;
    $fn:"gcd_ct"[$const_time](&CtBigUint<16> a, &CtBigUint<16> b) -> CtBigUint<16>;
    $fn:"lcm"(&CtBigUint<16> a, &CtBigUint<16> b) -> CtBigUint<32>;
    $fn:"mod_exp_crt"[$const_time](&CtBigUint<16> base, &CtBigUint<16> dp, &CtBigUint<16> dq, &CtBigUint<16> p, &CtBigUint<16> q, &CtBigUint<16> qinv) -> Result[CtBigUint<32>, MathRngError]; # Garner CRT + fault verify
    $fn:"jacobi_symbol"(&CtBigUint<16> a, &CtBigUint<16> n) -> i8;
    $fn:"is_prime_provable_ecpp"(&CtBigUint<16> n) -> $handle[Option[bool]];   # ASYNC: optional ECPP certificate for n < 2^2048 (public numbers)
}
```

Execution class: all `generate_*` are ASYNC (search time: 2048-bit prime ≈ 50–300 ms on one core; 3072-bit safe prime can take minutes, parallelised across `$routine` workers, each worker with an independent `OsCsprng` stream); predicates are COMPUTE. Candidate generation sets the top two bits (so `p·q` has exactly `2·bits`) and the low bit. Secret primes are returned in `Zeroizing` by the RSA keygen layer.

---

# 3. PYTHON `secrets` STDLIB CSPRNG PARITY (`$std::crypto::rng` / `Secrets`)

```vetra
$cls: "Secrets" {
    $static $field: u32 DEFAULT_ENTROPY; # 32 bytes
    $static $method: "token_bytes"(Option[u32] nbytes <- None) -> Zeroizing[$buf[u8]];
    $static $method: "token_hex"(Option[u32] nbytes <- None) -> str;
    $static $method: "token_urlsafe"(Option[u32] nbytes <- None) -> str;             # unpadded base64url, length ceil(4n/3)
    $static $method: "randbelow"(u64 exclusive_upper_bound) -> u64;                   # ERR_MATH_RNG_BOUND_ZERO on 0 (Python ValueError)
    $static $method: "randbits"(u32 k) -> CtBigUint[4];
    $static $method: "choice"[T](&$list[T] sequence) -> Result[&T, MathRngError];     # ERR_MATH_RNG_EMPTY_SEQUENCE (Python IndexError)
    $static $method: "compare_digest"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;
    $static $method: "token_password"(u32 length, &str alphabet) -> Zeroizing[string];   # extension: uniform over alphabet by rejection
    $static $method: "sample"[T](&$list[T] population, u32 k) -> Result[$list[T], MathRngError];   # extension: k distinct items, partial Fisher-Yates
}
```

Execution class: COMPUTE after OS-pool seeding (early boot: first call uses the `OsCsprng` ASYNC wait described in 4.2; `Secrets` itself is therefore marked `COMPUTE*`, where `*` means "blocks-with-yield only before the kernel pool is initialised, via `secure_random_bytes_async`"). Python `SystemRandom` maps to `OsCsprng`; Python `random` (Mersenne Twister) is **not** provided here (not cryptographic; see `$std::random` in the math library).

---

# 4. CRYPTOGRAPHIC RANDOM NUMBER GENERATORS (`$std::crypto::rng`)

## 4.1 Traits (`CryptoRngCore`)

```vetra
# Rust rand_core::{RngCore, CryptoRng, SeedableRng, TryRngCore} / C++ UniformRandomBitGenerator
$trait: CryptoRngCore {
    $fn:"fill_bytes"(&mut self, &mut $buf[u8] dest) -> void;
    $fn:"try_fill_bytes"(&mut self, &mut $buf[u8] dest) -> Result[$void, MathRngError];
    $fn:"next_u32"(&mut self) -> u32;
    $fn:"next_u64"(&mut self) -> u64;
}
$trait: SeedableRng { $fn:"from_seed"(&$buf[u8] seed) -> Self; $fn:"seed_from_u64"(u64 s) -> Self; }   # seed_from_u64 is for tests (not CryptoRngCore-safe)
```

Marker rule: only generators certified for secret generation implement `CryptoRngCore`; `ChaCha20Rng` implements it only through `ReseedingCsprng` (or when seeded from `OsCsprng`, indicated by `ChaCha20Rng::from_os_entropy`).

## 4.2 `OsCsprng`

```vetra
$class: "OsCsprng" {
    # Combines kernel CSPRNG (getrandom / BCryptGenRandom) + hardware RDSEED/RNDR
    $static $fn:"default"() -> OsCsprng;                                       # zero-sized handle
    $fn:"fill_bytes"(&mut self, &mut $buf[u8] dest) -> Result[$void, MathRngError];       # COMPUTE after seeding; ERR_MATH_RNG_ENTROPY_UNAVAILABLE if the pool is not yet initialised
    $fn:"fill_bytes_async"(&mut self, &mut $buf[u8] dest) -> $handle[Result[$void, MathRngError]];   # ASYNC: waits (yielding) until the kernel pool is initialised
    $fn:"next_u64"(&mut self) -> u64;
    $fn:"uniform_range_u64"(&mut self, u64 low_inc, u64 high_exc) -> u64; # Lemire rejection (zero modulo bias)
    $fn:"uniform_range_u64_checked"(&mut self, u64 low_inc, u64 high_exc) -> Result[u64, MathRngError];
    $fn:"shuffle<T>"(&mut self, &mut $list<T> items) -> void;              # Fisher-Yates CSPRNG
    $fn:"fill_nonzero"(&mut self, &mut $buf[u8] dest) -> Result[$void, MathRngError];     # PKCS#1 v1.5 padding string PS (no zero bytes)
}
```

Source ladder per platform: Linux `getrandom(2)` (flags 0; `GRND_INSECURE` never used), then `/dev/urandom`; Windows `BCryptGenRandom(NULL, ..., BCRYPT_USE_SYSTEM_PREFERRED_RNG)`; macOS/iOS `CCRandomGenerateBytes` / `getentropy(2)`; FreeBSD/OpenBSD `getentropy(2)`/`arc4random_buf`; Fuchsia `zx_cprng_draw`; WASI `random_get`; bare-metal `$baremetal` uses `RDSEED`/`RNDRRS` through `EntropyConditioner` (4.5). `RDRAND`/`RDSEED` output is XOR-mixed (never solely trusted): on `RDRAND` failure (carry flag clear) the call retries up to 10 times (Intel DRNG guidance) before returning to the OS source.

## 4.3 NIST SP 800-90A DRBGs

```vetra
$class: "CtrDrbgAes256" {
    # NIST SP 800-90A AES-256-CTR DRBG with derivation function & mandatory reseed tracking
    $static $fn:"from_entropy"(bool prediction_resistance) -> $handle[Result[CtrDrbgAes256, MathRngError]];   # ASYNC: instantiate draws 256 bits entropy + 128-bit nonce (df)
    $static $fn:"from_entropy_kat"(&$buf[u8] entropy, &$buf[u8] nonce, &$buf[u8] personalization) -> Result[CtrDrbgAes256, MathRngError];   # KAT instantiate (test-only, $cap_crypto_kat; PENDING R2-F3-04)
    $fn:"reseed"(&mut self, &$buf[u8] additional_input) -> $handle[Result[$void, MathRngError]];     # ASYNC: new entropy from OsCsprng
    $fn:"generate"(&mut self, &mut $buf[u8] out, &$buf[u8] add_input) -> Result[$void, MathRngError];    # COMPUTE; <= 65536 bytes per call
    $fn:"uninstantiate"(self) -> void;                                                              # SYNC-GATE zeroization of (Key, V)
}

$class: "HmacDrbgSha512" {
    # Used for RFC 6979 deterministic ECDSA nonces & FIPS 140-3 DRBG
    $fn:"new"(&$buf[u8] entropy, &$buf[u8] personalization) -> HmacDrbgSha512;
    $fn:"fill_bytes"(&mut self, &mut $buf[u8] out) -> void;
    $fn:"reseed"(&mut self, &$buf[u8] entropy, &$buf[u8] additional_input) -> void;
}

$class: "HashDrbgSha512" {                      # SP 800-90A Hash_DRBG, seedlen 888 bits; for completeness of the 90A trio
    $fn:"new"(&$buf[u8] entropy, &$buf[u8] nonce, &$buf[u8] personalization) -> HashDrbgSha512;
    $fn:"generate"(&mut self, &mut $buf[u8] out, &$buf[u8] add_input) -> Result[$void, MathRngError];
}

$fn:"rfc6979_nonce"(HashAlgorithm h, &Zeroizing[$buf[u8]] priv_key, &$buf[u8] msg_hash, &CtBigUint<8> order_q, &$buf[u8] extra_entropy) -> Zeroizing[CtBigUint<8>];   # deterministic ECDSA k (and k' for hedged variants)
```

| DRBG | Security strength | Max bytes/request | Reseed interval | State |
| :--- | :--- | :--- | :--- | :--- |
| `CtrDrbgAes256` (df) | 256 bits | 65536 (2^19 bits) | 2^48 requests | `Key` 32 B + `V` 16 B + counter |
| `HmacDrbgSha512` | 256 bits | 65536 | 2^48 | `K`, `V` 64 B each |
| `HashDrbgSha512` | 256 bits | 65536 | 2^48 | `V`, `C` 111 B each |

## 4.4 `ChaCha20Rng` & `ReseedingCsprng`

```vetra
$class: "ChaCha20Rng" {
    $static $fn:"from_seed"(&$buf[u8, 32] seed) -> ChaCha20Rng;
    $static $fn:"from_os_entropy"() -> $handle[Result[ChaCha20Rng, MathRngError]];     # ASYNC (entropy wait)
    $fn:"fill_bytes"(&mut self, &mut $buf[u8] out) -> void;
    $fn:"set_stream"(&mut self, u64 stream_id) -> void;                                # 64-bit stream selector (rand_chacha parity)
    $fn:"set_word_pos"(&mut self, u128 pos) -> void;                                   # seek: random access into the keystream
    $fn:"get_word_pos"(&self) -> u128;
}
$class: "ChaCha12Rng" { $static $fn:"from_seed"(&$buf[u8, 32] seed) -> ChaCha12Rng; $fn:"fill_bytes"(&mut self, &mut $buf[u8] out) -> void; }   # reduced rounds: simulation-grade, not for secrets
$class: "ChaCha8Rng"  { $static $fn:"from_seed"(&$buf[u8, 32] seed) -> ChaCha8Rng;  $fn:"fill_bytes"(&mut self, &mut $buf[u8] out) -> void; }

# Marker: only types certified for secret generation implement CryptoRngCore (ChaCha20Rng does only via ReseedingCsprng)
$class: "ReseedingCsprng" {
    # rand::rngs::ReseedingRng analogue: wraps any CryptoRngCore core and reseeds from OsCsprng every `threshold` bytes
    $fn:"new"(ChaCha20Rng core, u64 threshold_bytes) -> ReseedingCsprng;
    $fn:"fill_bytes"(&mut self, &mut $buf[u8] dest) -> void;
    $fn:"force_reseed"(&mut self) -> Result[$void, MathRngError];
}
```

Fast-key-erasure: `ChaCha20Rng` follows Bernstein's design: after each 64 B block batch the first 32 bytes of keystream replace the key, so a state compromise does not reveal past output (backtracking resistance). `ReseedingCsprng` also reseeds after `fork` (via `pthread_atfork` analogue `$on_fork`) and after VM snapshot restore events delivered by `$std::vm` (generation counter / VMGenID), mitigating the snapshot-reuse problem.

## 4.5 Entropy sources, conditioning & NIST SP 800-90B health tests

```vetra
$trait: EntropySource { $fn:"name"(&self) -> string; $fn:"min_entropy_per_sample"(&self) -> f64;       # H, bits/sample, assessed per SP 800-90B 
                        $fn:"collect"(&mut self, &mut $list[u64] samples, usize n) -> $handle[Result[$void, MathRngError]]; }   # ASYNC
$class: "JitterEntropy" { $static $fn:"new"(u32 osr <- 3u32) -> JitterEntropy; }                        # CPU execution-time jitter (jitterentropy-library); osr = oversampling rate
$class: "HardwareRngSource" { $static $fn:"new"() -> Option[HardwareRngSource]; }                       # RDSEED / RNDRRS / TPM2_GetRandom / virtio-rng
$class: "EntropyConditioner" {                                                                          # SP 800-90B 3.1.5 vetted conditioning (HMAC-SHA-512 / CMAC / Hash_df)
    $fn:"new"(HashAlgorithm h <- HashAlgorithm::SHA512) -> EntropyConditioner;
    $fn:"absorb"(&mut self, &$list[u64] raw_samples, f64 claimed_h) -> void;
    $fn:"extract"(&mut self, &mut $buf[u8] out) -> Result[$void, MathRngError];                         # ERR_MATH_RNG_HEALTH_TEST_FAILED / ERR_MATH_RNG_ENTROPY_UNAVAILABLE when credit < output size
}

$class: "EntropyHealthMonitor" {
    # NIST SP 800-90B Repetition Count Test (RCT) & Adaptive Proportion Test (APT)
    $fn:"new"(u32 alpha_cutoff) -> EntropyHealthMonitor;
    $fn:"new_for_entropy"(f64 h_per_sample, u32 alpha_exponent <- 20u32) -> EntropyHealthMonitor;      # RCT cutoff C = 1 + ceil(alpha_exponent / H); APT window W=1024 (512 for binary), cutoff = critical binomial value
    $fn:"feed_sample"(&mut self, u64 raw_noise_word) -> bool; # false halts DRBG output immediately
    $fn:"rct_cutoff"(&self) -> u32;
    $fn:"apt_cutoff"(&self) -> u32;
}
```

Example: `H = 1.0`, `α = 2^-20`: RCT cutoff `C = 1 + ⌈20/1⌉ = 21`; for `H = 0.5` it is 41. Health tests run continuously on the *raw* noise before conditioning; on failure the generator enters `$state_rng_health_fault` and every output call returns `ERR_MATH_RNG_HEALTH_TEST_FAILED` until a manual re-seed passes the start-up tests (1024 consecutive samples must pass RCT and APT).

## 4.6 SP 800-90C construction (RBG1 / RBG2 / RBG3)

`OsCsprng` is an *RBG2(P)* construction (physical entropy source + DRBG with reseed from the source); `CtrDrbgAes256::from_entropy(prediction_resistance <- true)` requests fresh entropy on every `generate` (RBG2 with prediction resistance); a *RBG1* (DRBG seeded once from a validated RBG3) is `CtrDrbgAes256::from_parent(&parent)`; *RBG3* (full-entropy outputs, XOR/RBG3(RS) construction) is `FullEntropyRbg::fill`. Under `fips_only` only these are selectable.

## 4.7 Distribution helpers

```vetra
$class: "CryptoDist" {
    $static $fn:"uniform_below"(&mut $dyn CryptoRngCore rng, &CtBigUint<8> bound) -> Result[CtBigUint<8>, MathRngError];   # rejection on bit-mask; unbiased
    $static $fn:"uniform_nonzero_scalar"[F](&mut $dyn CryptoRngCore rng) -> F;                  # field/scalar in [1, q-1]
    $static $fn:"discrete_gaussian_ct"(&mut $dyn CryptoRngCore rng, f64 sigma) -> i32;           # constant-time CDT sampler (Falcon/FrodoKEM/lattice sigma <= 2.0); tail cut at 13*sigma
    $static $fn:"cbd_sample"(&mut $dyn CryptoRngCore rng, u8 eta) -> i8;                         # centered binomial (ML-KEM eta = 2,3)
    $static $fn:"sample_in_ball"(&$buf[u8] seed, u32 tau) -> $list[i8];                           # ML-DSA SampleInBall (Dilithium challenge)
}
```

## 4.8 DRBG lifecycle (`$stmac`)

```vetra
$struct: $state_rng_unseeded       { bool health_self_test_passed; }
$struct: $state_rng_seeded_ready   { u64 reseed_counter; u32 health_rct_failures; }
$struct: $state_rng_reseed_needed  { u64 calls_since_reseed; }
$struct: $state_rng_health_fault   { string sp800_90b_error; }
$struct: $state_rng_kat_self_testing {
    u32 nist_kat_vector_index;
    bool kat_passed;
}
$struct: $state_rng_zeroized_shutdown {
    bool state_v_and_key_k_wiped;
}

$stmac: ($name <- "crypto_drbg_health_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_rng_unseeded, $struct:$state_rng_seeded_ready,
        $struct:$state_rng_reseed_needed, $struct:$state_rng_health_fault,
        $struct:$state_rng_kat_self_testing, $struct:$state_rng_zeroized_shutdown
    ];
    $init: $struct:$state_rng_kat_self_testing;
    $transition: (from: $state_rng_kat_self_testing, to: $state_rng_unseeded,    on: kat_ok, if: $state_rng_kat_self_testing.kat_passed === true);
    $transition: (from: $state_rng_unseeded,     to: $state_rng_seeded_ready,  on: seed_ok, if: $state_rng_unseeded.health_self_test_passed === true);
    $transition: (from: $state_rng_seeded_ready, to: $state_rng_reseed_needed, on: reseed_limit_reached);
    $transition: (from: $state_rng_reseed_needed,to: $state_rng_seeded_ready,  on: reseed_ok);
    $transition: (from: $state_rng_seeded_ready, to: $state_rng_zeroized_shutdown, on: uninstantiate);
    $transition: (from: *,                       to: $state_rng_health_fault,  on: rct_or_apt_failure);
}
```

## 4.9 Pipeline example (constant-time Montgomery NTT product)

```vetra
$pl: ($name <- "ct_montgomery_ntt_pl"; $threading <- SIME; $pipelining <- serial; $issue_width <- 2) {
    $stage: "cooley_tukey_forward_ntt" <- $fn:"ntt_forward_pair"(&mut NttPlan plan, &mut $list<u64> poly_a, &mut $list<u64> poly_b);
    $stage: "pointwise_and_intt"       <- $fn:"ntt_pointwise_inverse"(&NttPlan plan, &$list<u64> poly_a, &$list<u64> poly_b);
}

$fn:"ntt_forward_pair"(&mut NttPlan plan, &mut $list<u64> poly_a, &mut $list<u64> poly_b) -> void {
    plan.forward_ntt(poly_a);
    plan.forward_ntt(poly_b);
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn:"execute_ct_montgomery_ntt_pipeline"(&mut NttPlan plan, &mut $list<u64> poly_a, &mut $list<u64> poly_b) -> $list<u64> {
    ntt_forward_pair(plan, poly_a, poly_b);
    # Pointwise modular multiplication in NTT domain, then Gentleman-Sande inverse
    $var: $list<u64> prod <- plan.pointwise_poly_mul(poly_a, poly_b);
    plan.inverse_ntt(&mut prod);
    $ret prod;
}
```

---

# 5. `$export` MANIFEST

One authoritative export block for this module (additions to the umbrella export of [`std-crypto-library.md`](std-crypto-library.md) are additive):

```vetra
$export: {
    CtBigUint, ModCtx, BarrettCtx, CtBigUintText, PrimeField, Fp2, Fp6, Fp12, GaloisBinaryField, Gf2mPoly,
    FpSecp256k1, FnSecp256k1, FpP256, FpP384, FpP521, Fp25519, Fp448, Fq25519, FpBls12_381, FrBls12_381, FpBn254, FrBn254,
    FpKyber, FpDilithium, FpGoldilocks, FpBabyBear, FpMersenne31,
    batch_invert, hash_to_field_xmd, hash_to_field_xof,
    NttPlan, PrimeGen, OsCsprng, CtrDrbgAes256, HmacDrbgSha512, HashDrbgSha512, rfc6979_nonce,
    ChaCha20Rng, ChaCha12Rng, ChaCha8Rng, ReseedingCsprng, CryptoRngCore, SeedableRng,
    EntropySource, JitterEntropy, HardwareRngSource, EntropyConditioner, EntropyHealthMonitor, CryptoDist,
    Secrets, crypto_drbg_health_fsm,
    $state_rng_unseeded, $state_rng_seeded_ready, $state_rng_reseed_needed,
    $state_rng_health_fault, $state_rng_kat_self_testing, $state_rng_zeroized_shutdown,
    execute_ct_montgomery_ntt_pipeline, MathRngError, MathRngFault
};
```

---

# 6. ERRORS (`MathRngError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MathRngError` -> `@error_band("E7530..E7549")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7530..E7549")
$enum: MathRngError : u16 {
    ERR_MATH_RNG_INVALID_LENGTH         = 7530,   # from_be_bytes input longer than LIMBS*8 bytes
    ERR_MATH_RNG_NON_CANONICAL          = 7531,   # value >= modulus where a reduced value is required
    ERR_MATH_RNG_NOT_INVERTIBLE         = 7532,   # gcd(a, m) != 1 in inv_mod_divstep / PrimeField::inv
    ERR_MATH_RNG_EVEN_MODULUS           = 7533,   # Montgomery requires odd modulus (n0_inv undefined)
    ERR_MATH_RNG_BAD_NTT_PARAMS         = 7534,   # degree not power of two, or q != 1 (mod 2N), or root order wrong
    ERR_MATH_RNG_ENTROPY_UNAVAILABLE    = 7535,   # getrandom / BCryptGenRandom / RDSEED all failed (or pool not yet seeded for the sync forms)
    ERR_MATH_RNG_HEALTH_TEST_FAILED     = 7536,   # SP 800-90B RCT/APT tripped; generator halted
    ERR_MATH_RNG_RESEED_REQUIRED        = 7537,   # DRBG generate() past reseed_interval (2^48 calls CTR_DRBG, 2^48 HMAC_DRBG)
    ERR_MATH_RNG_REQUEST_TOO_LARGE      = 7538,   # single generate() > 2^19 bits per SP 800-90A (65536 bytes)
    ERR_MATH_RNG_BOUND_ZERO             = 7539,   # randbelow(0) / uniform_range with low >= high
    ERR_MATH_RNG_DIVIDE_BY_ZERO         = 7540,   # div_rem_vartime with zero divisor
    ERR_MATH_RNG_EMPTY_SEQUENCE         = 7541,   # Secrets::choice / sample on empty population
    ERR_MATH_RNG_SAMPLE_TOO_LARGE       = 7542,   # Secrets::sample k > population
    ERR_MATH_RNG_NARROW_OVERFLOW        = 7543,   # CtBigUint::narrow with non-zero high limbs
    ERR_MATH_RNG_PRIME_SEARCH_EXHAUSTED = 7544,   # generate_* exceeded the search budget
    ERR_MATH_RNG_FAULT_DETECTED         = 7545,   # CRT fault check failed (result discarded)
    ERR_MATH_RNG_FORK_DETECTED          = 7546,   # generator cloned across fork / snapshot restore without reseed
    ERR_MATH_RNG_KAT_FAILED             = 7547,   # DRBG known-answer self-test mismatch
    ERR_MATH_RNG_UNSUPPORTED_FIELD      = 7548,   # named-field operation not available (e.g. sqrt_ct for p = 1 mod 16 without 2-adicity table)
    ERR_MATH_RNG_ENTROPY_CREDIT_LOW     = 7549    # EntropyConditioner output requested above accumulated min-entropy
}

$struct: MathRngFault { MathRngError kind; string where_fn; Option[u64] detail; }
```

---

# 7. OWNERSHIP, THREAD-SAFETY, EDGE CASES & PLATFORM NOTES

## 7.1 Ownership, Thread-Safety & Complexity Matrix

| Type | Ownership / Memory | Thread-Safety | Complexity | Exec class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `CtBigUint<LIMBS>` | Stack value (`LIMBS*8` bytes), `Copy`; zeroed by `$secure_zero` when wrapped in `Zeroizing` | Immutable value type, `Send + Sync` | `adc`/`sbb`/`ct_eq` O(L); `mul_wide` O(L²); `montgomery_mul` O(L²) | COMPUTE | Never heap-allocates; safe to hold in `$tier1_secure_sram` |
| `ModCtx` / `BarrettCtx` | Stack + 3 limb-arrays | `Send + Sync` | O(L) precompute (public modulus: O(L²)) | COMPUTE | Share one context across threads via `Shared<ModCtx>` |
| `PrimeField<MOD>` | Stack, Montgomery form | `Send + Sync` | `add`/`sub` O(L); `mul` O(L²); `inv` O(L² · bits) via divstep | COMPUTE | `sqrt_tonelli_shanks` is **variable-time** (public inputs only) |
| `NttPlan` | Heap twiddle tables (`N` u64), shared via `Shared<NttPlan>` | `forward_ntt` takes `&self`: concurrent use of one plan is safe; polynomial buffer is exclusive `&mut` | O(N log N) | COMPUTE (+ ASYNC batch) | Plan construction O(N) |
| `PrimeGen` | Stateless static methods | Safe; RNG argument is `&mut` exclusive | `generate_safe_prime(2048)` ≈ seconds; parallelizes across `$routine` workers | ASYNC (generate), COMPUTE (tests) | Not constant time (public output) |
| `OsCsprng` | Zero-sized handle; kernel holds state | `Send + Sync`; each call is atomic w.r.t. the kernel pool | O(n) bytes | COMPUTE; ASYNC early boot | Falls back RDSEED → `getrandom(2)` → `/dev/urandom` |
| `CtrDrbgAes256` / `HmacDrbgSha512` / `HashDrbgSha512` | Owns key `K` and value `V` in locked memory; zeroized on `$drop` (SYNC-GATE) | `&mut self`: one owner; wrap in `Mutex` to share, or use per-`$routine` clones seeded via `reseed` | O(n) | COMPUTE; instantiate/reseed ASYNC | Fork/clone safety: a cloned DRBG **must** reseed before use (`ERR_MATH_RNG_FORK_DETECTED` / `ERR_MATH_RNG_RESEED_REQUIRED`) |
| `ChaCha20Rng` | Owns 32-byte seed + 64-byte block counter state | `&mut self` | O(n); ≈ 1.2 cpb AVX2 | COMPUTE | Deterministic: **not** for secrets unless seeded from `OsCsprng` |
| `EntropyHealthMonitor` | 2 counters + 1024-sample window | `&mut self` | O(1) per sample | COMPUTE | halts generator on failure |

## 7.2 Edge Cases & Normative Behaviors

| Case | Required behavior |
| :--- | :--- |
| `from_be_bytes` with leading zero bytes | Accepted; value left-padded; length `<= LIMBS*8` required, else `ERR_MATH_RNG_INVALID_LENGTH` |
| `montgomery_mul` with even `modulus` | Compile-time `const` check when modulus is literal; otherwise `Err(ERR_MATH_RNG_EVEN_MODULUS)` from `ModCtx::new` |
| `inv_mod_divstep(0, m)` | `None` (never panics); runs full fixed iteration count `ceil((49*bits+57)/17)` regardless |
| `pow_mod_ladder` with `exp == 0` | Returns `1 mod m`; loop still executes `bits(exp_width)` iterations |
| `uniform_range_u64(lo, hi)` where `hi <= lo` | `Err(ERR_MATH_RNG_BOUND_ZERO)` on the `Result` variants; the `u64`-returning form `$panic`s with that error |
| `Secrets::randbelow(1)` | Returns `0` without consuming entropy |
| NTT length 1 | Identity transform |
| `shuffle` of 0 or 1 items | No-op, consumes no entropy |
| DRBG output after `$drop` | Impossible (move semantics); state buffers overwritten with `0x00` then `0xFF` then `0x00` |
| `generate` with `out.len() > 65536` | `ERR_MATH_RNG_REQUEST_TOO_LARGE`; callers loop in 65536-byte chunks (the `fill_bytes` convenience form does this) |
| `batch_invert` list containing zero | returns `None`; list unmodified (no partial inversion) |
| `ChaCha20Rng::set_word_pos` beyond 2^70 words | wraps modulo the 128-bit position space; stream id and position together never repeat for one key |
| Snapshot/VM clone | `ReseedingCsprng` and DRBGs compare the platform generation counter at every call and reseed on change |

## 7.3 Platform notes

x86-64 uses `MULX`/`ADCX`/`ADOX` for `mul_wide`; AArch64 uses `UMULH`/`ADCS`; RISC-V without `Zbkb` falls back to portable 32×32 limb schedule (same results, slower). `GaloisBinaryField::gf128_mul_clmul` uses `PCLMULQDQ`/`PMULL`, with a bit-sliced constant-time fallback when neither exists. NTT over `q < 2^16` uses AVX2 (16 lanes) / AVX-512 (32 lanes) / NEON (8 lanes) / SVE2; GPU offload of NTT is only for *public* data (ZK provers) and never for secret polynomials.

---

# 8. CROSS-LANGUAGE MAPPING & MIGRATION

| Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `OsCsprng::fill_bytes` | `getrandom(2)`, `BCryptGenRandom` | `std::random_device` (entropy only) | `os.urandom`, `secrets.token_bytes` | `getrandom::fill`, `OsRng` | `SecureRandom.nextBytes` |
| `CryptoRngCore` | — | `UniformRandomBitGenerator` concept | `random.SystemRandom` | `RngCore + CryptoRng` | `java.util.Random` (non-crypto) / `SecureRandom` |
| `ReseedingCsprng` | — | — | — | `rand::rngs::ReseedingRng` | `SecureRandom.reseed` |
| `CtBigUint::ct_eq`, `constant_time_eq` | `CRYPTO_memcmp` | — | `hmac.compare_digest` | `subtle::ConstantTimeEq` | `MessageDigest.isEqual` |
| `CtBigUint` | GMP `mpz` / OpenSSL `BN` (variable-time; `BN_FLG_CONSTTIME`) | Boost.Multiprecision | `int` (variable-time) | `crypto-bigint::Uint` | `BigInteger` (variable-time) |
| `ModCtx` | OpenSSL `BN_MONT_CTX` | Botan `Montgomery_Params` | `pow(a,e,m)` (variable-time) | `crypto-bigint::modular` | `BigInteger.modPow` |
| `PrimeGen::generate_prime` | `BN_generate_prime_ex` | `Botan::random_prime` | `cryptography` (via OpenSSL) | `num-primes`, `glass_pumpkin` | `BigInteger.probablePrime` |
| `NttPlan` | PQClean `ntt()` | — | `numpy.fft` (float) | `ark-poly`/`concrete-ntt` | — |
| `CtrDrbgAes256` | OpenSSL `RAND_DRBG`/`EVP_RAND` | Botan `HMAC_DRBG` | — | `rand_chacha` (not SP 800-90A) | `DRBG` (`SecureRandom.getInstance("DRBG")`) |
| `EntropyHealthMonitor` | `jitterentropy` health tests | — | — | — | — |
| `Secrets` | — | — | `secrets` | `rand::distributions` (not crypto-gated) | `SecureRandom` |

> **NOTE**: `uniform_range_u64` uses Lemire's nearly-divisionless rejection; unlike `rand() % n` (C), `std::uniform_int_distribution` implementations that fold, or `random.randrange` fast paths, it has **zero modulo bias**. Never use `next_u64() % n` for secrets.

Not provided: GMP/`BigInteger` *variable-time* arbitrary-precision (see `$std::bigint` in the math library); OpenSSL `RAND_DRBG` public low-level API (replaced by `EVP_RAND`-style providers); Python `random`/Mersenne Twister, C `rand()`, Java `Random`, Rust `SmallRng`/Xoshiro (non-cryptographic; `$std::random`).

---

# 9. KNOWN-ANSWER, PROPERTY & BENCHMARK GUIDANCE

```vetra
$test: "crypto_math_montgomery_and_ntt_smoke" {
    $var: NttPlan plan <- NttPlan::new(4u, 3329u64, 17u64)?;
    $var: $list<u64> coeffs <- [1, 2, 3, 4];
    $var: $list<u64> orig <- [1, 2, 3, 4];
    plan.forward_ntt(&mut coeffs);
    plan.inverse_ntt(&mut coeffs);
    assert_eq(coeffs, orig);
}

$test: "crypto_math_ct_ops_and_ctx_properties" {
    $var: CtBigUint[4] a <- CtBigUint[4]::zero();
    assert(a.ct_is_zero());
    $var: ModCtx ctx <- ModCtx::new(CtBigUintText::from_hex("fffffffffffffffffffffffffffffffffffffffffffffffffffffffefffffc2f")?.widen())?;
    $var: CtBigUint[8] two <- CtBigUint[8]::from_u64(2u64);
    $var: CtBigUint[8] inv <- two.inv_mod_divstep(&ctx.modulus).unwrap();
    $var: CtBigUint[8] one_m <- ctx.mul(&ctx.to_mont(&two), &ctx.to_mont(&inv));
    assert_eq(ctx.from_mont(&one_m), CtBigUint[8]::from_u64(1u64));      # 2 * 2^-1 == 1 (mod p)
}

$test: "batch_invert_matches_single" {
    $var: $list[FpP256] xs <- [FpP256::from_u64(3u64), FpP256::from_u64(5u64), FpP256::from_u64(7u64)];
    $var: $list[FpP256] ys <- xs.clone();
    batch_invert(&mut ys).unwrap();
    $for: i in 0u32..3u32 { assert(ys[i].ct_eq(&xs[i].inv().unwrap())); }
}

$test: "kyber_dilithium_roots" {
    assert(FpKyber::ROOT_OF_UNITY.pow_u64(256u64) == FpKyber::one());   # zeta = 17 has order 256 mod 3329
    assert(FpDilithium::ROOT_OF_UNITY.pow_u64(512u64) == FpDilithium::one());   # zeta = 1753 has order 512
}

$test: "rng_lemire_has_no_bias_for_small_bounds" {
    $var: OsCsprng rng <- OsCsprng::default();
    $var: $arr[u32, 6] hist <- [0, 0, 0, 0, 0, 0];
    $for: i in 0u32..600_000u32 { hist[rng.uniform_range_u64(0u64, 6u64) as u32] += 1u32; }
    $for: c in hist { assert(c > 98_000u32 && c < 102_000u32); }          # chi-square window, p > 1e-6
}

$test: "ctr_drbg_kat_nist_cavp_no_pr" {
    # NIST CAVP CTR_DRBG vectors (AES-256, df, no prediction resistance) are loaded as ordinary $test loops (GAP-SD-03)
    $for: v in KatFile::load("kat/ctr_drbg_aes256_df.rsp")? {
        $var: CtrDrbgAes256 d <- CtrDrbgAes256::from_entropy_kat(&v.entropy, &v.nonce, &v.personalization)?;
        $var: $buf[u8] out <- $buf[u8]::zeroed(v.expected.len());
        d.generate(&mut out, &v.add1)?; d.generate(&mut out, &v.add2)?;
        assert_eq(out, v.expected);
    }
}

$test: "health_monitor_cutoffs" {
    assert(EntropyHealthMonitor::new_for_entropy(1.0, 20u32).rct_cutoff() == 21u32);
    assert(EntropyHealthMonitor::new_for_entropy(0.5, 20u32).rct_cutoff() == 41u32);
}

$bench: "montgomery_mul_256_bit"(iterations: 5_000_000, warmup: 50_000) {
    $measure: [ "ipc", "cycles", "branch_misses" ];     # branch_misses MUST be 0 for $const_time kernels
    black_box(ctx_p256.mul(&bench_a, &bench_b));
}

$bench: "ntt_kyber_256"(iterations: 1_000_000, warmup: 10_000) {
    black_box(plan_kyber.forward_ntt(&mut poly_buf));
}
```

- **Timing-leak verification**: run `$bench` under the `dudect`-style harness in [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) with two input classes (fixed vs random); a Welch t-statistic `|t| > 4.5` fails the build for any `[$const_time]` function.
- See also: [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md), [`std-crypto-symmetric-library.md`](std-crypto-symmetric-library.md), [`std-crypto-library.md`](std-crypto-library.md).
