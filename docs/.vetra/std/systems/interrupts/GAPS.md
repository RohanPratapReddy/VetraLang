# std-interrupts-library: coverage by `std/systems/interrupts`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; band E8240 to E8269 is fully used (E8260 to E8269: argument invalid, bus I/O failed, device timeout, not initialized, queue empty, closed, host call failed, wait timeout, vector collision, handler failed); the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | compact ISR vectors, x86 error code and names, RISC-V cause, NVIC mapping, priority and preemption, coalescing, storm and ring loss, affinity, MSI address |
| export manifest | done | symbol names and kinds in `surface`; `surface` holds no stub any more |
| model | subset | `model` part (language level nine): guard (with the NMI safe form), IDT, PIC, local APIC, IO-APIC, MSI-X, PLIC, NVIC, shared chain, soft IRQ, custom interrupt hooks with bottom half, error callback, async queue and unregister, timer, storm breaker, IRQ domain with per mapping flow kind, latency probe (float64, enable and histogram), IRTE |
| register bridge | done | `regbus`: simulated register file (sparse table, write log, auto increment, read only and alias registers) or a real device file (/dev/mem, /dev/cpu/N/msr, /dev/port) through pread and pwrite |
| hosted interrupt source | done | `hostsig`: signal masks, pending set, default and ignore dispositions, `irq_wait` (rt_sigtimedwait), `cpu_halt_until_irq`, signalfd; tested against /proc/self/status and a forked sender |
| PC platform controllers | subset | `pc_hardware`: local APIC (xAPIC and x2APIC register forms, timer, IPI, NMI broadcast, shootdown IPI, EOI, spurious vector), IO-APIC, HPET, PIT, APIC timer calibration and TSC deadline, MSI-X capability parse and entry programming, VT-d remapping enable, CPU flags from /proc/cpuinfo; real reads of IA32_APIC_BASE, the HPET counter and an I/O port are tested on this host, every write path runs against the simulated bus |
| ARM controllers | subset | `gic`: GICv2, GICv3 (distributor, redistributor wake, CPU interface system registers by encoded number), ITS command queue; `armm`: vector table and VTOR install, PendSV, SysTick; system registers need the mrs and msr instructions, so these run on the simulated bus only |
| RISC-V controllers | subset | `riscv`: PLIC hart context, CLINT, AIA IMSIC (indirect CSRs) and APLIC; CSR access needs csrr and csrw, so the IMSIC runs on the simulated bus only |
| dispatch | subset | `dispatch`: threaded IRQ worker ring (cooperative run), custom interrupt builder with vector pool, virtual lines, deterministic simulator with arch rules, trap translation for four architectures, guarded run and supervised bottom half, awaiter with signal source, domain unmap and hierarchy allocation, flow handler sequences, descriptors and telemetry, IPI service with call function and TLB shootdown, NMI watchdog, affinity manager and queue spreading, latency histogram |
| stubs | done | none remain in `surface`; the only answers of `ERR_INTR_REMAP_NOT_SUPPORTED`, `ERR_INTR_NMI_WATCHDOG_UNSUPPORTED`, `ERR_INTR_FRED_UNSUPPORTED` and `ERR_INTR_WAKE_SOURCE_UNSUPPORTED` are capability rejections (a missing capability bit, an architecture without that source, no FRED flag, a descriptor that cannot wake) |

Blocked by the language (also in docs/std/language-feature-requests.md):

| Item | Blocker |
| :--- | :--- |
| asynchronous signal handlers | the `SA_RESTORER` return trampoline cannot be emitted; the synchronous forms (`irq_wait`, signalfd, awaiter) are complete |
| privileged instructions: `cli` `sti` `hlt` `lidt` `wfi` `mrs` `msr` `csrr` `csrw`, `cpuid`, `rdmsr` | no intrinsic; the hosted halt uses signals, MSRs and MMIO go through the device files, system registers and CSRs are reachable only on the simulated bus |
| unwinding out of a faulting body | `isr_error_bridge_run_trap_guarded` runs the body and honours a trap the entry stub reports with `raise_trap`; a real asynchronous fault cannot be unwound |
| threads that run closures with captured state | `ThreadedIrqWorker` is a ring that the caller or a scheduler tick drains (`threaded_irq_worker_run`) |
| block bodied and nested closures | closures are single expressions here; the tests mutate captured state through function calls |
| `$handle[T]` returning forms | the async forms of the document are blocking calls with a status and an explicit timeout |
| `$stmac` and guard expressions | compiler |

Not done: nothing of the document's function list is left as a stub; the in memory model structs are fixed capacity (documented per part), and the three bare metal behaviours above (privileged instructions, real system registers, real CSRs) have no host test: they report through the simulated bus only.

Rigorous pass done earlier (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh. The parts added since carry small known answer tests; the rigorous pass over them is still open.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters irq_event | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `interrupts_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
