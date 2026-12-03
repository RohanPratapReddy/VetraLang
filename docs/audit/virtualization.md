# Virtualization libraries

State of the libraries designed in `docs/non-std/virt`. Code: `vetra/others/virt` (`docs/vetra/vetra-codebase-scaffolding.md` section 3.4), facade `vetra/others/virt/vpi.vtra`, one nested package per document plus `common`.

## What was verified
- Every package was compiled with a private copy of `compl_stable` and its tests were run: `tests/vdk/virt/<package>_test.vtra` for memory, virtio, wasm, sandbox, cgroup, container, hypervisor and enclave, and `facade_test.vtra` importing all of them through one facade. All nine pass. The tests are not committed.
- Only pure logic and parsing over values built in the tests ran. Nothing touched a namespace, control group, mount, device, `/proc`, `/sys` or hypervisor.
- Seccomp programs were run only by the library's own evaluator, never loaded into a kernel. Evidence parsers (SGX, TDX, SEV-SNP) and KVM request numbers and records have not been checked against real hardware or captured data.

## Packages

| Package | Built | Refuses (fails closed) | Not built |
| :--- | :--- | :--- | :--- |
| memory | guest memory map, software second level tables with EPT entry encoding, dirty bitmaps, balloon accounting, PCI addresses and DMA mapping bookkeeping | slot registration with a hypervisor, huge pages, device assignment, translation cache shootdown | IOMMU device manager and its violation handler, memory tiers and NUMA, migration and post copy, the documented state machine forms |
| virtio | split and packed virtqueues, MMIO transport registers, status and feature negotiation, block requests over memory, network header | TAP, vhost-net, vhost-user, block image files | PCI transport, network transmit and receive, balloon, console, random and socket devices, buffer cycle state machine, memory barriers |
| wasm | decoder, full validator and interpreter for the integer core with sign extension; fuel, depth and stack limits | floating point, vector, bulk memory, reference types, threads, multiple values, every import | WASI, linker and host functions, compiler tiers, serialization |
| sandbox | seccomp program compiler with argument conditions, evaluator, byte form; capability sets, Landlock negotiation, profile checks, jail state machine | filter loading, capability drop, no-new-privileges, Landlock restriction, mount jail, jail lock | filter text export, merging of rules with different actions per call, user notification, call name tables, network and namespace profile fields. A plain allow or deny loader already exists (`os_syscall_filter`, `_base/os/services/identity_security.vtra`) |
| cgroup | limit validation and ordered write plan, CPU set parsing, device throttle lines, share to weight conversion, interface file and pressure parsers, state machine | create, apply, attach, freeze, kill, destroy, event subscription | writing to a hierarchy (see first blocker), CPU utilization clamps, per device I/O limit fields of the configuration, device controller, pressure triggers, systemd delegation |
| container | configuration checks, identity maps and their file text, clone flags, image references, layer entry names and whiteouts, overlay mount data, lifecycle | create, start, exec, kill, delete, network setup | the configuration fields for devices, resource limits, masked paths, networking, ports and hooks; OCI bundle files; layer extraction and digest verification; link target checks |
| hypervisor | reset state, control field adjustment, fixed control register bits, region checks, event injection words, exit and qualification decoding, memory and device tables, KVM request numbers and region record, state machine | detection, machine creation, VMX and SVM enable, run, mapping commit, migration | the full register, control structure and capability records, SVM exit decoding, instruction decoder, CPUID and MSR emulation, interrupt controllers, any real backend |
| enclave | SGX version 3, TDX version 4 and SEV-SNP report parsing, claim checks against a policy, launch, page and sealed envelope checks, state machine | evidence verification (always, even when claims match), quote generation, enclave creation, sealing, unsealing, secret release | signature and certificate chain verification, collateral and revocation, TCB status, report data derivation, Nitro and CCA evidence |

Across packages: the documents' classes are structs with `Type_method` functions, asynchronous operations are plain calls, error payloads are a fault struct beside the documented code, and the `*_error_message` and `*_error_is_retryable` functions are mostly not written. Several documented records are narrower here than in the document.

## Blockers
1. The control group writer to reuse, `QuotaController` in `vlib/_base/sys/process_sandbox/quota.vtra` (system libraries item), does not compile with `compl_stable`; neither do `stdio/direct/raw.vtra`, `os/process/host/base.vtra` and `process_sandbox/table.vtra` which it reaches. No second writer was written.
2. Library SHA-256 and SHA-512 do not compile (top level `$static`). Needed for layer digests and for enclave report data.
3. Applying anything (control groups, containers, jails, virtual machines, enclaves) needs privileges or hardware that must not be used on this host.
4. Compiler limits met: no `Result[void, E]` value (results carry `bool`), no repeated element list literals.

## Resume list
1. Once `quota.vtra` compiles, connect `cgroup/host.vtra` to it (root set to base and group name), feeding it the write plan; test on a disposable machine.
2. Once the digests compile, add layer digest verification to `container/image.vtra`.
3. On a disposable bare metal machine: load a compiled filter and compare with the evaluator; KVM backend over `machine.vtra`; check the evidence parsers against real quotes.
4. WebAssembly: floating point, imports and a linker, then WASI.
5. Virtio: network, console, random and balloon devices over the existing queues.
6. Add the tests under `tests/vdk/virt` to a runner when tests are committed.

## Network and system documents (report only)
Every document of `docs/non-std/net` and `docs/non-std/sys` has an owner in `build-queue.md` (service libraries, system libraries). Searched by facade references, error enum names and error bands under `vetra/`:
- NAT: partial (`vlib/stdlib/net/address_translation`, gaps named in its facade).
- IPC: facade and parts present (`vlib/_base/sys/ipc`); not compiled by this item.
- Process sandbox: partial, section 4 (sandbox cells) not built, quota controller does not compile.
- No implementation found: edge (E10660), cluster (E10700), message queue streaming (E10740; `stdlib/net/message_queue` implements the `docs/std` queue instead), observability and security (E10760), distributed storage (E10800).
