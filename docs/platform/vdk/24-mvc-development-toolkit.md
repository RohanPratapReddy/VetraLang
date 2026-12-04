# The `mvc` development toolkit (`vetra/vdk/vre/vlib/mvc/`)

Owner requirement (2026-12-04): a library for building firmware, boot loaders, kernels, operating systems and drivers, compiled by `mvc` and by
nothing else. Compiler: `vetra/vdk/tools/vetrac/mvc` (`docs/audit/minimal-systems-compiler.md`). State and what is left:
`docs/audit/build-queue.md`, section `mvc`.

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
| Failure | functions answer `bool` or a named status constant; a state that must not continue calls `panic`, which reports through a function the program registers and halts | no exceptions, no output assumed |
| `vetra/vdk/boot` | stays where it is and keeps working; portable pieces (verification, ELF reader, hand over record) move into the toolkit in a later step that moves each once and leaves no copy | release workflow, tests and documents name those paths |
| New `mvc` features | none until a module cannot be written without one; none so far | the compiler stays minimal |
| The user side of the operating system API | is the `mvc` user library (processes, threads, memory, files, streams, pipes, shared memory, readiness, signals); the toolkit holds the kernel side | assembly is admitted in user programs only inside that library, and the calls exist there already |
| Module variables | a module variable is passed as `&mut` only inside `$unsafe` (the borrow check); kernels keep their tables behind a raw pointer or open `$unsafe` where they hand them over | `mvc`'s rule |
| Signals | numbers and default effects in `core/signal_numbers` of the `mvc` libraries, one copy for both sides; kernel names that a user library also has start with `k` (`ksignal_`, `kprocess_`, `kpipe_`) so a test can hold both | |
| System call numbers | those of Linux on x86_64, also on the other architectures until the owner asks for their native numbering | B3 |
| Tests | `tests/vdk/vre/vlib/mvc/` (the path routes them to `mvc` in `testing.yml`): hosted programs, built with `--profile=kernel --link` where volatile access is involved, with imitation registers and tables; one test builds every facade for its profiles and targets | no emulator on the build host |
| Values from specifications | compared with published headers on the build host (Linux headers) where they cover the value; each module says what was compared and what was not | honest evidence |
| Other compilers | `tools/local_compile/check_library.sh` leaves `vlib/mvc` out; nothing in the workflows compiles it with `compl` | only `mvc` reads it |

## Owner checklist

The owner's list of what the toolkit must include, one row per item and sub part. States: **planned** (no code); **built** (compiles with `mvc`,
logic not exercised); **tested** (logic run on the build host, against imitations or with real Linux calls on the test's own processes and files);
every effect on hardware is **unproven**, including where the logic is tested. "toolkit" is this folder; "mvc libraries" are the compiler's own
`core`, `kernel` and `user` libraries; "boot" is `vetra/vdk/boot`.

| Item | Sub part | State | Where | Missing |
| :--- | :--- | :--- | :--- | :--- |
| Bootloader | UEFI loader, signature and hash verification, executable reader, hand over record | tested, unproven | boot `loader`, `verify`, `shared` | move into toolkit `boot/`; the owner's loader key; ARM64 and RISC-V; nothing booted |
| Bootloader | firmware tables (ACPI, device tree, SMBIOS) | planned | `firmware/` | all |
| Kernels | first kernel (entry, descriptor tables, fault reports, first calls, one program) | tested, unproven | boot `kernel` | a kernel composed from the toolkit |
| PIDs | numbers: allocation, reuse, numbers held by groups | tested | `kernel/processes` | sessions, thread numbers |
| Processes | parent and child, fork, program replacement, exit, wait, orphans, ended processes, groups | tested (bookkeeping) | `kernel/processes` | address space, files and registers behind fork and exec; spawn; waiting for stops; users and permission to signal; sessions and terminals |
| Processes | user side: fork, execute, wait | tested | mvc libraries `user/process` | spawn with files and signals set up |
| Threads | user threads, joined once | tested | mvc libraries `user/thread` | detach, thread signals, thread local storage |
| Threads | kernel tasks, semaphores, task mutex | tested (without privilege) | mvc libraries `kernel/scheduler`, `waiting` | threads inside a process, several processors |
| Scheduler | cooperative tasks: ready, yield, block, wake | tested (without privilege) | mvc libraries `kernel/scheduler` | preemption by timer, priorities and fairness, time accounting, several processors |
| System calls | table with Linux numbers, unknown calls, claims | tested | `kernel/system_calls` | calls bound to processes, files and signals |
| System calls | checked copies of program addresses | tested | `kernel/user_memory`; boot `kernel/space` | page faults while copying; several processors |
| System calls | entry and exit | built, unproven (x86_64) | mvc libraries `kernel/privilege`; boot `kernel` | ARM64, RISC-V |
| Virtual memory | frames, heap, map, translate, unmap (x86_64 tables) | tested (without privilege) | mvc libraries `kernel/frames`, `heap`, `paging` | regions per process, permission changes, page faults, demand paging, copy on write, mapping calls, swapping; ARM64 and RISC-V table encodings |
| Translation lookaside buffer | forgetting one page, reloading the root (x86_64) | built, unproven | mvc libraries `kernel/paging` | `space_unmap` does not forget the page itself: the caller has to; invalidation tied to every unmapping and permission change, address space identifiers, shootdown across processors; ARM64 and RISC-V |
| Interrupts | registration, masking, nesting limit, stuck lines, deferred work | tested | `kernel/interrupt_lines`, `deferred` | priorities |
| Interrupts | vector tables and entry (x86_64); old controller pair and timer | tested encodings, unproven | mvc libraries `core/interrupts`; boot `kernel/lines` | local and input output APIC, GIC, PLIC and APLIC, vectors on ARM64 and RISC-V |
| Privilege rings | segments and task state segment (x86_64) | tested encodings, unproven | boot `kernel/descriptors` | stacks per processor and for faults; in the toolkit |
| Privilege rings | into a program and back, checked return registers | tested checks; transitions unproven | mvc libraries `kernel/privilege`; `arch/x86_64/user_return` | ARM64 exception levels and RISC-V privilege modes |
| I/O | register bus, memory mapped registers | tested, unproven | `hardware/bus`, `mmio` | port bus, barriers per architecture |
| I/O | transfer segment lists and rings for devices | tested, unproven | `hardware/transfer` | address translation for devices (IOMMU), cache rules |
| I/O | byte ring, device file model, blocking and non blocking, interrupted waits | tested | `kernel/byte_ring`, `files` | readiness of many files, request queues, positions and control calls |
| Index nodes | index node table, numbers, links, reference counts | planned | `filesystem/` | all |
| File system | virtual file system layer, directories, path walk, permissions, mounting | planned | `filesystem/` | all |
| File system | block layer and block cache | planned | `filesystem/`, `drivers/` | all |
| File system | one concrete format on disk, with hostile image tests | planned (recommendation: ext2, read first, then write; values from `linux/ext2_fs.h` where readable) | `filesystem/` | all; boot reads a cpio archive today |
| File system | user side: files, directories, renaming, saving | tested | mvc libraries `user/handle`, `directory` | metadata, links, permissions |
| IPC | pipes | tested | `kernel/files`; mvc libraries `user/channel` | |
| IPC | FIFOs | planned | `filesystem/` | all |
| IPC | message queues, semaphores | planned (kernel tasks have semaphores) | `communication/` | queues; semaphores between processes |
| IPC | shared memory | user side tested; kernel planned | mvc libraries `user/channel` | named objects, kernel mapping |
| IPC | futex style waiting | user side tested; kernel planned | mvc libraries `user/lock` | kernel wait queues keyed by address, time limits |
| IPC | local sockets | planned | `communication/` | both sides |
| Comms | network sockets and the network path | planned (recommendation: frame, ARP, IPv4, UDP, then a virtio network driver, TCP last; parsers first with hostile input) | `network/` | all |
| Drivers | binding table | tested | `drivers/binding` | resources, hot removal |
| Drivers | serial port 16550, PCI configuration space | tested against imitations, unproven | `drivers/serial`, `pci` | message signalled interrupts, bridges |
| Drivers | interrupt controllers, timers, keyboard, frame buffer, RAM disk, virtio block and network | planned | `drivers/` | all |
| Daemons | start order by need, restart limits, shutdown with SIGTERM then SIGKILL | tested (decisions) | `services/supervision` | the program that makes the processes and sends the signals; readiness reports; logs |
| SIGTERM and SIGKILL | kernel signal state; SIGKILL and SIGSTOP cannot be caught or masked; delivery to numbers and groups | tested | `kernel/signals`, `processes` | building the handler frame in the program's memory |
| SIGTERM and SIGKILL | user side: handlers, masks, sending, waiting for a request to end | tested with real signals to own processes | mvc libraries `user/signal` | information records |
| SIGTERM and SIGKILL | order of a system shutdown | tested | `kernel/shutdown` | the actions themselves |

## Layout and state

State: **built** means it builds with `mvc` for the profiles named and its logic has a hosted test; hardware behaviour is **unproven** in every
case, because nothing here has run on a machine or an emulator. Test names are files of `tests/vdk/vre/vlib/mvc/`; `every_module_builds`
builds the facades for their profiles and targets.

| Folder or module | Contents | State |
| :--- | :--- | :--- |
| `core/` | bit fields, alignment, byte order, checked arithmetic, moving and filling ranges, spans, text into caller storage, panic | built: all but panic for every profile, panic for firmware and kernel on the three targets (`core_values`, `register_bus`) |
| `memory/` | arena and fixed block pool over caller storage | built, every profile (`memory_allocators`) |
| `hardware/` | register bus, memory mapped windows | built, firmware and kernel (`register_bus`); no device reached |
| `hardware/` | port bus | planned |
| `kernel/signals`, `kernel/shutdown` | signal state per process (posting, masks, order, handlers, stop and continue, copies), shutdown order | built (`kernel_signals`); building the handler frame is the kernel's and is planned |
| `kernel/interrupt_lines`, `kernel/deferred` | registration, nested masking, nesting limit, stuck lines, deferred work | built (`kernel_interrupts`); entry stubs and vector tables are those of the `mvc` core library on x86_64, other architectures planned |
| `kernel/user_memory`, `kernel/system_calls` | checks and copies of program addresses, system call table with Linux numbers and error values | built (`kernel_calls`); entry and exit on x86_64 are `system_install` of the `mvc` kernel library, other architectures planned |
| `kernel/` (rest) | virtual memory regions, translation invalidation, time, kernel wait queues | planned |
| `arch/x86_64/user_return` | the registers a return from a handler may bring back | built (`kernel_calls`) |
| `arch/x86_64/` (rest) | control and model specific registers, processor identification, descriptor and task tables, port bus, local and input output interrupt controllers | planned |
| `arch/arm64/`, `arch/riscv64/` | system registers, barriers, generic and platform interrupt controllers, timers, translation table encodings, system call entry | planned |
| `kernel/byte_ring`, `kernel/files` | ring of bytes, device file model with pipes | built (`input_and_output`) |
| `kernel/processes`, `services/supervision` | processes and numbers; service start, restart and shutdown | built (`processes_and_services`) |
| `hardware/transfer` | segment lists and descriptor ring order for devices | built (`input_and_output`) |
| `drivers/` | driver table, 16550 serial port, PCI configuration space | built (`drivers_serial_and_pci`) |
| `mvc` user library `clock`, `directory` | clocks, sleeping, reading directories, renaming, saving | built (`tests/vdk/tools/mvc/run/library_clock_and_directories`) |
| `drivers/` (rest) | interrupt controllers, timers, keyboard, frame buffer, block devices | planned |
| `firmware/` | ACPI tables, flattened device tree, SMBIOS | planned |
| `boot/` | hand over record, executable reader and verification, once moved from `vetra/vdk/boot` | planned |
| `mvc` user library `signal` | handlers with the way back from them, masks, sending to one process, waiting for a request to terminate | built, x86_64 Linux (`tests/vdk/tools/mvc/run/library_signals`, real signals to the test's own processes) |
| `mvc` user library, still missing | sockets, message queues, file metadata, signal information records | planned |

## Order of the pieces

Done: `core/`, `memory/`, `hardware/` bus and transfer lists; signals on both sides; interrupt lines and deferred work; user memory and system
call table; device file model and pipes; processes; service supervision; driver table, serial, PCI; user clocks and directories.

1. `filesystem/`: index nodes, virtual file system, block layer, ext2 with hostile images.
2. `kernel/`: virtual memory regions with translation invalidation; wait queues, futex, message queues, semaphores; preemptive scheduling.
3. `communication/` and `network/`: local sockets, then the network path.
4. `firmware/`: ACPI, then the device tree.
5. `arch/x86_64/`, then interrupt controllers and timers as drivers; keyboard, frame buffer, block devices.
6. `arch/arm64/`, `arch/riscv64/`.
7. `boot/`.
