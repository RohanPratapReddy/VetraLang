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

BUILT: `shared/handover.vtra`, version 1: the magic bytes `HANDOVER`, 248 bytes, memory entries of 24 bytes (at most 1024), and `handover_check`, which refuses a wrong shape, an unsorted or overlapping map and a map without the kernel's entry. The loader fills the map, the kernel, the ACPI root pointer, the entropy, the verification fields and a serial port number fixed when the loader is built (`0x3F8`). It leaves the initial files, command line, frame buffer and device tree zero: none of them is read yet. Deviation from B8: the page tables map the first 4 GiB and the kernel only. The loader's own allocations lie below that, but the memory map can name ranges above 4 GiB that the kernel has to map itself.

# 7. What `mvc` Compiles and What Is Missing

| Part | `mvc` | Missing |
| :--- | :--- | :--- |
| UEFI loader | `@abi("win64")`, `--format=efi`, structures, pointers, volatile, `$asm`, `@cfg`; BUILT with them (section 14) | initial files, command line, frame buffer |
| BIOS stage 2 | `--format=binary`, `@naked`, `@section`, linker scripts | the 16 bit assembly (outside `mvc`, by design) |
| kernel | `kernel` profile, `@interrupt`, `--code-model`, `--pic`, kernel library; the entry is BUILT | descriptor and interrupt tables set up at start, system calls (B3), interrupt controller, timer calibration, secondary processors, drivers, a loader for user programs |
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
| rollback | the loader | the release counter of the signed manifest against the highest one stored in a firmware variable; without such storage the check is reported as absent |
| failure | the loader | **REC B13**: fail closed: print the error name and stop. No unsigned fallback; a development build of the loader is a different binary that says so |
| kernel to user programs | the kernel | the digests of the initial files are covered by the same manifest; later loading is the business of the runtime's verification |

BUILT: SHA-256 and SHA-512 (`verify/digest.vtra`), strict Ed25519 verification (`verify/signature.vtra`: canonical `S`, canonical `A` and `R`, both on the curve and of large order, equation without the cofactor) and the check of the detached file (`verify/detached.vtra`). Product code verifies only; nothing in `vetra/vdk/boot/` signs.

**Missing**: the sealing tools do not produce a detached container (the encryption tool refuses detached containers and external sections), so the only files this check has read were made by its own test. The following readings fill places where the sealing set says nothing about a detached file; the owner of the sealing set has to confirm or change them before a tool is written:

| Question | Reading of the loader |
| :--- | :--- |
| layout | metadata block followed by the trailer, nothing else; `container_off` 0; at most 1 MiB of metadata |
| header flags | `DETACHED`, with or without `DETERMINISTIC`; every other combination is refused |
| signatures | exactly one record: publisher, Ed25519, no certificates; countersignatures are refused |
| the section | exactly one, external reference with flags external and cleartext; table entry with offset 0, no segments, stored length equal to the length in the manifest |
| target | bare metal, x86_64, ELF, platform ABI, no required processor features; a loader checks no instruction set level |
| manifest entries | portable payload, semantics, rebuild digests, minimum runtime, interface and source recovery are refused (`ERR_SEAL_REBUILD_FAILED`): a loader cannot meet them. Toolchain id and build flags digest are accepted |
| time | `not_after` other than 0 is refused (`ERR_SEAL_EXPIRED`): the loader has no trusted clock |
| trust | the signer's key has to equal the one built into the loader and the product has to be `vetra.boot.kernel` |
| revocation and scope policy | not checked (no data in a loader); `intended_scopes` only has to name defined scopes |
| initial files | not loaded: nothing says how a second external section names its file |

The release counter lies in the variable `VetraReleaseCounter` under an identifier chosen by the loader, readable and writable only before the kernel starts. It is not an authenticated variable: it protects against an old release only as far as the platform protects its variables. It is raised after verification and before the firmware is left, so a verified release that then fails to start still bars older ones.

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
| `.efi` structure | read the PE headers, section table, entry, subsystem, relocations; disassemble; two builds equal | BUILT (`tests/vdk/tools/mvc/run/boot_formats.vtra`) |
| flat image | compare with `objcopy` of the ELF twin, first bytes, addresses in data | BUILT (same test) |
| freestanding tool chain | no undefined symbols, no probe unless asked, dropped sections, debug sections beside unchanged code | BUILT (`tests/vdk/tools/mvc/run/toolchain.vtra`) |
| calling convention | hosted programs calling between `win64` and the system convention, with C on the other side | BUILT (`compare/win64.vtra`) |
| firmware calls of the loader | **REC B15**: the loader's logic takes the system table as an argument; a hosted test program builds a table of `@abi("win64")` functions that imitate the services over memory, and runs the loader code against it. The final jump is behind a function pointer the test replaces | BUILT (`tests/vdk/tools/mvc/boot/loader.vtra`): good boot with record, copied kernel and page tables read back; refusals; every allocation and every read failing |
| hash and signature | FIPS 180-4 examples, RFC 8032 tests 1 to 3, encodings strict verification refuses; the same pseudo random inputs hashed and signed by the standard library built by `compl` | BUILT (`mvc/boot/vectors.vtra`, `tests/vdk/tools/boot/library_agreement.vtra`) |
| kernel file and detached signature readers | good file, every wrong field, every shortened file, random changes; input copied against an unmapped page; one changed bit in any byte of a signature file refused | BUILT (`mvc/boot/kernel_file.vtra`, `mvc/boot/sealed_file.vtra`) |
| the two boot programs | built, PE headers and disassembly read; the kernel file the linker wrote is signed with a published test key and taken by the loader's logic up to the jump | BUILT (`mvc/boot/images.vtra`) |
| kernel data structures | hosted tests (frames, heap, paging structures) | BUILT for the library |
| machine startup, mode switch, tables, interrupts, drivers | only a machine or a system emulator. **REC B16**: a system emulator with UEFI firmware on a GitHub runner, started by the owner (publishing and workflow runs are not a pass's decision), then real hardware over a serial line | not run, not written |

# 13. Choices

All accepted on 2026-12-04 under the standing instruction to follow the recommendation.

| Id | Recommendation (accepted) | State |
| :--- | :--- | :--- |
| B1 | start at UEFI; keep vendor firmware | followed |
| B2 | own UEFI application as the loader | built, never run on firmware |
| B3 | first kernel answers the Linux system call numbers the user library uses | not built: the kernel has no privilege change yet that could carry a call |
| B4 | kernel is an ELF file loaded by the loader | built |
| B5 | sector 0 and every 16 bit step in raw assembly | nothing to build before B7 changes |
| B6 | the BIOS assembly loads the whole kernel while it fits | nothing to build before B7 changes |
| B7 | BIOS path only on need | followed: no BIOS path |
| B8 | one versioned hand over record | built, with the deviation of section 6 |
| B9 | no automatic startup code in the compiler | followed: `kernel/entry.vtra` |
| B10 | `__boot__` stays "start the priority kernels" | followed: not edited |
| B11 | secure boot signing is a deployment step | the loader reports secure boot on, off or unknown |
| B12 | detached signature of the sealing set for the kernel and initial files | the check is built for the kernel; no tool writes the file; initial files not built |
| B13 | verification fails closed | built; the separate development loader without verification does not exist |
| B14 | compiler bootstrap and machine boot stay separate | followed |
| B15 | hosted imitation of the firmware tables for loader tests | built |
| B16 | emulator runs on a runner when the owner starts them, then hardware | not run; no workflow job written (see section 14) |

# 14. What Is Built

All of it is compiled by `mvc`. The folder is `vetra/vdk/boot/`, beside `engines`, `lookups` and `tools`, and outside the compiler's `kernels`. Its modules import neither the user nor (except the kernel's two small units) the core library.

| File | Content |
| :--- | :--- |
| `verify/digest.vtra`, `verify/signature.vtra`, `verify/detached.vtra` | section 9 |
| `shared/handover.vtra` | section 6 |
| `loader/firmware.vtra` | the UEFI structures and identifiers the loader uses |
| `loader/executable.vtra` | the kernel file reader: at most 16 loaded segments on pages of their own in rising order in the top 2 GiB, at most 64 MiB, entry in code; written and run together, dynamic linking, thread storage and a running stack refused |
| `loader/tables.vtra` | 4 level page tables: the first 4 GiB one to one in 2 MiB pages (writable, runnable), the kernel with the rights of its segments |
| `loader/load.vtra` | `loader_run(image, system table, plan)`: report secure boot, read `\vetra\kernel.elf` and `\vetra\kernel.elf.vsig`, verify before parsing, load, record, tables, leave the firmware (once more if the map changed), call the jump. Any failure prints its name and returns without starting anything |
| `loader/main.vtra`, `loader/trusted_key.vtra` | `efi_main`, the real jump in assembly (interrupts off, `EFER.NXE`, `CR3`, record in `RDI`), the key. After a refusal the application waits for ever |
| `kernel/entry.vtra`, `kernel/kernel.ld` | `kernel_start` at `0xFFFFFFFF80000000`: stack, `processor_units_off`, check of the record, one line on the serial port, halt |

Build (from the two folders):

| Product | Command |
| :--- | :--- |
| `loader.efi` | `mvc build --profile=firmware --format=efi main.vtra -o loader.efi` |
| `kernel.elf` | `mvc build --profile=kernel --entry=kernel_start entry.vtra -o kernel.elf -T kernel.ld` |

**Unproven** (only a machine or an emulator can show it, or an outside source):

| Item | Why |
| :--- | :--- |
| `efi_main`, `loader_enter`, `kernel_start`, `kernel_main` ever running | read and disassembled only |
| table offsets, identifiers, status and memory type numbers | written from the writer's knowledge of the UEFI specification, not compared with its text, a firmware or its headers; the offsets the tests name come from the same source |
| firmware accepting the `.efi` | in particular one without a base relocation directory (the loader holds no absolute address) |
| the page tables on a processor | 4 level paging is assumed (a firmware running with 5 levels is not detected); write protection in supervisor mode is left as the firmware set it; caching of device ranges relies on the range registers |
| the kernel after the switch | the firmware's descriptor tables stay in use until the kernel has its own; any exception before that is undefined for this design |
| console output after a refused exit from the firmware | not guaranteed by the specification |
| the signature check against files of a sealing tool | no such tool writes them |

No workflow job for B16 was written: there is nothing it could usefully run before the owner has chosen a key (the loader refuses every kernel without one) and a way to sign the kernel.
