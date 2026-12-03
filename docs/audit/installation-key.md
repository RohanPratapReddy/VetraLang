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

`vetra_key init`, `status`, `renew`, `strip`, `public`, `protect`, `unprotect`, `sign FILE`, `verify FILE --public=KEYFILE [--signature=SIGFILE]`. Exit status: 0 done, 1 absent, 2 made elsewhere or wrong usage, 3 damaged, 4 file, 6 no entropy, 7 another signer, 8 refused, 9 password needed, 10 wrong password.

## 2.1 Password on the private key

`protect` stores the seed encrypted: Argon2id (19 MiB, 2 passes, 1 lane, the floor of the library's policy) and XChaCha20-Poly1305, bound to the key identifier, the environment digest and the salt. The parameters are fixed in the program. Before every derivation the library's Argon2id is run on the vector of RFC 9106 section 5.3; a different result means nothing is derived.

`sign` asks for the password at the controlling terminal without echo. Unattended use: `--password-file=FILE`, a regular file on which group and others have no permission; its first line is the password (8 to 256 bytes). A password is never read from the command line or the environment. `status`, `public` and `verify` need none. A protected key that is replaced (copy, `renew`) gets a protected successor: without a new password nothing is removed or made. `strip` removes the key and its protection. A forgotten password cannot be recovered: `renew` then needs a new password and makes a new key.

One derivation takes about 5 seconds here in the release profile.

`verify` trusts the public key file it is given: obtain it from its owner and compare the printed identifier with theirs.

## 3. Distribution: when a key is replaced

The private file carries a digest of: `/etc/machine-id`, the (virtual) hardware maker and model, the file number and creation time of the key folder, the marks of section 3.1, and, where `/.dockerenv` or `/run/.containerenv` exists, the host name. `init` and `sign` find a difference, delete the private key and make a new one before anything is signed; the old public key is kept.

| Case | Result |
| :--- | :--- |
| copied or unpacked folder, on the same or another system | replaced (new folder identity) |
| Docker or Podman container with another host name | replaced |
| virtual disk moved between hypervisors of another maker or model (VMware, QEMU, others) | replaced |
| clone of a virtual machine whose tool gives it a new virtual network card address, or a cloud launch with a new instance identifier | replaced |
| **exact clone or snapshot of a whole disk or machine that keeps every mark** | **cannot be detected from inside**: run `strip` before handing it on, or `renew` after |
| containers that leave neither marker file and share an image | **may not be detected**: run `strip` before building the image |
| WSL export and import | expected to be replaced through the folder identity; not tried |
| the same machine after its identity, hardware model, container host name, virtual network cards or cloud instance identifier changes | replaced although nothing was distributed |

Deleting a replaced private key cannot be undone. Signatures made earlier still verify with the earlier public key. Between copying and first use the copy still holds the old private file: use `strip` before handing anything on.

Owner decision (2026-12-03): replacement stays automatic, including on those host changes, because a distributed copy must never keep the same key.

### 3.1 Marks of a cloned machine

Added to the digest where present, readable by any user: `/var/lib/cloud/data/instance-id`, and the hardware addresses (sorted, at most 16) of network cards that have a device behind them, a permanent address, and are virtual (a virtio device, or an address in a QEMU, Xen, Hyper-V, VirtualBox or VMware range). Physical cards are not used, so a dock or adapter does not replace a key. Under the Windows subsystem the cards are skipped, because their addresses change at every start. The virtual machine generation identifier that some hypervisors offer is not readable by a program on Linux. Keys made before these marks existed are seen as made elsewhere on machines that have them.

### 3.2 Test steps that need other machines (not tried)

Install a release, then `K=/opt/vetra/bin/vetra_key`.

| Case | Steps | Expected |
| :--- | :--- | :--- |
| virtual machine, full clone with new network address (VMware "I copied it", `virt-clone`) | `$K init`; `$K public > before`; shut down; clone; in the clone `$K status`; `$K init`; `$K public` | status exits 2; a new identifier. The original still exits 0 |
| virtual machine, move without a copy ("I moved it") | `$K init`; move; `$K status` | 0 while hypervisor maker, model and card address stay; otherwise 2 |
| snapshot restored in place | `$K init`; snapshot; restore; `$K status` | 0 (same machine) |
| exact clone keeping the card address | clone with the address kept; `$K status` in the clone | 0: the stated limit; `$K renew` there |
| between hypervisors (VMware to QEMU) | export, import, `$K status` | 2 |
| WSL restart | `$K init`; `wsl --shutdown`; start; `$K status` | 0 |
| WSL export and import | `wsl --export`; `wsl --import` under another name; `$K status` in the new one | 2 (new folder identity); if 0, report it |

## 4. Workflows

`release-key.yml` checks the tool with throwaway keys (both key files, signing, verifying, a comparison with OpenSSL where it has ML-DSA-87, copying, stripping, password protection, and containers made on the runner: restart, an image made from a container with a key, a key folder in a volume, an image made after `strip`) and uploads nothing; `release.yml` calls it. `release.yml` and `bootstrap.yml` build `bin/vetra_key` into their packages, write `VERSION`, and fail packaging if a private key file or a key folder is present. No key is in the repository, an artifact or a release. None of these workflows has run on GitHub.

## 5. Verification (this host)

Public key identical to OpenSSL 3.5 for the same seed; OpenSSL accepts `vetra_key` signatures and `vetra_key` accepts OpenSSL signatures; changed files and other signers are refused; a copied installation gets a new key while the original keeps its own; `strip` leaves no private key. Primes and seeds equal the known answers; making a key takes about half a second (release). `keys_test`, `recipe_test` and `clone_marks_test` pass; Argon2d, Argon2i and Argon2id give the RFC 9106 tags (release); passwords typed at a pseudo terminal work, and Ctrl-C, a mismatch, no terminal and a readable password file are refused. `hybrid_test` passes in both profiles; its Ed25519 half and signer identifier equal values computed with OpenSSL. Not run: any container, a virtual machine move, WSL, the workflows on GitHub.

## 6. Hybrid signatures (suite 2)

Format: [`../platform/seal/2-cryptographic-design.md`](../platform/seal/2-cryptographic-design.md) Section 3.1 and the record layout in `3-container-format.md`. Built: `seal/hybrid.vtra` (Ed25519 seed from the installation seed, signer identifier, record signing and strict verification of both signatures, publisher and countersignature). Not built: suite 2 in the container writer, parser, trust store and commands of `vetrac/encrypt` (its units are built in the seed dialect and cannot use the library's ML-DSA), certificates for hybrid signers. The suite 1 code is unchanged.

## 7. Open

1. `vetra` (`vcmd`) does not forward the key words to `vetra_key`. The attempt to add it was refused by the session's permission check and was not retried; it needs the owner's approval.
2. Password protection traps in **development builds**: `argon2_gb` (`stdlib/crypto/primitives/hash/argon_kdf.vtra`) adds and multiplies with checked arithmetic and needs wrapping operations (system libraries). `lock_test` passes in release only. The workflows build release.
3. Argon2 is slow here, so the parameters are at the policy floor; raise them when the library is faster.
4. Sealing does not use the installation key yet (section 6); no operating system key store is used.
5. A zone file that lists no transition up to now gives the offset of its last listed one; the rule text at its end is not read. This only affects the record.
