# Runtime Environment: Resume List

Code: `vetra/vdk/vre/<group>/<folder>` with a `vpi.vtra` facade in every folder and group and `vetra/vdk/vre/vpi.vtra` above them (design: `docs/platform/vre` pages one to ten). `vlib`, `vvm` and the compiler are not edited from this item.

## Folder groups

Regrouped on 2026-12-04 (approved by the owner): `foundation` (layout, files, module_catalog, modules), `settings` (config, policy, profiles), `delivery` (install, distribution, integrity), `operation` (launcher, hosting, diagnostics, conformance, registry). Modules stay nested (`$vre::settings::config`). The file moves entered the history inside commit b9498dea9 of another pass, which committed the shared index; the import lines, facades and paths followed in the next runtime commit, so the commits between the two do not compile for the runtime. Older paths in the notes below name the folder without its group.

## Launcher locations (VP-VRE-09)

The launcher read `.vetra/config.yml` from the current directory although the design honors the project layer only through a workspace, and a relative `argv[0]`, `VETRA_RUNTIME_HOME` or `VETRA_HOME` was searched below the current directory. `program.vtra` now passes no workspace (the launcher has no `--workspace` flag yet), only absolute program names and environment locations are used (relative ones are ignored with a warning), and a relative runtime home in `VETRA_RUNTIME_OPTIONS` is refused; `--runtime-home` on the command line may stay relative. Home rank 3 now takes the program's own file from the kernel (`vre_own_executable`: the mapping of `/proc/self/maps` that is executable and holds the entry address of `/proc/self/auxv`), with links resolved, and no longer reads `argv[0]`; a removed file or a path written with escapes gives no candidate. Open: module path entries have no consumer yet. Test: `launcher_locations` (uncommitted); the built program was also run from a directory holding a broken `.vetra/config.yml` and a `release` file.

## Packaging forms

`delivery/distribution` now also writes and reads the Windows `.zip` form of the runtime archive (deterministic, size and CRC checked per entry, the same name and link rules as the tar form; unpacking tells the forms apart by their first bytes, so installation takes either), and builds the Debian family package `vetra-vre-<major>` and the `vetra-vre` meta package (`debian.vtra`). Only a tree that verifies as an installation source is packaged, signed unless the request says otherwise; only listed files go in, each compared with its digest as read; the signature is checked on the bytes packaged. The package places the tree below `/usr/lib/vetra/<version>/`, lists `conf/` files as conffiles and registers `/usr/bin/vre` through `update-alternatives`; its maintainer scripts do not rebuild a boot image (not built). The caller gives the `Maintainer` field. Test: `packaging_forms` (22 checks, uncommitted). The two packages it writes were read with the host `dpkg-deb` and the zip with `unzip -t`; nothing was installed, so the maintainer scripts have not run. Not built: `.rpm`, `.pkg`, `.msi`; per-platform placement of the zip's contents.

Design question (page seven): the package name carries only the major version, so a package manager upgrade within a major replaces the older version's files, while sections 5 and 6.1 want versions side by side until `--purge-old`.

Integer `/`: the compiler's `--integer-slash` report over every runtime module names no place in this area; the three it names are in `vlib/_base/errors/errors.vtra` (system libraries).

## The current link

- `<scope>/current` is now a link whose target is the default version, made with `vndi_link_make` and changed by renaming a fresh `current.pending` over it; `previous` stays a file. A link whose target goes up or is absolute and a target that is no version name mean no default; while `current` exists and names none, no runtime of the scope is removed, and the next switch replaces it. Removing a scope removes it.
- Fixed: scopes written before the link hold `current` as a file with the version, and after the change the removal of that default was no longer refused (and its configuration was not carried to an upgrade). The file is read again, as scope default and as toolchain default, and the next switch, to the same version included, replaces it with the link.
- Home discovery reads `runtimes/current` of a toolchain home through the link, and any location whose last component is `current` (the system location, a flag, the parent of a binary) is followed once, so the home found stays the same tree when the default changes later.
- The `PATH` links of page seven section 2 cannot be made through the gate (see Not built). A link made by a package manager or the operator does work: the built launcher, started through such a link into `<scope>/current/bin/vre` with an empty environment, found `<scope>/<version>` as home rank 3 (checked in scratch), and the `/usr/bin/vre` alternative of the Debian package resolves the same way.
- Flush at exit: the runtime programs write with unbuffered host calls, end by returning from `main`, and neither exit through a raw call nor fork, so nothing changed.
- With the compiler of 2026-12-04 21:12 (parentheses before `as`, no clone of owning elements) the runtime modules check, and the runtime tests pass (`install_cycle` 57 checks, `launcher_locations` 22; both uncommitted). `large_archive` was checked, not run again.

## Archive streaming

- Profile, before the change (8 MB library, default profile, loaded host): time went to the library zstandard compressor (about 1 to 3 microseconds a byte), SHA-256 (about 0.5 to 1 a byte for every pass: sealing makes two, installing two) and copying files byte by byte through lists (65 to 200 nanoseconds a byte for each copy); 116 s and 364 MB peak, of which the test fixture alone takes 193 MB.
- Now: release lists, tree verification and copies read files in pieces of 64 KiB (`foundation/files/pieces.vtra`, `vre_at_digest`); a tar archive is written and read a frame of 4 MiB at a time, with the library writing and judging each ustar header. A stream of one chunk is the same single frame as before; a longer one is several frames, which the host `zstd` and `tar` read (checked once on the 8 MB tree). The reader takes any framing, one large frame included. A stream of several frames is decoded twice, so every frame and checksum is checked before anything is written. The same 8 MB run: 79 s, 275 MB.
- `large_archive` (80 MB library, under a 4 GB address space cap): 550 s and 0.48 GB peak (605 s and 1.3 GB before), of which about 1.8 minutes sealing the fixture, 4.7 packing and 2.4 installing. The time left is the library's compression and hashing; making them faster belongs to the system libraries or the compiler.
- Still in memory: the compressed archive as one list, the `.zip` form, Debian packages, and `release.sums` itself.
- All runtime tests of this list passed after the change (`archive_stream`, 21 checks, is new and uncommitted). While the run went on, another pass was in the middle of editing `vlib/_base/encoding/compression/flate`, so the last archive tests and `large_archive` were compiled on an export of commit 8095de130 with this change laid over it.

## Index anchors, hosting session, older test families, newer compiler

- The twenty runtime tests of this list passed with the stable compiler of 2026-12-04 10:15, and the runtime modules and both programs check.
- `delivery/integrity/index_snapshot.vtra` uses the `registry-index` anchors of the trust file: it accepts only the signed index snapshot of the package tool (`vdk/tools/vpackage`), for the named package and the given index bytes, signed by an anchor of the registry, not ended, and not behind a sequence accepted before. Nothing fetches an index yet. The line form is repeated from the tool, not shared with it (`index_anchors`, 15 checks).
- `operation/hosting/session.vtra` brings back the session state machine of the earlier tree, with an output count that cannot wrap (`hosting_session`).
- The earlier unit and version differentials are Vetra tests again, drawn from the same seeds, with expectations built from the generated parts instead of an `awk` program (`units_differential`, `version_differential`). The earlier `typed_vectors` and `rematerialize_hook` tests wait on the machine and on sealing.
- Archives may now be 512 MiB unpacked (a file inside 256 MiB, as in a release list). `large_archive` packs, installs and compares a tree with an 80 MB library: it passed in about ten minutes with 1.3 GB peak memory. The time is the cost of this size in memory-bound code, and it was not profiled. Making one string per block of the test data had taken 15 GB, since each string takes its own pages.
- `.rpm`, `.pkg` and `.msi` were not built: this host has no reader for them (`rpm`, `xar`, `msiinfo`, `bsdtar` are absent) and nothing was installed, so a writer could not be verified.
- The add-on and bundle archives stay unsigned and uninstallable: page seven section 10 still calls the archive signature algorithm and form pending.

## Index fetch, executable memory probe, unbuilt forms

- `delivery/distribution/index_fetch.vtra` fetches one index file of the sparse protocol and hands it out only when a signed snapshot supplied by the caller names its bytes. It reaches `http://127.0.0.0/8:<port>` only: secured transport is not wired, and nothing goes in the clear to another machine. An answer needs status 200 and one exact length of at most 4 MiB; redirects and encodings are refused; the whole exchange has a time limit. Names with a path are refused, since the protocol gives them none. The documents fix no address for a snapshot, so none is assumed. Not built: `https`, `config.json`, conditional requests, retries, archive downloads, and any caller. `ERR_CLI_REGISTRY_UNREACHABLE` has a status id (exit 8). Tested only against a server of the test on the loopback address (`index_fetch`).
- `operation/diagnostics/probes.vtra` now probes executable memory: one writable page of its own is changed to read and execute, never both, nothing is run, and the page is given back. It uses the memory calls of the language, which the library's host call list does not name. `site_cycle` also sets the kernel rule that refuses such a change for its own process and sees the probe answer absent.
- `.rpm`: not built. The package name row of page seven section 4.4 repeats the Debian one, whose naming waits for the owner; no document gives the release number of a package; and this host has no `rpm` to read a result with.
- `.pkg`: not built. No document gives the package identifier, the bill of materials of the format has no published description, signing and notarization need an Apple identity, and the host has no `xar`.
- `.msi`: not built. No document gives the product, upgrade or component identifiers or the tables, and the host has no reader.
- Signed add-on and bundle archives: not built, because no form is fixed. Page seven section 10 names SHA-512 or SHA-256; the sealing design names the SHA-256 digest "recorded in `release.sums`", which these archives do not hold; `seal/2` section 8.1 has no purpose tag for them (the release label covers a release list); no file name is given. Needed: the digest, the purpose tag, the signature file name and the signer scope of each kind.
- VF-60 (a reference into a local leaving through a call): not found in the runtime outside `vlib` and `vvm`, by reading. No function there returns a reference or slice, no record holds one, the two statics of `archive.vtra` hold only numbers and arrays, the archive readers and writers do not outlive the function that holds their buffer, and `arc_zip_add` copies the name it is given.
- `vtest` runs `$test` blocks, and the runtime tests are programs with `main`, so it runs none of them. They were run as `testing.yml` runs them: each in a new folder, with `VETRA_TEST_DIR`, in both profiles, with 300 s a run. `large_archive` did not fit that time and now packs 67.2 MB of one repeated byte (still above 64 MiB). All 27 runtime tests then passed in both profiles under a 4 GB address space cap (peak 0.65 GB, `release_trust`); `large_archive` is the longest, 232 s release and 257 s dev on this shared host, which leaves little room on a slower one.

## State on 2026-12-04

Checked with a private copy of the stable compiler (build of 02:25, which releases some lists itself) on a scratch export of commit 2b78ea919 with the change to `integrity/digest.vtra` laid over it: `launcher/program.vtra` and `registry/program.vtra` compile, and the eighteen runtime tests below pass. `integrity/digest.vtra` now passes the hash state as `&mut`, as the library requires since 213db27c5. Release signatures still agree with the nine signatures of another implementation under the strict verification.

Nothing persisted or signed depends on hash table order (hash tables are seeded per process since 938492a19): no hash table is used by the runtime folders or by the library files they import, registry rows and modules are sorted, and the registry file's name hash is unseeded. Two processes gave the same digests for a release list, its signature, a runtime archive and a registry file built from a fixture tree, and two assemblies of `vetra` refused with the same lines.

X.509 certificates are not used by the runtime: trust is a list of Ed25519 keys.

| Test (`tests/vdk/vre` unless stated) | Result |
| :--- | :--- |
| `tests/vulnerability/vre/release_trust.vtra` | 29 of 29 |
| `tests/vulnerability/vre/install_conf.vtra` | 7 of 7 |
| `install_cycle`, `site_cycle`, `artifacts`, `archive_cycle` | 46, 17, 14, 16 checks, none failed |
| `runtime_policy`, `package_resolution`, `module_resolution`, `profile_closure` | 30, 27, 18, 18, none failed |
| `launcher_parse`, `launcher_flag_matrix`, `config_precedence`, `catalog_rows` | 20, 5, 17, 6, none failed |
| `registry`, `registry_build`, `registry_assign` | 13, 12, 23, none failed |
| `digest_lengths` | output matches |

Changes of this pass:

- Every string the language makes takes its own pages and is not given back, and lists are not released at scope end (VF-19). The tree scan of `registry` now reads lines and names into reused buffers and releases each file, directory listing sorts in place, and path walking returns its parts. Registry assembly over `vetra` peaks at 0.24 GB (it was 3.5 GB on this tree) with the same result.
- `archive_cycle` wrote through a shared reference, which the compiler now refuses; the test was corrected.
- VF-01 and VF-18 regression tests (`install_conf`, `release_trust`) pass.
- VF-18 is fixed (f1c5103c1) and its regression test passes.
- A `$drop` of a call now defers the call to the end of the scope. The places that relied on it running where written were repaired.
- `distribution/artifacts.vtra` packs the shipped module bundle, the native libraries of one target and a device add-on from a runtime tree. It is compiled, tested and committed. The archives carry no signature and nothing installs them.
- The compiler now moves a list passed by value in a program. The lookups, dump, table and check functions of `registry` take the file by reference.
- Closed faults found elsewhere: the zstandard content checksum trap, `$std::errors` as a package, the `vndi` facade and providers not compiling, and wrong signatures from the library Ed25519 signer (fixed by the system libraries; compared again with nine signatures made by another implementation, `tests/vulnerability/vre/fixtures/signatures`).

## Tests

Vetra only, in the layout of the header of `.github/workflows/testing.yml`, not committed. `expect.vtra` and `tree_fixture.vtra` are helpers. The earlier shell files (`run*.sh`, `make_tree.sh`, `gen_shipped.sh`, `tests/vulnerability/vre/run_install_conf.sh`) are superseded and still present. The committed `install_conf.vtra` is the version the shell script fills in; its rewrite as a self-contained test is uncommitted, and the VF-01 row of `vulnerability-fixes.md` still names the script. `structures_arithmetic.vtra` in the same folder belongs to other work and was not run.

## Built

| Folder | Content |
| :--- | :--- |
| foundation/layout | release descriptor, directory table, `runtime.yml`, home discovery, status ids and exit codes |
| foundation/files | file access confined below a directory; links refused |
| foundation/module_catalog | shipped module table (generated from page four), spellings, loading modes, closure, availability by host target |
| foundation/modules | resolution order, versions, packages |
| settings/config | catalog, units, layers, validation, YAML documents, reload classes |
| settings/policy | limits, capability classes, trust file with anchors, grant and native documents, grant evaluation, strict revocation of the seal policy (every signer refused, since no list can be read), control group values |
| settings/profiles | membership, closure, add-on sets, profile defaults, trimming |
| delivery/integrity | `release.sums`, build id, labelled Ed25519 release signature, tree verification, release counter read from the signed release, signed registry index snapshots against the trust anchors (the index fetch is in `delivery/distribution`) |
| delivery/install | step lists; install, default selection, rollback, removal, removal of a scope and recovery below a scope directory |
| delivery/distribution | deterministic `.tar.zst` runtime archive with checksummed frames, written and read a frame at a time, and its `.zip` form, unpacking, installation from an archive; module bundle, native and device add-on archives; Debian packages; fetch of one registry index file from this machine, accepted only under a signed snapshot |
| operation/launcher | options, environment, launch sequence, `help version info list-modules config verify check-policy` |
| operation/hosting | runtime handle, build id, info, host service table, frozen capability set, live reload, session state machine |
| operation/diagnostics | log records with redaction, crash dump directories, host probes (by reading; executable memory by a page of its own) |
| operation/conformance | compatibility rules, change classification, report (never claims a level) |
| operation/registry | complete check, lookups, writer, text view, document tables, extraction, assignment, tree check; `program.vtra` is the registry tool |

Reused: the library registry byte access and builder, SHA-256, ustar and zstandard, the `vndi` foundation (YAML, Ed25519, host calls), the tables and rules of the earlier `platform/vre` tree.

## Waiting on the virtual machine (fails closed, `VRE_E_NO_ENGINE`)

`run` and dry run; verification of images and `.vlib` files; the boot image; capability needs read from an image (`check-policy`, trim from images); instance create, load, call, pause, checkpoint, statistics; the agent interface; conformance requirements for the engine, enforcement and library behaviour; the non-Vetra hosting interface and value marshaling.

## Waiting on sealing

`rematerialize` and sealed input; native library signatures (`.vsig`); revocation lists from feed anchors (a configured feed is reported as not consulted); floor and ceiling of the seal policy.

## Not built

- the package manager forms `.rpm`, `.pkg` and `.msi`
- signing and installing the add-on and bundle archives (their signed form is not settled)
- making the `PATH` link of the user scope (`~/.vetra/bin/vre` -> `runtimes/current/bin/vre`) and the `/usr/bin` links: seen from `bin/` the target has to go up or be absolute and passes through `current`, all of which the host gate refuses. Making it with a raw system call would go around the gate (VP-VRE-08), so the installer does not
- registry fetching beyond one index file from this machine: `https`, an address for snapshots (none is fixed), `config.json`, conditional requests, retries, archive downloads
- streaming of the `.zip` form and of Debian packages (both are built in memory), and of the compressed archive itself (the packed bytes are held as one list)

## Faults elsewhere still recorded

- `.github/workflows/testing.yml` and `release.yml` still build the runtime programs in `vetra/vdk/vre/launcher` and `vre/registry`; since the regroup they are in `vre/operation/launcher` and `vre/operation/registry` (both build there)
- library Ed25519 signing kept far more memory for a while (ten signatures about 780 MB resident); fixed in 503f2d2b8. All 25 runtime tests but `large_archive` passed afterwards under a 4 GB address space cap, with peaks of 0.69 GB for `release_trust` (1.86 GB before the fix) and at most 0.43 GB for the others
- the `vndi` Ed25519 and SHA-512 are recorded by their own audit as not independently reviewed
- `_base/ucf/ucf.vtra` compiles again (checked on the export above)

## Registry against the current tree

Assembly is refused: names with two numbers (`E_BUDGET_EXCEEDED`, `E_SHRINK_BLOCKED`) and three pairs of names on one code (`E_FORBIDDEN_GOT` with `ERR_FORBIDDEN_VETRAGOT_ACCESS`, `E_EPOCH_EXPIRED` with `ERR_GOT_EPOCH_EXPIRED`, `E_ECC_DUE` with `ERR_GOT_TMR_CORRUPTION`). Assembled again on 2026-12-04 with these five collisions. `vdk/tools/vetrac/lookups/errors.vrg` verifies and is reproduced byte for byte from its text view, but it is behind the tree: the check reports 3107 constants missing from it, two values it cannot read, and out of date tables in conventions section 8.16. Neither file was changed (lookups are written elsewhere, and assembly is refused until the collisions are gone).

## Document faults and choices

- page four: the dependency column breaks its own section eight (eight upward layer edges; twenty modules on or behind eager cycles), so conformance requirement four fails for every tree until the table is corrected
- page four: lazy count in section 2.2 differs from the table; the table has more rows than the matrix of page eight
- page five section 13.1: the example `engine: { jit: tiered }` contradicts the boolean key
- chosen here and confirmed by the owner on 2026-12-04: the release signature covers `vetra-seal/v1/release`, a zero byte and the digest of the release list; an optional `RELEASE_COUNTER` line of the signed `release` file carries the rollback counter; `BUILD_ID` hashes the release list without the `release` line; the signature file is `release.sums.sig`; `--allow-superuser` is an added flag; archives were limited to 64 MiB unpacked when this was confirmed; the owner has since confirmed keeping the limit of 512 MiB

## Next

Commit the tests when asked.
