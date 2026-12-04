# The `mvc` development toolkit (`vetra/vdk/vre/vlib/mvc/`)

Owner requirement (2026-12-04): a library for building firmware, boot loaders, kernels, operating systems and drivers, compiled by `mvc` and by
nothing else. Compiler: `vetra/vdk/tools/vetrac/mvc` (`docs/audit/minimal-systems-compiler.md`). State and what is left:
`docs/audit/build-queue.md`, section `mvc`.

## Scope rule

Owner, 2026-12-04: toolkit only, not the software. The folder holds types, structure layouts, constants, functions that encode, decode and
check, building blocks of data structures and algorithms, and register and table helpers that a program of its own composes. It holds no
complete or runnable product: no ready kernel, no scheduler loop that owns the machine, no finished file system, network stack, daemon, boot
loader, or driver that takes over a device by itself. Primitives work on storage and register interfaces the caller passes in; policy and
main loops are the caller's; there is no hidden global state and nothing starts by itself. Tests are small uses of the helpers, not
demonstration software.

Reduced or removed under the rule (what the first pass had built, or the second had started):

| Piece | Was | Is now |
| :--- | :--- | :--- |
| `kernel/shutdown` | the order of a system shutdown as a state machine | removed; `core/deadline` and `stop_step` of `services/rules` are the pieces |
| `services/supervision` | a supervisor with its own service table that decided every start, signal and shutdown | removed; `services/rules`: start rules, start limit, needs, the steps of stopping |
| `kernel/processes` | a process table with fork, execute, exit, wait, signals and groups | a record type and the rules: numbers, statuses, selection by a wait and by a signal, change of group, handing children on |
| `kernel/files` | device file model with transfers that waited, and built in pipes | the descriptor table over caller storage; it calls no driver and closes nothing. `kernel/pipes`: ring state and what one attempt answers |
| `kernel/interrupt_lines` | gave a stuck line up after a fixed count | the caller sets the count (none at the start) |
| `drivers/binding` | a driver registry that probed, attached, detached and stopped devices | device identities, matching, the next entry that fits |
| `drivers/serial` | a port object that started the port and waited to send | registers, divisor, divisor load, presence check, one attempt to send or receive |
| `core/panic` | module variables holding the report function | a report record the caller owns |
| file system (never committed) | a memory file system, a virtual file system with mounts and path walk, a second extended file system reader | block device and cache, index node types and permission checks, path pieces, second extended layouts and checks over caller buffers |

## Choices

Each line is a recommendation that applies under the owner's standing instruction until the owner says otherwise.

| Question | Recommendation (applied) | Why |
| :--- | :--- | :--- |
| Relation to the libraries inside `mvc` (`core`, `kernel`, `user`) | the toolkit imports them and repeats nothing they have: ring buffer, bitmap, ports, interrupt table, timer, page tables, frames, heap, scheduler, spin lock, and on Linux the whole user library. One exception: the copy and fill of the `core` and `user` libraries share a name and cannot be in one program, so the toolkit has `region_move` and `region_fill` of its own | one copy of each; moving them out of the compiler's folder would change what the profiles admit and is a separate step |
| Facades | one `vpi.vtra` per folder, none over the whole toolkit; per architecture folders are imported only by programs for that architecture | module names share one flat namespace and assembly of one target does not build for another |
| Names | every name starts with a word of its module (`arena_`, `span_`, `uart_`, `pci_`) | the flat namespace |
| Types | `int8`..`uint64`, `usize`, `bool`, `ptr`; no floating types | `mvc`'s names; kernels and firmware build without floating point |
| Objects of the library | passed as `&mut T` or `&T`, so the borrow check covers them; raw pointers only for byte ranges, registers and the records of function pointers (a function with reference parameters cannot be a value in `mvc`) | strictest checking `mvc` has |
| Untrusted bytes (tables, packets, device memory) | read only through a span: a base and a length, every read checked, a failed read marks the span and answers zero | no offset arithmetic at the call sites |
| Device registers | drivers take a register bus: a record of read and write functions and a context. Ready implementations: memory mapped (volatile, bounds and alignment checked) and, on x86-64, ports. Tests supply imitations | side effects of registers can be imitated in a hosted test; costs one indirect call per access |
| Memory | allocators only over storage the caller names; no hidden allocation anywhere | firmware has no heap; the same allocator serves all profiles |
| Failure | functions answer `bool` or a named status constant; a state that must not continue calls `panic`, which reports through a function held in a record of the caller and halts | no exceptions, no output assumed |
| `vetra/vdk/boot` | removed on the owner's instruction (2026-12-04) after its reusable helpers moved into the toolkit; the history up to 7c9b28f16 holds it | the owner: "we are just building helpers and developer toolkits not actual kernels or bootloader" |
| New `mvc` features | none until a module cannot be written without one; none so far | the compiler stays minimal |
| The user side of the operating system API | is the `mvc` user library (processes, threads, memory, files, streams, pipes, shared memory, readiness, signals); the toolkit holds the kernel side | assembly is admitted in user programs only inside that library, and the calls exist there already |
| Module variables | a module variable is passed as `&mut` only inside `$unsafe` (the borrow check); kernels keep their tables behind a raw pointer or open `$unsafe` where they hand them over | `mvc`'s rule |
| Signals | numbers and default effects in `core/signal_numbers` of the `mvc` libraries, one copy for both sides; kernel names that a user library also has start with `k` (`ksignal_`) so a test can hold both | |
| System call numbers | those of Linux on x86_64, also on the other architectures until the owner asks for their native numbering | B3 |
| Tests | `tests/vdk/vre/vlib/mvc/` (the path routes them to `mvc` in `testing.yml`): hosted programs, built with `--profile=kernel --link` where volatile access is involved, with imitation registers and tables; one test builds every facade for its profiles and targets | no emulator on the build host |
| Values from specifications | compared with published headers on the build host (Linux headers) where they cover the value; each module says what was compared and what was not | honest evidence |
| Other compilers | `tools/local_compile/check_library.sh` leaves `vlib/mvc` out; nothing in the workflows compiles it with `compl` | only `mvc` reads it |

## Owner checklist

The owner's list of what the toolkit must include, one row per item and sub part. States: **planned** (no code); **built** (compiles with `mvc`,
logic not exercised); **tested** (logic run on the build host, against imitations or with real Linux calls on the test's own processes and files);
every effect on hardware is **unproven**, including where the logic is tested. "toolkit" is this folder; "mvc libraries" are the compiler's own
`core`, `kernel` and `user` libraries.

| Item | Sub part | State | Where | Missing |
| :--- | :--- | :--- | :--- | :--- |
| Bootloader | hash and signature checks, executable and archive readers, hand over record and command line, filling from UEFI answers, UEFI layouts | tested against made up input; UEFI layouts unproven | `verify/`, `formats/`, `handover/`, `firmware/uefi_tables` | ARM64 and RISC-V firmware interfaces |
| Bootloader | firmware tables: ACPI root pointer, table headers, root tables, interrupt controller and PCI configuration tables; flattened device tree | tested against tables built by the test, and damaged ones | `firmware/acpi_tables`, `acpi_platform_tables` (fixed table, ARM64 and RISC-V entries), `system_description` (SMBIOS), `device_tree` | other ACPI tables (timers) |
| Kernels | descriptor tables, fault names, protection bits, page tables, control and model specific registers, processor identification | tested encodings; identification run on the host; privileged moves unproven | `arch/x86_64/` | vector and entry helpers, per processor data |
| PIDs | numbers: choosing a free one, numbers held by groups | tested | `kernel/processes` | thread numbers |
| Processes | rules of parents and children, statuses, what a wait and a signal select, groups, orphans | tested | `kernel/processes`, `sessions` (sessions, joining a group, permission to signal, stopped and continued statuses) | helpers for address spaces, files and registers behind fork and exec; controlling terminals |
| Processes | user side: fork, execute, wait | tested | mvc libraries `user/process` | spawn with files and signals set up |
| Threads | user threads, joined once | tested | mvc libraries `user/thread` | detach, thread signals, thread local storage |
| Threads | kernel tasks, semaphores, task mutex | tested (without privilege) | mvc libraries `kernel/scheduler`, `waiting` | threads inside a process, several processors |
| Scheduler | cooperative tasks: ready, yield, block, wake | tested (without privilege) | mvc libraries `kernel/scheduler` | several processors |
| Scheduler | pieces of a preemptive scheduler: priority run queues, time slices, preemption question, weighted fair arithmetic | tested | `kernel/run_queues` | timer and context switch are the program's; accounting records; several processors |
| System calls | table with Linux numbers, unknown calls, claims | tested | `kernel/system_calls` | calls bound to processes, files and signals |
| System calls | checked copies of program addresses | tested | `kernel/user_memory`, `arch/x86_64/page_tables` | page faults while copying; several processors |
| System calls | entry and exit | built, unproven (x86_64) | mvc libraries `kernel/privilege` | |
| System calls | saved frames, vector table and trap entry, the way back, context switch, call convention (ARM64, RISC-V) | frame places tested; instructions assembled only | `arch/arm64/trap_entry`, `arch/riscv64/hart_entry` | floating registers; nested traps on RISC-V |
| Virtual memory | frames, heap, map, translate, unmap; table pools, large pages, one to one ranges, program pages, unmapping and permission changes (x86_64) | tested (without privilege) | mvc libraries `kernel/frames`, `heap`, `paging`; `arch/x86_64/page_tables`; encodings in `arch/arm64/table_descriptors`, `arch/riscv64/table_entries` | freeing empty tables; walking and mapping helpers for ARM64 and RISC-V |
| Virtual memory | areas of an address space: add, remove, protect, free gap, answer to a fault | tested against a table of pages | `memory/areas` | helpers for demand paging, copy on write and swapping |
| Translation lookaside buffer | record of stale pages demanded by unmapping and permission changes; removal in the `mvc` library names what forgets the page | tested | `memory/translation`; `arch/x86_64/page_tables`; mvc libraries `kernel/paging` | |
| Translation lookaside buffer | address space identifiers in rounds; shootdown record over atomics | tested on one processor | `memory/translation`, `memory/shootdown` | never run between processors; keeping running spaces across a round is the program's |
| Translation lookaside buffer | `invlpg`, `invpcid`, control register 3 and its identifier values (x86_64) | encodings tested by disassembly and header values; unproven | `arch/x86_64/translation_registers`; `arch/arm64/system_registers`; `arch/riscv64/status_registers` | |
| Interrupts | registration, masking, nesting limit, stuck lines, deferred work | tested | `kernel/interrupt_lines`, `deferred` | priorities |
| Interrupts | vector tables and entry (x86_64); old controller pair and timer writes | tested encodings, unproven | mvc libraries `core/interrupts`; `arch/x86_64/legacy_interrupts` | |
| Interrupts | local and line controllers (x86_64 APIC): registers, commands, line entries, timer start | tested over memory and imitations, unproven | `arch/x86_64/local_controller`, `io_controller`; `drivers/pci_messages` | interrupt remapping |
| Interrupts | general controller (ARM64 GIC), platform, core and advanced controllers (RISC-V); syndrome and cause reading, vector places, return checks | tested over memory, unproven | `arch/arm64/general_controller`, `exceptions`; `arch/riscv64/platform_controllers`, `traps` | interrupt translation service; message controller |
| Privilege rings | segments and task state segment (x86_64), SMEP and SMAP | tested encodings, unproven | `arch/x86_64/descriptors`, `protections` | per processor data |
| Privilege rings | into a program and back, checked return registers | tested checks; transitions unproven | mvc libraries `kernel/privilege`; `arch/x86_64/user_return` | changing exception level below EL1; RISC-V machine mode entry |
| I/O | register bus, memory mapped registers, port bus (x86_64) | bus tested, ports unproven | `hardware/bus`, `mmio`; `arch/x86_64/port_bus`; `hardware/barriers` (barriers between memory and devices, three targets, disassembly only) | cache maintenance for memory not coherent with a device |
| I/O | transfer segment lists and rings for devices | tested, unproven | `hardware/transfer` | address translation for devices (IOMMU), cache rules |
| I/O | byte ring, descriptor table of open files | tested | `kernel/byte_ring`, `files` | readiness of many files, request queues, positions |
| Index nodes | node types, attributes, links count; second extended index nodes | tested | `filesystem/nodes`, `second_extended` | reference counted node cache helpers |
| File system | permission checks, names and paths, symbolic link splicing | tested | `filesystem/nodes`, `paths` | mount table helpers; the name space itself is the program's |
| File system | block device record and block cache | tested | `filesystem/block` | request queues |
| File system | master boot record and GUID partition table reading with checksums | tested against bytes written by `sfdisk` and damaged copies | `filesystem/partitions` | following extended partitions; writing tables |
| File system | second extended layouts and checks, hostile images; reads `mke2fs` images | tested | `filesystem/second_extended` | helpers for writing (bitmaps, new inodes and records) |
| File system | user side: files, directories, renaming, saving | tested | mvc libraries `user/handle`, `directory` | metadata, links, permissions |
| IPC | pipes | tested | `kernel/pipes`; mvc libraries `user/channel` | |
| IPC | FIFOs: opening and closing the ends, then a pipe | tested | `kernel/pipes` | names in a file system are the program's |
| IPC | message queue store with priorities; counting permits and owned locks | tested | `kernel/message_boxes`, `permits` | named queues, notification; priority inheritance |
| IPC | shared memory | user side tested; kernel planned | mvc libraries `user/channel` | named objects, kernel mapping |
| IPC | futex style waiting: wait sets keyed by address with bits, requeue, time limits; checked read of the program's word; user side lock | tested | `kernel/wait_sets`, `futex`; mvc libraries `user/lock` | priority inheritance operations; several processors |
| IPC | local sockets: address as handed over, states of binding, listening, backlog, accepting, pairs, closing | tested | `communication/local_addresses`, `local_sockets`, `control_messages`; `kernel/files` (holding and receiving passed open files) | user side wrappers in the `mvc` user library |
| Comms | Ethernet with one tag, address resolution and neighbour table, IPv4 header, forwarding step and route choice, ICMP, UDP, TCP segment, options and window arithmetic; checksums | tested against published and own sums and damaged input; never on a wire | `network/` | network socket records; a virtio network queue layout |
| Comms | IPv6 header, extension walk and control messages; fragment reassembly; TCP connection states and retransmission timer | tested between records of the test, never against another implementation | `network/wide_internet_headers`, `fragments`, `connections`, `retransmission` | neighbour discovery; congestion control; out of order data |
| Drivers | matching drivers to devices | tested | `drivers/binding` | resource records |
| Drivers | 16550 serial registers and single operations, PCI configuration space | tested against imitations, unproven | `drivers/serial`, `pci`, `pci_messages` | bridges |
| Drivers | event timer registers and tick arithmetic, keyboard scan bytes, picture in memory, virtio split queue | tested against imitations, unproven | `drivers/event_timer`, `keyboard`, `frame_buffer`, `virtio_queue` | virtio feature agreement and packed queues |
| Drivers | disk controller structures: virtio block requests; NVM Express commands, completions, queue counting, data pointers, identify data; SATA AHCI headers, frames, scatter entries, identify data | tested over bytes, unproven | `drivers/virtio_block`, `nvm_express`, `sata_controller` | start and reset sequences; chained page lists; native command queueing |
| Daemons | start rules and limits, needs, steps of stopping with SIGTERM then SIGKILL, deadlines | tested | `services/rules`, `core/deadline` | readiness report formats; the daemon is the program's |
| SIGTERM and SIGKILL | kernel signal state; SIGKILL and SIGSTOP cannot be caught or masked; delivery to numbers and groups | tested | `kernel/signals`, `processes` | building the handler frame in the program's memory |
| SIGTERM and SIGKILL | user side: handlers, masks, sending, waiting for a request to end | tested with real signals to own processes | mvc libraries `user/signal` | information records |
| SIGTERM and SIGKILL | the steps of stopping one program | tested | `services/rules` | a system's shutdown order is the program's |

## Layout and state

State: **built** means it builds with `mvc` for the profiles named and its logic has a hosted test; hardware behaviour is **unproven** in every
case, because nothing here has run on a machine or an emulator. Test names are files of `tests/vdk/vre/vlib/mvc/`; `every_module_builds`
builds the facades for their profiles and targets.

| Folder or module | Contents | State |
| :--- | :--- | :--- |
| `core/` | bit fields, alignment, byte order, checked arithmetic, moving and filling ranges, spans, text into caller storage, panic, deadlines | built: all but panic for every profile, panic for firmware and kernel on the three targets (`core_values`, `register_bus`, `kernel_signals`) |
| `memory/` | arena and fixed block pool over caller storage; areas of an address space; stale translations and identifiers; shootdown (kernel and user profiles) | built (`memory_allocators`, `memory_areas`) |
| `hardware/` | register bus, memory mapped windows | built, firmware and kernel (`register_bus`); no device reached |
| `kernel/signals` | signal state per process (posting, masks, order, handlers, stop and continue, copies) | built (`kernel_signals`); helpers for the handler frame are planned |
| `kernel/interrupt_lines`, `kernel/deferred` | registration, nested masking, nesting limit, stuck lines, deferred work | built (`kernel_interrupts`); entry stubs and vector tables are those of the `mvc` core library on x86_64, other architectures planned |
| `kernel/user_memory`, `kernel/system_calls` | checks and copies of program addresses, system call table with Linux numbers and error values | built (`kernel_calls`); entry and exit on x86_64 are `system_install` of the `mvc` kernel library, other architectures planned |
| `kernel/wait_sets`, `futex`, `permits`, `message_boxes`, `run_queues` | waiting, futex pieces, permits and owned locks, message store, run queues | built (`kernel_waiting`) |
| `kernel/` (rest) | time keeping, per processor records | planned |
| `arch/x86_64/` | return registers, page tables, descriptors and task state, vector names, old interrupt controllers and timer, protection bits | built (`kernel_calls`, `page_tables`, `processor_tables`) |
| `arch/x86_64/` registers | control and model specific registers, processor identification, port bus, local and line interrupt controllers | built, kernel and firmware (`controllers_and_devices`) |
| `arch/arm64/` | translation table descriptors and control values, syndromes, vector places, general controller, system registers, barriers, invalidation, virtual timer | built, every profile (`arm_and_riscv_pieces`); instructions assembled only |
| `arch/riscv64/` | page table entries, causes, trap vector and return checks, platform, core and advanced controllers, status registers, fences, firmware calls | built, every profile (`arm_and_riscv_pieces`); instructions assembled only |
| `arch/arm64/trap_entry`, `arch/riscv64/hart_entry` | trap frames, entry and return, context switch | built (`entry_frames`); instructions assembled only |
| `arch/arm64/`, `arch/riscv64/` (rest) | per processor records, firmware interfaces of ARM64 | planned |
| `kernel/byte_ring`, `pipes`, `files` | ring of bytes, pipe state, descriptor table | built (`input_and_output`) |
| `kernel/processes`, `sessions`, `services/rules` | process and session rules; service rules | built (`processes_and_services`, `platform_description_and_sessions`) |
| `filesystem/` | block device and cache, index node types and permissions, paths, second extended layouts and checks, partition tables | built (`filesystem_pieces`, `second_extended`, `partition_tables`) |
| `communication/`, `network/` | local socket addresses, states and control messages; Ethernet, address resolution, IPv4 and IPv6, ICMP, UDP and TCP headers, checksums, neighbour table, route choice, fragments, connection states | built, every profile (`local_sockets`, `passing_over_sockets`, `network_headers`, `wide_headers_and_fragments`, `connection_states`) |
| `hardware/transfer` | segment lists and descriptor ring order for devices | built (`input_and_output`) |
| `drivers/` | driver matching, 16550 serial registers, PCI configuration space | built (`drivers_serial_and_pci`) |
| `mvc` user library `clock`, `directory` | clocks, sleeping, reading directories, renaming, saving | built (`tests/vdk/tools/mvc/run/library_clock_and_directories`) |
| `drivers/` devices | event timer, keyboard, frame buffer (every profile); virtio split queue (kernel and firmware, imported by itself) | built (`controllers_and_devices`) |
| `drivers/` disks and messages | virtio block, NVM Express, SATA AHCI structures; message signalled interrupts | built, every profile (`disk_controller_structures`, `platform_description_and_sessions`) |
| `firmware/` | UEFI layouts (x86_64); ACPI tables, SMBIOS and flattened device tree (every target) | built (`handover_record`, `firmware_tables`, `platform_description_and_sessions`) |
| `verify/`, `formats/`, `handover/` | digests, Ed25519 and detached signature checks; executable and archive readers; hand over record, command line, filling from UEFI answers | built (`signature_vectors`, `sealed_file`, `executable_file`, `archive_reader`, `handover_record`) |
| `mvc` user library `signal` | handlers with the way back from them, masks, sending to one process, waiting for a request to terminate | built, x86_64 Linux (`tests/vdk/tools/mvc/run/library_signals`, real signals to the test's own processes) |
| `operations/` | one function for each of 74 system jobs over a replaceable table; Linux numbers, other kernels never run ([`25-mvc-system-operations.md`](25-mvc-system-operations.md)) | built; x86-64 Linux calls run (`system_operations_files`, `system_operations_running`, `system_operations_imitation`), other targets compiled only |
| `mvc` user library, still missing | sockets, message queues, file metadata, signal information records | planned |

## Values checked against published text (2026-12-04)

Besides the headers of the build host: platform controller and core block offsets (Linux v6.12 `irq-sifive-plic.c`, `timer-clint.c`, the PLIC
specification), input output APIC window (`io_apic.c`), ARM64 translation control fields (`pgtable-hwdef.h`), GUID partition table layouts
(`block/partitions/efi.h`), keyboard replies and prefixes (`atkbd.c`), event timer period limit (`asm/hpet.h`). Unverified against any text read:
the keyboard echo reply, the pause key sequence and the shift codes around extended keys (`drivers/keyboard`).
The later additions name their sources in their headers; the NVM Express identify offsets and command layouts are those of the build host's
`linux/nvme.h`. The IPv6, TCP and timer rules follow the texts of RFC 8200, 4443, 9293 and 6298.

## Order of the pieces

Done: `core/`, `memory/`, `hardware/` bus and transfer lists; signals on both sides; interrupt lines and deferred work; user memory and system
call table; pipes and descriptor table; process and service rules; driver matching, serial, PCI; user clocks and directories; `filesystem/`;
the boot helpers (`verify/`, `formats/`, `handover/`, UEFI layouts, x86_64 tables); areas of address spaces, translation invalidation, waiting, message and scheduling structures; local
sockets and network headers (`communication/`, `network/`); ACPI tables and the device tree. All as helpers under the scope rule.

Found while building and fixed: an `$asm` block that names another target was left out of the build without a message, so a function made of
one did nothing there. `mvc` now refuses a function whose blocks are all for other targets (`unsupported_target`); the toolkit and the `mvc`
libraries put `@cfg` on their one architecture functions.

1. Gaps of the checklist above.
