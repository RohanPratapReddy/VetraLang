# tests/stdlib/crypto/advanced_schemes: sources of the expected values

No official vector file can be downloaded at test time, and the host has an independent implementation of the standards, so the expected values come from it and are checked in as generated test units:

* `gen_lattice_kem.sh` (openssl 3.5 ML-KEM provider): key generation from the seed (`hexseed`), encapsulation with the injected message (`hexikme`), digests of key, expanded private key and ciphertext, the shared secret, the implicit rejection secrets of two tampered ciphertexts. Unit `kem_vectors.vtra`.
* `gen_lattice_sign.sh` (openssl ML-DSA provider): keys from seed, deterministic signature, signature with injected entropy (`test-entropy`), signature with context. Unit `sign_vectors.vtra`.
* `gen_hash_sign.sh` (openssl SLH-DSA provider, all twelve sets): keys for every set and family (`keys_only` -> `hash_keys.vtra`), signatures of the fast sets (`sign_fast` -> `hash_sign.vtra`; hedged and context signatures for n = 16 only); mode `sign_slow` writes the small-signature SHAKE sets for a run by hand (minutes).
* `group_proofs.vtra`: ristretto255 generator multiples 1 to 7 and the rejected encodings from RFC 9496 appendix A (fetched once from the RFC text); scalar rows computed with `bc`.
* `frost.vtra`: the aggregate signature of the first case was verified with `openssl pkeyutl -verify` (raw Ed25519 public key in a SubjectPublicKeyInfo) and stored as a known answer.
* `hybrid_kem.vtra`, `psi.vtra`: composed from tested parts; checked against the component calls and properties (commutativity, intersection).

Regenerate with `sh gen_<name>.sh OUT.vtra [mode]` and re-run the suite; a generator rewrites the unit, the `.expect` file is the printed result and must show only `ok` lines.
