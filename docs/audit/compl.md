# compl (2026-12-13)

`vetra/vdk/tools/vetrac/compl`: source to the VBF container (and DCVBF with `--emit-dcvbf`). It checks the program (types, ownership, privilege, `$unsafe`, bypass and sync tags) and does nothing else; `pbc` makes the program. Replaces "Compiler and kernels" of 2026-12-05 (the kernel parts are in [kernels.md](kernels.md)).

## What it takes

`-o`, `--emit-vbf FILE`, `--emit-dcvbf`, `--emit-tree`, `--no-tree`, `--lib`, `--entry=`, `--source-language=N` (1 to 127), `--with=FILE` (up to 8), `--prelude=`, `--no-prelude`, `--seed-dialect`, `--profile=dev|release`, `--check`, `--ssa`, `--stats`, `--sync...`, `--bypass...`, `--privilege=off`, `--poison`, `--legacy-shift`, `--fmt=vfmt`, and the signing and recovery commands listed in [vbf-and-dcvbf.md](vbf-and-dcvbf.md). Source: `compl/main.vtra`.

## How a program is built

`vetrac/compile_native.sh [options] source.vtra -o out` runs `compl` (container into a scratch folder) and then `pbc` (`COMPL` and `PBC` name the programs). `--lib` stops after compl. `--from-vbf` runs pbc alone. This is the route that builds compl, mvc and `pbc` themselves (`vcmd/build_compl.sh`, `mvc/build_mvc.sh`, `pbc/build_pbc.sh`).

## Verified on 2026-12-13

- compl built from the seed route (`chain2/compl`, with `pbc` beside it) compiles and builds the mvc unit (3.6 MB, about 21 s to the first error and a few minutes to the program), `pbc`, and small programs.
- `build_mvc.sh` runs through: the mvc program is made twice by compl and pbc and the two are byte identical.

## From the older page, not rechecked

- Sync tags are recognised, checked and generated for hosted x86-64 at wait scope task; containers and the held and stopped wait scopes are refused with E1-2449.
- The bypass gate is `refuse` by default, also for the tree's own sources (E1-2409); `--bypass=permit` needs `--bypass-level` and `--bypass-manifest`.
- The compiler reserves 8 GiB of virtual memory at start (`ARENA_VIRTUAL`); do not set `ulimit -v` below about 16 GB.
- Last published fixpoint: language layer 243/243, ssa and python layers green, fuzz 500/0 (history in `notes/`; that note is removed with this page, the figure is from git history of 2026-12-05).

## Audit of the machine code remnants (2026-12-13)

The request was to strip machine code lowering out of compl, make it VBF and move it to pbc, then remove the dead code, as was done for mvc. The audit found that **the move was already made** (`cb9ef12ab`, `3b1949381`): `compl/` holds no instruction encoder, no ELF or object writer, no assembler or linker call, and its facade lists only the front end, the VBF and DCVBF writers and the shared target facts (`../pbc/shared/target_facts`). What was left:

| Finding | Action |
| :--- | :--- |
| 18 functions and 19 constants named nowhere else in `vetrac` (`fl_bits`, `fl_edge`, `clm_set`, `path_find`, `vtslot_rec`, `any_method_named`, `B_VIRB`, `V_TEMPCAP`, ...; leftovers of the removed back end and of older class and layout work) | removed from `compiler.vtra`, `dcvbf.vtra`, `layout.vtra`, `ownership.vtra`, `base.vtra`, `_bypass.vtra`, `_sync.vtra` |
| The seed route of `build_compl.sh` was broken at `3b1949381`: `NATIVE_GPU`, `NATIVE_GPU_OPERATIONS` and `NATIVE_KEYS` were used in `dcvbf.vtra` 2,000 lines before their definition, and the first stage reads constants in order (`ERR_BOOT_004 ident`) | constants moved before first use; the whole chain (seed, first stage, full compiler twice, pbc) builds, fixpoint holds, a program returns 7 through `compile_native.sh` |
| Reserved error codes `E_*` with no user (15, for example `E_BARE_*`, `E_RELOC`) | kept: they are a registry, not code |
| `compl/bytecode/vbf/*` (lexer, unified engine, `vcfpack`) look unreachable from `main` | kept: they are standalone tools compiled by `vbf_engine_check.sh`, not part of the compl unit |

**Done (2026-12-13): the pbc unit no longer contains the front end.** `build_compl.sh` used to make `pbc` from all parts of compl's facade (minus `main`) plus `pbc/command`, so pbc carried the lexer, parser and ownership checks and read some of compl's constants (`LS_SIZE`, found when removing it from `dcvbf.vtra` broke the pbc build; it is now `LOWER_STATE_SIZE` in `pbc/compile/reader/decode.vtra`, its only user). The closure of what pbc and the lowering call was computed (calls and constants, strings and comments stripped) and moved out of `compiler.vtra`, `dcvbf.vtra`, `dcvbf_tools.vtra`, `vfmt_tree.vtra` and `comptime.vtra` into `pbc/shared/container/{vir,session,recovery_core,recovery_tools,recovery_tree,constant_values}.vtra`, which both `compl/vpi.vtra` and `pbc/command/vpi.vtra` list. 354 items of `compiler.vtra` and 565 of `dcvbf.vtra` moved. The core of pbc went from 7.8 MB to 3.7 MB. The build chain (seed, first stage, full compiler twice, pbc core twice, the whole pbc) holds its fixpoint. Left in `driver.vtra`: `C_TARGET` and `C_OPT` (the second has no reader in compl).

## Not done or not known

- `mvc_cmd/vsh_min.vtra` (imported by the mvc installer tool) does not compile (`mc_resolve_path`).
- no test layer of compl was run in the pass of 2026-12-13
- `compl/bytecode/compiler.vtra` and `secrets.vtra` have uncommitted edits by another session

## Kept from the page of 2026-12-05

Carried over unchanged and not rechecked on 2026-12-13: the exemption proposal, the process-end rules, and the feature switches (the switch names are used by `vetra/vdk/tools/vcmd/matrix/switches.vtra`).

### What files of the toolchain tree are exempt from (report and proposal, 2026-12-05)

A file below the folder `vetra` that holds the prelude is trusted. The compiler's own sources, the prelude and seed builds are exempt as well. In a
trusted file, unless it belongs to the cryptographic libraries (`vlib/stdlib/crypto`, `vlib/_base/crypto`):

| Not checked in the tree | Refusal a program gets |
| :--- | :--- |
| a second name for storage a container owns: copying out of a field, element, reference or module variable (`<- *reference` is checked with `--library-copies`) | E11340 (E0507) |
| use of a container, or of a structure holding one, after it was moved | E11340 (E0382) |
| a container moved, grown or shrunk while an element of it is borrowed | E11340 (E0505 and the element rules) |
| a borrow of a local leaving through a call, a container or a static (VF-60); a closure with references put into a container | E11340 (E0597) |

Exempt for every trusted file, the cryptographic libraries included:

| Not checked in the tree | Refusal a program gets |
| :--- | :--- |
| writing or calling a changing method through `&T`, trait objects included; `&[T]` is read only; a function that writes a plain `[T]` parameter declares `&mut [T]` | E11340 (E0596) |
| `&x` where `&mut T` is taken | E11202 |
| raw loads, stores and atomic operations, a pointer made from a number, a reference or slice made from a pointer, outside `$unsafe` (foreign calls and `$asm` need `$unsafe` everywhere) | E11125 |
| a reference left without a value: unset variables, structure literals and constructor fields | E11125 |
| `/` between integers (checked with `--integer-slash`) | E11210 |

The command line feature switches do not restrict tree files either; that is by design. Checked everywhere: types, one level `clone()` of elements
that own storage, returning a reference to a local directly, closures that leave their frame, and every run time trap.

Measured: `--strict-tree` (new, off by default, for finding the work) applies the first table and the first two rows of the second (shared
references, `&x` for `&mut`) to tree files, the compiler's own sources aside; raw memory, null references and `/` are not part of it. `--lib --check --strict-tree` of `engines/math/calculus/grad/ag` stops at the limit of 100 errors (56 second names, 37
writes through shared references, 7 uses after a move); `grad/gst` gives 81 (42 shared writes, 15 second names, 13 uses after a move, 11 changing
methods on shared receivers). Each check takes about 95 s with or without the switch.

Proposed narrowing, in this order, nothing tightened yet (owner or main session to decide):

1. Each package owner clears its folder under `--strict-tree`; a cleared folder is added to a list of strict folders in the compiler (as the
   cryptographic libraries are listed today), so that it cannot fall back. Engines first (`gst`, `ag`), then service libraries, system libraries,
   tools, kernels.
2. Within a folder that is not clean yet, second names and uses after a move come first: that is where real shared storage faults were found.
3. When the list covers the tree, the default is reversed: strict everywhere, and the raw memory, null reference and `/` exemptions are removed one
   by one as the sources are annotated. The compiler's own sources stay exempt while the seed stage builds them.

### Work at the end of a process (`at_exit`, `process_exit`)

The return of the entry function and `process_exit(code)` end the whole process, every thread of it (`exit_group`); `$sys_exit` ends the calling
thread only (`lang/main_return_ends_threads`). A panic or trap in a thread ends that thread, as before.

**Assembly blocks (guarantee for code that relies on it, the thread start of the service libraries).** An `$asm` block is compiled as a function of
its own: push `rbx`, `r12`, `r13`, `r14`, `r15`; the block; pop them in reverse order; zero extend `rax` when the `$out` variable is narrow; `ret`.
Nothing is taken from or through `rbp` after the block, so a thread made inside it runs those pops and the return on its own stack (five words,
then the address it goes on at); it never reaches the statements of the function that holds the block.

For libraries that hold output back (stdio) and others that must finish work. No import is needed.

```vetra
$fn: flush_at_end() -> void { io_flush_all(); }     # a plain function: no parameters, no result
...
$if (!registered) { registered <- at_exit(flush_at_end); }   # for example on the first buffered write
```

| Point | Rule |
| :--- | :--- |
| `at_exit(hook) -> bool` | registers `hook`; false when 509 hooks are already held. A closure that captures variables is refused; a library that needs data keeps it in its own variables |
| Forked processes | a hook belongs to the process that registered it: a forked child runs none of the inherited hooks and holds only what it registers itself. A library that remembers "registered" in a variable must remember the process (`$sys_call(39)`) with it, or its child registers nothing |
| When hooks run | once each, the last registered first, when the entry function (`main` or `$main`) returns, or in `process_exit(code)`. A hook registered while they run runs next; `process_exit` inside a hook runs the remaining ones and ends with its code |
| When they do not run | after `panic`, a failed check or trap, a signal, or `$sys_exit` (the raw system call, as `_exit` in C). Nothing is known to be safe after a crash, so nothing runs then |
| Explicit exit in libraries | an `exit` function of a library must call `process_exit`, not `$sys_exit` |
| Threads | registration may come from any thread; the hooks run on the thread that ends the program, and another thread that ends the process meanwhile waits |
| Cost | none for a program that registers nothing and calls neither |

### Feature switches

Options of `compl` (for the command line pass to expose): `--disable=name,name`, `--enable=name`, `--preset=kernel`. They apply to the file named on the command
line and to every file outside the toolchain tree; the prelude is never restricted. A refusal names the switch (E11302). Borrow checking and memory safety are not
switches.

| Switch | Refuses | Default | Kernel preset |
| :--- | :--- | :--- | :--- |
| `exceptions` | `$try`, `$throw` | on | off |
| `classes` | `$cls`, `$class` | on | off |
| `inheritance` | a class with a parent | on | off |
| `dynamic_dispatch` | `&dyn Trait`, classes with overridden methods | on | off |
| `containers` | the types `$list`, `$dict`, `$set` | on | off |
| `generics` | generic declarations | on | only declarations with a size parameter (`const N: uint64`): vector, matrix and tensor code |
| `state_machines` | `$stmac` | on | on |
| `async` | `$async`, `$spawn`, `$await`, routines, `$chan` | on | on |
| `floats` | float types and literals | on | on |
| `simd` | vector types and `__simd_*__` | on | on |
| `tensors` | `$tensor` | on | on |
| `gpu` | nothing yet: `compl` has no GPU call construct | on | on |
| `python_layout` | the python style layout (not built) | off | off |
| `dynamic_values` | values without static type: interpreter only, refused by native compilation | off | off |

The kernel preset applies by itself to `vdk/tools/vetrac/kernels`. Limits: a container reached only through an inferred or imported result type is not refused.

Kernel inventory when the preset was switched on: of the switched off kinds the kernels used only `$list`, in the priority registry (the 109 entries, now a fixed
table of 128 slots inside the registry) and in twelve priority kernels (name lists, now fixed arrays; the tables of `__nete__`, `__autograd__`, `__comp__`,
`__exec__` and `__tc__`, now fixed arrays of 256 entries that refuse further entries with `E_DUNDER_NORMAL_USAGE_VIOLATION`; before they grew without bound).
Because a copy of a registry is now a registry of its own, the `bootstrap_singleton(s)` functions take `reg: &mut Phase0DunderRegistry`. Tests:
`tests/vdk/kernels/priority/boot*.vtra` (new `boot_tables`), `vmmu/registry_boot`, `vetragot/t_kernel`. Kept kinds in use: state machines, async routines, plain
methods on structures; generics only for sizes. Kept kinds `compl` does not offer in full: **GPU communication calls have no construct in `compl`** (the kernels hold
none that compile to device work). Not standalone before and after (`--lib --check`, errors unchanged): `callback`, `combin`, `crypto`, `elementary`, `modular`,
`numerical`, `reduce`, `sets`, `vpi` directly in `kernels`.

