# crypto_core: status of every section of std-crypto-library.md

Status words as in `std/core/src/hash/GAPS.md`: `done`, `subset`, `blocked-by-rung` (language feature missing), `blocked-by-gate` (compiler gate A1 or the system call form missing), `not built`, `informative`.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-crypto-library#1 | package manifest, `$pkg`, `$default` registration | blocked-by-rung | `$pkg` and `$env:$path::$default` are tooling forms (rung 4a); the module is imported by path |
| std-crypto-library#1.3 | API design rules | subset | typed secrets (`Secret`), no `==` on secrets (convention plus review; the lint `$lint_secret_eq` does not exist), fail closed (`aead_open`), one-shot only |
| std-crypto-library#2.1 | hardware capability probing | blocked-by-gate | needs `cpuid` and `getauxval` (A1 intrinsics); `CryptoBackend::PORTABLE` is the only backend, so `selected_backend` is not provided |
| std-crypto-library#2.2 | zero-on-drop containers | subset | `secure_zero_*`, `Secret` (at most 128 bytes), explicit `secret_zeroize`. Not built: drop hook and `Zeroizing[T]` generics (rungs 3a, 4), `mlock` (A1), `SecretBox` exposure lint |
| std-crypto-library#2.3 | constant-time primitives | done | every `ct_*` function of the section, `Choice` as a 0/1 `uint64`, `CtOption` not built (generics), `ConditionallySelectable` and the other traits as free functions on words and limb vectors |
| std-crypto-library#2.4 | locked secure memory | blocked-by-gate | `mmap` with guard pages, `mlock`, `madvise`, `memfd_secret` need A1; `$mmap` alone gives no guard page control |
| std-crypto-library#2.5 | random shortcuts, padding, codecs | subset | `RandomSource` interface, `crypto_random_*`, ISO 7816-4 padding, constant-time hex and base64 done. `secure_random_bytes` (operating system source) is `rng_source_os` in math_rng (reads the random device through `$sys_open`/`$sys_read`; `getrandom` waits for the raw system call form, request in `tests/tools/compiler_requests.table`); `random_bytes_deterministic` is `rng_chacha_fill` in math_rng; `_async` forms blocked by the async gate |
| std-crypto-library#2.6 | context handles | blocked-by-rung | classes; `Aes256GcmContext` and `ChaCha20Poly1305Context` belong to `symmetric`; `Sha256Hasher` is `hash_sha256_*` in `std/core/src/hash` |
| std-crypto-library#2.7 | provider registry | not built | only the portable backend exists; `CryptoProvider` waits for classes and a second provider |
| std-crypto-library#2.8 | umbrella helpers | subset | `hash_suite_digest`, `aead_seal`, `aead_open` and the signature and key agreement wrappers are the interface; the helpers themselves are built by the modules that define them (`hash_kdf`, `symmetric`, `dh_ecc`) |
| std-crypto-library#3 | cipher session lifecycle (`$stmac`), `$export` | blocked-by-rung | state machines are rung 7 |
| std-crypto-library#4 | error enums | done | the three bands and the legacy codes as `$const` int64; `$enum` with band annotations are not used (the annotation grammar is rung 3b) |
| std-crypto-library#5 | end to end examples | blocked-by-rung | use post quantum, pairing, range proof and HSM modules not in this module |
| std-crypto-library#6 | FIPS self tests, HSM, TPM, key stores, TEE | not built | hardware and device bound |
| std-crypto-library#7.1 | error catalog | done | numeric values checked in `known_answers` |
| std-crypto-library#7.2 | ownership and thread safety | informative | |
| std-crypto-library#7.3 | edge cases | subset | `constant_time_compare` length rule and empty inputs, `ct_increment_le` wrap, `random_u32_uniform` bounds 0 and 1, failing entropy never returns weak bytes: all tested. `fips_only`, `mlock` fallbacks and fork behaviour need the platform gate |
| std-crypto-library#7.4 to 7.6 | cross language map, platform notes, migration | informative | |

## Constant-time review notes and the limits of the language

* Every function in `ct.vtra` is straight line code over words (loops run over public lengths). The bootstrap compiler turns `+ - * & | ^ ~ >&s` into the plain instructions of the same name, with no branch; there is no conditional-move generation, no secret dependent jump and no table lookup in these functions. `constant_time_compare` ends in `acc == 0`, which compiles to a flag test of a value that is by then public by design.
* Language level 4 checks the `$const_time` functions of `ct` (secret parameters carry `$secret`; no branch, index, address, division, variable shift or call of an unchecked function may depend on them) and lowers the selects and masks to the branch free intrinsics `ct_select`, `ct_mask_eq`, `ct_mask_lt`, `ct_mask_nonzero`. What stays unproved: timing of the machine (multiplier latency, caches, speculation), memory behind pointers (a secret stored through a pointer loses its mark), stack spills of secrets, and the byte routines `ct_conditional_*`, `ct_xor_bytes`, `ct_add_le`, `ct_sub_le`, `ct_table_select_u64`, `ct_compare` which are still by construction and review (`spec/level_four_semantics.md` section 9). Rigorous end to end tests (taint mutation cases on the library, timing statistics, objdump of every compiled helper) come with the later test pass.
* `secure_zero_*` call the `secure_zero` intrinsic (`rep stosb`, a node that no pass may remove or reorder, `spec/level_four_semantics.md` section 8). The `Zeroizing[T]` drop hook and `$zero_on_free` need destructors and are not built: owners wipe on every exit path.
* Division by a public constant (`%` in `pad_iso7816`, `crypto_random_u32_uniform` rejection threshold) uses the hardware divide, whose latency can depend on the dividend; the dividend of `pad_iso7816` is the message length (usually public), and the threshold depends only on the public bound.
* `ct_hex_decode` and `ct_base64_decode` report an invalid byte after the whole input was processed; the length of the input and the position of padding are public.
* Stack temporaries are not locked or wiped by the compiler; secret temporaries are wiped by the code that creates them (see each module).
