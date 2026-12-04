# Build queue (started 2026-12-03)

Everything under `docs/` that describes something to build, with its owner, and everything known to be failing or unbuilt.
Rule for slots (owner, 2026-12-03): keep four agents working at all times, never more. When one finishes, record what it left open here and start the next queued item. The queue is a rotation: a finished pass goes to the end of the queue while anything in its item is still failing or unbuilt. This replaces the earlier pause on second rounds.
Pages under `docs/conventions`, `docs/audit` and `docs/std/ledger` are rules and records, not build items of their own.

## Running
| Id | Item | Design | Code |
| :--- | :--- | :--- | :--- |
| compiler | compiler until complete | `docs/conventions`, `docs/platform/vdk` compiler pages, `vbf`, `dcvbf` | `vdk/tools/vetrac/compl` |
| structures | structures and mathematics | `structures.vcf`, `docs/std/math` outside adv-math-calc | `vlib/_base/{algorithm,container,math}` |
| system | system libraries | `docs/std/core`, `docs/std/systems`, `docs/non-std/sys`, `system.vcf` | `vlib/_base` except math |
| naming | naming and directory | `docs/platform/vndi` | `vlib/vndi` |

## Queued, in order
Items with new owner decisions come first.

| Order | Item | Design | Code | Open work |
| :--- | :--- | :--- | :--- | :--- |
| 1 | sealing | `docs/platform/seal` | `vdk/tools/vetrac/{encrypt,ec,seal}` | S list; not resumed: the permission check refused the request, waits for the owner |
| 2 | installation key limits | `docs/audit/installation-key.md`, `docs/platform/seal` | `vdk/tools/vetrac/{seal,encrypt}`, `.github/workflows/release-key.yml` | K list |
| 3 | vulnerability prevention | `docs/vulnerability-prevention` | areas no running item owns | P list (eighth pass 0df815391); finding rows to write when `vulnerability-fixes.md` is clean |
| 4 | `vetra` command line | `docs/cli` | `vdk/tools/vcmd` | C list (seventh pass 38fe4eee8); `vcmd` unit tests wait for the owner; wire the new workspace tables, `pkg add --workspace-dep` and manifest lint levels (24db7b6ec) |
| 5 | translation | `docs/platform/vdk/translational` | `vdk/tools/vetrac/translational` | X list (6d25d8e10) |
| 6 | development tools | `docs/platform/vdk` tool pages | `vdk/tools` | T list (workspace manifests, docstring lint, 24db7b6ec) |
| 7 | virtualization | `docs/non-std/virt` | `vetra/others/virt` | V list (whiteouts, bulk memory, network control queue, e1024825d); `enclave` facade checks wait for the owner |
| 8 | engines and lookups on `mvc` | `docs/engines` | `vdk/engines`, `vdk/lookups` | E list (pass 7: findings fixed, five more packages; `compression`, `security`, `pipe`, `re`, `math` rest) |
| 9 | runtime environment | `docs/platform/vre` | `vdk/vre` except vlib and vvm | V list (index anchors, sessions, larger archives, 5a2e200bb); `.rpm`, `.pkg`, `.msi`, add-on installation, archive streaming |
| 10 | service libraries | `docs/std` service families, `docs/non-std/net`, `services.vcf` | `vlib/stdlib` | L list (c0c3df4ed: stream writer, property lists, hashing ring, document reader, log levels) |

## Held until the compiler is complete
| Order | Item | Design | Code |
| :--- | :--- | :--- | :--- |
| A | debugger and executor | `docs/platform/vvm` pages 1 to 15 and 36 to 39, `docs/cli/vetra-debug-execute-and-checkpoint-cli.md`, `docs/engines/{debug,execution,interpreter}-engine.md` | `vdk/vre/vvm`, `vdk/tools/vdb` |
| B | rest of the virtual machine | `docs/platform/vvm` compression, compute and memory, model pages | `vdk/vre/vvm` |
| C | bootstrap | `docs/vetra` | `vdk/tools/vetrac/seed` |

A starts first when the compiler is complete. The engines item covers `vdk/engines` only, not the virtual machine.

## `mvc` finished (plan steps A to D and the borrow check, 2026-12-03)
- Last commit 2e0a75dc2. The engines and lookups rewrite is unblocked and takes the first free slot. VP-MVC-06 and VF-09 still read as open in the vulnerability pages.

## Open work

### Compiler (running; running table in `compiler-and-kernels.md`)
- Segfault: a `$match` on a Result with a nested Result `$match` in an earlier arm, when a later arm binds its payload (memory safety).
- Bypass code generation beyond bounds, overflow and containers; SYNC containers, worker and process waits, budgets, other modes, effect lints.
- ARM64, RISC-V, Windows, macOS and BSD back ends; optimisation levels 1 to 3.
- Library compile across the whole tree; documentation code blocks; the six old numeric kernels as libraries.
- Constant time and secret annotations and intrinsics, `$cls` `$build` (block library cryptography); module level `$static` is now accepted.
- Certificate verification: revocation and anchor scope reported enforced; check a child authority's `name_permit` against its issuer's (security).
- Gaps met while compiling `vlib/_base` (system libraries, 2026-12-04, compl_stable of 06:11). A line that begins with `+` as a continuation is refused (E11122), one that begins with `&&` is accepted.
- `$impl` on an enum (`$enum: W : uint8 { A <- 1, B <- 2 }`): a method call on a value `w.num()` is refused (E11210), and inside the method `$cslf as uint8` is refused while `(*$cslf) as uint8` is accepted.
- A function value cannot be tested for null: with a parameter `$fn(uint64) -> int64 f`, `(f as uint64) == 0` fails intermediate code verification (E11301) and `f == 0` is refused (E11210).
- Two slice of reference element types in one unit are refused (E11202): `&[&A] set` passed as `ua(set[0])` and, in a second function, `&[&B] set` passed as `ub(set[0])`. Blocks the `concurrency` facade (`sync/primitives/waiting/channel.vtra:193` with `promise.vtra`).
- `$await` on a user structure with a `$fn:"poll"` inside an `$async $fn` is refused ("$await needs a $handle"; `concurrency/execution/futures.vtra:15`). Blocks the `concurrency` facade.
- `&&uint8` in a type position is read as the operator `&&` (E11120; `& &uint8` parses); no reference can be taken of a slice variable (a `&[uint8]` variable passed to `& &[uint8]`, E11202); `*(w + 8)` on `*mut uint8` inside `$unsafe` is refused although the conventions allow it.
- One system call number with two argument lists (`E1-1302 $throw`); derived `==` error location; `fabric.vtra` `PipelineKernel`.
- Needed by lowering: importable VBF writer, foreign records, `META` language byte, external imports, saturating float to int and truncating signed remainder, data relocations, compare and branch fusion fault, word form writer; registry rows listed in `translational-lowering.md`.

### M: structures and mathematics (pass ended 2026-12-04, partly open; `structures.vcf`, `.dmp/.audit/build-base-algorithms-progress.md`)
- Fourth pass of 2026-12-04 (8d1711cb3, 102723e90): the 200 files pass `--lib --check --integer-slash --library-copies`; the 107 plain `*smoke_test` self checks and the 8 test files pass in the development profile. This replaces the failure counts below.
- Fifth pass of 2026-12-04 (1c6d944e9): the same recheck with the stable compiler after the later compiler commits is clean (200 files strict, 108 self checks including byte, 8 test files). New `_base/math/signal/{recursive,finite,sampling,conversion}`: second order cascades with state and forward and backward filtering, maximally flat and equal ripple low and high pass designs, equalizer sections, convolution and correlation, windowed finite filters, rate change, band sampling and converter relations; they pass the strict check with both facades, and `structures_signal` (13 tests, uncommitted) passes in the development profile. Still unbuilt in `std-signals-library.md`: band and elliptic designs, equal ripple finite design, spectrum estimation, adaptive filters, state space, converter measurements, the toolbox and the fixed point kernels. The other documents of `docs/std/math` are as before; `math self test` case 10 and the `calculus/grad` regeneration were not touched.
- `container/byte` is rewritten in the accepted dialect and checks with its facades (8d1711cb3). Not built from its specification: `transmute_to`, the text codecs and zero copy `as_mut_bytes`.
- The library copies reported in `_base/math/piecewise`, `stmac`, `tensor` and `decimal` now clone their lists (102723e90). Tensor views therefore copy elements; views sharing storage with their source are not built.
- Integer slash: the quotients in `_base/{algorithm,container}` and the hand written `_base/math` units are `//` or `div_trunc`, negative operands keeping their results (102723e90). The check does not list places in generic bodies that are never instantiated; those found by a text search were changed, and the search may have missed some. `math/calculus/grad` units that stop in a compiler internal error were not checked.
- Second pass of 2026-12-04 (38fd27dad): of the 200 files under `_base/{algorithm,container}` and the `_base/math` facade, 197 pass `--lib --check` (full run, then the fixed units re-checked). The 3 failures are `container/byte` and the 2 facades above it. `byte.vtra` is written in a dialect the compiler does not accept: besides 120 `$let` lines, a scratch copy with those rewritten still shows unknown `&$cslf` return types and faults in its impl blocks, so the unit needs a rewrite.
- `adaptor/stack_queue`: the stack mode is now chosen at construction (`Stack[T]::new_mode`, `with_capacity_mode`, `with_tier_mode`), because the language takes no enum value as a generic argument.
- Third pass of 2026-12-04 (938492a19, 282efc857): the same full run gives 197 of 200 again, the same 3 failures.
- Unit self checks: each of the 108 `*smoke_test` functions was built and run alone in the development profile. 107 pass and `byte` does not build. The 21 that failed after the hash table change were diagnosed: overflow in words meant to wrap; real faults (the C quotient helpers, the sliding median comparison, node ids of the persistent vector, copies of tensors and automata that wrote into their source); and wrong expectations in the checks, corrected.
- For the compiler and the language owner: in library sources `out <- *reference` of a structure holding lists is accepted and shares the lists (program sources refuse it, E11340). Four such writes were found by running and by reading the sites a pattern search gave; copies made in other ways were not searched.
- For the compiler (memory safety, program sources): `list[i].field <- f()` where `f` grows `list` is accepted and ends in a segmentation fault; the element appears to be addressed before the call. Seen with a small program (a method that pushes, assigned into a field of an element, 300 times) and in `string_ds/tries` and `heap/integer_heaps`. The sites found by search in these areas now assign through a local (38fd27dad); the search was by pattern and may have missed some.
- VF-38: the library's own hash tables, text keys included, take a per process seed from the operating system random source and stop the program when it fails (938492a19; details in `vulnerability-fixes.md`). Order of iteration and timing may differ between runs where it follows the hash. `$dict` and `$set` in these areas (`algorithm/iterator`, `algorithm/graph`, `assoc_flat/index_map`, `container/string` and others) depend on the compiler part.
- For system libraries: `crypto/hash/digest/siphash` adds with plain `+` and traps in the development profile; `container/ds/core` has its own wrapping SipHash for tables.
- Blockers of the earlier pass: engine packages `dsa` and `testing` checked then; `vdk/engines/network` and `_base/encoding` pass `--lib --check` (fourth pass).
- `KeyHash` (`container/ds/core`) covers integers, `bool` and, added by the system libraries item, `str`.
- Catalog derivative layers declare no foreign functions; a row without an implementation returns not-a-number (3fb7b17a8).
- Development profile traps: wrapping forms are in the hash, mixer, random seed, SHA-256 and Bloom filter double hashing code and at the sites the self checks reached. Other overflow is not reviewed.
- Tests, uncommitted, pass in the development profile: `tests/vdk/vre/structures_{arithmetic,containers,catalogs,collections,copies,hash_seed,text_keys}.vtra`.
- The runs of this pass used a copy of the stable compiler with the committed prelude, because the uncommitted compiler work in the tree broke some checks at the time.
- Two permission denials on 2026-12-03; the owner approved both actions.
- `stdlib/numerics` generators multiply with plain `*` and trap in the dev profile (service libraries).
- 11 `docs/std/math` documents still largely unbuilt; 187 `calculus/grad` uses of `MATH_HUGE_F64` (grad is not regenerated); math self test case 10. The owner's math questions are untouched.

### `mvc`
- Narrow pass of 2026-12-04 (74d42aaaa): `mvc` has no unblocked work in this queue or in `minimal-systems-compiler.md`. What is left there needs the owner (user library for ARM64 and RISC-V, `$bypass` manifest, structures by value, engine gaps), the hosting site (the `cross` job), an emulator or hardware.
- VP-MVC-02 to VP-MVC-04 checked and fixed (01bbb6961; `minimal-systems-compiler.md`, "Tags, source limits and profiles"); VF-41 and VF-43 recorded as fixed in `vulnerability-fixes.md`.
- VP-MVC-05 met on x86-64 (b0a5000fd) and the compile time that grew with the square of the locals, parameters, fields or match arms fixed (ce9520be9). Still open and doable on this host: VP-MVC-01 (full review of ARM64 and RISC-V instruction selection by reading and assembling; not started). For the owner: the user profile accepts `-T` and port and interrupt instructions.
- VF-27 is fixed for `mvc` (`minimal-systems-compiler.md`, "Large frames"); the ARM64 and RISC-V probes have not run.

### `mvc`: owner requirements of 2026-12-04 (done, 33d23c827, 011988bed)

Check every line against `mvc` as built, add what is missing, remove or keep disabled what must be absent, and cover each with a Vetra test. Add the requirements to `minimal-systems-compiler.md`.

- Actively disable all AVX and SIMD: no vector instruction in compiler output, run time, startup code or assembly seed on any target; verify by scanning the output. Freestanding startup leaves vector units disabled in the control registers.
- Hardware floating point and SIMD are off by default and need an explicit switch. At present x86-64 floating operations use SSE (`float80` uses x87), so floating code is refused without the switch; the switch allows scalar floating point only. ARM64 uses general registers only and RISC-V an integer ABI by default.
- Owner guidance (later the same day): no vector lowering, vector types or auto vectorization at all; general registers by default; scalar lowering only. Floating point is not needed by kernels and firmware; no software floating point library is built now. SIMD written by hand in `$asm` stays possible (the program saves and restores the state), so the output scan covers what `mvc` generates and ships, not user assembly. The explicit floating switch exists for hosted code such as the math engines. How each line was met: `minimal-systems-compiler.md`, "Requirements of the owner".

Must be present:
- `$sizeof`, `$alignof` and `offsetof` at compile time.
- Unmangled `$extern` symbols, usable for assembly routines and linker script addresses.
- Byte level reinterpretation of any structure or memory region (bitcast, byte pointers).
- x86-64: no red zone (a switch, and never used in freestanding output).
- `memcpy`, `memset`, `memcmp` can be supplied by the program in freestanding mode and are never turned into calls to themselves.
- Conditional compilation, for architecture specific code.
- Code model and position independence switches: low physical addresses, higher half kernel, position independent code.

Must be absent:
- Garbage collection and hidden reference counting.
- Exceptions and stack unwinding, unwinding tables.
- Implicit heap allocation by any language feature.
- Hardware floating point or SIMD by default.
- Forced host startup (`crt0`, C library), a forced `main(argc, argv)` entry, host libraries linked automatically.
- Classes, inheritance and run time type information.


### `mvc`: bootloader requirements of the owner (2026-12-04, with the running `mvc` pass)

No new language features; backend and link output only.
- UEFI (64 bit): Microsoft x64 calling convention (`ms_abi`) on function pointers, `$extern` declarations and the entry point; PE32+ `.efi` output.
- Legacy BIOS and embedded stage 1: no 16 bit code generation. The 512 byte stage 1 is raw assembly that enters 32 or 64 bit mode and jumps to stage 2 built by `mvc`.
- Raw flat binary output at a fixed address, headers stripped (`objcopy` acceptable).
- Pointers, structures, volatile, inline assembly, linker scripts and freestanding mode: as present; verify.

Done: `@abi("win64")`, `--format=efi`, `--format=binary` (`minimal-systems-compiler.md`, "Bootloader requirements of the owner"). No image has been started.

### `mvc`: toolchain requirements of the owner (2026-12-04, with the running `mvc` pass)

- Freestanding output: no stack protectors and no stack probes by default (no thread local storage, no host handlers). Hosted large frame probing (VF-27) stays.
- Freestanding builtins: no hidden `libgcc` or `compiler-rt` calls; missing instructions are inlined or served by a small routine of `mvc`'s own.
- Custom entry point: any symbol; no forced `main`.
- Separate sections for functions and globals, so unused ones can be stripped (`--gc-sections`).
- DWARF debug information by switch, without changing generated code.

Done: probes in firmware and kernel code only by `--stack-probe`, `--gc-sections`, `-g` (lines and functions; no types or variables), an absent `--entry` is refused; protectors and library calls never existed (`minimal-systems-compiler.md`, "Tool chain requirements of the owner"). No debugger attached, no image started.

### `mvc`: boot build (built 2026-12-04, removed the same day on the owner's instruction)

A UEFI loader, a development loader, a first kernel, a first user program, their linker scripts, tests and a manually started emulator workflow had been built as far as hosted tests reach (nothing booted). All of it is removed: `vetra/vdk/boot/`, `tests/vdk/tools/mvc/boot/`, `.github/workflows/boot-trial.yml`, and the development loader lines of `release.yml`; the history up to 7c9b28f16 holds it. The reusable helpers and their tests moved into the `mvc` toolkit first (7c9b28f16). `docs/platform/boot/1-machine-boot.md` is now a design reference stating that no such software ships. Still open, for the sealing item: writing a `.vsig` (`docs/platform/seal/3-container-format.md`, section 8.4).

### `mvc`: development toolkit library, owner requirement (2026-12-04, with the running `mvc` pass)

"build mvc dev toolkit to build all kernels, firmware, OS, bootloader, kernels, drivers, ... in this folder `vetra/vdk/vre/vlib/mvc/` (use only all that can be used since only mvc will compile this library)". Only `mvc` compiles this folder; compl library passes, sweeps and workflows leave it out. Continues over several passes.

Scope rule of the owner (2026-12-04, overrides anything below that reads otherwise): toolkit only. Types, structures, functions and helpers from which firmware, kernels, drivers, daemons, services and bootloaders can be built; no actual software in this folder. Policy and main loops belong to the user's program. `vetra/vdk/boot` (loader, kernel, user program) is removed on the owner's instruction the same day ("remove it"); reusable helpers move into the toolkit first (running `mvc` pass).

Added by the owner the same day: "also build OS APIs, interrupts, I/O, syscalls and sigterms": operating system API layer, interrupt handling, input and output, system calls, signals (SIGTERM and the standard set, with termination and shutdown).

Owner checklist for the toolkit (tracked in its plan, one row each): bootloader, processes, threads, system calls, virtual memory, interrupts, privilege rings, I/O, index nodes, comms, IPC (sockets, message queues, ...), file system, daemons, kernels, drivers, translation lookaside buffer, PIDs (parent and child processes), scheduler, SIGTERM and SIGKILL. The table with state and what is missing is "Owner checklist" in `docs/platform/vdk/24-mvc-development-toolkit.md`.

State after the first toolkit pass (10b3fc0cf to 0ccc58632): built and tested on the build host against imitations or on its own processes, nothing on hardware: `core`, `memory`, `hardware` (register bus, mapped registers, transfer lists), `kernel` (signals, shutdown order, interrupt lines, deferred work, user memory checks, system call table, byte ring, device files and pipes, processes and numbers), `arch/x86_64/user_return`, `drivers` (binding, 16550 serial, PCI configuration), `services` (supervision); in the `mvc` user library signals, clocks and directories. The test step restricted to `tests/vdk/tools/mvc/`, `tests/vdk/tools/boot/` and `tests/vdk/vre/vlib/mvc/`: 364 passed, 0 failed, 24 helper files, 10 files under `compare` and `link` left to their own tests; no workflow was started.

Second toolkit pass (3f2b3d04f to b9498dea9), helpers only: the scope rule applied to the first pass, file system pieces with second extended layouts, the boot helpers kept and the boot software removed (cc5b80638), `space_unmap` of the `mvc` kernel library now names what forgets the translation (017f10f58), areas of address spaces, stale translation records, identifiers, shootdown, wait sets, futex pieces, permits, message boxes, run queues, local socket records, Ethernet to TCP header readers, ACPI tables and the device tree. Built with `mvc` and tested hosted; nothing privileged was run. The bootstrap fixed point at 70df6020a is good (compiler test layer left out).

Third toolkit pass: `mvc` now refuses a function whose `$asm` blocks are all for other targets, and its libraries carry `@cfg`; x86_64 registers, port bus and interrupt controllers, event timer, keyboard, frame buffer and virtio queue helpers, tested hosted against memory and imitations. ARM64 and RISC-V encodings, controllers and register instructions (assembled, never run). Then partition table readers (42a5763f4) and VP-MVC-01 read for ARM64 and RISC-V, with one RISC-V atomic fix (4285fc90e); the restricted test step then passed 373, failed 0, and the bootstrap fixed point at ace8d2273 is good (compiler test layer left out). Next: the remaining checklist gaps.

Fourth toolkit pass (e1e277ec3 to 0fbe409c0): offsets taken from memory compared with Linux v6.12 and published text (the keyboard echo reply, pause sequence and extended shift codes stay unverified and are marked); trap entry and context switch for ARM64 and RISC-V (assembled, never run); TCP connection states and retransmission timer, IPv6 and fragment reassembly; descriptor and credential passing and one way shutdown; virtio block, NVM Express and SATA AHCI structures; SMBIOS, ACPI fixed table and ARM64 and RISC-V entries, message interrupts, sessions and signal permission. All tested hosted against bytes, records and imitations. What remains in the checklist is mostly low value alone or needs a machine or an emulator (owner starts those).

First toolkit pass (last a55d5517a): core, memory, hardware, several kernel blocks, serial and PCI, supervision logic; 364 tests reported passing; hardware unproven. `mvc` resumed on the file system, virtual memory, synchronisation and sockets.

Scope rule applied to what was built (second pass): `kernel/shutdown` and the supervisor removed; processes, descriptor table, pipes, driver matching, serial port and panic reduced to types and helpers over caller storage; `filesystem/` added as helpers (block cache, index node types and permissions, paths, second extended layouts and checks, hostile image tests, two `mke2fs` images in scratch read correctly). The list is "Scope rule" in the toolkit's plan.

### `vre` regroup, owner approved (2026-12-04): "regroup"

- Groups: `foundation/` (layout, files, module_catalog, modules), `settings/` (config, policy, profiles), `delivery/` (install, distribution, integrity), `operation/` (launcher, hosting, diagnostics, conformance, registry). `vlib/`, `vvm/` and `vpi.vtra` stay.
- Each group gets a `vpi.vtra`; modules stay nested (`$vre::settings::config`).
- About 285 import lines (197 under `vetra/`, 88 in `tests/`), `vetra/vdk/tools/vcmd/build_front.sh`, two test scripts and the pages naming these paths. `git mv`, Write and Edit only; compile every moved module and runtime test; the move is one commit; untracked tests stay uncommitted.

### Open after the system libraries pass (2026-12-04)

- `vetra/others/virt/enclave/chains.vtra` has not been recompiled against the stricter certificate checks of VF-42. The check was part of a command the permission check refused: no pass runs it without the owner's approval.
- `_base`: `mem`, `os`, `sys`, `diag` pointer style rewrite; `container/byte`; `uda`, `pipe`, `re` imports. System libraries goes to the end of the queue.

### `mvc` stopped (2026-12-04)

After the fourth toolkit pass (804ad3f2d) the pass recommended stopping: what remains is low value or needs a machine or emulator that only the owner starts. Applied under the standing instruction; it resumes for a named checklist row, new `mvc` work, or the owner's answer on `-T` and port or interrupt instructions.

### `mvc` stopped again (2026-12-04)

VF-46 and the device tree bound are fixed (191e4a654); the pass sees nothing else unblocked that is worth a pass.

### Codec and crypto forms for `mvc` (asked of the system libraries, a9e9a84e9)

See `minimal-systems-compiler.md`, "Codec and crypto units". Checksums and LZ4 are mechanical, flate is the large change; the crypto primitives need fixed-form files over caller buffers. `compression` and `security` in the engines wait for these.

### E: engines and lookups on `mvc` (`engines-audit.md`)
- Measurement pass (6206349dd): first math units rewritten under `engines/math/plain`, bit identical on compared inputs, `mvc` builds each in under 1 s; fixed capacities (4096 elements and smaller). Whole set about 9 to 13 passes (agent estimate); catalog row evaluation needs `gen_adv_math.py` to emit the new form in `vlib` (owner).
- Scale on 2026-12-03: engines 342 files, 43,987 lines; lookups 531 files, 560,596 lines. In engines 175 files use lists, 230 strings, 98 `Result` or `Option`, 161 `$impl`: none of these exist in `mvc`, so they are rewritten with its types, structures, arrays and library.
- Lookups: change the generators under `tools/` and regenerate where a file is generated; never modify `derivatives.xlsx`, add no workbooks or sheets.
- Importers: only 5 tracked files outside these folders import them by path (`engines-importers.md`; an earlier count of 128 was wrong): `_base/pipe` (2), `_base/re` (2), the math self test. Keep each working under `compl`: write engine code in the part of Vetra both compilers accept, adapt these 5 where interfaces change, and say what breaks.
- `mvc` borrow checking exists (73e6f2883); use `&T` and `&mut T` wherever possible, raw `ptr` only where unavoidable and listed.
- Real backends only: no stubs or imitations; what cannot be implemented fails closed and is listed.
- `mvc` language stays minimal: each missing feature is written down in `minimal-systems-compiler.md` under engine gaps, with the files that need it, for the owner to decide.
- Run as a rotation of passes: after each pass the item returns to the queue until nothing in it is open.
- Pass order: gap report and lookup generators; `pipe` and `re` with their importers; math with its lookups; the other engines; the large unbuilt designs.
- Unbuilt designs: networking and TLS, database SQL and storage, parts of Raft, neural compression, parallel execution, most compiler targets; key exchange in `engines/security` needs a security review.
- Pass state: gap report written; lookup generators changed and lookups regenerated, built by both compilers. `pipe` and `re` pass partly done: new backend `engines/re/linear`; `engines/pipe`, the old `re` surface and the four `_base` importers still do not compile. Next: the rest of that pass, or math.
- Pass 1 (61a427f41, c06632b4d): gap report, lookups build with both compilers, linear regex backend `engines/re/linear` (nothing imports it yet). Open: `_base/pipe` and `_base/re` still do not compile; `engines/pipe`, old `engines/re` surface; math engines use `str`; math self test compiles but stops at load (`undefined symbol: gs_abs_2`); `calculus/grad/cn.vtra` fails on `str` methods; `gen_adv_math.py` change not run.
- Pass 2 (6ddcf098a and later): VF-07 fixed (copied keys, session performs the operations); every math package compiles with `compl` (`cn.vtra`, autograd, shadow tree); the math self test runs to the end with only the expected case 10 in development and release builds; its catalog case is `catalog_reciprocal.vtra` and stops at load on the undefined externals of `_base/math/calculus/grad/bd.vtra` (`gs_abs_2` first; `vlib`). Open: `engines/pipe` and old `engines/re` need rewrites, `_base/pipe` and `_base/re` with them; `dsa`, `testing`, `network`, `swarm_dcompute` stop on `vlib` errors; math engines on `mvc` need the owner's decision on `str`, lists, `Result` and `$impl`; `gen_adv_math.py` change not run. For the compiler: methods of an `$impl` for an imported structure are not found (`E11200`). Tests uncommitted under `tests/vdk/engines/{math,security,re}` and `tests/vdk/lookups`.
- Pass 3 (2026-12-04, measurement for the owner's rewrite decision): number theory and recurrence kernels, FFT family, guarded derivatives and quadrature (`math/plain`) and the number theory catalog searches (`math/discrete/math/number-theory/plain.vtra`) built by `mvc` and `compl`; answers match the old kernels bit for bit. Old code stays until importers move. Effort and the generator question: `minimal-systems-compiler.md`, "Math in the new form". For the owner: row kernels in `vlib/_base/math` take lists, so no engine solves under `mvc` until the generator emits them in the new form (changes `vlib`). The math self test shows only case 10; `catalog_reciprocal.vtra` passes since 3fb7b17a8.
- Pass 4 (2026-12-04): row kernels in the list free form: generator change made (`gen_adv_math.py --plain-root`, `gen_plain.py`), checked from scratch (60 packages build with `mvc`; 12,461 evaluated cells equal the old kernels under `compl`). **Not written into `vlib/_base/math`** (the structures pass owns it): run it there when that folder is free, then move the engine shells (`gen_engines.py`). Linear kernels rewritten (`math/plain/linear.vtra`). Fault in the old generated kernels: parameter order differs from the row listing in 155 rows, variable differs between the cells in 255 (`minimal-systems-compiler.md`, "Math in the new form"). Error registry duplicates are all in `vdk/tools/vetrac/kernels/priority` (kernels owner): `E_BUDGET_EXCEEDED`, `E_SHRINK_BLOCKED` numbered differently in `__vetragot__/core.vtra` and `__vmmu__/mmu.vtra`; codes 8306, 8308, 8312 named in both `__vetragot__/core.vtra` and `__vetragot__/kernel.vtra`.
- Pass 5 (2026-12-04): list free row kernels emitted into `vlib/_base/math` (61 files, 19.7 MB) and a shell `plain.vtra` in each of the 60 generated engines; all build with `mvc`, and under `compl` the shells answer every row as the old engines do apart from 565 listed fail closed cases. Argument order fault of the old generated kernels fixed by regeneration (292 rows, `tools/adv_math_gen/relayout_rows.csv`); `gen_lookups.py` repaired so that it reproduces the committed lookups. Open: `core` and `router` rest, numeric routes after a table miss in the shells, `calculus/grad`, `pipe`, old `re`.
- Pass 6 (2026-12-04): `distributed`, `swarm_dcompute`, `system_mesh`, `agent_orch`, `agent_graph`, `database` and `tensor` rewritten in place with fixed capacities; each has a test under `tests/vdk/engines/<package>/mvc/` (not committed) that passes under `mvc` and `compl`. Integer `/` places that `compl --lib --check --integer-slash` listed in engines (31, none in lookups) written as `//`, the signed one of the extended Euclid keeping the quotient cut toward zero; that also fixes `math/plain/discrete.vtra`, whose gcd differed from the core for operands of mixed sign. Open: `cache`, `network`, `testing`, `compilation`, `compression`, `dsa`, `security`; `core` and `router` rest; numeric routes after a table miss; `calculus/grad`; `pipe` and old `re` with their `_base` importers (the missing `$stdlib` modules are only the first failure; their `/` places cannot be listed while they do not parse). Compiler gaps as minimal cases: `minimal-systems-compiler.md`, "Non-math engines in the form `mvc` builds".
- Pass 7 (2026-12-04): the three vulnerability findings above; `dsa`, `network`, `testing`, `compilation` and `cache` rewritten in place, each with a test that passes under `mvc` and `compl` (not committed). Open: `compression` and `security` (wait for codecs and crypto of `vlib/_base` in a form `mvc` reads); `core` and `router` rest; numeric routes after a table miss; `calculus/grad`; `pipe` and old `re` with their `_base` importers.
- For the owner: `compression` and `security` depend on `vlib` units `mvc` cannot read; `mvc` needs about 2.6 GB for grad plus one small package.

### V: virtualization (`virtualization.md`)
- Pass of 2026-12-04 (merge and devices): layers merged into a new folder with whiteouts and removal on refusal (`container/merge.vtra`), WebAssembly bulk memory, virtio-net control queue, balloon free page reporting. `_base/stdio/selectors.vtra` now passes `--integer-slash`. One assertion of `wasm_test.vtra` edited, unrun. Open: multiple values, console multiport, offloads, overlay marks, `enclave/chains.vtra` compile (owner).
- Pass of 2026-12-04 (integer `/`, layer extraction): `others/virt` needs no integer `/` change (listing and text search; `enclave/chains.vtra` and what includes it not compiled, the owner decides). `container/extraction.vtra` writes a listed layer into a folder, confined to it; layers with whiteouts refused. Seen for the `vlib` owner: `_base/stdio/selectors.vtra` still divides integers with `/` (lines 22, 120, 121, 166).
- Pass of 2026-12-04 (34d4fa15d, 3887cbb84): quote certificate chains against caller supplied roots (test authorities only), virtio socket ring and a connection leak fixed. The older "X.509 knows only Ed25519" line below is stale.
- Pass of 2026-12-04: VF-30 and VF-32 fixed, quote signature checks (`enclave/signatures.vtra`, only on test built quotes); `wasm_test.vtra` passes in both profiles. Open: VF-31 (owner); Zstandard workspace shared per process; certificate chains and collateral (system libraries: X.509 knows only Ed25519); layer extraction; more WebAssembly and virtio.
- VF-30 (WebAssembly interpreter recursion exhausts the host stack: execute iteratively; routine stacks hold about 32 guest levels), VF-31 (WASI random deterministic with seed 0 by default; owner question), VF-32 (deep layer paths expensive).
- Pass of 2026-12-04: WebAssembly floating point, imports and host free WASI, virtio PCI and devices, error predicates, container layer formats; 74 files compile. Open: development build stack exhaustion in `wasm_test.vtra` (release passes); layer extraction; quote verification can now use `curve/nist.vtra`; for the owner: WASI random uses SHA-256 not ChaCha20, host functions are plain pointers, absolute symlink targets in layers are refused, no MSI-X vectors.
- Pass of 2026-12-03 (c68b8c805): cgroup faults follow the new quota statuses, enclave encoding recorded in the design page (the older bullet below asking for it is done), 57 files compile, tests pass except `wasm_test.vtra`, which was not run (waits for the owner). Quote verification blocked: no ECDSA P-256 or P-384 verification under `vlib` (system libraries).
- Real cgroup hierarchies, kernel seccomp loading, KVM, enclaves untested; evidence parsers never checked against real quotes; quote verification and sealing unbuilt.
- Tar reader refuses links, devices and extended headers, so most real images; compressed layers and extraction unbuilt; WASI, wasm imports and floats, other virtio devices unbuilt.
- Confirmed by the owner (2026-12-03): enclave report data encodes the key length as 8 bytes little endian, nonce at least 16 bytes. Next pass records it in `docs/non-std/virt`.
- Elsewhere: `sys_quota_path` has no length check (system libraries, sent); tar reader treats a zero limit as unlimited (service libraries); lists inside structures are shared (compiler VF-02).

### K: installation key limits (third pass ended 2026-12-04, partly open; `installation-key.md`)
- Done in the third pass: `VF-34` key half (no default root, `strip` fails when it cannot confirm), strict Ed25519 verification from the library, the key record also hashes the programs in `bin/vetra_libexec`.
- Done (command line item, fifth pass): the comment above `key_words` in `vcmd/matrix/protect.vtra` no longer speaks of a default root in `vetra_key`.
- Done in the second pass: password commands work in both profiles; new protection uses Argon2id 46 MiB, 1 pass (keys protected earlier stay readable); VF-20 fixed.
- Hybrid suite 2 is not wired into `vetrac/encrypt` writer, parser, trust store or commands (waits for the owner); hybrid certificates undefined.
- Stronger Argon2 parameters wait for faster generated code.
- Container cases in `release-key.yml` never run; virtual machine and WSL steps untried; exact clones that keep every mark stay undetected.
- Key tests in `tests/vdk/tools/seal_key` are uncommitted, so `release-key.yml` only warns on GitHub.

### Y: system libraries (running; pass ended 2026-12-04; resume list at the top of `system.vcf`)
- Goal (owner question, 2026-12-04): every `_base` package compiles. Survey of top facades: 13 of 27 accepted; refused: concurrency, container, diag, mem, os, pipe, re, stdio, sync, sys, time, ucf, uda, vetra_lang.
- Later pass of 2026-12-04 (5dec705cd, fb5e234f8, 9f6cc6575, bee6b4fa7): the 56,333 folder-only ledger rewrites are reverted (ledger still uncommitted); the SipHash rounds of `_base/crypto` no longer trap in development builds; certificates and revocation lists verify with ECDSA P-256 and P-384 and RSA 2048 to 4096 bits, PKCS#1 v1.5 or PSS (`x509_verify_issued`, `x509_crl_verify_issued`, `x509_chain_verify`; chains of the AMD and Intel shapes made with openssl pass), so virtualization can build quote chain checks (vendor roots, collateral and real quotes are not covered, and the TLS leaf stays Ed25519); modular add and subtract wipe their temporaries.
- Pass of 2026-12-04 (213db27c5, b71f02bb2): directly written `&T` parameters of `_base/crypto` and `stdlib/crypto` are `&mut T`; text is a hash key; SHA-2 finishes, HKDF, PBKDF2, the stdlib field product and the Edwards group operations wipe their states; `ed25519_verify_strict` refuses a small order key or `R` (`ed25519_verify` is unchanged; the sealing port can call the strict form); the four generated tests were rewritten with the file tools; the `algorithm`, `encoding` and `vetra_net` facades compile. 213db27c5 also took two half edited `stdlib/db/orm` error files of the service libraries pass by mistake.
- VF-10: the X25519 and Ed25519 ladder bits of `_base/crypto` are `$secret`; the release code of the swap has one conditional branch, on the loop counter. The field arithmetic is not `$const_time`; no timing measurement.
- Writing through `&T`: about 150 parameters in `_base/crypto` and `stdlib/crypto` still only pass on to a writer (`secure_transport/session`, `certificate/validation`, `group_proofs`, hash traits, cSHAKE).
- Fixed: Argon2, BLAKE2b and Poly1305 no longer trap in development builds (Argon2 about twice as fast); challenge response and digest authentication pass the constant time rules; codec decoding wraps; ECDSA P-256 and P-384 verification added (`stdlib/crypto/primitives/curve/nist.vtra`, RFC 6979 and openssl; variable time, public inputs only, no signing); `_base` generics and hw facades check again.
- Fixed earlier: Ed25519 signing in `_base/crypto` (lost carry), secp256k1 generator and reduction, stdlib Ed25519 field fold and ML-DSA hint use trapping in development builds, AES (core checked `$const_time`; modes, key wrap, CMAC, GCM, XTS match openssl or published vectors), `_base/os/native_ffi/elf.vtra` compiles.
- Compile pass of 2026-12-04 (1bd9a49bb to 0f2c65636): 18 of 27 top facades pass `--lib --check`; stdio, ucf, vetra_lang, time and sync now do. VF-42 is fixed (60dee8675). One file at a time over the 2053 `_base` files: 1972 accepted, 74 refused, 7 not decided (the `_base/vpi.vtra` facade, and `math/calculus/grad` `ft1` to `ft4`, `ftacc` and its facade, over 120 s; the other 43 `grad` files pass).
- Refused: mem 35 (C pointer style port: arithmetic on `&uint8`, `*(p+i)`, references against 0; 9 files hold their own faults); os 14 (the same in `clib/data`, `clib/stamped/checked`, `clib/text` and `native_ffi/call`); diag 5 (all through mem); sys 3 (`import_system/util`, the same style); uda 5 (`_conversions` pointer casts; `_functional` and `_dimensional_analysis` import `$stdlib::math` modules that do not exist, service libraries); concurrency 4 (two compiler gaps in the compiler list above); container 3 (`byte/byte.vtra` needs the rewrite, not started); pipe 2 and re 2 (engine parsers and the files themselves import unknown `$stdlib` modules); `grad/ft5` ("compl: internal error: too many functions", compiler).
- Generated code: `secure_zero` is a byte store loop, not the documented `rep stosb`; the stack code generator keeps Argon2 slow.
- Only the SHA-256 path of challenge response is `$const_time`; the generic hash, MAC and key derivation of `stdlib/crypto` are not.
- VF-17 partly open: wipes cover SHA-256, SHA-512, HMAC, HKDF, PBKDF2, ChaCha20, the generator, one time passwords, operating system random, bignum modular arithmetic and the Edwards operations; not other scalar arithmetic or the other hashes, MACs and signatures of `_base/crypto`. A `$list` assigned or read through a reference shares storage, and lists are not freed in loops (compiler).
- `ucf_frame_wrap` and `ucf_frame_unwrap` refuse: the frame reader they imported does not exist.
- Unwritten: proc sandbox section 4; the `docs/non-std/sys` observability and security, distributed storage, streaming and cluster libraries; unmatched names; partial rows. `sys/ipc` and `sys/process_sandbox` have no runtime test; ticket logic unreviewed. The hybrid ML-KEM exchange has a round trip test only (its parts match openssl); FROST has no RFC 9591 vector run.

### X: translation (`translational-lowering.md`)
- Not started: Go, JavaScript, TypeScript, Python, Ruby (the last four also need a runtime model; `ruby` and `tsc` absent on this host), VBF back to source.
- C++, Java, Rust (textual MIR of rustc 1.98.1 only) are small subsets; C and LLVM IR still partial; source maps, rest of the C diagnostics, word form decoder.
- Compiler: pool blob writer fault, foreign records, external imports, word form writer, recovery records for binary inputs.
- Pass of 2026-12-03 (a376d2f24): VBF back to C built (`vtra_lower emit-c`), pool blob fault fixed. The first bullets above on those two are done.
- Later pass: the shell runners are replaced by Vetra tests in `tests/vdk/tools/translational` (uncommitted; provider output and native statuses are recorded fixtures; `emit_*` need `clang`, `emit_programs_*` need `tests/vetrac/compl/lang`). LLVM IR: `byval` and block operations of any length added.
- Pass of 2026-12-04: VF-28 fixed (`mktemp -d`); LLVM IR odd integer widths (as values) and `llvm.trap`. The compiler's translation writer items are not done.
- Following pass of 2026-12-04: LLVM IR aggregate values and under aligned accesses; every compiled LLVM sample is now lowered.
- Later pass of 2026-12-04: integer `/` migrated to `//` in the translation sources (non-negative operands); LLVM IR aggregate parameters, merges and selections, overflow and saturating arithmetic, bit counting, byte reversal and funnel shifts.
- Next pass of 2026-12-04: LLVM IR odd integer widths in memory, `bitreverse`, saturating left shifts; atomic operations (not the 128 bit ones) in the C emitter; no unary operator of the translation sources meets `as` without parentheses (text search, nothing to change).

### T: development tools (`development-tools.md`)
- Workspace pass of 2026-12-04 (24db7b6ec): `vpackage` reads workspace inheritance and has `add --workspace-dep`; `vlint` sees statements after a docstring. Open for the command line: its workspace reader refuses the three new tables and does not forward the option. Open here: as in the pass below, and publishing a package that takes from its workspace; `$lints` is applied by no tool.
- Following pass of 2026-12-04 (57fe79a4b, ca8a06092, 348e8868a): integer `//` in the tools and their tests (every tool checks clean with `--integer-slash`); `vlint --fix` for legacy spellings; `vtest --doc`. Open: HTML documents and `vetradoc --test`, block YAML manifests, `$mk_verify`, `$vetrac_version`, benchmarks, fuzzing, coverage; the command line forwards neither `lint --fix` nor `test --doc`.
- Later pass of 2026-12-04 (bf4e3e9d5, 8c63b523a, 6f788051b and the archive commit): package signatures verified by the library inside `vpackage` (no verifier program); `pkg update --aggressive` and `--breaking`; `vmake` parallel rules, `$mk_pre`, `$mk_post`, `$mk_toolchain`; package archives are Zstandard frames. The matrix runner had 332 passes and the 10 expected failures of the skipped helpers. Open: block YAML manifests (library unit unverified), `$mk_verify`, `$vetrac_version`, HTML documents, doctests, lint autofix.
- Pass of 2026-12-04 (b24be4411, b2b8cb0e1, bfad8353b): VF-13 default refusal (`index unsigned` opts out); `pkg update --precise`. The matrix runner had 329 passes and 10 failures in translate, keys, mvc and vre lines whose helpers were not built; its two `keys` lines without `--root` were removed.
- Pass of 2026-12-04 (e6bee2341, 9c7291db0): `vpackage update`, trust line `index ends`; `vetra pkg` does not forward `update` or `snapshot` (command line). VF-13 default refusal needs an owner decision.
- Pass of 2026-12-03 (42d29e83e): `vpackage add` and `remove`, signed snapshot end (`--until`), the old Python checks replaced by uncommitted Vetra tests. Open: VF-13 residuals; `update`; verification of library Ed25519, zstd and YAML; `vmake` parallel rules and hooks; docs, lint, benchmark and fuzz tools; `vcmd` not rebuilt after `h_now` was added to `host_io`; the VF-13 finding row (vulnerability item).
- Assembler, disassembler, image canon, rehash, verify and fuzz, linker: wait on the virtual machine set, a `.vobj` layout and a compiler that writes objects.
- `vmake`: parallel rules, sandbox, `$mk_pre`, `$mk_post`, `$mk_toolchain`, `$mk_verify`, watch, remote cache and other refused constructs.
- Package add, remove, update, yank, search, audit, login, network registries; benchmarks, fuzzing, doctests, coverage, HTML documents, typed lints, autofix, front dispatcher, `vetrap`.
- TOML, YAML, zstd and Ed25519 library units unverified here, so those work-arounds remain.
- Pass 2 (5ff4dc20b): VF-14 fixed in `vpackage`; VF-13 scopes and opt-in signed index added. Open: unchecked without an index key, no snapshot expiry, `vetra pkg` does not forward `snapshot/yank/unyank/search/info`; old Python checks under `tests/` need porting to Vetra.

### R: runtime environment (`runtime-environment.md`)
- Compiler pass: the same copies remain in `vre/registry` (verifier, view, check). The registry now assembles into a scratch file; `errors.vrg` was not regenerated.
- Later pass of 2026-12-04: `integrity/digest.vtra` adjusted and re-checked; 18 runtime tests reported passing; nothing persisted depends on table order. Older "Library faults" and 3.7 GB lines below are stale. Open: registry collisions (compiler), items waiting on the VM and sealing.
- Pass of 2026-12-04 (later): 18 runtime tests reported passing on a committed export; registry assembly memory 3.5 GB to 0.24 GB. Re-check `vre/integrity/digest.vtra` after the system libraries hash changes land. `vdk/lookups/errors.vrg` is behind the tree (engines and lookups item). `vre` already reads `conf/policy/seal.yml` under the runtime home (bears on VF-35).
- Pass of 2026-12-03: distribution units compiled, tested and committed (the older bullet asking for it is done), signer finding closed, registry updated for the compiler move rules; 18 runtime tests reported passing. Open: items waiting on the virtual machine and on sealing; error registry assembly (duplicate names and codes); `vulnerability-fixes.md` VF-18 remark and VF-01 row are stale (vulnerability item).
- Waits on the virtual machine: run and dry run, image and `.vlib` verification, boot image, instances, agent interface, conformance levels, non-Vetra hosting and value marshalling.
- Waits on sealing: rematerialisation, sealed input, `.vsig` signatures, revocation feed lists, seal policy floor and ceiling.
- Not built: package manager forms, Windows `.zip`, add-on and bundle artifacts, `current` link, registry index anchors, executable memory probe, archives over 64 MiB unpacked, two old test families.
- Library faults: zstandard traps computing a frame content checksum (system or service libraries); `$std::errors` as a package does not compile (`_base/errors/runtime/core.vtra`).
- Error registry cannot be assembled: `E_BUDGET_EXCEEDED` and `E_SHRINK_BLOCKED` have two numbers each; three codes have two names; scan peaks near 3.7 GB; generated tables differ from conventions 8.16.
- Pass of 2026-12-03 (VF-18 fixed, `$drop` repairs): first compile and commit `vre/distribution/artifacts.vtra` with the changed `archive.vtra`, `vpi.vtra` and its test (never compiled); rerun the 17 tests on the newer compiler; update `runtime-environment.md`; mark VF-18 fixed in `vulnerability-fixes.md`.

### L: service libraries (running; resume list at the top of `services.vcf`)
- Passes of 2026-12-03 (c742824bc, a82fb72be, 77bf0b65d, 046ceb6c9, 9e7bc11d1 and the dialog fix after it): VF-15 fixed; XML path, property list reader, console and benchmark pieces; the `file`, `devtools`, `net` and `net/transport` facades compile. Waits on transport, hub and session models are now stepped functions (the old `$await` on a polled struct is gone). Tests under `tests/vdk/stdlib` and `tests/vulnerability/stdlib` pass in both profiles (uncommitted).
- Pass of 2026-12-04: error kinds returned as statuses are `int64` (`ERR_DB_*`, `ERR_DF_*`, `ERR_NOSQL_*`, `ERR_ORM_*`, `ERR_SQL_BUILDER_*`); the `db` and `loom` facades compile; render contexts are made with `sql_ctx_new`. Commit 213db27c5 (system libraries) carried the two ORM error files half edited; repaired and compiled. New tests pass in both profiles (uncommitted).
- Next pass of 2026-12-04: the `backend` and `backend/workers` facades compile (dependency container, certificate renewal, worker pool, cache, snapshot). Queue snapshots are bounded before use, oversized renewal replies are refused, and seven byte hashes now wrap instead of trapping in development builds.
- Whole check of `stdlib` without `crypto`, committed snapshot 29b4294a6 (`--lib --check` per file, snapshot prelude, 200 s limit): 1160 accepted, 78 refused. All refusals are in `math` (37), `ml_dl` (20), `science` (19) and two timeouts (`vpi.vtra`; `backend/vpi`, which passes with a longer limit). Common first causes: implicit narrowing in `math` transforms, matrices and `science/units`; a float conversion in `ml_dl/.../tensors/float_ops`. A snapshot check needs `--prelude=` inside the snapshot, or its libraries are judged as program sources.
- Whole check of `stdlib` with `crypto`, committed snapshot 23ba83527: all 1334 files accepted (1332 within 200 s; `backend/vpi` takes 235 s and the top `vpi` 991 s). The `math`, `ml_dl` and `science` refusals above are fixed: explicit index and length conversions, facades that listed themselves, float bit views. Two real conversion faults fixed (`ldec_inverse_mod`, `poly_eval_mod` passed negative remainders to unsigned modular helpers). New tests pass in both profiles (uncommitted).
- Compiler pass: after `E11203` on the left side of `||` the parser reports spurious `E11120`/`E11122`: `$if (w.len() < n * n || v.len() < n * n)` with `n` an `int64`.
- Integer `/` migration of `stdlib` done (985cfac97): unsigned operands take `//`, signed operands whose sign can differ take `div_trunc`. `compl --lib --check --integer-slash vpi.vtra` over the snapshot of 196f26852 lists nothing (1009 s); files with remaining `/` were also listed one at a time, and generic bodies were searched by text.
- New: binary document (BSON) writer, `file/external_store_formats/document_writer.vtra` (2a2d03a4f); tests `integer_quotient_test` and `binary_document_writer_test` pass in both profiles (uncommitted).
- Compiler pass, check time (top `vpi` about 1000 s): the cost of every statement grows with the square of the number of imported modules. Minimal case: `main` imports M modules, each holding one trivial function and `$export: $all;`, and declares 200 functions of 20 statements `x <- x + 1;`. Time of those functions: about 1 s at M=1, 2 s at M=100, 9 s at M=200; with `$if` statements 35 s at M=400. Empty functions cost nothing extra. Declarations also grow faster than linearly: one module of 10000 `$const` checks in 2.7 s, of 40000 in 24 s; 4000 `$struct` in 3.3 s, 8000 in 12 s. In the tree, `crypto/secure_transport/session` accounts for most of the 75 s of `net/vpi`, and 200 unrelated functions cost 1.2 s alone but 4 s over `_base/os/services` and 11 s over `session/conn`.
- Next pieces (335d3ac14, 06b3f1163, df7677f62, 0f5489a3f, b0ac1d471): uncompressed Brotli stream writer (layout accepted by the installed reference decoder), property list writer and data value reader, consistent hashing ring with virtual nodes, binary document walk and validation, kept log levels from a configuration text. Their tests under `tests/vdk/stdlib` pass in both profiles (uncommitted).
- Unbuilt: compressing Brotli encoder, piecewise decoding, large window; parts of address translation and edge ingress; binary property lists, real and date values, the rest of the XML path language; columnar array format, XML transform, floating, binary and time values of binary documents, offset table builder, logging outputs, formats and filters; `network_authentication_ticket`; missing and partial rows.

### N: naming and directory (`.dmp/.audit/build-vndi-progress.md`)
- State of 2026-12-04: accepted as a program source (3dc0de15f and the next pass); removals in the file store are signed (file 21, SS9); a first registry bind may be at any depth; search pages of signed stores are filled; a name lookup passes over datagrams that do not answer it. All naming tests pass in both profiles (uncommitted). 32 rows partial, 1 absent (a runtime duty).
- Open: a removal behind the library's back is seen only on lookup by a holder of a mark for that name; directory (LDAP) attributes are not signed and are reported unauthenticated; one list `clone` is shallow without a refusal (compiler).
- Never executed: the directory protocol network path, schema enforcement, registry over a socket to a second program, name lookup over IPv6 and truncated replies. Costs of the trust state lock and of the deep copies are not measured.
- Refused for lack of a facility: ldaps, StartTLS, authenticated binds, password modify, remote writes, referrals, encrypted mounts, runtime configuration.
- Ed25519 and SHA-512 pass known answers; no independent review or constant time claim. Stored version numbers are outside the signed statement, so a writer can alter a version undetected.

### S: sealing (`seal-and-cli.md`)
- Pass of 2026-12-04 (edc19d7ae): library review written, most of suite 1 ported to `vetrac/encrypt/typed` (not yet used by `vetra`). Open: port of the trust file, `seal`/`keys` commands and a program; front end change in `vcmd`; suite 2 after a review of `lattice_sign`. For system libraries: SHA-256 and SHA-512 finish and `hkdf_expand` do not wipe their state.
- Certificate chains and the trust file are tested and connected to `vetra seal verify`; lists that widen those of a higher authority are refused. Last run: 58 library, 103 certificate and trust file, 79 command checks passed.
- Move to the full language (decided 2026-12-04): library review done; parser, envelope, pinned trust, revocation lists, certificate chains, verification, opening and assembly ported in `vetrac/encrypt/typed` (58 and 47 checks). Open: trust file, commands and program, then the front end switch (needs `vcmd`), then suite 2 after an ML-DSA review.
- Key store, signing, decryption, rewrap, `keys init` also wait on a key store the design accepts. Library: `argon2_gb` traps in development builds; SHA-2 finish and `hkdf_expand` leave keyed state.
- Stored release counters, list epochs, installation trust file need the installation key and a byte format for the signed digest; V9 (runtime version and lowering feature source), V14 (negative vector 11), V15; rematerialisation and cache. Command line work is in list C.
- `--org-anchor`, `--may-certify`, `--chain` are not flags in `docs/cli`.
- Compiler: `vc_narrowing` does not hold a child authority's `name_permit` or `product_prefixes` to its issuer's (VF-11, still open for the compiler's certificate commands).

### C: `vetra` command line (resume list in `command-line.md`) (`docs/cli`, owner 2026-12-03)
- Pass of 2026-12-04 (seventh): `lint --fix`, `test --doc`, `doc --test`, `fmt`/`lint`/`doc` over default members, `--exclude` on `build`/`check`; `check --all` now takes every member. Runner 342 of 342; `vcmd` tests not run. Open: `$workspace_dependencies`/`$workspace_package`/`$workspace_lints` (need the `vpackage` manifest reader), Vetra replacement of the runner, installation not relocatable, strict sandbox. For development tools: `vlint` misses a legacy statement directly after a docstring.
- Pass of 2026-12-04 (sixth): `pkg add`/`remove` inside a member repaired (broken when `--verifier` left the package words); the one integer `/` in `vcmd` written `//`; runner 342 of 342. The `$test` files under `tests/vdk/tools/vcmd/` were not run (refused to another pass; the owner decides) and `workspace_words` is not compiled since its edit. Elsewhere: `tool_support/host_io.vtra:429` still uses integer `/` (development tools).
- Pass of 2026-12-04 (fifth): `test` at a workspace root runs over members (`-p`, `--all`, else default members); `pkg add`/`remove` inside a member edit it under the root lock (`vpackage --edit`); shell matrix runner 339 of 339 with all helpers built. Open: installation not relocatable; strict sandbox; `fmt`/`lint`/`doc` over members; the remaining `$workspace` keys; `run_matrix_tests.sh` has no Vetra replacement.
- Pass of 2026-12-04 (fourth): VF-34 (command line part) and VF-35 fixed after the owner's decision: `vetra keys` adds the root of its own installation or refuses; the seal policy is read from `<runtime-home>/conf/policy` and a file left in `bin/conf/policy` stops the command. `pkg update`, one workspace lock (`vpackage --member`), `test` takes profiles (`vtest --profile/-O`). Open: `strip` on an absent key folder (installation key); `pkg snapshot` has no documented word; installation not relocatable; strict sandbox; `run_matrix_tests.sh` has no Vetra replacement.
- VF-34: `vetra keys` does not pass its installation root to `vetra_key` (default `/opt/vetra`), and `strip` succeeds on an absent key folder. VF-35: the seal policy is read from `bin/conf/policy` in the release layout, the architecture page says `<runtime-home>/conf/policy` (owner question).
- Pass of 2026-12-04: `pkg add/remove`, the installation seal policy (`conf/policy/seal.yml`), manifest `$profiles`, `build`/`check` over `$workspace` members, `make --sandbox=on` (no sockets for rules). Open: installation not relocatable; one shared lock of a workspace; strict sandbox; `run_matrix_tests.sh` has no Vetra replacement. Key word forwarding is not done: this pass had the approval only as relayed by an agent, after a permission denial, and did not act on it.
- Pass of 2026-12-03 (862a1e2b2): VF-21 fixed (`VETRAC_FLAGS` restricted, E9230; `docs/cli` still calls it extra flags; the finding row still reads open, for the vulnerability item), `pkg search/info/yank`. Open: installation not relocatable; manifest profiles need `vpackage` `$profiles`; policy floor file, workspaces, build sandbox; `run_matrix_tests.sh` has no Vetra replacement (a Vetra test cannot yet build an installation).
- Build the whole documented command matrix of `vetra` on the front end in `vcmd/front` (today: `compile`, `seal verify`, `seal inspect`, `keys fingerprint`; every other command refuses).
- Dispatch to the real tools instead of writing second copies: `compl`, `vfmt`, `vlint`, `vetradoc`, `vtest`, `var`, `vpackage`, `vmake`, `vdigest`, translation, the runtime launcher.
- `vetra make` and the build system; configuration, flags, exit codes and diagnostics as documented; tests for every command.
- Debug, execute and checkpoint commands wait on the virtual machine (held item A); signing, decryption and key commands wait on sealing. Each refuses until its backend is real.
- Dispatcher built (6fa10a9ea): 329 runner checks reported. Open: installation not relocatable; `seal-and-cli.md` outdated statement; policy floor file, manifest profiles, workspaces; no build sandbox.

### P: vulnerability prevention (eighth pass ended 2026-12-04; `vulnerability-fixes.md`, findings VF-01 to VF-48)
- Eighth pass: naming signed removals, binds and search pages, zip form and Debian packages, layer extraction, binary document writer, `mvc` slices, the rewritten database, distributed, agent, lease, node and tensor engines, signal units (sampled). Fixed: naming absence check read only the marks held at its last load; restore of a graph run dropped a later requirement of approval; Raft handlers took the term of a sender outside the peer set. Open (engines): lease votes do not name their candidate; extreme counters, terms and log timestamps trap. Rows VP-LIB-37 and VP-LIB-38; finding rows wait until `vulnerability-fixes.md` holds no other session's lines. Tests left uncommitted: `tests/vulnerability/{vndi/shared_marks,engines/mvc/gates}.vtra`.
- Seventh pass: `mvc` toolkit readers and rules, enclave certificate chain and virtio socket and console changes, `vpackage` signature and archive changes, model header and unit parser. Fixed: VF-44 (set-group bit given to a non-member by the toolkit file rules; `node_made_mode` now takes who is asking), VF-45 (NVM Express submission head), VF-47 (model file header sums), VF-48 (unit exponent trap). Open: VF-46 (virtqueue ordering on ARM64 and RISC-V, `mvc`). Tests left uncommitted: `tests/vulnerability/{mvc/toolkit_rules,stdlib/model_header,stdlib/unit_exponent}.vtra`. Open now: VF-12, VF-46 and the open parts of VF-02 to VF-04, VF-10, VF-17, VF-19, VF-21 (page wording), VF-29; the list below of the sixth pass is older.
- Sixth pass (05f62ff20): VF-41 and VF-43 (boot, with the running `mvc` pass), VF-42 (certificate validation, system libraries); VF-40 sits in the compiler pass's uncommitted lines. The compiler regression programs were run by the `mvc` pass inside the bootstrap acceptance (341 pass, 7 fail, with the compiler pass).
- Sixth pass: boot loader and first kernel at 496431979, certificate signature verification (test passes in both profiles), VF-13, VF-31, VF-34 and VF-35 checked as fixed (read), the WebAssembly additions, virtio socket, naming round six and (sampled) the math argument layout; nothing booted. New: VF-41 (boot rollback protection can be absent while the machine starts; mvc and boot), VF-42 (certificate purpose and revocation list limits; system and service libraries), VF-43 (boot page tables keep a writable and runnable alias; mvc and boot). The compiler finding on `list[i].field <- f()` is VF-40, written by the compiler item and not committed by this pass. The compiler regression programs and `wasm_test.vtra` stay refused to this session.
- Open now: VF-12, VF-36 and VF-38 (until the compiler item commits its update of the rows), VF-41 to VF-43 and the open parts of VF-02 to VF-04, VF-10, VF-17, VF-19, VF-21 (page wording), VF-29.
- Fifth pass: VF-24, VF-27, VF-28, VF-30 and VF-32 stand as fixed (read); rows VF-10, VF-13, VF-17, VF-19, VF-29, VF-31, VF-34, VF-35 brought up to date. New: VF-36 (list release pass counts no returns in its size bound; compiler), VF-37 (naming: search by value told secrets; fixed), VF-38 (dictionary hash not seeded; compiler, structures), VF-39 (ORM function names and cast types unchecked in strict mode; fixed). VF-29 also open: a `&[T]` slice copied into a `[T]` variable or parameter can be written (compiler). Uncommitted tests `tests/vulnerability/{vndi/secret_matching,stdlib/sql_names}.vtra`. `tests/vdk/vndi/signed_entries.vtra` stopped at loading its policy from this session's scratch folder (naming). The compiler regression programs and `wasm_test.vtra` stay refused to this session.
- Fourth pass: new VF-30 (WebAssembly guest recursion exhausts the host stack: development frame 8336 bytes, release 7968, times 1024 calls; virtualization), VF-31 (guest random bytes deterministic by default; virtualization), VF-32 (layer listing cost with deep paths; virtualization), VF-33 (a manifest could turn `dev` into `release`; fixed), VF-34 (`vetra keys` does not name its installation and `strip` reports success on an absent folder; command line, installation key), VF-35 (seal policy read from `bin/conf/policy` in the release layout, documents say the runtime home; command line, owner). `compl` fixes of VF-27 and VF-29 checked. New uncommitted test `tests/vulnerability/vcmd/profile_builtin.vtra`. The compiler regression programs were again not run: the refusal given to the vulnerability session stands for it, so the owner's approval needs another session or the owner.
- Third pass: VF-07, VF-11 (compiler too), VF-21, VF-23 recorded fixed; new VF-24 (naming attributes unsigned, owner), VF-25 and VF-26 (directory replies, fixed in this pass), VF-27 (large frames are not probed against one guard page; compiler and `mvc`), VF-28 (translation scratch folders; translation), VF-29 (open parts of the shared reference rule; compiler, system libraries). Compiler item also: binding the payload of `Ok` on a `Result[void, E]` fails with a malformed module diagnostic. Tests left uncommitted: `tests/vulnerability/{engines/key_ownership,vndi/directory_replies,virt/wasm_parameter_limit}.vtra`. The two refused test runs were not run.
- Not checked yet: virtual machine, executor, interpreter, debugger, most libraries, other network clients, kernels beyond `__boot__`, sealing beyond the key tool, curve tools, the WebAssembly validator for the new instructions, package add and remove and workspaces in depth, the rest of the command matrix, cgroup, enclave, sandbox, hypervisor and container configuration code, seed, translation front ends beyond LLVM IR, most engines, lookups, ARM64 and RISC-V instruction selection in full; no fuzzing campaign.
- Second pass: statuses brought up to date (VF-09, VF-10, VF-13, VF-14, VF-16 to VF-18); new VF-20 (installation key), VF-21 (`VETRAC_FLAGS`, command line), VF-22 (WebAssembly parameter bound, fixed), VF-23 (naming). `tests/vulnerability/vre/run_install_conf.sh` is superseded by the Vetra `install_conf.vtra` (uncommitted, runtime) and fails the folder check of `testing.yml`. Refused by the permission check: running the compiler regression programs, and compiling and running `tests/vdk/virt/wasm_test.vtra` after VF-22 (virtualization: run it).
- Each owning item takes its findings on its next pass; compiler findings VF-02 to VF-06 (borrow checking, memory safety) and VF-08 were sent to the running compiler agent first.
- Engines findings: engines item. VF-10 (X25519 branches on secrets) and library cryptography: system and service items.

## Owner decisions of 2026-12-04 ("follow recommended" for the questions asked with a recommendation)
- The throwaway key a seal test run had created under `/opt/vetra` was removed on the owner's instruction.
- `vetra` forwards the key words (`vcmd`): approved; done 2026-12-04 by the coordinating session.
- The two refused test runs: approved after the files are read. `wasm_test.vtra`: run 2026-12-04 by the coordinating session (release passes, development exhausts the stack). Compiler regression programs of `tests/vetrac/compl/lang`: next vulnerability pass.
- Sealing: move `vetrac/encrypt` to the full language, after a review of the library cryptography it needs (front end build change in `vcmd`).
- Naming: sign attributes and contexts: done (930559f6d, ea84118ae, VF-24).
- Runtime: the release signature label `vetra-seal/v1/release` stays.
- `mvc` ARM64 and RISC-V: run the output on the GitHub runner (user mode emulator installed there, not on this host).
- Engines: `mvc` stays minimal; engines are rewritten without `str`, lists, `Result`, `Option` and `$impl`, a few math engines first to measure the effort.
- Installation key: replacement on copies stays automatic.
- Tests: clean up `tests/` and commit the Vetra tests once the running passes stop writing there.
- VF-34: `vetra keys` uses its own installation folder and refuses when it cannot be determined (done: 3295323c6, 6d67acc92).
- VF-35: the seal policy is read from `<runtime-home>/conf/policy`; a policy file in the old location is refused (done: 3295323c6, 6d67acc92).
- VF-31: WASI random is not predictable by default; the deterministic mode is switched on explicitly (virtualization).
- VF-13: a missing or replayed package index is refused by default, with an explicit opt out line in the trust file (development tools).
- Engines: `gen_adv_math.py` may emit the row kernels in `vlib/_base/math` in the list free form beside the old form; the fixed capacities are accepted (engines and lookups, after structures and mathematics).
- VF-38 (library part): `_base/container` hash tables take a per process seed from the operating system random source; order and timing may differ between runs (structures and mathematics).
- Standing (owner, 2026-12-04): follow the recommendation on every past, present and future question of any pass. It does not cover a refusal of the permission check, a step that cannot be undone, publishing (`main`, GitHub runs) or a question that has no recommendation.
- Integer `/` (compiler recommendation, accepted under the standing instruction): first refused between typed integers in program sources, then the tree is migrated, then `/` gives the documented float result.
- Standing (owner, 2026-12-04): `mvc` takes the next free slot whenever it is not running and has queued work.
- Math: the old generated kernels number arguments differently from the listed order (155 rows) and use different variables in the two cells (255 rows); regenerate them in one layout per row, with the list free files (done, c8cd9f61d: 292 rows; `tools/adv_math_gen/relayout_rows.csv`).
- `mvc`: `--float=scalar` is accepted in the user profile only (`mvc`).
- WebAssembly: one `deterministic` switch stays for clocks and random bytes. The other choices the passes made and marked as theirs (`mvc` types, runtime release layout, virtualization) stand.
- Ledger: revert the weak `vetra_module` rewrites (family folder evidence that defines none of the old names, `docs-and-data.md`), keeping a copy of the edited files outside the repository first (done 2026-12-04: 56,333 rows; copies in `/root/vetra_backups/ledger-2026-12-04/`).

## For the owner
- `mvc` and the crypto units: the fixed forms asked of the system libraries carry `$secret` and `$const_time`, which `mvc` refuses (a9e9a84e9). Accepting them unchecked is little work, but a build made only with `mvc` would prove nothing about timing. Recommended: keep refusing until `mvc` checks them.
- Runtime archive limit: raised from the confirmed 64 MiB to 512 MiB unpacked and 256 MiB a file (5a2e200bb), not streaming: an 80 MB library took about 10 minutes and 1.3 GB of memory. Recommended: keep the new limit and queue streaming.
- Precedence of `as`: `compl` applies it before unary operators, the conventions table (level marked proposed, R2-A4-05) and `mvc` after, so `~x as uint64` can differ silently. Recommended: first refuse a unary operator before `as` without parentheses, migrate the tree, then adopt the table.
- Integer `/`, stage two: after the compiler's stage one (c88184eeb), `vlib`, engines, lookups, translational, `mvc` sources, `vcmd`, development tools, runtime programs and `others/virt` still need migrating (`compl --lib --check --integer-slash` lists places) before `/` can give a float.
- `mvc`: the user profile accepts `-T` (the profile table refuses it; the removed first user program used it) and a user program can import port and interrupt instructions. Recommended: allow `-T` and say so in the table; refuse port and interrupt instructions in the user profile.
- `__boot__` priority kernel (15447d962) was added to the closed dunder set (add only paragraph in the dunder conventions). No design exists: it only boots `__pipeline__` then `__vctrl__` and answers status; firmware, image verification, memory maps, interrupts and devices are neither specified nor built. Say what it should do. The owner described booting on 2026-12-04 (reset vector, firmware, bootloader, kernel, userspace); a design page for that chain, with recommendations and the role of `__boot__`, is with the running `mvc` pass.
- Installation key (owner choice 2026-12-03: made at install time): built (`vetra_key`, `release-key.yml`, wired into `release.yml` and `bootstrap.yml`). Open, see `installation-key.md` section 7; an exact clone with identical marks cannot be detected (`strip` or `renew`); the workflows have not run on GitHub.
- Compile the libraries on the 64 GB machine (`tools/local_compile`).
- Mathematics: self test case 10, 4,726 placeholder rows, workbook Rules rows 7 and 14 and Expressions row 30007.
- `docs/platform/vre` page 4 dependency table breaks its own layering rule and its lazy counts disagree; page 5 section 13.1 `engine: { jit: tiered }` contradicts the boolean key.
- Open decisions in `next-steps.md`.
- Review of uncommitted `docs/std/ledger` edits and uncommitted tests.
