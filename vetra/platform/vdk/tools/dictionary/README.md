# Dictionary harness: cross-compilation and extraction (POSIX sh, awk; `awk` must be gawk)

Deterministic harness that compiles reference snippets for every target this host can reach, extracts function assembly and machine-code bytes, and checks them by a round trip through `llvm-mc`. Nothing here edits repository files except its own outputs in `../../dictionary/`. References: clang/clang++ and gcc/g++ (C, C++), javac and javap (JVM semantics), the LLVM tools in `/usr/lib/llvm-21/bin` (`LLVM=` overrides): llc, opt, llvm-mc, llvm-objdump, llvm-readobj, llvm-nm.

| File | Purpose |
| :--- | :--- |
| `targets.spec` | Candidate matrix input: `target_id\|arch\|os\|triple\|object_format\|abi\|pointer_bits\|endian\|cflags\|cpu\|notes`. Target ids contain no digits except the exempt tokens (`x86_64`, `aarch64`, `riscv64`); other widths are spelled out. |
| `probe_targets.sh` | Tests each candidate with `clang --target=<triple> -c`, `-S -emit-llvm`, `llc -mtriple` and `llvm-mc -triple` and writes `../../dictionary/targets.table` (`target_id\|arch\|os\|triple\|object_format\|abi\|pointer_bits\|endian\|can_compile\|can_assemble\|can_execute_here\|features\|notes`). `features` holds the CPU and feature list the compiler itself selects (`cpu=`, `attr=`, `cflags=`), which llc and llvm-mc reuse. Only x86_64 Linux (gnu) is executable here. |
| `harvest.sh <snippet> <target>` | Compiles `<snippet>.c` or `.cpp` (a sibling `.ll` replaces the generated IR) at variants `c_zero`, `c_two`, `c_pic` (ELF and Mach-O only), `ir_zero`, `ir_two` (clang IR, `opt -O2`, `llc`), and `gcc_zero`, `gcc_two` (x86_64 Linux only); freestanding, `-ffunction-sections`, no unwind tables, no stack protector. Prints rows `catalog_id\|target\|variant\|asm\|hex\|relocations\|clobbers` and `#fail\|...` lines. |
| `objrows.awk`, `asmfun.awk`, `rows.awk` | Helpers: `llvm-objdump -d -r` listing to per-function bytes (memory order) and relocation holes (`offset:type:symbol`, offsets relative to the function); compiler assembly to normalized per-function text (CFI, section and symbol directives, comments and leading alignment removed; labels kept; registers mentioned collected as `clobbers`); join. |
| `roundtrip.sh [rows]` | Reassembles every row with `llvm-mc` for the same target and requires equal bytes and equal relocation offsets and types. Mismatch kinds: `assemble`, `bytes`, `padding` (bytes differ and the body holds an alignment directive: llvm-mc chooses other NOP fillers than the compiler's integrated assembler), `relocs`. Prints a summary line with the mismatch rate. |
| `jvm_semantics.sh` | Compiles `jvm/*.java` with javac, lists bytecode with `javap -c -p`, runs the programs and compares with `jvm/*.expect` (`--update` rewrites them); generates `../../dictionary/jvm_opcode_map.table` (decimal, hex, mnemonic, operand bytes, construct class, exercised) from `jvm_opcode.spec`; fails if javap prints a mnemonic the map lacks. |
| `gcc_clang_diff.sh` | x86_64 Linux only: builds and runs every `diff/*.c` with gcc and clang at -O0 and -O2 and requires identical output (differential oracle). |
| `pilot.sh` | Harvests the forty snippets in `snippets/` for every target that can compile and renders `../../dictionary/pilot/<target_id>.csv`, `coverage.table`, `failures.table` and (with `--roundtrip`) `roundtrip_mismatch.table`. Targets run in parallel (`--jobs`). |

Row format notes: `asm` uses `\n` for a newline and `\\` for a backslash; `hex` is lowercase bytes in memory order without spaces (wasm: instruction bytes without the local declaration header; PTX: module text only; SPIR-V: whole module hex, no asm).

Limits: nothing but x86_64 Linux code runs on this host; every other target is verified by assembling round trip only. Non-object targets (PTX) and SPIR-V have no llvm-mc round trip. Variants that a target rejects (for example 128-bit integers on 32-bit targets, vector or half types on small targets, clang-only builtins under gcc) are listed in `failures.table`, not hidden. Rows carry the build-flag defaults of the selected CPU; the compiler's `-tune-cpu` NOP selection is not reproducible in llvm-mc, hence the `padding` kind.

Usage: `sh probe_targets.sh`, `sh harvest.sh snippets/bit_ops aarch64_macos`, `sh harvest.sh snippets/bit_ops riscv64_linux | sh roundtrip.sh`, `sh jvm_semantics.sh`, `sh gcc_clang_diff.sh`, `sh pilot.sh --roundtrip`. Test: `sh ../../../../tests/platform/vdk/dictionary_harness/run.sh`.

## Linking dictionary generators (all targets)

POSIX sh and awk (gawk) only; nothing here edits files outside `../../dictionary/` and nothing refers to private notes (the system table folder is a command line argument of `gen_sysins_samples.sh`).

| File | Purpose |
| :--- | :--- |
| `ledger.table` | Frozen append-only id ledger: `id\|kind\|name\|source`. `gen_catalog.sh` takes ids from it by (kind, name), appends new rows with max+1 and never changes or reuses an id. `catalog.table` has a ninth column `layout_only` (dtype and container rows need no machine sequence). |
| `gen_sysins_samples.sh` (+ `sysins_scan.awk`, `arch_keys.awk`) | Condenses the system tables into `sysins_groups.table`, `sysins_samples.table` (up to twelve rows with assembly per group, architecture and os) and `sysins_rows.table` (interrupt, signal and error rows with their numbers). |
| `gen_applic.sh`, `applic.awk` | `applicability.table`: which architecture and os pairs can use each catalog row. |
| `gen_snippets.awk` + `templates/*.table` | Catalog rows to C reference snippets, one function per source line, driven by the row name and operand shape: integer, float, memory, atomic, vector and control operations of the VBF, constructs, intrinsics, state machines, async states, trait and closure dispatch, abi rules, interrupt, signal and error glue, and the combo sequences of `templates/combos.table`. Immediate operands are compiled twice (values 53 and 74) to find their bytes. |
| `harvest_batch.sh` | Per target: drops, line by line, the functions the target rejects (syntax pass, then bisection of backend failures), then runs `harvest.sh` at -O0, -O2 and -fpic (ELF and Mach-O), plus gcc -O0 and -O2 on x86_64 Linux. |
| `roundtrip_batch.sh` (+ `rt_gen.awk`, `rt_cmp.awk`) | Re-assembles all rows of a target with llvm-mc in chunks (local labels renamed, constant pool and jump table labels defined as holes) and compares bytes and relocations. |
| `normalize_batch.sh` | Classifies the remaining mismatches by disassembling both byte strings: `constant_pool_hole` (the compiler resolved a pc-relative field, the assembler left a relocation), `trailing_padding`, `padding` (other nop fillers), `relaxation`; only the rest stays a mismatch. Equivalent rows keep the assembler bytes and relocation holes, so the dictionary is self-consistent under llvm-mc. |
| `sysrows.sh` (+ `sysrows_sel.awk`, `sysrows_enc.awk`, `sysins_attr.table`) | Rows of the system tables (instruction groups, syscall families) for a target, assembled by llvm-mc with the maximal feature set of the architecture. |
| `dict_build.awk`, `build_target.sh` | Joins everything into `<dictionary>/<target_id>/dictionary.table` (`catalog_id\|variant\|abi\|status\|asm\|hex\|slots\|clobbers\|source_check\|note`; `slots`: `imm@off:len`, `rel@off:type:symbol`) and `report.table`; catalog rows without an entry get a `NOT_APPLICABLE` row with a reason. |
| `render_vtra.sh` | Renders a target table into the Vetra kit `<target_id>/{lowering,combos,abi,interrupts,signals,errors}` (package directories with `vpi.vtra`, `access.vtra` and part files of at most 800 rows). |
| `build_all.sh` | The whole pass: applicability, snippets, all targets in parallel, rendering, coverage. `../../dictionary/check_coverage.sh` writes `../../dictionary/COVERAGE.md`. |

Run: `sh build_all.sh --jobs 6 --render` (add `--sysins DIR` to refresh the system table condensation). Tests: `sh ../../../../tests/platform/vdk/dictionary/run.sh`.
