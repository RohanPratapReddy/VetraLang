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
| Signals | numbers and default effects in `core/signal_numbers` of the `mvc` libraries, one copy for both sides; kernel names start with `ksignal_` so a test can hold both | |
| System call numbers | those of Linux on x86_64, also on the other architectures until the owner asks for their native numbering | B3 |
| Tests | `tests/vdk/vre/vlib/mvc/` (the path routes them to `mvc` in `testing.yml`): hosted programs, built with `--profile=kernel --link` where volatile access is involved, with imitation registers and tables; one test builds every facade for its profiles and targets | no emulator on the build host |
| Values from specifications | compared with published headers on the build host (Linux headers) where they cover the value; each module says what was compared and what was not | honest evidence |
| Other compilers | `tools/local_compile/check_library.sh` leaves `vlib/mvc` out; nothing in the workflows compiles it with `compl` | only `mvc` reads it |

## Layout and state

State: **built** means it builds with `mvc` for the profiles named and its logic has a hosted test; hardware behaviour is **unproven** in every
case, because nothing here has run on a machine or an emulator. Test names are files of `tests/vdk/vre/vlib/mvc/`; `every_module_builds`
builds the facades for their profiles and targets.

| Folder or module | Contents | State |
| :--- | :--- | :--- |
| `core/` | bit fields, alignment, byte order, checked arithmetic, moving and filling ranges, spans, text into caller storage, panic | built: all but panic for every profile, panic for firmware and kernel on the three targets (`core_values`, `register_bus`) |
| `memory/` | arena and fixed block pool over caller storage | built, every profile (`memory_allocators`) |
| `hardware/` | register bus, memory mapped windows | built, firmware and kernel (`register_bus`); no device reached |
| `hardware/` | port bus, direct memory access descriptors, input and output buffers | planned |
| `kernel/signals`, `kernel/shutdown` | signal state per process (posting, masks, order, handlers, stop and continue, copies), shutdown order | built (`kernel_signals`); building the handler frame is the kernel's and is planned |
| `kernel/interrupt_lines`, `kernel/deferred` | registration, nested masking, nesting limit, stuck lines, deferred work | built (`kernel_interrupts`); entry stubs and vector tables are those of the `mvc` core library on x86_64, other architectures planned |
| `kernel/user_memory`, `kernel/system_calls` | checks and copies of program addresses, system call table with Linux numbers and error values | built (`kernel_calls`); entry and exit on x86_64 are `system_install` of the `mvc` kernel library, other architectures planned |
| `kernel/` (rest) | processes and threads, virtual memory regions, files and directories with a device file model, blocking and non blocking paths, time, inter process communication | planned |
| `arch/x86_64/user_return` | the registers a return from a handler may bring back | built (`kernel_calls`) |
| `arch/x86_64/` (rest) | control and model specific registers, processor identification, descriptor and task tables, port bus, local and input output interrupt controllers | planned |
| `arch/arm64/`, `arch/riscv64/` | system registers, barriers, generic and platform interrupt controllers, timers, translation table encodings, system call entry | planned |
| `drivers/` | driver table and binding; 16550 serial; PCI enumeration and configuration; interrupt controllers, timers, keyboard, frame buffer, block devices (RAM disk, virtio) | planned |
| `firmware/` | ACPI tables, flattened device tree, SMBIOS | planned |
| `boot/` | hand over record, executable reader and verification, once moved from `vetra/vdk/boot` | planned |
| `mvc` user library `signal` | handlers with the way back from them, masks, sending to one process, waiting for a request to terminate | built, x86_64 Linux (`tests/vdk/tools/mvc/run/library_signals`, real signals to the test's own processes) |
| `mvc` user library, still missing | directories, clocks and sleeping, sockets, signal information records | planned |

## Order of the pieces

Done: `core/`, `memory/`, `hardware/` bus; signals on both sides; interrupt lines and deferred work; user memory and system call table.

1. `drivers/`: framework, serial, PCI.
2. `kernel/`: device file model with blocking and non blocking paths, processes, virtual memory regions, files and directories, time, pipes.
3. `mvc` user library: directories and clocks.
4. `firmware/`: ACPI, then the device tree.
5. `arch/x86_64/`, then interrupt controllers and timers as drivers; keyboard, frame buffer, block devices.
6. `arch/arm64/`, `arch/riscv64/`.
7. `boot/`.
