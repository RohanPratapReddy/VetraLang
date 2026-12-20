# Plan: more operating systems and processors behind pbc (2026-12-20)

Status: **plan only, nothing built.** No part of this has been run. Every system fact below comes from knowledge of those systems, not from a guest booted for this plan: each one carries a "verify" mark that the first step of its phase must close on a real guest (the container qemu recipe, or the CI virtual machine actions) before any code is written from it.

Scope: the systems that `targets.yml` and the CI notes name and that compl has no back end for today.

| Group | Systems |
|---|---|
| BSD family, same lineage as a target that exists | DragonFly BSD, HardenedBSD, MidnightBSD, GhostBSD, OPNsense |
| Other processors of the BSDs that exist | FreeBSD, NetBSD, OpenBSD on RISC-V 64; FreeBSD on PowerPC 64; NetBSD and OpenBSD on SPARC 64 |
| illumos and Solaris family | illumos, OmniOS, OpenIndiana, Solaris |
| Plan 9 family | 9front (Plan 9) |
| GNU Hurd | Hurd |
| Others in the notes | Redox, ReactOS |

## 1. Rules this plan keeps (all fixed by earlier decisions)

- pbc is the only host boundary (`pbc-host-boundary.md`). compl, mvc, exec and jit never name a system, a number or a loader. A new system is **a new lowering in pbc plus an image writer**, never a change outside pbc except the name lists below.
- Portable operations are the `$host_*` builtins. A system lacking one answers by name with the E11304 warn-and-trap: it builds, tells the author which operation on which target, and traps if reached. Never a silent wrong lowering.
- A back end is written in `.vtra` only. Assembly only for bootstrap and for the small generated runtimes (the way `windows_runtime` is generated).
- Names follow the house style of this repository (snake_case, no digits or phase words in file, function or test names under `vetra/` and `tests/`).
- Linux first stays the order of work: each new back end starts from the Linux back end of the same processor.
- CI is paused until Jan 1: no push to `ci/targets/*` before then. Until then everything is checked by building images on Linux and running them in the container qemu (no host installs of qemu or libvirt).
- A target joins the CI matrix only when its programs run. Until then its programs are listed in `NAME.pending`, built but not run.

## 2. Where a new target touches the code

The same list for every target below, so each phase only names what is different.

1. Target id and names: `pbc/shared/target_facts/names.vtra` (name to id, id to name, the long triple spelling), and the facts of the target (`targets.vtra`).
2. The known-target messages and flag help: `compl/main.vtra` (the `unknown target ... (known: ...)` text), `pbc/command/main.vtra`.
3. Image writer and system layer: a new file in `pbc/compile/machine/os/` plus the processor file it extends, registered in **both** `pbc/command/vpi.vtra` and `pbc/compile/machine/os/vpi.vtra` (a registration in only one gives a missing-function error).
4. Host operations: one `<system>_host.vtra` beside it, one function per `$host_*` operation, using the lowering table in section 5.
5. `@cfg target_os = "<name>"` value and the prelude's platform constants.
6. Disassembly and reference tables (`pbc/shared/reference/...`) only where the processor is new; none for an operating system on a processor pbc already has.
7. Tests: the programs of `tests/vetrac/targets/*.vtra` are written for the new target by the `targets.yml` write step; the target is added to its loop list. Per-program `NAME.pending` lists the target until it passes.
8. Documents: `docs/platform/vdk/32-compl-target-matrix.md` (a row and a section, numbered by the same scheme as the existing ones), the `pbc-host-boundary.md` state paragraph.

Seed-dialect limits that bit earlier back ends and apply here too: no `<<` in pbc sources (use `<&s`, `>&s` or literals); a function in an early-ordered file cannot call one defined in a later file (E11200), so a shared helper goes in the earliest file that needs it; module order is the order in `command/vpi.vtra`.

## 3. What decides the difficulty: how the system is entered

| Class | Meaning | Systems | Consequence |
|---|---|---|---|
| A. Stable syscall numbers, ELF | The kernel is the interface; static image works | DragonFly, HardenedBSD, MidnightBSD, GhostBSD, OPNsense, RISC-V and PowerPC BSDs (FreeBSD, NetBSD) | Copy a sibling back end; mostly a table job |
| B. The system library is the interface | Syscall numbers change or the kernel refuses calls from outside libc | illumos family, Solaris (verify), OpenBSD (already so), Hurd | Needs the dynamic linking path: imports resolved by the loader, pbc maps `$host_*` to library calls |
| C. Different model | No fork, no mmap, no signals as known | Plan 9 | New image format, new calling convention, many host operations answered "refused by name" or built differently |
| D. Another system with another ABI | Own image format and library | ReactOS, Redox | ReactOS reuses the Windows lowering; Redox needs its own |

pbc already has class A (FreeBSD, NetBSD, OpenBSD x86-64 and ARM64) and class B pieces (`dynamic_link.vtra` for Linux ELF with libc; the Windows import table; macOS libSystem; OpenBSD's pinned table). Class C and Redox are new ground.

## 4. Per-system analysis

### 4.1 BSD derivatives of FreeBSD (HardenedBSD, MidnightBSD, GhostBSD, OPNsense)

They run the FreeBSD ABI, so **no back end is needed**: the existing `x86_64-freebsd` image is the test. Work is only CI and checks:
- HardenedBSD adds hardening (stricter mapping of writable-and-executable memory, address randomisation of the image, restrictions on `mprotect`) which can break a program that maps code at run time (the jit, the sealed re-materialisation). Verify; a failure here is a finding about our images, not a new target.
- MidnightBSD, GhostBSD and OPNsense are FreeBSD with other userlands; vmactions or the cross-platform action provide MidnightBSD images (verify availability on x86-64). OPNsense and GhostBSD are appliance and desktop distributions: skip them in CI, they add nothing a FreeBSD run does not cover.
- Deliverable: a CI matrix entry (HardenedBSD, MidnightBSD) that runs the FreeBSD images; no source change except, if it differs, an ELF identity note value.

### 4.2 DragonFly BSD, x86-64 only (class A)

- Same image family as FreeBSD (ELF, the BSD syscall instruction), but **its own system call table and its own thread and wait primitives**: `lwp_create` style thread start, `umtx_sleep` and `umtx_wakeup` for words (verify against its `syscalls.master`), a kernel-supplied random source (verify `getrandom` presence on the release used), its own `kqueue`.
- Start from `freebsd.vtra` and `freebsd_host.vtra`; replace the number table (`fb_number` analogue) from the DragonFly master file; replace thread start and word wait.
- Image: ELF with its own identity note (verify note name and type). No ARM64 or RISC-V: DragonFly has no ports of them.
- Emulation and CI: vmactions has a DragonFly action for x86-64 (verify the action name and pin it by commit like the others). Locally: the container qemu with the release image, serial console driven by `con.py` like the BSD recipe.
- Size: small (about the size of NetBSD x86-64). Recommended **first** new back end because it proves the "copy a sibling and replace the table" procedure.

### 4.3 RISC-V 64 and PowerPC 64 on the BSDs (class A, new processor path)

- pbc has a RISC-V 64 Linux back end and a PowerPC directory; BSD layers on top are the same shape as `bsd_arm64.vtra`: a processor file calls `bsd_*` functions that the BSD number tables supply.
- FreeBSD riscv64 and powerpc64 (verify the exact ABI of each: powerpc64 is big-endian for the kernel's ELFv1 on FreeBSD, little-endian with ELFv2 for powerpc64le, which changes the function-call convention of our own generated code). NetBSD riscv64 (verify state), OpenBSD riscv64 (verify state). SPARC 64 (NetBSD, OpenBSD): pbc has no SPARC processor back end, so it is a processor project first; **out of this plan until a SPARC chip table exists** (mvc lists SPARC chips, pbc does not generate for them).
- Emulation: qemu-system-riscv64 and qemu-system-ppc64 in the container, the same recipe as the ARM64 images (UEFI or the images' own firmware; verify per image). Emulation is slow: size the timeouts like the ARM64 BSD job.
- Order inside the group: FreeBSD riscv64 (the best supported), NetBSD riscv64, OpenBSD riscv64, FreeBSD powerpc64.

### 4.4 illumos, OmniOS, OpenIndiana, Solaris (class B)

- Facts to verify first on a guest: the system call numbers are **not a stable interface** (the documented interface is the C library; Go and others link `libc`/`libsocket` and call through it). So a static image that traps directly is the wrong design; the program must be a dynamically linked ELF whose imports are libc symbols, like the Linux foreign-symbol image already in `dynamic_link.vtra`.
- Image: x86-64 ELF with an interpreter (`/lib/amd64/ld.so.1` or `/lib/64/ld.so.1`, verify), a dynamic section, `libc` as a needed library, relocations for the imported functions. Reuse the image writer of the Linux dynamic path with different tags and interpreter; add the identity note the kernel expects (verify whether one is needed).
- Host operations map to library calls: memory (`mmap`), files (`open`, `read`, `write`), time (`clock_gettime`), threads (`thr_create` or `pthread_create`, kernel threads are lwps), word wait and wake (no futex: a lwp park and unpark pair or a condition-variable pair on a mutex; verify which can be called with a raw word), processes (`posix_spawn`), loader (`dlopen`), signals (`sigaction`), random (`getrandom` or `/dev/urandom`), event wait (event ports `port_create` and `port_get`; `/dev/poll`; newer illumos has an epoll compatibility layer, verify) behind the existing `Epoll_*` names.
- The calling convention is System V AMD64, same as Linux: our generated function code is reusable as is; only the system layer is new.
- Emulation and CI: the vmactions family has OmniOS and Solaris actions (verify, x86-64 only). OpenIndiana: use the cross-platform action if it provides it, else the container qemu with an installed image kept in `/root/.tmp`.
- Size: medium. The imports mechanism exists; the work is the mapping table and the identity details.
- Solaris proper is closed source and its ABI details are only checkable on the vendor's own image. Treat it as "runs if illumos runs"; do not write Solaris-only code.

### 4.5 Plan 9 and 9front (class C)

- Image: Plan 9 `a.out`, not ELF: a small header with an architecture magic, text, data and bss sizes, entry; no relocations (verify header fields and magic for the amd64 and arm64 ports from `/sys/include/a.out.h`). The writer is smaller than the ELF writer; the container needs a new case in the image step only.
- System call interface is a **stable number table** with a different convention: the number and arguments are passed per the platform's own convention (verify the register for the number and the stack layout of the arguments on amd64). 9front supports amd64, 386, arm and arm64 (verify each); pbc has amd64 and arm64.
- Model differences that decide the host-operation mapping:
  - memory: no `mmap`; segments are attached (`segattach`) and the heap grows with `brk`; `$host_map` becomes `segattach` or `brk` with a fixed answer for fixed addresses (probably refused; verify).
  - files: everything is a file, `open` returns small integers, `pread` and `pwrite` exist, `stat` returns a marshalled record that must be decoded.
  - threads: `rfork` with shared memory and a caller-supplied stack gives `thread_spawn`; joins are done with `semacquire` and `semrelease` on a word (they act on a count, so `word_wait` with an expected value needs a loop around them; verify).
  - time: the `nsec` call.
  - processes: no `fork` plus `exec` pair as used elsewhere: `rfork` and `exec` with a different wiring of descriptors.
  - signals: replaced by **notes** (`notify` and `noted`); `handler_set` maps only the fault and interrupt notes, other signals are refused by name.
  - sockets and event waiting: the network is files under `/net`; the socket host operations have to be written in terms of the dial and the connection files, and readiness waiting has no counterpart (refuse `Epoll_*` by name, offer the process-per-connection model only through library code, not through pbc).
  - loader: no dynamic loading; `library_open` refused by name.
- Expect roughly half of the host operations to be "refused by name" at first. The target is still valuable as a proof that the boundary holds when the model differs.
- Emulation and CI: 9front images boot in qemu (verify image and console). The cross-platform action lists Plan 9 in the notes (verify it supports it and for which processor); otherwise only the container qemu locally.

### 4.6 GNU Hurd (class B, blocked on a processor)

- Hurd is mostly i386 today; x86-64 Hurd exists as an unfinished port (verify the state of the release you would test against). pbc has **no x86 32-bit back end**; this makes Hurd i386 a processor project first.
- The kernel interface is Mach traps plus messages to servers; the practical interface for a program is glibc. So the route is the same as Linux dynamic linking (ELF, interpreter, libc imports), with the Hurd specifics: threads through libc (pthreads over Mach threads), no `epoll` (use `poll` and `select`), file-system translators make some paths behave unlike Linux (verify opening and `stat` behaviour for the test programs).
- Decision to make before work: wait for a stable x86-64 Hurd or build the x86 32-bit processor. Neither is in this plan's order; Hurd is **last and conditional**.
- Emulation: Debian GNU/Hurd images boot in qemu (verify image and networking assumptions). No CI action expected; local only.

### 4.7 Redox (class D)

- ELF programs linked to relibc, a Rust libc; the kernel syscall ABI is documented but is not promised stable and is used through relibc and the `redox_syscall` interface. Targets: x86-64 and aarch64 (verify the riscv64 state).
- Route: as the illumos route, a dynamically (or statically, verify) linked image against relibc, with host operations mapped to libc calls; schemes (`file:`, `tcp:`) instead of paths for some resources.
- Medium risk and the system moves; treat as a research target after illumos. Emulation: Redox images boot in qemu (verify).

### 4.8 ReactOS (class D, reuses Windows)

- ReactOS aims at Windows NT compatibility: the PE image and the import table of `x86_64-windows` should run unchanged, and 64-bit ReactOS is not stable (verify; the 32-bit version is the stable one, and pbc has no 32-bit x86 back end).
- Plan: no new code. When a 64-bit ReactOS guest boots reliably, run the `x86_64-windows` images in it as a CI or local check; every difference found is a finding against our Windows runtime (descriptor table, overlapped pipes, AFD polling) or against ReactOS's implementation, to be sorted case by case. Do not write a ReactOS lowering.

## 5. Host operation lowering plan per target

`L` lowered by number, `I` lowered through an imported library call, `E` emulated by a loop or several calls, `R` refused by name (E11304). Entries marked `?` are not known from a guest and must be filled in by the phase's first step. The existing targets are the reference columns.

| Operation | Linux | FreeBSD | DragonFly | illumos | Plan 9 | Hurd | Redox |
|---|---|---|---|---|---|---|---|
| memory (map, unmap, protect) | L | L | L | I | E (segattach, brk) ? | I | I |
| files | L | L | L | I | L (different shape) | I | I |
| time | L | L | L | I | L (nsec) | I | I |
| threads: spawn, join | L (clone) | L (thr_new) | L ? (lwp) | I | L (rfork) | I | I |
| waiting (word wait, wake) | L (futex) | L (umtx) | L ? (umtx_sleep) | E ? (park pair) | E (semacquire loop) | I | E ? |
| processes (spawn, wait, kill) | L | L | L | I | E (rfork, exec) | I | I |
| loader (library open, symbol) | I | I | I | I | R | I | I |
| signals (handler set, deliver) | L | L | L | I | E (notes, partial) | I | I ? |
| random | L | L | L ? | I | E (random device file) | I | I |
| event waiting (Epoll names) | L | E (kqueue) | E (kqueue) | E (event ports) | R | E (poll) | E ? |
| sockets | L | L | L | I | E (net files) | I | I |

## 6. Phases

Each phase ends with: the target builds all programs of `tests/vetrac/targets`; the ones that cannot run are in `.pending` with the reason; the matrix document and the host-boundary document are updated; a commit per step. Nothing is pushed to `ci/targets/*` before Jan 1.

| Phase | Work | Exit |
|---|---|---|
| 0 | Close the "verify" marks for the first targets: boot guest images in the container qemu; record the syscall tables, identity notes and image requirements in the matrix document | tables checked against a guest, not memory |
| 1 | FreeBSD-lineage checks: run the FreeBSD x86-64 images on HardenedBSD and MidnightBSD (local, then CI after Jan 1) | pass, or a recorded difference |
| 2 | DragonFly x86-64: number table, thread and word primitives, identity note, registration | all target programs pass in a DragonFly guest |
| 3 | FreeBSD riscv64, then NetBSD and OpenBSD riscv64; FreeBSD powerpc64 | each passes in qemu |
| 4 | illumos x86-64: dynamic image with libc imports, library-call lowering of every host operation, OmniOS and OpenIndiana guests | all programs pass in OmniOS; OpenIndiana confirms |
| 5 | Plan 9 and 9front amd64: a.out writer, call convention, the host operations of section 5, refusals recorded | the programs that need only the supported operations pass; refusals each name the operation |
| 6 | Redox (x86-64), after illumos | passes or recorded blockers |
| 7 | Hurd and ReactOS, conditional on a stable guest and a 32-bit or 64-bit x86 decision | decided, then scheduled or dropped |

Order rationale: 1 and 2 cost least and prove the procedure; 3 reuses the BSD layers on processors pbc already writes; 4 brings the first imported-library system beyond macOS and OpenBSD; 5 is the real test of the boundary; 6 and 7 depend on facts not yet known.

## 7. Tests

- Programs: the shared target programs in `tests/vetrac/targets` (arithmetic, calls, text output, list memory, exit status, files, threads, signals as they exist) are the acceptance set. A program a system cannot run goes into `NAME.pending`; the reason is a refusal by name, never a skipped check.
- Host operation coverage: for each new target, a small program per host operation that either runs and answers, or is compiled and the E11304 text is checked (the `.err` form), so a refusal is tested like a feature.
- Emulation: the container qemu recipe and the existing images in `/root/.tmp/bsdvm` for the BSD family; separate images and the same vvfat-disk file transfer for the rest (serial-console file push is too slow).
- Fast build, rigorous tests last: each phase writes the back end and small tests first; the full target matrix and the language suite are run at the end of the phase, not after every function.
- Guards: the host boundary guard (`$sys_call(` outside pbc) must stay at the allow-list it has; no new back end may add an exception.

## 8. CI after Jan 1

- `targets.yml` `bsd` group: add DragonFly (x86-64), HardenedBSD, MidnightBSD as entries of the existing virtual machine job; add the riscv64 and powerpc64 BSDs as emulated entries with 90 minute timeouts only after their programs pass locally.
- New groups, each with its own `ci/targets/<name>` trigger: `illumos` (OmniOS, OpenIndiana), `plan9`, `redox`. Pin every action by commit like the existing ones.
- Emulated jobs stay out of `all` until they have a recorded stable run time; `full` keeps only the targets that have passed twice.

## 9. Risks

- Guest images and virtual machine actions change; a target's tests go stale without a pinned image. Pin by digest or commit; keep the local images in `/root/.tmp`.
- Emulated processors are slow and flaky for long jobs; keep the target programs small.
- Plan 9 and Hurd test the boundary hardest. If a host operation cannot be expressed there, the right answer is a refusal by name and a recorded gap, not a change of the portable surface.
- A sealed or re-materialised program (the VRE case) may need runtime code generation: check each new system's rules for writable-and-executable memory before promising it.
- Unverified facts above are the largest risk: phase 0 exists to remove them before code.

## 10. Open decisions for the owner

1. Order after DragonFly: processors of the BSDs (phase 3) before the illumos family (phase 4), as written, or the other way round.
2. Whether Plan 9 is worth the new image format and the many refusals, or stays a later research target.
3. Hurd: wait for x86-64 Hurd, or build a 32-bit x86 processor back end (which also serves older BSDs and Linux i386).
4. Whether HardenedBSD and MidnightBSD runs belong in the default `bsd` group or in a separate optional group.
5. Whether SPARC 64 is wanted at all; it needs a processor back end first.
