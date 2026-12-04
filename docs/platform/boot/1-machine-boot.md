# VETRA MACHINE BOOT: FROM POWER ON TO USERSPACE

- **NOTE (status)**: DESIGN REFERENCE. **Vetra ships no boot loader, no kernel and no first program.** On 2026-12-04 the owner had the software that had been built from this design removed ("we are just building helpers and developer toolkits not actual kernels or bootloader"). What remains are helpers in the `mvc` toolkit from which a program of one's own can be built (section 14). The removed source is in the history up to commit `7c9b28f16` (`vetra/vdk/boot/`, `tests/vdk/tools/mvc/boot/`). Nothing built from this design was ever started on firmware, in an emulator or on hardware.
- **NOTE (rules)**: every choice is marked **REC** (recommendation), accepted on 2026-12-04 under the owner's standing decision (section 13). They are recommendations to whoever builds such software; none of it is built by this project.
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
14. [What the Toolkit Offers](#14-what-the-toolkit-offers)

---

# 1. Scope

Booting a machine: the processor starts at its reset vector and ends with programs a person can use. This document says, for each stage, what a Vetra program would supply, what it takes from the platform, what is passed on, which parts `mvc` compiles, and how each part can be tested. It specifies no kernel: memory management policy, drivers, the system call surface and the shell are later documents.

# 2. The Chain

| Stage | Runs from | Does | Ends by |
| :--- | :--- | :--- | :--- |
| 0 power on | reset vector in firmware flash | processor defaults | the first firmware instruction |
| 1 firmware (UEFI or BIOS; a boot ROM on boards) | flash | memory initialisation, basic checks, device discovery, choice of a boot device | loading the boot loader and calling or jumping to it |
| 2 boot loader | a file or the first sector of the boot device | reads the kernel from storage, checks it, collects the machine description, sets the processor mode | the kernel entry, firmware services closed |
| 3 operating system kernel | memory | page tables, descriptor and interrupt tables, interrupt controller, timers, memory management, drivers; then the priority kernels | the first user program |
| 4 userspace | memory, unprivileged | shell or desktop, services | never |

# 3. Supplied by Vetra, Taken from the Platform

| Stage | Taken from the platform | Left to Vetra programs |
| :--- | :--- | :--- |
| 0, 1 | reset behaviour, memory training, vendor firmware, its boot manager and its signature checks | nothing on PCs and servers. **REC B1**: start at UEFI and do not replace vendor firmware. Replacing it needs per board memory training and vendor data that this project neither has nor can test. The `firmware` profile of `mvc` serves boards whose first code is the project's own (small microcontrollers, soft cores). |
| 2 | UEFI boot services (files, memory map, graphics mode) or BIOS calls | the loader. **REC B2**: one own UEFI application as the loader; no third party boot loader protocol as the primary path. |
| 3 | nothing at run time | the kernel; its parts that exist are the `mvc` kernel library (frames, heap, paging, privilege change, faults, context, scheduler, spin locks), x86-64 only, never run on hardware. |
| 4 | nothing | user programs. **REC B3**: the first kernel answers the Linux system call numbers that the `mvc` user library uses, so that the same program is testable on the build host and on the kernel. |

# 4. The UEFI Path

| Step | Content |
| :--- | :--- |
| entry | `efi_main(image handle, system table)` in the Microsoft x64 convention. `mvc` has `@abi("win64")` |
| firmware services | tables of function pointers in the same convention, described as `mvc` structures. `mvc` has `@abi("win64")` on function pointer fields; the toolkit has the structures (`firmware/uefi_tables`). Names passed to firmware are 16 bit characters: arrays of `uint16` (there is no wide text literal) |
| file | PE32+ with subsystem 10 and base relocations. `mvc`: `--profile=firmware --format=efi`; GNU `ld` writes it. Linked from one `mvc` unit; other objects are refused |
| stack | the firmware's. `mvc` inserts no call into a run time |
| loading the kernel | the loader opens the kernel file through the file protocol, verifies it (section 9), copies it to the pages it allocated |
| leaving firmware | get the memory map, call exit boot services, retry once if the map changed, then switch to the kernel's own page tables and stack with `$asm` and jump |

**REC B4**: the kernel is an ELF file built by `mvc` with a linker script (higher half) and the loader reads its program headers. An ELF reader is ordinary code and can be tested on the host (`formats/executable` of the toolkit).

# 5. The Legacy BIOS and Embedded Path

| Part | Content |
| :--- | :--- |
| sector 0 (512 bytes, ending `55 AA`) | raw assembly. **REC B5** (owner requirement): `mvc` generates no 16 bit code and this sector is never compiler output |
| second assembly part | every BIOS call has to happen in 16 bit mode, before the switch: reading further sectors, the E820 memory map, the video mode, enabling the A20 line. That does not fit in 512 bytes with the switch, so sector 0 loads a second part written in the same assembly |
| mode switch | `mvc` compiles 64 bit code only on x86, so the assembly sets up identity page tables and enters long mode. A 32 bit second stage is not possible with `mvc` |
| stage 2 | `mvc`, `--profile=firmware --format=binary -T script`: a flat image at a fixed address, entry first. `mvc` writes it. It starts with a `@naked` function that sets the stack, clears the zeroed memory between two script symbols and calls ordinary code |
| after stage 2 loads | it needs either everything already in memory (the assembly part read it with BIOS calls) or a disk driver of its own. **REC B6**: the assembly part loads the whole kernel below 1 MiB in real mode while it fits; a driver in stage 2 only when it no longer does |
| boards without a BIOS | the same flat or ELF image at the address the boot ROM or flash expects; the vector table is a `@section` constant |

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

The toolkit has the record, version 1 (`handover/record`: the magic bytes `HANDOVER`, 248 bytes, memory entries of 24 bytes, at most 1024, and `handover_check`, which refuses a wrong shape, an unsorted or overlapping map and a map without the kernel's entry), the command line words (`handover/command_line`) and the filling of the memory map, frame buffer and platform table from UEFI answers (`handover/from_uefi`).

Recommended sources of the fields for a UEFI loader:

| Field | Source | Covered by the signature |
| :--- | :--- | :-: |
| kernel | `\vetra\kernel.elf` | yes |
| initial files | `\vetra\initial.bin`; zero when the volume has none | yes |
| command line | `\vetra\command.txt`, printable characters, spaces, tabs and line ends; zero when the volume has none | yes |
| serial port | the word `serial=0x...` of the command line (`0x1` to `0xFFF8`); zero without one; two such words or another value refuse the boot | through the command line |
| frame buffer | the current mode of the graphics output protocol, for 32 bit pixels red first (format 1) or blue first (format 2); zero otherwise; a description that cannot be right refuses the boot | no: it is what the firmware says |
| memory map, ACPI root, entropy | firmware services | no |

**The archive of the initial files** (B8): the cpio format "newc", which the usual host tool writes (`cpio -o -H newc`). The toolkit's reader (`formats/archive`) takes an archive only when the whole of it is well formed: the magic `070701` (the formats with checksums and the old ones are refused), thirteen numbers of eight hexadecimal digits with a zero checksum, names of 1 to 255 bytes closed by their only zero, zeros as padding to multiples of four, at most 1024 files before the closing entry `TRAILER!!!`, which has no content, and only zeros after it.

Memory above 4 GiB (B8): a loader's page tables should map one to one every range of the record and the frame buffer, writable and never run (`table_cover` of `arch/x86_64/page_tables`). Cache attributes of device ranges rely on the range registers the firmware programmed unless the tables set them.

# 7. What `mvc` Compiles and What Is Missing

| Part | `mvc` | Missing |
| :--- | :--- | :--- |
| UEFI loader | `@abi("win64")`, `--format=efi`, structures, pointers, volatile, `$asm`, `@cfg` | none known |
| BIOS stage 2 | `--format=binary`, `@naked`, `@section`, linker scripts | the 16 bit assembly (outside `mvc`, by design) |
| kernel | `kernel` profile, `@interrupt`, `--code-model`, `--pic`, kernel library, toolkit helpers | whatever the kernel's author writes |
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

The toolkit has the checks as functions: SHA-256 and SHA-512 (`verify/digest`), strict Ed25519 verification (`verify/signature`: canonical `S`, canonical `A` and `R`, both on the curve and of large order, equation without the cofactor) and the check of the detached file over the kernel, the initial files and the command line (`verify/detached`). They verify only. Which key is trusted and what happens on a refusal are the loader's.

Where the sealing set said nothing about such a file, the check's readings are **accepted as recommendations** (2026-12-04). They are written down as a profile in [`../seal/3-container-format.md`](../seal/3-container-format.md) Section 8.4, with what a sealing tool has to build to write a `.vsig`. In short: metadata block and trailer only; one publisher signature; section id 1 the kernel, 2 the initial files, 3 the command line; every file present has to be signed and every signed file present; product `vetra.boot.kernel`; no expiry; the trusted key is the caller's.

**Missing**: the sealing tools do not produce a detached container (the encryption tool refuses detached containers and external sections), so the only files this check has read were made by its tests.

Recommendations to a loader: its trusted key is built in; one that does not verify is a different binary that says so on the console and records that nothing was verified (B13). The release counter lies in a variable of the loader's own, readable and writable only before the kernel starts; it protects against an old release only as far as the platform protects its variables. The check should fail closed (vulnerability finding VF-41): accept only "not found" and a variable of exactly the size and attributes the loader writes, and start nothing when a newer counter cannot be stored and read back. A loader's page tables should hold no entry that allows both writing and running, the one to one alias of the kernel included, and the processor's protections of user pages should be switched on where reported (VF-43; helpers in `arch/x86_64/page_tables` and `protections`).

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

| What | How | Test |
| :--- | :--- | :--- |
| `.efi` structure, flat image | headers, sections, relocations, disassembly, compared with `objcopy` | `tests/vdk/tools/mvc/run/boot_formats.vtra` |
| freestanding tool chain | no undefined symbols, no probe unless asked, dropped sections, debug sections beside unchanged code | `tests/vdk/tools/mvc/run/toolchain.vtra` |
| calling convention | hosted programs calling between `win64` and the system convention, with C on the other side | `tests/vdk/tools/mvc/compare/win64.vtra` |
| hash and signature | FIPS 180-4 examples, RFC 8032 tests, refused encodings, agreement with the standard library | `tests/vdk/vre/vlib/mvc/signature_vectors.vtra`, `tests/vdk/tools/boot/library_agreement.vtra` |
| detached signature, executable and archive readers | good files, every wrong field, shortened files, random changes, read against an unmapped page; archives of the host's `cpio` | `sealed_file`, `executable_file`, `archive_reader` in `tests/vdk/vre/vlib/mvc/` |
| hand over record and its filling from UEFI answers | made up records, memory maps, screen modes and configuration lists | `handover_record` there |
| page tables, checked copies of program addresses | tables built in a block of the test, hostile addresses, random ranges | `page_tables` there |
| segment and task encodings, controller and timer writes, protection bits, command line | built in memory and compared with the writer's knowledge of the manuals; the identification question held against `/proc/cpuinfo` | `processor_tables` there |
| machine startup, mode switch, loading tables, interrupts, drivers | only a machine or a system emulator (B16), started by the owner | none |

# 13. Choices

All accepted on 2026-12-04 under the standing instruction to follow the recommendation. They guide whoever builds boot software; the project ships none.

| Id | Recommendation (accepted) |
| :--- | :--- |
| B1 | start at UEFI; keep vendor firmware |
| B2 | an own UEFI application as the loader |
| B3 | a first kernel answers the Linux system call numbers the user library uses |
| B4 | the kernel is an ELF file loaded by the loader |
| B5 | sector 0 and every 16 bit step in raw assembly |
| B6 | the BIOS assembly loads the whole kernel while it fits |
| B7 | BIOS path only on need |
| B8 | one versioned hand over record |
| B9 | no automatic startup code in the compiler |
| B10 | `__boot__` stays "start the priority kernels" |
| B11 | secure boot signing is a deployment step |
| B12 | detached signature of the sealing set for the kernel and initial files |
| B13 | verification fails closed |
| B14 | compiler bootstrap and machine boot stay separate |
| B15 | loader logic takes the firmware tables as arguments, so that a hosted imitation can test it |
| B16 | emulator and hardware runs are started by the owner only |

# 14. What the Toolkit Offers

Helpers of `vetra/vdk/vre/vlib/mvc/`, compiled by `mvc` only; the plan and their state are in [`../vdk/24-mvc-development-toolkit.md`](../vdk/24-mvc-development-toolkit.md). None of them starts, loads or takes over anything.

| Folder | For this design |
| :--- | :--- |
| `verify/` | section 9 |
| `formats/` | the ELF reader (at most 16 loaded segments on pages of their own in rising order in the top 2 GiB, written and run together refused) and the archive reader |
| `handover/` | section 6 |
| `firmware/` | UEFI structures and identifiers |
| `arch/x86_64/` | page tables, segment descriptors and task state, vector names, old interrupt controller pair and interval timer writes, SMEP and SMAP |

**Compared with published sources** (2026-12-04): the headers of the EDK II reference implementation (`MdePkg`) for the order of the members and offsets of the UEFI structures, the function signatures, identifiers, status values, memory types, allocation type, variable attributes, file mode and pixel formats. All agreed. The UEFI 2.10 overview chapter says that firmware applies the relocation fix-ups an image needs, and the EDK II image loader treats an image without base relocations whose relocations are not marked stripped as relocatable with nothing to apply.

**Unproven**: the UEFI structures against the specification's protocol chapters and against a firmware; the processor and device facts (descriptor encodings, control register and identification bits, controller and timer writes), which come from the writer's knowledge of the manuals; every privileged instruction, which has never run from this code; the signature check against files of a sealing tool.
