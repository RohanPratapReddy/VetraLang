# Virtualization libraries

State of the libraries designed in `docs/non-std/virt`. Code: `vetra/others/virt` (`docs/vetra/vetra-codebase-scaffolding.md` section 3.4), facade `vetra/others/virt/vpi.vtra`, one nested package per document plus `common`.

## What was verified
- With a private copy of `compl_stable`, one process at a time: `tests/vdk/virt/<name>_test.vtra` for memory, virtio, virtio_devices, virtio_socket, sandbox, cgroup, container, layer_formats, layer_threads, hypervisor, enclave, enclave_signatures, enclave_chain, wasm_host, wasm_depth, wasm_prefixed and error_messages, `facade_test.vtra` (all packages through one facade) and `tests/vulnerability/virt/{wasm_parameter_limit,wasm_random_default,layer_deep_paths}.vtra` (VF-22, VF-31, VF-32) pass in the dev and the release profile. The latest runs of the enclave and virtio files used a snapshot of the committed tree (the checkout's prelude held another session's unfinished change); the rest last ran before the certificate chain change. The tests are not committed. `enclave_chain_test.vtra` reads test certificates, lists and quotes made with openssl from `tests/vdk/virt/fixtures/enclave_chain`.
- `tests/vdk/virt/wasm_test.vtra` is not compiled or run by the virtualization owner (the permission check refused it in that session). The coordinating session runs it with the owner's approval; its last run, with the assertion edited for the prefixed instructions (after 3b99265f7, compiler of 02:25), passed in dev and release.
- Library SHA-256, SHA-512, `process_sandbox/quota.vtra`, the tar reader, the gzip and Zstandard decoders and the kernel random source now compile and are used. SHA-256 through the layer functions agrees with published vectors and with `sha256sum` at the padding boundaries; one key binding value agrees with `sha512sum`.
- Only pure logic, parsing and writes to ordinary files in a scratch folder ran. Nothing touched a namespace, control group, mount, device, `/proc`, `/sys` or hypervisor. The control group writes have never run against a real hierarchy.
- Seccomp programs were run only by the library's own evaluator, never loaded into a kernel. Evidence parsers (SGX, TDX, SEV-SNP) and KVM request numbers and records have not been checked against real hardware or captured data.

## Packages

| Package | Built | Refuses (fails closed) | Not built |
| :--- | :--- | :--- | :--- |
| memory | guest memory map, software second level tables with EPT entry encoding, dirty bitmaps, balloon accounting, PCI addresses and DMA mapping bookkeeping | slot registration with a hypervisor, huge pages, device assignment, translation cache shootdown | IOMMU device manager and its violation handler, memory tiers and NUMA, migration and post copy, the documented state machine forms |
| virtio | split and packed virtqueues, MMIO and PCI transports (PCI configuration space with capabilities, common configuration, notification, interrupt status, device configuration), status and feature negotiation, block requests over memory, network transmit and receive chains without offloads, console over buffers, entropy device with an allowance, balloon inflate, deflate and statistics entries, socket device (vsock streams with credit in both directions, accept, bounded) | TAP, vhost-net, vhost-user, block image files | MSI-X table and address register programming (the monitor's), console multiport, network control queue, offloads and merged buffers, balloon free page reporting, socket event queue and a wait for the guest's answer (the caller polls), per device event loops, buffer cycle state machine, memory barriers |
| wasm | decoder, full validator and interpreter for WebAssembly 1.0 with sign extension, saturating truncation, memory.copy and memory.fill, floating point over bit patterns, function imports through a linker, the part of WASI preview one that needs nothing of the host (arguments, environment, clocks, random, standard streams from buffers, exit), UTF-8 checked names; fuel, depth, stack, memory and module size limits | vector, passive segments and the table instructions of bulk memory, reference types, threads, multiple values, table, memory and global imports, WASI paths and sockets | compiler tiers, serialization, linking of one module's exports into another |
| sandbox | seccomp program compiler with argument conditions, evaluator, byte form; capability sets, Landlock negotiation, profile checks, jail state machine | filter loading, capability drop, no-new-privileges, Landlock restriction, mount jail, jail lock | filter text export, merging of rules with different actions per call, user notification, call name tables, network and namespace profile fields. A plain allow or deny loader already exists (`os_syscall_filter`, `_base/os/services/identity_security.vtra`) |
| cgroup | limit validation and ordered write plan, writes to an existing group through `QuotaController`, reading of interface files, CPU set parsing, device throttle lines, share to weight conversion, file and pressure parsers, state machine | create, attach, freeze, kill, destroy, event subscription | CPU utilization clamps, per device I/O limit fields of the configuration, device controller, pressure triggers, systemd delegation |
| container | configuration checks, identity maps and their file text, clone flags, image references, layer size and SHA-256 verification (whole or in pieces), listing of a verified tar with whiteouts, links and pax or GNU long name headers, gzip and Zstandard layers unpacked within 1 GiB and checked against both digests, overlay mount data, lifecycle | create, start, exec, kill, delete, network setup; absolute symbolic link targets, targets through another link of the layer, devices, sparse files | layer extraction; the configuration fields for devices, resource limits, masked paths, networking, ports and hooks; OCI bundle files |
| hypervisor | reset state, control field adjustment, fixed control register bits, region checks, event injection words, exit and qualification decoding, memory and device tables, KVM request numbers and region record, state machine | detection, machine creation, VMX and SVM enable, run, mapping commit, migration | the full register, control structure and capability records, SVM exit decoding, instruction decoder, CPUID and MSR emulation, interrupt controllers, any real backend |
| enclave | SGX version 3, TDX version 4 and SEV-SNP report parsing, claim checks against a policy, report data bound to a key and nonce (SHA-512), launch, page and sealed envelope checks, state machine | evidence verification (always, even when claims match), quote generation, enclave creation, sealing, unsealing, secret release | built in vendor roots, fetching of collateral, TCB status, quoting enclave identity, security versions and vendor certificate extensions, the binding of a VCEK to its chip, the policy's collateral age, Nitro and CCA evidence. The signatures inside SGX, TDX and SEV-SNP evidence (`signatures.vtra`) and the three step certificate chain and revocation lists above them (`chains.vtra`) are checked against roots and lists the caller supplies, and refused without them; tried only on openssl test authorities, never on vendor material; that is not verification |

Across packages: the documents' classes are structs with `Type_method` functions, asynchronous operations are plain calls, error payloads are a fault struct beside the documented code, and each package has `messages.vtra` with the error texts and the retry, fatal, reset, security event or trap predicate its document names (the predicates see the code only, not the condition a document attaches to it). Several documented records are narrower here than in the document.

Choices that differ from the documents, confirmed by the owner on 2026-12-04 (standing "follow the recommendation", passed on by the coordinating session), the single `deterministic` switch included:
- Deterministic WASI random is SHA-256 of seed and counter, not a ChaCha20 stream.
- The one `deterministic` switch covers random bytes and clocks, so since VF-31 the clocks also come from the host unless it is set.
- Host functions are plain function pointers with state words, not closures (see the compiler fault below).
- Absolute symbolic link targets in layers are refused, on the strict reading of "resolve outside the layer directory". Many real images carry them; reading them as relative to the layer root would admit those. Links of lower layers are unknown to the listing, so an extractor must resolve beneath its root.
- The PCI transport reads every MSI-X vector as none.

Compiler fault found (compiler owner): a closure (`Fn` lambda, capturing nothing, with or without `move`) pushed into a list inside a struct and returned from the function that made it crashes when called. Minimal case: `l.fs.push($lambda(args: &$list[uint64], mem: &mut $list[uint8]) -> R: ok(args[0] + 1)); $ret l;` then `l.fs[0](...)` in the caller. It compiles without complaint. Plain `fn` pointers work.

## Vulnerability prevention
Of the numbered findings of `vulnerability-fixes.md` for this area, VF-22 (unbounded WebAssembly parameter lists), VF-30 (interpreter recursion), VF-31 (predictable WASI random by default; the owner decided on 2026-12-04 that the seeded mode is switched on explicitly, ade98686c) and VF-32 (deep layer paths) are fixed. The one Zstandard workspace of layer unpacking is now taken in turns by threads (`layer_threads_test.vtra`; it was not run against the unguarded code). From the vulnerability pass: the socket device copied every waiting packet on each delivery; it now keeps them in a ring, and the console no longer copies its waiting input on each delivery (3887cbb84). Found with it: connections the guest opened and dropped before the host took them kept their place, so that 64 of them stopped all further connections; fixed in the same commit (`churn` in `virtio_socket_test.vtra`).

Compiler behaviour behind part of VF-32, for the compiler owner: joining a path name by name (`dir + "/" + part`, 127 times) kept about 1 MB per path, never released. That review did not read the cgroup, enclave, sandbox, hypervisor or container configuration code. The packages were read against the rules `VP-ALL-01` to `VP-ALL-07` (a self review, not independent; no fuzzing beyond the WebAssembly truncation and byte change tests). Found and fixed, with tests in `tests/vdk/virt` that pass on the fixed code (they were not run against the old code; the order of copying in block requests and the zero byte refusal for hostnames have no test of their own):

| Fault | Fix |
| :--- | :--- |
| a CPU period without a quota was written as `max <period>`, lifting an existing cap | refused; a quota without a period keeps the period in force |
| a seccomp rule could carry any action word, including the error action with number zero, which answers success without running the call | only the named actions; error numbers 1 to 4095 |
| the filter builder shared the caller's argument list, so it could change after being checked | the builder copies it |
| a zero byte passed the path, hostname, mount and layer name checks | refused |
| a small module could make the WebAssembly host allocate billions of locals; local zeroing cost no fuel; a large depth limit overflowed the native stack | module wide limits, fuel per local, ceilings on caller limits |
| a block request copied all guest data before checking its range; a driver could overflow the count of outstanding chains and stop the device with a trap | header first; refusal at queue size |
| guest slots had no backing size limit; reads of more than eight bytes truncated; address additions could overflow | explicit limits and refusals |

Open, owned elsewhere:
- VF-02 (compiler): the current compiler refuses, in program sources, a second name for a list and use of a moved value (the tests needed two changes for this). Whether library code is held to the same rules was not checked, so records here that hold lists are not assumed independent.

Taken from other owners since the last pass: the control group writer checks file name lengths and separates a missing file from a refused access (13c638b4a), and `cgroup/process` now reports them as `ERR_CGROUP_NOT_FOUND`, `ERR_CGROUP_PERMISSION_DENIED` and `ERR_CGROUP_INVALID_LIMIT`, other failures as `ERR_CGROUP_NOT_SUPPORTED`, and refuses before the first write any name that does not fit behind the group's path. The tar reader's zero limit now selects a finite default (VF-15).

## Choices confirmed by the owner (2026-12-03)
- `report_data_for_key`: the length of the key is eight bytes, little endian, and the nonce at least 16 bytes. Written into `docs/non-std/virt/lib-virt-enclave-library.md` section 4. The upper limit of 65536 bytes on key and nonce is a limit of this implementation.

## Blockers
1. Applying anything beyond the limit writes (groups, containers, jails, virtual machines, enclaves) needs privileges or hardware that must not be used on this host.
2. Quote verification needs the vendor roots and vendor collateral (TCB information, quoting enclave identity, current revocation lists), none of which is built in or fetched, and real evidence to try the checks on. The certificate algorithms are there since 9f6cc6575. Sealing needs hardware keys.
3. Compiler limits met: no `Result[void, E]` value (results carry `bool`), no repeated element list literals.

## Resume list
1. On a disposable bare metal machine: run the control group writes against a real hierarchy; load a compiled filter and compare with the evaluator; KVM backend over `machine.vtra`; check the evidence parsers against real quotes.
2. Create, attach, freeze, kill and destroy over `QuotaController`.
3. Layers: extraction confined to a root.
4. Quote verification: vendor roots, collateral (TCB information, quoting enclave identity), security versions, vendor certificate extensions; the chain checks against real vendor chains and lists.
5. WebAssembly: passive segments and table instructions, multiple values; compiler tiers.
6. Virtio: console multiport, network control queue and offloads, balloon free page reporting.
7. Commit the tests when tests are committed; they follow the layout of `.github/workflows/testing.yml`, whose runner would include that file.

## Network and system documents (report only)
Every document of `docs/non-std/net` and `docs/non-std/sys` has an owner in `build-queue.md` (service libraries, system libraries). Searched on 2026-12-03 by facade references, error enum names and error bands under `vetra/`:
- NAT: partial (`vlib/stdlib/net/address_translation`, gaps named in its facade).
- IPC: facade and parts present (`vlib/_base/sys/ipc`); not compiled by this item.
- Process sandbox: partial, section 4 (sandbox cells) not built.
- No implementation found: edge (E10660), cluster (E10700), message queue streaming (E10740; `stdlib/net/message_queue` implements the `docs/std` queue instead), observability and security (E10760), distributed storage (E10800).
