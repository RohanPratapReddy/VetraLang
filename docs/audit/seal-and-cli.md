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
  `vetrac/seed/v001.vtra`, which imports it, was not compiled.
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

1. Decide how sealing reaches the library cryptography: move the seal units to the full language (needs a review of that cryptography,
   including VF-10, and a new build of the front end), or keep suite 1 in the seed dialect. Suite 2, password protection and the
   installation key are reachable only from the full language.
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
