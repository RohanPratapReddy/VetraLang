# Virtualization libraries

State of the libraries designed in `docs/non-std/virt`. Code: `vetra/others/virt` (`docs/vetra/vetra-codebase-scaffolding.md` section 3.4), facade `vetra/others/virt/vpi.vtra`, one nested package per document plus `common`.

## What was verified
- With a private copy of `compl_stable` (copy of 2026-12-03 22:25), one process at a time: all 57 files under `vetra/others/virt` compile as libraries; `tests/vdk/virt/<package>_test.vtra` for memory, virtio, sandbox, cgroup, container, hypervisor and enclave, `facade_test.vtra` (all packages through one facade) and `tests/vulnerability/virt/wasm_parameter_limit.vtra` (VF-22) pass in the dev and the release profile. The tests are not committed.
- `tests/vdk/virt/wasm_test.vtra` was NOT compiled or run: the permission check refused it after VF-22 and it waits for the owner. So the WebAssembly interpreter and validator have no current test run beyond the parameter limit; the last run of that file was before VF-22 and before the 22:25 compiler, and it may need changes for the compiler's new move rules.
- Library SHA-256, SHA-512, `process_sandbox/quota.vtra` and the tar reader now compile and are used. SHA-256 through the layer functions agrees with published vectors and with `sha256sum` at the padding boundaries; one key binding value agrees with `sha512sum`.
- Only pure logic, parsing and writes to ordinary files in a scratch folder ran. Nothing touched a namespace, control group, mount, device, `/proc`, `/sys` or hypervisor. The control group writes have never run against a real hierarchy.
- Seccomp programs were run only by the library's own evaluator, never loaded into a kernel. Evidence parsers (SGX, TDX, SEV-SNP) and KVM request numbers and records have not been checked against real hardware or captured data.

## Packages

| Package | Built | Refuses (fails closed) | Not built |
| :--- | :--- | :--- | :--- |
| memory | guest memory map, software second level tables with EPT entry encoding, dirty bitmaps, balloon accounting, PCI addresses and DMA mapping bookkeeping | slot registration with a hypervisor, huge pages, device assignment, translation cache shootdown | IOMMU device manager and its violation handler, memory tiers and NUMA, migration and post copy, the documented state machine forms |
| virtio | split and packed virtqueues, MMIO transport registers, status and feature negotiation, block requests over memory, network header | TAP, vhost-net, vhost-user, block image files | PCI transport, network transmit and receive, balloon, console, random and socket devices, buffer cycle state machine, memory barriers |
| wasm | decoder, full validator and interpreter for the integer core with sign extension; fuel, depth, stack, memory and module size limits | floating point, vector, bulk memory, reference types, threads, multiple values, every import | WASI, linker and host functions, compiler tiers, serialization, UTF-8 checking of names |
| sandbox | seccomp program compiler with argument conditions, evaluator, byte form; capability sets, Landlock negotiation, profile checks, jail state machine | filter loading, capability drop, no-new-privileges, Landlock restriction, mount jail, jail lock | filter text export, merging of rules with different actions per call, user notification, call name tables, network and namespace profile fields. A plain allow or deny loader already exists (`os_syscall_filter`, `_base/os/services/identity_security.vtra`) |
| cgroup | limit validation and ordered write plan, writes to an existing group through `QuotaController`, reading of interface files, CPU set parsing, device throttle lines, share to weight conversion, file and pressure parsers, state machine | create, attach, freeze, kill, destroy, event subscription | CPU utilization clamps, per device I/O limit fields of the configuration, device controller, pressure triggers, systemd delegation |
| container | configuration checks, identity maps and their file text, clone flags, image references, layer size and SHA-256 verification (whole or in pieces), listing of a verified uncompressed tar with whiteouts, overlay mount data, lifecycle | create, start, exec, kill, delete, network setup | layer extraction; layers with links, devices or extended headers (the archive reader refuses them, so most real images are refused); compressed layers; the configuration fields for devices, resource limits, masked paths, networking, ports and hooks; OCI bundle files |
| hypervisor | reset state, control field adjustment, fixed control register bits, region checks, event injection words, exit and qualification decoding, memory and device tables, KVM request numbers and region record, state machine | detection, machine creation, VMX and SVM enable, run, mapping commit, migration | the full register, control structure and capability records, SVM exit decoding, instruction decoder, CPUID and MSR emulation, interrupt controllers, any real backend |
| enclave | SGX version 3, TDX version 4 and SEV-SNP report parsing, claim checks against a policy, report data bound to a key and nonce (SHA-512), launch, page and sealed envelope checks, state machine | evidence verification (always, even when claims match), quote generation, enclave creation, sealing, unsealing, secret release | signature and certificate chain verification, collateral and revocation, TCB status, Nitro and CCA evidence |

Across packages: the documents' classes are structs with `Type_method` functions, asynchronous operations are plain calls, error payloads are a fault struct beside the documented code, and the `*_error_message` and `*_error_is_retryable` functions are mostly not written. Several documented records are narrower here than in the document.

## Vulnerability prevention
The one numbered finding of `vulnerability-fixes.md` for this area, VF-22 (unbounded WebAssembly parameter lists), is fixed and its regression passes. That review did not read the cgroup, enclave, sandbox, hypervisor or container configuration code. The packages were read against the rules `VP-ALL-01` to `VP-ALL-07` (a self review, not independent; no fuzzing beyond the WebAssembly truncation and byte change tests). Found and fixed, with tests in `tests/vdk/virt` that pass on the fixed code (they were not run against the old code; the order of copying in block requests and the zero byte refusal for hostnames have no test of their own):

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
2. Quote signatures need ECDSA P-256 and P-384 with certificate chains and vendor collateral; sealing needs hardware keys.
3. Compiler limits met: no `Result[void, E]` value (results carry `bool`), no repeated element list literals.

## Resume list
1. On a disposable bare metal machine: run the control group writes against a real hierarchy; load a compiled filter and compare with the evaluator; KVM backend over `machine.vtra`; check the evidence parsers against real quotes.
2. Create, attach, freeze, kill and destroy over `QuotaController`.
3. Layers: links and extended headers (needs the archive reader to offer them), compressed layers, extraction confined to a root.
4. Quote signature verification once ECDSA P-256 and P-384 verification is available to libraries (not found under `vlib` on 2026-12-03; only secp256k1 point arithmetic and P-256 field constants).
5. WebAssembly: floating point, imports and a linker, then WASI.
6. Virtio: network, console, random and balloon devices over the existing queues; PCI transport.
7. Error message and retry helpers.
8. Run `tests/vdk/virt/wasm_test.vtra` once the owner allows it. Commit the tests when tests are committed; they follow the layout of `.github/workflows/testing.yml`, whose runner would include that file.

## Network and system documents (report only)
Every document of `docs/non-std/net` and `docs/non-std/sys` has an owner in `build-queue.md` (service libraries, system libraries). Searched on 2026-12-03 by facade references, error enum names and error bands under `vetra/`:
- NAT: partial (`vlib/stdlib/net/address_translation`, gaps named in its facade).
- IPC: facade and parts present (`vlib/_base/sys/ipc`); not compiled by this item.
- Process sandbox: partial, section 4 (sandbox cells) not built.
- No implementation found: edge (E10660), cluster (E10700), message queue streaming (E10740; `stdlib/net/message_queue` implements the `docs/std` queue instead), observability and security (E10760), distributed storage (E10800).
