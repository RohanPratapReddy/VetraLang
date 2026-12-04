# Installation keys: `vetra_key`

State on 2026-12-03. Code: [`vetra/vdk/tools/vetrac/seal`](../../vetra/vdk/tools/vetrac/seal/). Owner choice (2026-12-03): the key of a download is made when it is installed, on the user's machine.

## 1. How a key is made

| Step | What |
| :--- | :--- |
| record | public text: `download_idx` (128 bits, random or `--download-index`), date `MM:DD:YYYY`, time, `ms:us:ns`, zone, offset, summer time, weekday, day of year, epoch nanoseconds, version, SHA-512 of each installed program (`bin/`, or `bin/vetra_libexec/` in a built command line), system, release, machine |
| digest | SHA-512 of the record followed by 64 random bytes of the system |
| primes | the prime nearest the low 256 bits and the prime nearest the high 256 bits of the digest (a tie takes the smaller) |
| seed | first 32 bytes of SHA-512 over a label, the digest, both primes and the random bytes |
| keys | ML-DSA-87 (FIPS 204) from the seed. ML-KEM cannot sign and is not used |

The secrecy of the key rests on the 64 random bytes alone: the record can be known to others, and the primes add nothing to it. The digest, primes, random bytes and seed are wiped; only the record is written out.

## 2. Files and commands

Default folder: `<root>/vetra/vdk/tools/vetrac/seal/key` (`--keys` for another folder, such as a user's own `$HOME/.vetra/key`).

The root is `--root=DIR`. Without it, `vetra_key` takes the installation it lies in: the folder above its own `bin` (or `bin/vetra_libexec`) folder, read from `/proc/self/exe`, provided it holds `vetra/vdk/tools/vetrac/seal`. No fixed folder is assumed (`/opt/vetra` was the default until 2026-12-04, `VF-34`). When the root cannot be determined, `init`, `renew`, `sign` and every use of the default key folder start nothing (exit 2); `status`, `public`, `strip`, `protect` and `unprotect` with `--keys`, and `verify`, need no root. An empty `--root=` or `--keys=` is refused. So the release commands `/opt/vetra/bin/vetra_key init` keep working unchanged, and a copy of the program outside an installation needs `--root`.

`strip` removes `install_key.private`, the draft a cut off write may have left, and `record.txt`, keeps the public key under its retired name, and prints the folder. It fails when the key folder is not there (1), when `install_key.private` is a link or not a regular file (11, nothing removed: the key behind a link would stay), and when a file cannot be looked at or removed (4). It speaks for that one folder only.

| File | Mode | Content |
| :--- | :--- | :--- |
| `install_key.public` | 0644 | armoured text: algorithm, identifier (first 32 bytes of SHA-512 of the key), public key. Share this |
| `install_key.private` | 0600 | armoured text: identifier, environment digest, 32 byte seed. Never share |
| `record.txt` | 0644 | the public record |
| `retired_<id>.public` | 0644 | public keys replaced earlier |
| `FILE.vetra_signature` | 0644 | identifier, SHA-512 of the file, ML-DSA-87 signature over a label and that digest, context `vetra-seal/v1/file` |

`vetra_key init`, `status`, `renew`, `strip`, `public`, `protect`, `unprotect`, `sign FILE`, `verify FILE --public=KEYFILE [--signature=SIGFILE]`. Exit status: 0 done, 1 absent, 2 made elsewhere or wrong usage, 3 damaged, 4 file, 6 no entropy, 7 another signer, 8 refused, 9 password needed, 10 wrong password, 11 private key file not private to its owner.

The private key file is used only when it is a regular file (not a link) owned by the effective user with no permission for group and others; owner and mode are read from the open file. Otherwise `sign`, `init`, `status` and `protect` refuse (11) and nothing is replaced: restore the mode, or `renew` or `strip`. A copy that is also in another environment is replaced as usual.

## 2.1 Password on the private key

`protect` stores the seed encrypted: Argon2id and XChaCha20-Poly1305, bound to the key identifier, the environment digest and the salt. The file names one of the parameter sets fixed in the program; any other value is refused.

| Set | Memory | Passes | Lanes | One derivation here | Use |
| :--- | --: | --: | --: | --: | :--- |
| strong | 46 MiB (47104 KiB) | 1 | 1 | about 3.0 s | every new protection |
| first | 19 MiB (19456 KiB) | 2 | 1 | about 2.5 s | keys protected earlier stay readable; `unprotect` then `protect` moves them |

Measured with a release build on this host under load: 46 MiB with 2 passes takes 5.6 s, 64 MiB with 2 passes 8.1 s, 64 MiB with 3 passes and 4 lanes (run one after another) 11.7 s; those were judged too slow for every signature. Before every derivation the library's Argon2id is run on the vector of RFC 9106 section 5.3; a different result means nothing is derived.

`sign` asks for the password at the controlling terminal without echo. Unattended use: `--password-file=FILE`, a regular file (not a link) of the user or of root on which group and others have no permission; kind, owner and mode are read from the open file; its first line is the password (8 to 256 bytes). A password is never read from the command line or the environment. `status`, `public` and `verify` need none. A protected key that is replaced (copy, `renew`) gets a protected successor: without a new password nothing is removed or made. The same holds for `renew` of any private file that is not plainly an unprotected key, such as a damaged one. `strip` removes the key and its protection. A forgotten password cannot be recovered: `renew` then needs a new password and makes a new key.

Password commands work in both build profiles.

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

Public key identical to OpenSSL 3.5 for the same seed; OpenSSL accepts `vetra_key` signatures and `vetra_key` accepts OpenSSL signatures; changed files and other signers are refused; a copied installation gets a new key while the original keeps its own; `strip` leaves no private key. Primes and seeds equal the known answers; making a key takes about half a second (release). `recipe_test`, `keys_test`, `clone_marks_test`, `lock_test`, `key_file_test` and `hybrid_test` pass in both build profiles; Argon2d, Argon2i and Argon2id give the RFC 9106 tags; the Ed25519 half and signer identifier of `hybrid_test` equal values computed with OpenSSL. A key protected by the previous build is signed with by this one. A linked password file, a readable private key file and `renew` of a damaged protected key without a password are refused. Passwords typed at a pseudo terminal were tried with the previous build: they work, and Ctrl-C and a mismatch are refused. The hex digits of a seed are converted by functions the compiler checks as constant time; the generated machine code was not inspected, and the library's signature code was not reviewed for timing. Not run: any container, a virtual machine move, WSL, the workflows on GitHub.

## 6. Hybrid signatures (suite 2)

Format: [`../platform/seal/2-cryptographic-design.md`](../platform/seal/2-cryptographic-design.md) Section 3.1 and the record layout in `3-container-format.md`. Built: `seal/hybrid.vtra` (Ed25519 seed from the installation seed, signer identifier, record signing and strict verification of both signatures, publisher and countersignature). Not built: suite 2 in the container writer, parser, trust store and commands of `vetrac/encrypt` (its units are built in the seed dialect and cannot use the library's ML-DSA), certificates for hybrid signers. The suite 1 code is unchanged.

## 7. Open

1. Done 2026-12-04 with the owner's approval: `vetra keys init/status/renew/strip/public/protect/unprotect/sign/verify` forwards to `vetra_key`, adding the root of its installation or refusing (`VF-34`). The change of `strip` and of the missing root in `vetra_key` itself was checked on `vetra_key`, not again through `vetra`. `protect` and `unprotect` were not tried through `vetra`.
2. Argon2 is still slow in this compiler, which limits the parameters (section 2.1).
3. Sealing does not use the installation key yet: wiring suite 2 into `vetrac/encrypt` waits for the owner (section 6). No operating system key store is used.
4. A zone file that lists no transition up to now gives the offset of its last listed one; the rule text at its end is not read. This only affects the record.
