# Sealing and command line: state and resume list

Queue item "sealing and command line" of [build-queue.md](build-queue.md). Designs: `docs/platform/seal`, `docs/cli` (the debug and execute document is held).
**The item is not finished.** What exists verifies and inspects sealed containers; nothing can sign or decrypt from the command line.

## Layout

| Path (under `vetra/vdk/tools`) | Content |
| :--- | :--- |
| `vetrac/encrypt/vpi.vtra` | facade of the seal packages below |
| `vetrac/encrypt/foundation` | `SealError` codes, bounded reading, constant time comparison, secret wiping, CRC-32C |
| `vetrac/encrypt/container` | V1 to V3: header, trailer, canonical manifest, record and section tables |
| `vetrac/encrypt/envelope` | signature messages, strict Ed25519, section keys and segments, key commitment, recipient wraps |
| `vetrac/encrypt/policy` | keys pinned by the operator, signed revocation lists, publisher certificate chains, the trust file reader |
| `vetrac/encrypt/pipeline` | V4 to V8 and V10 (`seal_verify`), V11 to V13 (`seal_content_key`, `seal_open_section`) |
| `vetrac/encrypt/producer` | assembles and signs a container in memory |
| `vetrac/encrypt/command` | `vetra seal`, `vetra keys` |
| `vcmd/front`, `vcmd/build_front.sh` | the `vetra` front end and its build |

Build: `sh vetra/vdk/tools/vcmd/build_front.sh <compl binary> <output> <work directory>`.
Tests (kept in `tests/vdk/tools/seal`, not committed): `sh tests/vdk/tools/seal/run_seal_tests.sh <compl binary> <work directory>`.

The seal units are in the seed dialect and are concatenated after the compiler's parts, whose cryptography
(`vetrac/compl/bytecode/dcvbf.vtra`) they use. That file says it is **unaudited**.
The library cryptography now compiles (`_base/crypto` and the `curve`, `cipher` and `hash` packages of `stdlib/crypto/primitives` pass
`--lib --check`), and [`installation-key.md`](installation-key.md) uses it from the full language, including Argon2id, ML-DSA-87 and the
suite 2 signature records. Seed dialect units cannot call it, and it has not had a review that would let it replace the unit above.
The commands of the front end other than `seal` and `keys` are described in [`command-line.md`](command-line.md).

## Review of the library cryptography for sealing (2026-12-04)

Owner decision of 2026-12-04: move `vetrac/encrypt` to the full language after this review. Looked at: the units suite 1 needs, in
`vre/vlib/stdlib/crypto` and the SHA-2 units of `_base/crypto/hash`. This is a reading and an answer check, not an independent audit.

Answers: `tests/vdk/tools/seal/library_primitive_answers.vtra` (not committed) passes in both profiles: SHA-256 and SHA-512 of the standard
three byte message, HKDF-SHA256 (RFC 5869 case 1), HChaCha20 and XChaCha20-Poly1305 (published answers, damaged tag releases nothing),
X25519 (RFC 7748 vectors, the thousand round answer, all zero secret refused), Ed25519 (RFC 8032 tests 1 to 3, flipped signature and
`S + L` refused), small order and non canonical keys, two Ed25519 to X25519 conversions of the design. A scratch comparison with OpenSSL
3.5.5 over 24 derived inputs found no difference for Ed25519 public keys and signatures, X25519, SHA-256, SHA-512 and HKDF-SHA256.

| Unit | Secrets | Result |
| :--- | :--- | :--- |
| `curve/edwards.vtra` | signing: fixed 256 step ladder, masked select, no secret branch or index; verification is cofactorless and byte compares `R`, refuses `S >= L` and non canonical or undecodable keys, but **accepts small order points**: sealing must also refuse them (`ed25519_is_small_order` on key and `R`) | usable with that wrapper |
| `curve/montgomery.vtra` | fixed 255 step ladder, masked swap, public exponents | usable; the shared secret must go through the all zero check |
| `number/{field,bignum}.vtra` | carries by constant time compare, masked selects, no secret branch; the functions themselves are not `$const_time`, so the compiler does not check them | usable, checked by reading only |
| `cipher/chacha`, `cipher/poly_mac` | additions, rotations, masks; tag compared in constant time before any plaintext is written; output wiped on refusal | usable |
| `hash/{alg,hmac,kdf}`, SHA-2 digests | no secret branch or index | usable; wipe gaps below |
| `core/{ct,secret}` | `$const_time` selects and compare, `secure_zero` that is not removed | usable |
| `_base/crypto/os_entropy.vtra` | kernel random bytes, fails closed | usable |

Wipe gaps (library, not fatal, not fixed): the SHA-2 streaming state and message schedule are not cleared by `hash_sha256_finish` or
`hash_sha512_finish`, so `hash_sha512_digest` of an Ed25519 seed (signing, public key, seed to X25519) leaves it on the stack;
`hkdf_expand` does not clear its keyed HMAC state; the point and field temporaries of the ladders are partly left.
Not established: constant time behaviour of the generated machine code.
**Not used:** `_base/crypto/ciphers_signatures_rng.vtra` (VF-10 open there), `argon_kdf.vtra` in development builds (traps), anything for
certificates (the libraries have no certificate checker). ML-DSA (`advanced_schemes/lattice_sign`) was not part of this review.

## Full language port (2026-12-04)

Owner decision of 2026-12-04: `vetrac/encrypt` moves to the full language. The new packages lie beside the seed units, in
`vetrac/encrypt/typed`, and the facade `vetrac/encrypt/vpi.vtra` does not list them: `vetra` still runs the seed units. Suite 1 formats are
unchanged.

| Package under `vetrac/encrypt/typed` | Content |
| :--- | :--- |
| `foundation` | `SealError` codes and the reason slot, bounded little endian access, UTF-8 check |
| `container` | V1 to V3 over a byte slice; the parsed view holds range checked offsets |
| `envelope` | strict Ed25519 (the library verifier plus the small order refusal for key and signature point), signed messages, key id, sections, recipient wraps (an all zero shared secret is refused) |
| `policy` | pinned keys, revocation lists, certificates, narrowing, path validation for the signing scope, the attached chain |
| `pipeline` | V4 to V8 and V10 (`vseal_verify`, `vseal_verify_chained`), V11 to V13 |
| `producer` | plan and assembly of a container in memory, random values from the kernel |

Callers own every buffer: `work` for signed messages, `evidence` for supplied certificates and lists (its first 65536 bytes receive the
attached certificate).

Checked with a private copy of `compl_stable`, release and development builds, both tests uncommitted in `tests/vdk/tools/seal`:
- `typed_container_answers.vtra`: 58 of 58. The same questions and expected bytes as `seal_known_answers.vtra`, worked example and negative
  vectors included. About 2.5 minutes a run.
- `typed_chain_answers.vtra`: 47 of 47. Root and organization certificate vectors of document 20, and the chain, narrowing and whole
  verification cases of `seal_trust_answers.vtra` that need no trust file. The officer vector and its recovery constraint case are not
  repeated (a constraint of another kind stands for it).
- `library_primitive_answers.vtra`: the answers behind the review above.

Differences from the seed units, all on the refusing side: a certificate time with the top bit set is refused; the `enc_key` constraint
must be 32 bytes; certificate and revocation list signatures are verified strictly; a revocation list that cannot be used refuses the
chain. The refusal reason of a chain names the failing rule instead of one general sentence.

Not ported yet: the trust file (`policy/store_syntax`, `policy/store`; the typed packages read none), the `seal` and `keys` commands and a
program with a main. So the 103 and 79 check suites still run against the seed units only.

Seed suites run again on 2026-12-04 (`run_seal_tests.sh`, `vre`, `mvc` and `pbc` skipped): 58 of 58, 103 of 103, command line 78
of 79. The failing check expects `vetra keys init` to refuse; since commit 31af4e55e it is forwarded to `vetra_key`. **Do not run
`run_command_tests.sh` as it stands:** that check names no `--root`, so the run created a test installation key under the default root
(`/opt/vetra/vetra/vdk/tools/vetrac/seal/key/`, 2026-12-04 01:33 UTC; `/opt/vetra` did not exist before). It is left in place for the
owner to remove; nothing uses it as a trusted key on purpose and it is not in the repository. The check has to be changed (owner or
coordinator decision), and a key creating word without `--root` writing to the system root is a point for the command line work.

Front end build change, needed once a program exists (not made; `vcmd` belongs to the command line work): build
`vetrac/encrypt/typed/program.vtra` with `--profile=release` into `vetra_libexec` as `vetra_key` is built, but not as an optional helper,
and let the words `seal`, `keys` and sealed `inspect` start it instead of the seed units; then drop the `seal` facade lines and the seed
units.

## Verified (2026-12-03, private copy of `compl_stable` of 21:21, one process at a time)

- The front end unit (compiler parts plus the seal and front units) builds with `build_front.sh`. The test runner builds the whole
  installation; after the certificate change it was run with `VETRA_FRONT_SKIP="vre mvc"`.
- Library tests: 58 passed, 0 failed. They reproduce the design's worked example byte for byte (1104 bytes, file digest `c41310fa...110d`), the
  key ids, the Ed25519 to X25519 conversions, one Ed25519 signature, the key commitment and section key, negative vectors 1 to 10 of the test
  vectors document, truncation at every length, one flipped bit in every byte (all bits of header and trailer), strict signature refusals,
  revocation lists, sign only, multi segment and two recipient round trips.
- Command line tests: 79 passed, 0 failed.
- Certificate chain, trust file and published answer tests (`seal_trust_answers.vtra`, its own program): 103 passed, 0 failed. They cover
  name and product lists that widen, or fall outside, those of a higher authority, the
  HChaCha20, XChaCha20-Poly1305, HKDF and X25519 published answers, the three certificate files of document 20 (identifiers, signatures,
  flipped bytes), one and two level chains with revocation, expiry, scope and constraint refusals, and accepted and refused trust files.
- `vetrac/ec` compiles and `engine_controls_smoke_test` returns true (two shifts were written `<<`, which is not the shift operator).
  `vetrac/pbc/compile/seed/V1bs/container.vtra`, which imports it, was not compiled.
- Not covered by known answers: negative vector 11 of document 9, the revocation list and certificate negative vectors of document 20 as
  bytes (the same cases are tested with lists built in the tests).
- Not compiled: `vcmd/build_compl.sh`.
- One verification takes about 0.2 s with this compiler's Ed25519.
- Test vectors document, negative vector 1: byte 100 of the file or of the manifest falls on mirrored or tag bytes and fails the canonical form (V3)
  rather than the signature (V5); a flip inside a value reaches V5.

## Security limits

- The cryptography is unaudited; constant time behavior of it and of `seal_ct_equal` has not been checked on the generated machine code.
- Wiping covers the arena and the persistent area used after `seal_secret_enter`; registers, the stack and the compiler context block are not wiped.
  No `mlock`, no ptrace or core dump protection, no seal agent.
- Trust comes only from the command line: a pinned publisher key (`--anchor`), or an organization key (`--org-anchor`, `--may-certify`,
  `--chain`) for a container whose publisher record carries a certificate. Certificate revocation is strict unless `--seal-revocation=soft`,
  and a soft verification does not report revocation as checked.
- A trust file (`--seal-trust`, `VETRA_SEAL_TRUST`) only narrows that trust. Its integrity digest and the installation trust file are not
  checked (they need the installation key). A file that names a `revocation-feed` anchor is refused at use: feeds are not fetched or aged.
  Intermediate certificates must be given with `--chain`; they are not taken from the trust file.
- The certificate checker is the compiler's `vc_validate`. This unit refuses every constraint except `product_prefixes`, `name_permit` and
  `enc_key`, and requires the signer's name under every supplied `name_permit`. The checker compares a certificate's name only with its direct
  issuer's `name_permit` and does not compare a lower authority's `name_permit` or `product_prefixes` with those above it (VF-11).
  `seal verify` now refuses such a chain itself (`seal_chain_narrowing`): every supplied authority above a certificate, directly or through
  others, must cover its name, its permitted names and its product prefixes. The compiler's own certificate commands still lack this.
- No stored state: release counters are compared with `--min-counter` and a trust file's `max_release_counter` but never written; an older
  revocation list of the same issuer is not recognised.
- `--anchor`, `--org-anchor`, `--may-certify`, `--chain`, `--revoked-key`, `--vrl` and `--min-counter` are not flags of `docs/cli`.

## Not built

| Item | Behavior now |
| :--- | :--- |
| key stores (operating system, TPM, HSM, file vault with a passphrase held in the operating system store) | every `vetra keys` subcommand except `fingerprint` refuses (`ERR_SEAL_KEYSTORE_UNAVAILABLE`). The installation key tool keeps its own key files and is not one of the design's stores; sealing does not use it |
| suite 2 in the writer, parser, trust store and commands; certificates for hybrid signers | refused as an unsupported suite; only the records in `vetrac/seal/hybrid.vtra` exist |
| sealing, rewrap, build time sealing | refuse; `vetra compile` refuses when `--seal` or `VETRA_SEAL` asks for sealed output |
| rematerialization (document 7), cache, audit log | `materialize` refuses (`ERR_SEAL_REBUILD_FAILED`); `cache` and `audit` exit 2 |
| grants, export, debug policy | `export` and grant-required sections refuse (`ERR_SEAL_GRANT_REQUIRED`) |
| V9 requirements, V14 inner verification, V15 | not implemented; `verify` does not claim them |
| detached and external sections, PE/ELF/Mach-O section discovery (only the trailer is used), `.vmar` `SIG` | refused or absent |
| recovery wraps of DCVBF payloads | bounds checked only, never opened |
| notary time, required countersignature roles, policy floor and ceiling (`seal.yml`) | absent |
| certificates: documents 11 to 22 (`vetra vc`, issuance, dual control, audit log) | `vetra vc` and `vetra dcvbf` exit 2; the compiler has its own partial commands |
| trailer, TLV and list parsers against a second implementation; fuzzing beyond bit flips and truncation | not done |
| `docs/cli` makefile and build system (`vetra make`, `.vtramk`), workspace, package, test, bench, doc, translate commands, global flags, `--json` diagnostics | exit 2, nothing done |
| `vetra/vdk/tools/vetrac/ec` | compiles; only its smoke test was run, and no command calls it |
| `vetra/vdk/tools/vcmd/cli` | older second compiler and command line with a tracked binary; removed on the owner's instruction, 2026-12-03 (recover from commit e4c384642) |

Document points to settle: the section table `seg_count` of a cleartext section is not specified (this reader requires 0); the order of table entries
against manifest entries is not specified (any order accepted, sections must be stored in table order).

## Removed imitation units

| Unit | What it did | Now |
| :--- | :--- | :--- |
| `vetrac/encrypt/core.vtra` | FNV-1a as core hash, a multiplication as signature, any nonzero tag verified, trust and revocation set by the signer itself | removed; replaced by the packages above |
| `vcmd/seal.vtra` | sign, encrypt and bundle returned a payload hash as success; other subcommands, `keys`, `vc`, `vvm`, `vre` returned OK; unknown key reference schemes became files; fingerprint of the reference text | removed |
| `vcmd/core.vtra` | `new`, `pkg`, `check`, `fmt`, `lint`, `doc`, `test`, `bench`, `fuzz`, `translate`, `cache`, `bootstrap` reported success on fixed inputs | removed; the front end refuses those words |
| `vcmd/build.vtra` | marked every make rule rebuilt without running it; compile returned OK without compiling | removed; `vetra compile` runs the real compiler |
| `vcmd/exec.vtra` | run, load, checkpoint and profile reported success without running | removed; those words refuse |
| `vcmd/link.vtra` | pushed a constant into the pool and reported a verified link | removed |

None of the removed files compiled with the current compiler, and no file outside `vcmd` imported them.

## Resume order

1. Finish the full language port (section above): trust file, commands and program, then the 103 and 79 check questions against it, then
   the front end build change. After that suite 2: review `advanced_schemes/lattice_sign` (ML-DSA) first, then accept suite 2 records
   (document 3, `sig_alg` 2, no certificates) in the parser, writer and trust, using `vetrac/seal/hybrid.vtra`.
2. A key store the design accepts (an operating system store, or the file vault with its passphrase held there), then `vetra seal`,
   `rewrap`, `keys init`. The library's Argon2id still traps in development builds: `argon2_gb` in
   `stdlib/crypto/primitives/hash/argon_kdf.vtra` needs wrapping addition and multiplication (`lock_test` passes in release, exits 133 in
   development).
3. Stored release counters, list epochs, the installation trust file and its signed digest. The documents do not give the byte format of
   the signed digest, and the verifier is in the seed dialect, which cannot check an installation key signature.
4. V9 (needs one authoritative source of the runtime version and of the bytecode features the local lowering implements), V14 inner
   verification (negative vector 11 of document 9; needs a verifier for untrusted modules, see VF-12) and V15.
5. Rematerialization (document 7) and the cache.
6. The command words of `docs/cli` that need these (list in `command-line.md`).
