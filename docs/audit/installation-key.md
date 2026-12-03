# Installation keys: `vetra_key`

State on 2026-12-03. Code: [`vetra/vdk/tools/vetrac/seal`](../../vetra/vdk/tools/vetrac/seal/). Owner choice (2026-12-03): the key of a download is made when it is installed, on the user's machine.

## 1. How a key is made

| Step | What |
| :--- | :--- |
| record | public text: `download_idx` (128 bits, random or `--download-index`), date `MM:DD:YYYY`, time, `ms:us:ns`, zone, offset, summer time, weekday, day of year, epoch nanoseconds, version, SHA-512 of each installed program, system, release, machine |
| digest | SHA-512 of the record followed by 64 random bytes of the system |
| primes | the prime nearest the low 256 bits and the prime nearest the high 256 bits of the digest (a tie takes the smaller) |
| seed | first 32 bytes of SHA-512 over a label, the digest, both primes and the random bytes |
| keys | ML-DSA-87 (FIPS 204) from the seed. ML-KEM cannot sign and is not used |

The secrecy of the key rests on the 64 random bytes alone: the record can be known to others, and the primes add nothing to it. The digest, primes, random bytes and seed are wiped; only the record is written out.

## 2. Files and commands

Default folder: `<root>/vetra/vdk/tools/vetrac/seal/key` (`--root`, default `/opt/vetra`; `--keys` for another folder, such as a user's own `$HOME/.vetra/key`).

| File | Mode | Content |
| :--- | :--- | :--- |
| `install_key.public` | 0644 | armoured text: algorithm, identifier (first 32 bytes of SHA-512 of the key), public key. Share this |
| `install_key.private` | 0600 | armoured text: identifier, environment digest, 32 byte seed. Never share |
| `record.txt` | 0644 | the public record |
| `retired_<id>.public` | 0644 | public keys replaced earlier |
| `FILE.vetra_signature` | 0644 | identifier, SHA-512 of the file, ML-DSA-87 signature over a label and that digest, context `vetra-seal/v1/file` |

`vetra_key init`, `status`, `renew`, `strip`, `public`, `sign FILE`, `verify FILE --public=KEYFILE [--signature=SIGFILE]`. Exit status: 0 done, 1 absent, 2 made elsewhere or wrong usage, 3 damaged, 4 file, 6 no entropy, 7 another signer, 8 refused.

`verify` trusts the public key file it is given: obtain it from its owner and compare the printed identifier with theirs.

## 3. Distribution: when a key is replaced

The private file carries a digest of: `/etc/machine-id`, the (virtual) hardware maker and model, the file number and creation time of the key folder, and, where `/.dockerenv` or `/run/.containerenv` exists, the host name. `init` and `sign` find a difference, delete the private key and make a new one before anything is signed; the old public key is kept.

| Case | Result |
| :--- | :--- |
| copied or unpacked folder, on the same or another system | replaced (new folder identity) |
| Docker or Podman container with another host name | replaced |
| virtual disk moved between hypervisors of another maker or model (VMware, QEMU, others) | replaced |
| **exact clone or snapshot of a whole disk or virtual machine on the same kind of hardware** | **not detected**: run `strip` before handing it on, or `renew` after |
| containers that leave neither marker file and share an image | **may not be detected**: run `strip` before building the image |
| WSL export and import | expected to be replaced through the folder identity; not tried |
| the same machine after its identity, hardware model or container host name changes | replaced although nothing was distributed |

Deleting a replaced private key cannot be undone. Signatures made earlier still verify with the earlier public key. Between copying and first use the copy still holds the old private file: use `strip` before handing anything on.

Owner decision (2026-12-03): replacement stays automatic, including on those host changes, because a distributed copy must never keep the same key.

## 4. Workflows

`release-key.yml` checks the tool with throwaway keys (both key files, signing, verifying, a comparison with OpenSSL where it has ML-DSA-87, copying, stripping) and uploads nothing; `release.yml` calls it. `release.yml` and `bootstrap.yml` build `bin/vetra_key` into their packages, write `VERSION`, and fail packaging if a private key file or a key folder is present. No key is in the repository, an artifact or a release. None of these workflows has run on GitHub.

## 5. Verification (this host)

Public key identical to OpenSSL 3.5 for the same seed; OpenSSL accepts `vetra_key` signatures and `vetra_key` accepts OpenSSL signatures; changed files and other signers are refused; a copied installation gets a new key while the original keeps its own; `strip` leaves no private key. Release build only. Not tried: a container, a virtual machine move, WSL, a key in a folder without write access.

## 6. Open

1. **Development builds trap** inside `pq_mldsa_verify` (`stdlib/crypto/advanced_schemes/lattice_sign`), so `sign` and `verify` fail there; key creation works. The workflows build the release profile. `tests/vdk/tools/seal_key/keys_test.vtra` fails in the development profile until the library is fixed.
2. The private file is not protected by a password (password hashing is not usable yet) and no key store is used.
3. The existing sealing commands use Ed25519 and do not use this key.
4. `vetra` (`vcmd`) does not forward `vetra_key`.
5. Making a key takes about 35 seconds here, nearly all in the two prime searches.
6. A zone file that lists no transition up to now gives the offset of its last listed one; the rule text at its end is not read. This only affects the record.
