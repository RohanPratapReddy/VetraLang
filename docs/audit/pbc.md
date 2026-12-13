# pbc (2026-12-13)

`vetra/vdk/tools/vetrac/pbc`: VBF and DCVBF to machine code, assembly and other output, and the inverse. No language checks; it refuses what a target cannot encode. Parts: `compile` (back ends, `machine/from_vbf`, `lowering`, `reader`, `language/{c,java,llvm_ir,rust}`, `gpu`, `embedded`, `web`), `decompile` (`lift` for x86_64, arm64, riscv64, riscv32, powerpc; `recover`), `shared` (`image`, `machine_description`, `structured_flow`, `target_facts`), `command`. Design: `.dmp/.vbf/pbc-design.md`; split: [docs/cli/compl-pbc-split.md](../cli/compl-pbc-split.md); lowering table: [docs/cli/vbf-asm-lowering.md](../cli/vbf-asm-lowering.md).

## Two programs

| Program | Reads | Makes |
| :--- | :--- | :--- |
| `pbc` (`pbc/command`) | compl containers | executables for the `--target=` names of its usage (x86_64 and aarch64 Linux, riscv64 Linux, FreeBSD, NetBSD, OpenBSD, Android, Windows, macOS, iOS, `nvptx64`, `amdgcn`), `-O0` to `-O3`, `--profile=dev|release`; also `--dcv-recover`, `--dcv-verify`, `--dcv-inspect` |
| `vtra_lower` (`translational/_from/build_lowering.sh`) | mvc containers, and compl containers it can read | `emit-c`, `emit-asm`, `assemble`, `build`; targets, `--chip`, `-S`, `-c`, `--as=`, `--ld=`, `--pic`, `--format=efi|binary|esp`, `-T`, `--entry=`, object files |

`pbc` does not read an mvc container; see [vbf-and-dcvbf.md](vbf-and-dcvbf.md).

## The assembler of pbc (`shared/image/assembler`)

Written in Vetra, no external `as`. Entry `ga_assemble(cx, isa, path, out)` and `ga_assemble_with(..., flags, ...)`; `vtra_lower assemble --target=ISA [--flags=N]`. ISAs: `x86_64`, `x86`, `arm64`, `arm` (ARM and Thumb), `riscv64`, `riscv32`. Modules: `core`, `x86`, `x86_tables`, `x86_vector` (+ generated tables), `arm64`, `arm64_vector` (+ tables), `arm32`, `arm32_vector` (+ tables), `thumb`, `riscv`, `riscv_compress`.

Compared byte for byte with LLVM 21 (`llvm-mc`, `clang`) on generated and compiler written sources, 2026-12-13:

| Area | Compared |
| :--- | :--- |
| x86 integer, x87, SSE, in AT&T and Intel syntax | `x1`, `x2`, `x4` same; 32-bit `x3` same but one section-symbol encoding of `jmpl *tab(,%eax,4)` |
| x86 VEX, EVEX, AVX-512, BMI, mask registers, VSIB | about 28,000 generated forms, 0 differences; aliases (vcmp predicates, vpcmp, vpclmul) same; Intel syntax and relocations same except that relocations name the symbol where clang names the section plus addend |
| arm64 integer, floating point | `a1` 984 bytes same |
| arm64 SIMD, LSE, crypto | 2,299 forms same |
| ARM and Thumb integer and VFP | `r1`, `r2`, `vf`, `t1`, `t2` same |
| ARM and Thumb NEON | 2,153 generated forms same in both; modified immediates same; 3 `vshll` immediate forms skipped by the generator |
| mapping symbols `$a`, `$t`, `$d`, `$x` | emitted as clang does |
| riscv64, riscv32 | `rv1`, `rv3` (all ratified extension samples in `.dmp/.risc-v`, with `x`, `t`, `p`, `v` variants) same |
| riscv compression (Zca, Zcd, single load and store on rv32) with `--flags=1` (`5` with float) | `rc2` (random forms) and `rc3` (branches and jumps at 240 to 3000 bytes, long forms, external targets, `.p2align`, `.option push/pop/rvc/norvc`) same for rv64 and rv32 |
| `.riscv.attributes`, ELF flags | `llvm-readelf -A` and `-h` same for `rv64imac`, `rv64gc`, `rv32imac` |
| `.p2align` in code | ISA nops (x86 multi byte, arm64, ARM, Thumb, riscv, c.nop); checked on every ISA |
| mvc-generated riscv assembly (`g1`, `g2`, `t1`) | same for rv64 and rv32 with compression |

## The linker of pbc (`shared/image/linker`, `--ld=mvc`)

ELF images for ELF object families (`lk_family`); `lk_apply` relocates x86_64, arm64, riscv and powerpc only. Placement by a linker script (`-T`, `--chip`) or, new on 2026-12-13, a default script: one memory at the usual base (`0x400000`; `0x10000` for riscv and arm; `0x8048000` for x86), `.text`, `.rodata`, `.data`, `.bss` page aligned, entry `_start`; file offsets agree with addresses modulo a page; program headers carry the page alignment; the output is made executable. Checked: an x86_64 program built from an mvc container linked this way and ran with the same output as with the system linker. No other ISA was linked or run. The linker still prints that its image is unverified against another linker. It refuses `--pic`, `--gc-sections`, and formats other than ELF and `--format=binary`.

## Open

See [not-done.md](not-done.md): XOP, APX, AMX, ARM32 relocations, other ISAs linked and run, the comparison with LLD.
