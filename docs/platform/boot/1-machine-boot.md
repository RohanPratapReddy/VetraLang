# VETRA MACHINE BOOT: FROM POWER ON TO USERSPACE

- **NOTE (status)**: PARTLY BUILT (section 14). A UEFI loader, its checks, the hand over record and the entry of a first kernel exist in `vetra/vdk/boot/`. No boot image of this design has ever been started: not on firmware, not in an emulator, not on hardware. BUILT means compiled and checked as far as section 12 says.
- **NOTE (rules)**: every choice is marked **REC** (recommendation). Under the owner's standing decision of 2026-12-04 a pass follows the recommendation unless it needs publishing, a step that cannot be undone, or is not a recommendation at all. Recommendations B1 to B16 are **accepted** on that basis (2026-12-04, section 13).
- **NOTE (related)**: code sealing [`../seal/`](../seal/1-overview-goals-and-threat-model.md); platform layering [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md); compiler bootstrap documents [`../../vetra/vetra-asm-self-hosting-bootstrap.md`](../../vetra/vetra-asm-self-hosting-bootstrap.md) and [`../../vetra/vetra-bootstrap-arch-x86-64.md`](../../vetra/vetra-bootstrap-arch-x86-64.md); `mvc` [`../../audit/minimal-systems-compiler.md`](../../audit/minimal-systems-compiler.md).

## Table of Contents

1. [Scope](#1-scope)
2. [The Chain](#2-the-chain)
3. [Supplied by Vetra, Taken from the Platform](#3-supplied-by-vetra-taken-from-the-platform)
4. [The UEFI Path](#4-the-uefi-path)
5. [The Legacy BIOS and Embedded Path](#5-the-legacy-bios-and-embedded-path)
6. [Hand Over Data](#6-hand-over-data)
7. [What `mvc` Compiles and What Is Missing](#7-what-mvc-compiles-and-what-is-missing)
8. [The `__boot__` Priority Kernel](#8-the-__boot__-priority-kernel)
9. [Image Verification](#9-image-verification)
10. [The Compiler Bootstrap Is a Separate Chain](#10-the-compiler-bootstrap-is-a-separate-chain)
11. [Targets, in Order](#11-targets-in-order)
12. [Testing on a Host without an Emulator](#12-testing-on-a-host-without-an-emulator)
13. [Choices](#13-choices)
14. [What Is Built](#14-what-is-built)

---

# 1. Scope

Booting a machine: the processor starts at its reset vector and ends with programs a person can use. This document says, for each stage, what Vetra supplies, what it takes from the platform, what is passed on, which parts `mvc` compiles, and how each part can be tested. It specifies no kernel: memory management policy, drivers, the system call surface and the shell are later documents.

# 2. The Chain

| Stage | Runs from | Does | Ends by |
| :--- | :--- | :--- | :--- |
| 0 power on | reset vector in firmware flash | processor defaults | the first firmware instruction |
| 1 firmware (UEFI or BIOS; a boot ROM on boards) | flash | memory initialisation, basic checks, device discovery, choice of a boot device | loading the boot loader and calling or jumping to it |
| 2 boot loader | a file or the first sector of the boot device | reads the kernel from storage, checks it, collects the machine description, sets the processor mode | the kernel entry, firmware services closed |
| 3 operating system kernel | memory | page tables, descriptor and interrupt tables, interrupt controller, timers, memory management, drivers; then the priority kernels | the first user program |
| 4 userspace | memory, unprivileged | shell or desktop, services | never |

# 3. Supplied by Vetra, Taken from the Platform

| Stage | Taken from the platform | Supplied by Vetra |
| :--- | :--- | :--- |
| 0, 1 | reset behaviour, memory training, vendor firmware, its boot manager and its signature checks | nothing on PCs and servers. **REC B1**: start at UEFI and do not replace vendor firmware. Replacing it needs per board memory training and vendor data that this project neither has nor can test. The `firmware` profile of `mvc` serves boards whose first code is the project's own (small microcontrollers, soft cores). |
| 2 | UEFI boot services (files, memory map, graphics mode) or BIOS calls | the loader. **REC B2**: one own UEFI application as the loader; no third party boot loader protocol as the primary path. |
| 3 | nothing at run time | the kernel; its parts that exist are the `mvc` kernel library (frames, heap, paging, privilege change, faults, context, scheduler, spin locks), x86-64 only, never run on hardware. |
| 4 | nothing | user programs. **REC B3**: the first kernel answers the Linux system call numbers that the `mvc` user library uses, so that the same program is testable on the build host and on the kernel. |

# 4. The UEFI Path

| Step | Content |
| :--- | :--- |
| entry | `efi_main(image handle, system table)` in the Microsoft x64 convention. BUILT: `@abi("win64")` |
| firmware services | tables of function pointers in the same convention, described as `mvc` structures. BUILT: `@abi("win64")` on function pointer fields. Names passed to firmware are 16 bit characters: arrays of `uint16` (there is no wide text literal) |
| file | PE32+ with subsystem 10 and base relocations. BUILT: `--profile=firmware --format=efi`; GNU `ld` writes it. Linked from one `mvc` unit; other objects are refused |
| stack | the firmware's. `mvc` inserts no call into a run time |
| loading the kernel | the loader opens the kernel file through the file protocol, verifies it (section 9), copies it to the pages it allocated |
| leaving firmware | get the memory map, call exit boot services, retry once if the map changed, then switch to the kernel's own page tables and stack with `$asm` and jump |

**REC B4**: the kernel is an ELF file built by `mvc` with a linker script (higher half) and the loader reads its program headers. The loader's ELF reader is ordinary code and can be tested on the host.

# 5. The Legacy BIOS and Embedded Path

| Part | Content |
| :--- | :--- |
| sector 0 (512 bytes, ending `55 AA`) | raw assembly. **REC B5** (owner requirement): `mvc` generates no 16 bit code and this sector is never compiler output |
| second assembly part | every BIOS call has to happen in 16 bit mode, before the switch: reading further sectors, the E820 memory map, the video mode, enabling the A20 line. That does not fit in 512 bytes with the switch, so sector 0 loads a second part written in the same assembly |
| mode switch | `mvc` compiles 64 bit code only on x86, so the assembly sets up identity page tables and enters long mode. A 32 bit second stage is not possible with `mvc` |
| stage 2 | `mvc`, `--profile=firmware --format=binary -T script`: a flat image at a fixed address, entry first. BUILT. It starts with a `@naked` function that sets the stack, clears the zeroed memory between two script symbols and calls ordinary code |
| after stage 2 loads | it needs either everything already in memory (the assembly part read it with BIOS calls) or a disk driver of its own. **REC B6**: the assembly part loads the whole kernel below 1 MiB in real mode while it fits; a driver in stage 2 only when it no longer does |
| boards without a BIOS | the same flat or ELF image at the address the boot ROM or flash expects; the vector table is a `@section` constant (BUILT) |

**REC B7**: UEFI first; the BIOS path only when a machine that needs it exists. It carries the most assembly and the least that can be tested here.

# 6. Hand Over Data

Between firmware and loader: what the firmware defines (UEFI: image handle and system table; BIOS: the drive number in `DL`, everything else asked for by calls).

**REC B8**: one record from loader to kernel, the same for both paths, a `@repr(C)` structure with a version, passed as the first argument (x86-64: `RDI`) with interrupts off, long mode on and the loader's page tables mapping the record, the kernel and all memory it names.

| Field | Content |
| :--- | :--- |
| magic, version, size | refusal of a loader that does not match |
| memory map | count and entries of base, length, kind (free, firmware, reclaimable, device, kernel, loader data), sorted and without overlap |
| kernel image | physical base, virtual base, length |
| initial files | base and length of an archive holding the first user programs, or zero |
| command line | base and length of bytes |
| console | frame buffer (base, width, height, pitch, pixel format) and/or serial port, zero when absent |
| platform tables | address of the ACPI root pointer (PC) or of the device tree (boards) |
| entropy | 32 bytes from the firmware's generator and a flag saying whether it existed; the seed `__boot__` needs |
| verification | which key verified the kernel, its release counter, the digest of the image; zero and a flag when nothing was verified |

The kernel copies what it keeps before it reuses loader memory.

BUILT: `shared/handover.vtra`, version 1: the magic bytes `HANDOVER`, 248 bytes, memory entries of 24 bytes (at most 1024), and `handover_check`, which refuses a wrong shape, an unsorted or overlapping map and a map without the kernel's entry. The loader fills every field except the device tree.

| Field | Where the loader takes it from | Covered by the signature |
| :--- | :--- | :-: |
| kernel | `\vetra\kernel.elf` | yes |
| initial files | `\vetra\initial.bin`, at most 64 MiB; zero when the volume has none | yes |
| command line | `\vetra\command.txt`, at most 4096 bytes of printable characters, spaces, tabs and line ends; zero when the volume has none | yes |
| serial port | the word `serial=0x...` of the command line (`0x1` to `0xFFF8`); zero without one. Two such words or another value refuse the boot | through the command line |
| frame buffer | the current mode of the graphics output protocol, for 32 bit pixels red first (format 1) or blue first (format 2); zero without the protocol or for a bit mask or block transfer only mode. A description that cannot be right (no or unaligned base, no width or height, a line shorter than the width, a buffer smaller than its lines) refuses the boot | no: it is what the firmware says |
| memory map, ACPI root, entropy | firmware services | no |

**The archive of the initial files** (B8; the format was not named, so this is the recommendation, taken under the standing instruction): the cpio format "newc", which the usual host tool writes (`cpio -o -H newc`), so that no tool of Vetra's own is needed to make a boot volume. The loader signs nothing into it and does not read it: the signature covers the whole file. The first kernel starts the file named `init`. Its reader takes an archive only when the whole of it is well formed: the magic `070701` (the formats with checksums and the old ones are refused), thirteen numbers of eight hexadecimal digits with a zero checksum, names of 1 to 255 bytes closed by their only zero, zeros as padding to multiples of four, at most 1024 files before the closing entry `TRAILER!!!`, which has no content, and only zeros after it; `init` exactly once and a regular file. Other files are not looked at further. Refusals are named `ERR_ARCHIVE_...`.

Memory above 4 GiB (B8): beside the first 4 GiB and the kernel, the page tables map one to one every range of the record and the frame buffer, in 2 MiB pages, writable and never run. A 2 MiB page can reach past the range it carries. The table pool is sized from a memory map taken before the final one, with a few dozen pages to spare; a range at or above 128 TiB (`ERR_LOADER_MEMORY_TOO_HIGH`), a need of more than 4096 table pages (`ERR_LOADER_MEMORY_TOO_LARGE`) and a pool that does not suffice for the final map (`ERR_LOADER_NO_TABLES`) refuse the boot. Nothing sets cache attributes: device ranges rely on the range registers the firmware programmed.

# 7. What `mvc` Compiles and What Is Missing

| Part | `mvc` | Missing |
| :--- | :--- | :--- |
| UEFI loader | `@abi("win64")`, `--format=efi`, structures, pointers, volatile, `$asm`, `@cfg`; BUILT with them (section 14) | none known for the loader as designed |
| BIOS stage 2 | `--format=binary`, `@naked`, `@section`, linker scripts | the 16 bit assembly (outside `mvc`, by design) |
| kernel | `kernel` profile, `@interrupt`, `--code-model`, `--pic`, kernel library; BUILT: the entry, descriptor and interrupt tables with fault reports, the first system calls, memory for one user program with checks on its addresses, setup of the old interrupt controller pair and the interval timer | the local and input output interrupt controllers, timer calibration, secondary processors, drivers, memory management beyond handing out pages, a second program and scheduling |
| freestanding startup | none: the program writes its entry as a `@naked` function | **REC B9**: no automatic startup code in the compiler. The entry (stack, zeroed memory, switching units off with `processor_units_off`, relative relocations of a `--pic` image) is a small source file of the kernel or loader |
| linker control | `-T`, `--entry` (any symbol; no `main` is asked for; an absent entry is an error), `@section`, `@used`, `@weak`, objects beside the unit (ELF), `--gc-sections` for ELF, `.efi` and (x86-64) flat images | none known |
| nothing hidden | no stack protector, no call into a support library; stack probes only by `--stack-probe` (inline) | stack overflow detection is the program's: guard pages in the kernel's own tables, a separate stack for the fault, sizes chosen to fit |
| debugging | `-g`: line table and functions (DWARF) in ELF objects and images and in `.efi`; the code does not change. A flat image has none: its ELF twin from the same script with `-g` has the same bytes and the symbols, which a debugger loads at the load address. An `.efi` is loaded where the firmware chooses: the loader prints its base so that the symbols can be moved | variable and type descriptions, call frame tables; nothing has been tried with a debugger |
| image formats | ELF object, ELF image, PE32+ `.efi` (x86-64), flat binary | PE for other processors; device specific flash formats (made by outside tools from the ELF) |
| processors | x86-64; ARM64 and RISC-V 64 objects (never executed); kernel library for x86-64 only | 16 and 32 bit x86 (not planned); the privileged parts of the library for ARM64 and RISC-V |

Floating point and vector units are not used by firmware or kernel code at all: the profiles refuse `--float=scalar`.

# 8. The `__boot__` Priority Kernel

The owner's open question: what `__boot__` should do for compiler booting. Today (`vetra/vdk/tools/vetrac/kernels/priority/__boot__`) it is the ring zero boot of the priority kernels: it boots `__pipeline__`, then `__vctrl__`, once, publishes their entries and answers status. It is compiled by `compl`, in the full language, as part of a program that already runs.

| Question | Answer |
| :--- | :--- |
| Is it a boot loader or machine startup? | No. It assumes memory, a stack, a language run time and callable code. |
| Where is it in the machine chain? | The end of stage 3: the operating system kernel calls `boot_boot(seed)` once, after memory and interrupt tables are up and before the first user program, with the entropy of the hand over record as the seed. |
| What does compiler booting need from it? | Nothing. A compiler is built by the chain of section 10 on a running system. |
| What would bring it to bare metal? | A freestanding target of the compiler that compiles the priority kernels. `compl` has no firmware or kernel profile and `mvc` cannot read the language those kernels are written in. That is where the work lies, not in `__boot__`. |

**REC B10**: keep `__boot__` as it is, with exactly this meaning ("start the priority kernels"), and add no firmware, loading, verification or device work to it. Those belong to the loader and the operating system kernel, which are `mvc` programs. The kernel itself belongs to the compiler's owners and is not edited by boot work.

# 9. Image Verification

| Link of the chain | Who checks | With |
| :--- | :--- | :--- |
| firmware to loader | the platform's secure boot, when the owner of the machine enables it | the platform's own signature format on the `.efi`. Vetra produces none. **REC B11**: signing the loader for secure boot is a deployment step with the machine owner's keys and outside tools; the design must also boot with secure boot off and say so on the console |
| loader to kernel and initial files | the loader | **REC B12**: the sealing set in mode `sign`: the ordinary kernel file plus a detached signature (`.vsig`), suite 1 (Ed25519 over the manifest, SHA-256 of the file), public key built into the loader. Not mode `seal`: a loader that decrypts needs a private key on the boot medium, which protects nothing |
| rollback | the loader | the release counter of the signed manifest against the highest one stored in a firmware variable; when that value cannot be read or kept, nothing is started (below) |
| failure | the loader | **REC B13**: fail closed: print the error name and stop. No unsigned fallback; a development build of the loader is a different binary that says so |
| kernel to user programs | the kernel | the digests of the initial files are covered by the same manifest; later loading is the business of the runtime's verification |

BUILT: SHA-256 and SHA-512 (`verify/digest.vtra`), strict Ed25519 verification (`verify/signature.vtra`: canonical `S`, canonical `A` and `R`, both on the curve and of large order, equation without the cofactor) and the check of the detached file over the kernel, the initial files and the command line (`verify/detached.vtra`). Product code verifies only; nothing in `vetra/vdk/boot/` signs.

Where the sealing set said nothing about such a file, the loader's readings are **accepted as recommendations** (2026-12-04). They are written down as a profile in [`../seal/3-container-format.md`](../seal/3-container-format.md) Section 8.4, with what a sealing tool has to build to write a `.vsig`. In short: metadata block and trailer only; one publisher signature; section id 1 the kernel, 2 the initial files, 3 the command line; every file present has to be signed and every signed file present; product `vetra.boot.kernel`; no expiry; the key built into the loader.

**Missing**: the sealing tools do not produce a detached container (the encryption tool refuses detached containers and external sections), so the only files this check has read were made by its own tests.

**The development loader** (B13) is `development/main.vtra`: a UEFI application of its own, built as `loader_unverified.efi`, that takes any files, prints `DEVELOPMENT LOADER: NOTHING IS VERIFIED` at its start and before leaving the firmware, hands over a record that says nothing was verified, and leaves the release counter alone. The release loader does not import it, and the release workflow removes the folder from the package and refuses to package it or a `loader_unverified` file. The source archives that the hosting site makes of the repository still contain the source.

The release counter lies in the variable `VetraReleaseCounter` under an identifier chosen by the loader, readable and writable only before the kernel starts. It is not an authenticated variable: it protects against an old release only as far as the platform protects its variables. It is raised after verification and before the firmware is left, so a verified release that then fails to start still bars older ones.

It fails closed (vulnerability finding VF-41, 2026-12-04). The only answers accepted are "not found" (no release has been counted yet) and a variable of exactly eight bytes with exactly the attributes the loader writes (non volatile, boot service access): another size or other attributes, those of a variable a running system could have made among them, is `ERR_LOADER_COUNTER_FOREIGN`; every other answer, that of a firmware without variables included, is `ERR_LOADER_COUNTER_UNREADABLE`. A newer release whose counter cannot be stored, or does not read back as stored, is not started (`ERR_LOADER_COUNTER_NOT_STORED`). The other way, to start and state in the record that rollback is not protected, was not taken: nothing would act on the statement. So a machine whose firmware cannot keep the counter does not start a verified release, and a foreign variable has to be removed by the machine's owner. The development loader reads the counter the same way and never stores it.

`loader/trusted_key.vtra` holds thirty two zero bytes, which no signature can match: as it stands in the repository the loader refuses every kernel. Choosing a key is the owner's step.

# 10. The Compiler Bootstrap Is a Separate Chain

| Step | Content | State |
| :--- | :--- | :--- |
| assembly seed | `vetra/vdk/tools/vetrac/seed`, assembled by the host assembler | BUILT, uses no vector or floating unit |
| `compl` | grown from the seed (`vcmd/build_compl.sh`) | BUILT |
| `mvc` | built by `compl`, then twice by itself, byte identical | BUILT |
| back again | `mvc` builds the `compl` core, which builds full `compl`, identical to the seed route | BUILT |

These are hosted programs: they need files, memory and process calls of a running operating system. No compiler runs during a machine boot.

The two chains meet in two places only: the build machine produces boot images (the toolchain's identity goes into the signed manifest, and equal source gives equal bytes), and, much later, a Vetra operating system that offers the system calls the seed and compilers use can run the compiler chain on itself. **REC B14**: do not shorten either chain into the other: no compiler in the loader, no machine startup in the seed.

# 11. Targets, in Order

| Order | Target | Notes |
| --: | :--- | :--- |
| 1 | x86-64 UEFI | all outputs exist; the kernel library is written for it |
| 2 | x86-64 legacy BIOS | only on need (REC B7) |
| 3 | ARM64 | UEFI on servers uses the platform convention (no `win64`), needs a PE writer or an outside conversion; boards take ELF or flat images. Needs the privileged library parts |
| 4 | RISC-V 64 | entered from the board's supervisor firmware with the processor number and the device tree; ELF or flat image |
| 5 | small boards | `firmware` profile from the reset vector |

# 12. Testing on a Host without an Emulator

The build host allows no emulator and no virtual machine. Nothing below starts an image.

| What | How | State |
| :--- | :--- | :--- |
| `.efi` structure | read the PE headers, section table, entry, subsystem, relocations; disassemble; two builds equal | BUILT (`tests/vdk/tools/mvc/run/boot_formats.vtra`); for the loader also that no eight bytes in it read as an address inside the linked image (`mvc/boot/images.vtra`) |
| flat image | compare with `objcopy` of the ELF twin, first bytes, addresses in data | BUILT (same test) |
| freestanding tool chain | no undefined symbols, no probe unless asked, dropped sections, debug sections beside unchanged code | BUILT (`tests/vdk/tools/mvc/run/toolchain.vtra`) |
| calling convention | hosted programs calling between `win64` and the system convention, with C on the other side | BUILT (`compare/win64.vtra`) |
| firmware calls of the loader | **REC B15**: the loader's logic takes the system table as an argument; a hosted test program builds a table of `@abi("win64")` functions that imitate the services over memory, and runs the loader code against it. The final jump is behind a function pointer the test replaces | BUILT (`tests/vdk/tools/mvc/boot/loader.vtra`): good boot with record, copied kernel and page tables read back, ranges above 4 GiB included; initial files, command line and frame buffer; refusals; every allocation and every read failing; the release counter's attributes, failing reads and failing or forgotten stores; the whole tree of tables walked for rights, also for kernels and switching code placed across 2 MiB borders and for the largest kernel; the development check |
| archive of the initial files | the reader against archives of the host's `cpio` and of a test writer: every wrong field, every shortened archive, every byte changed, random changes and noise, read against an unmapped page; a changed byte of a signed archive refused by the loader | BUILT (`mvc/boot/initial_archive.vtra`, `mvc/boot/images.vtra`) |
| kernel tables, fault report, command line words, interrupt controller and timer writes, choice of processor protections | encodings and port write lists built in memory and compared with the values the processor manuals and device data sheets give, as the writer knows them; the identification question also asked of the build host and held against `/proc/cpuinfo` | BUILT (`mvc/boot/kernel_tables.vtra`); nothing is loaded into a processor, written to a port or a control register, or entered |
| user memory and address checks | tables built in a block of the test: hostile addresses and lengths, each level without the present, user or write right, large pages, holes, 20000 random ranges against a plain list; pages taken from made up records | BUILT (`mvc/boot/user_memory.vtra`); the processor never sees the tables |
| system calls | the dispatch logic called directly against such tables, hostile pointers included | BUILT (`mvc/boot/system_calls.vtra`); the entry instruction path takes no part |
| the first user program | built, run on the build host (same call numbers), then taken into tables by the kernel's program loader and read back page by page; bad files, a region in use and every too small pool refused; once more in the tables the loader built for the real kernel | BUILT (`mvc/boot/user_program.vtra`, `mvc/boot/images.vtra`); never run under the first kernel |
| hash and signature | FIPS 180-4 examples, RFC 8032 tests 1 to 3, encodings strict verification refuses; the same pseudo random inputs hashed and signed by the standard library built by `compl` | BUILT (`mvc/boot/vectors.vtra`, `tests/vdk/tools/boot/library_agreement.vtra`) |
| kernel file and detached signature readers | good file, every wrong field, every shortened file, random changes; input copied against an unmapped page; one changed bit in any byte of a signature file refused | BUILT (`mvc/boot/kernel_file.vtra`, `mvc/boot/sealed_file.vtra`) |
| the boot programs | both loaders and the kernel built, PE headers and disassembly read (the release loader holds nothing of the development one); the kernel file the linker wrote is signed with a published test key and taken by the loader's logic up to the jump | BUILT (`mvc/boot/images.vtra`) |
| files of a trial boot | made with a key drawn from the system's random source, checked with the loader's verification | BUILT (`mvc/boot/trial_files.vtra`) |
| kernel data structures | hosted tests (frames, heap, paging structures) | BUILT for the library |
| machine startup, mode switch, tables, interrupts, drivers | only a machine or a system emulator. **REC B16**: a system emulator with UEFI firmware on a GitHub runner, started by the owner (publishing and workflow runs are not a pass's decision), then real hardware over a serial line | workflow written, **never started** (`.github/workflows/boot-trial.yml`, section 14) |

# 13. Choices

All accepted on 2026-12-04 under the standing instruction to follow the recommendation.

| Id | Recommendation (accepted) | State |
| :--- | :--- | :--- |
| B1 | start at UEFI; keep vendor firmware | followed |
| B2 | own UEFI application as the loader | built, never run on firmware |
| B3 | first kernel answers the Linux system call numbers the user library uses | partly: `write` (to the console), `exit` and `exit_group`; every other number is answered as not implemented. The one address a call takes, the buffer of `write`, is checked against the program's tables and copied |
| B4 | kernel is an ELF file loaded by the loader | built |
| B5 | sector 0 and every 16 bit step in raw assembly | nothing to build before B7 changes |
| B6 | the BIOS assembly loads the whole kernel while it fits | nothing to build before B7 changes |
| B7 | BIOS path only on need | followed: no BIOS path |
| B8 | one versioned hand over record | built; memory the map names above 4 GiB is mapped, and the initial files are a cpio `newc` archive whose file `init` the first kernel starts (section 6) |
| B9 | no automatic startup code in the compiler | followed: `kernel/entry.vtra` |
| B10 | `__boot__` stays "start the priority kernels" | followed: not edited |
| B11 | secure boot signing is a deployment step | the loader reports secure boot on, off or unknown |
| B12 | detached signature of the sealing set for the kernel and initial files | the check is built for the kernel, the initial files and the command line; no tool writes the file |
| B13 | verification fails closed | built, the release counter and the separate development loader included (section 9) |
| B14 | compiler bootstrap and machine boot stay separate | followed |
| B15 | hosted imitation of the firmware tables for loader tests | built |
| B16 | emulator runs on a runner when the owner starts them, then hardware | workflow written (manual start only), never run; no hardware |

# 14. What Is Built

All of it is compiled by `mvc`. The folder is `vetra/vdk/boot/`, beside `engines`, `lookups` and `tools`, and outside the compiler's `kernels`. Only the kernel's units import from the `mvc` libraries (`core/interrupts`, `core/ports`, `core/timer`, `core/units`, `kernel/privilege`); the user program imports the `mvc` user library.

| File | Content |
| :--- | :--- |
| `verify/digest.vtra`, `verify/signature.vtra`, `verify/detached.vtra` | section 9 |
| `shared/handover.vtra`, `shared/command.vtra` | section 6; the words of the command line, read by loader and kernel |
| `loader/firmware.vtra` | the UEFI structures and identifiers the loader uses |
| `loader/executable.vtra` | the kernel file reader: at most 16 loaded segments on pages of their own in rising order in the top 2 GiB, at most 64 MiB, entry in code; written and run together, dynamic linking, thread storage and a running stack refused |
| `loader/tables.vtra` | 4 level page tables with no entry that allows both writing and running (VF-43). The first 4 GiB one to one, writable and not run, in 2 MiB pages except where 4 KiB pages are needed: the pages of the code that switches to these tables (256 bytes from its start) are run and not written, and the pages of the kernel have through this second address no more than their segment, never running. The kernel at its linked addresses with the rights of its segments; higher ranges one to one, written, not run. The first kernel keeps these tables; its page tables themselves stay writable through the one to one map |
| `loader/load.vtra` | `loader_run(image, system table, plan)`: report secure boot, read the boot files and `kernel.elf.vsig`, check them before looking into any, load, record, tables, leave the firmware (once more if the map changed), call the jump. Any failure prints its name and returns without starting anything. The check, a notice and the jump come from the caller |
| `loader/enter.vtra` | the real jump in assembly (interrupts off, `EFER.NXE`, `CR3`, `CR0.WP`, record in `RDI`), refusal of a firmware that runs with 5 level paging (`ERR_LOADER_FIVE_LEVEL_PAGING`); after any refusal the application waits for ever |
| `loader/main.vtra`, `loader/trusted_key.vtra` | `efi_main` of the release loader and its key |
| `development/main.vtra`, `development/accept.vtra` | the loader that verifies nothing (section 9) |
| `kernel/entry.vtra`, `kernel/kernel.ld` | `kernel_start` at `0xFFFFFFFF80000000`: stack, `processor_units_off`, check of the record, serial port from it, own tables, processor protections, system call entry, interrupt controller and timer, three ticks looked for, then the first program or a halt; a report line after each step. The word `fault=breakpoint` on the command line raises one breakpoint after the system call entry is set |
| `kernel/descriptors.vtra` | segments (kernel code and data at `0x08` and `0x10`, user data and code at `0x18` and `0x20`, task state segment at `0x28`), the task state segment with own stacks for double fault, non maskable interrupt and machine check, one interrupt gate for each of 256 vectors, loading |
| `kernel/faults.vtra`, `kernel/report.vtra`, `kernel/serial.vtra` | a handler for every vector that writes the fault, error code, address of the instruction and, for a page fault, the address touched to the serial port and halts |
| `kernel/calls.vtra` | the system call dispatch (B3) |
| `kernel/space.vtra` | the user region, root table slot 255 (`0x00007F8000000000` up to `0x00007FFFFFFFF000`): a program's root table is the kernel's with the region empty and no entry open to the user; mapping of 4 KiB pages into it; the check of an address range against all four levels; copying in through the one to one mapping. The last page of the lower half is never mapped, so no return address of a system call can be one the processor faults on in the kernel |
| `kernel/memory.vtra` | zeroed pages from the largest free range of the record between 1 MiB and 4 GiB, at most 64 MiB, never taken back |
| `kernel/archive.vtra` | the reader of the initial archive (section 6) |
| `kernel/program.vtra` | the first program, the file `init` of the initial archive: an ELF executable within the first 64 MiB of the region, segments with the rights of the file, 64 KiB of stack that cannot be run, no arguments. Refusals by name (`ERR_ARCHIVE_...`, `ERR_IMAGE_...`, `ERR_PROGRAM_...`), after which the kernel halts. The kernel writes a program's code into its pages through the one to one map, which cannot run it |
| `kernel/protect.vtra` | SMEP and SMAP, each switched on in `CR4` only where `CPUID` leaf 7 reports it, with a report line either way. A program can set `EFLAGS.AC`, which lifts SMAP, before an interrupt: the system call entry clears it, the interrupt handlers do not; none of them touches a program's memory |
| `kernel/controller.vtra`, `kernel/lines.vtra` | the pair of 8259 controllers moved to vectors 32 to 47 with only the timer's line open, channel 0 of the interval timer at 100 a second, the tick handler, the two lines that can be raised falsely |
| `user/first.vtra`, `user/user.ld` | the first user program: says hello, has two addresses that are not its own refused, an unknown call refused, checks its data, zeroed memory and stack, ends with status 0. The same program runs on a Linux system |

A program runs with interrupts on; the kernel runs with them off except while it looks for the first ticks. Interrupts and faults from the program use the stack of the system calls, which cannot be interrupted by them. A fault of the program is reported as `program fault: ...` and halts the machine, as does the end of the program (`kernel: the program ended with status N`): there is nothing else to run.

Build (from the folder of the source named):

| Product | Command |
| :--- | :--- |
| `loader.efi` | `mvc build --profile=firmware --format=efi main.vtra -o loader.efi` (in `loader/`) |
| `loader_unverified.efi` | `mvc build --profile=firmware --format=efi main.vtra -o loader_unverified.efi` (in `development/`) |
| `kernel.elf` | `mvc build --profile=kernel --entry=kernel_start entry.vtra -o kernel.elf -T kernel.ld` (in `kernel/`) |
| `first.elf` | `mvc build first.vtra -o first.elf -T user.ld` (in `user/`) |
| `initial.bin`, put on the volume as `\vetra\initial.bin` | `cp first.elf init && echo init \| cpio -o -H newc > initial.bin` (a host tool; the trial workflow writes the same format with its own test code) |

**The trial workflow** (B16, `.github/workflows/boot-trial.yml`) starts by hand only. On a runner it builds `mvc`, the kernel and the first program, has `tests/vdk/tools/mvc/boot/trial_files.vtra` sign three sets of boot files with a key that exists only in that process, builds the public half into a throwaway copy of the loader, installs QEMU and OVMF, and boots each set on a machine with 5 GiB: good files (the kernel has to report its steps and timer interrupts, and the program has to say its lines and end with status 0), a kernel changed after signing (`ERR_SEAL_MANIFEST_MISMATCH`, no kernel line) and a signed request for a breakpoint (the fault report). It has read access to the repository only and does not keep the token in the checkout, takes no input, uses no secret and uploads only the serial logs; the private seed is never written (core files are switched off for that step). The actions it uses are named by version tag, as in the other workflows, not by commit. **It has never been run**; its firmware paths, device options and expected lines are untried. The build steps before the emulator were repeated on the build host with scratch folders and succeeded. A manually started workflow is offered by the hosting site only once the file is on the default branch.

**Compared with published sources** (2026-12-04): the headers of the EDK II reference implementation (`MdePkg`) for the order of the members and the offsets the loader uses in the system, boot services, runtime services, loaded image, file system, file, text output, random number and graphics output structures; the function signatures; the identifiers of the loaded image, file system, graphics output and random number protocols, of the global variables and of the ACPI table; the status values, memory types, allocation type, variable attributes, file mode and pixel formats. All agreed. The UEFI 2.10 overview chapter says that firmware applies the relocation fix-ups an image needs, and the EDK II image loader treats an image without base relocations whose relocations are not marked stripped as relocatable with nothing to apply: `loader.efi` is such an image and holds no absolute address, so **no base relocation directory is added**.

**Unproven** (only a machine or an emulator can show it, or an outside source):

| Item | Why |
| :--- | :--- |
| `efi_main`, `loader_enter`, `kernel_start`, `kernel_main`, the fault and interrupt handlers, the table loading and the system call entry ever running | read and disassembled only |
| the UEFI structures against the text of the specification and against a firmware | compared with the reference headers and one overview chapter only; the protocol chapters were not read |
| firmware accepting the `.efi` | including the absence of a base relocation directory |
| processor facts: segment and task state encodings, the 5 level paging bit, `CR0.WP`, the `CR4` and `CPUID` bits of SMEP and SMAP, serial port registers | from the writer's knowledge of the processor and device manuals, not compared with their text (the two `CPUID` bits agree with what the build host lists) |
| the page tables on a processor | caching of device ranges relies on the range registers. That the switching code runs on from its read only page, and that nothing else needs to be run or the kernel's constants written through the one to one map, is reasoned from the code, not observed |
| SMEP and SMAP switched on | never executed; read and disassembled only |
| the release counter on a firmware | whether real firmware stores a variable with these attributes and reports them back as written is not observed |
| the kernel after the switch | the firmware's descriptor tables stay in use until the kernel has loaded its own; any exception before that is undefined for this design. `kernel_main` clearing the units, installing tables and the system call entry has never executed |
| the first program under the first kernel: the switch to its tables, the entry at user level, its system calls and the way back | never executed; on the build host the same program ran under Linux, and the tables were only read |
| interrupt controller and timer | the port writes are from the writer's knowledge of the data sheets, not compared with their text. It relies on a machine that still has the old pair connected to the first processor; whether firmware leaves its local controller passing those lines, or leaves a source of its own running there, is not known. The handlers never ran |
| console output after a refused exit from the firmware | not guaranteed by the specification |
| the signature check against files of a sealing tool | no such tool writes them |

The loader in the repository still carries a key of thirty two zero bytes and refuses every kernel; choosing a key and a way to sign remains the owner's step.
