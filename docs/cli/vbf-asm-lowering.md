# VBF 64-Bit Bytecode → Chip Assembly Lowering (`pbc emit-asm`)

Vetra uses **64-bit portable VBF (VIR bytecode)** as the canonical boundary between frontends (`compl` and `mvc`) and chip backends:

- **`mvc`** is dedicated to **OS, Firmware, Kernels, and Drivers** on the **4 core systems architectures**: `x86_64`, `arm64` (`aarch64`), `powerpc`, and `riscv64` / `riscv32`. It also supports `--emit-vbf` to emit verified 64-bit VBF after running all `mvc` safety, borrow, and static checks.
- **`pbc emit-asm`** (the lowering modules in `vetrac/pbc/compile/lowering/` and `vetrac/pbc/compile/machine/from_vbf/`; the program is built by `pbc/build_pbc.sh`) lowers any verified 64-bit VBF container directly to chip-native assembly via a **table-driven ISA Instruction Linker Table** — covering **all 29 ISAs** (including `x86_64`, `arm64`, `powerpc`, `riscv64`, `riscv32`, and all 24 embedded MCU/MPU/DSP ISAs) and all **140 `.chip` definitions**. What each target is verified to do is in the table below.

---

## How each target is built

| Target | Path | What is checked |
|---|---|---|
| `x86_64` | native back end | the program behaves like the one `compl` builds |
| `arm64`, `riscv64` | native back end | the output assembles; it has not been run |
| `riscv32`, `powerpc` | native back end, firmware | the output assembles; integers only |
| a described chip (`--chip`) | native back end, start up code, linker script `<unit.s>.ld` | assembles and links; never run on hardware |
| `nvptx64` | the PTX emitter of `compl` | the same text `compl --target=nvptx64` writes; never run on a GPU |
| `amdgcn` | the GCN emitter of `compl` | takes what that emitter takes, which does not include the `__gpu_` operations |
| `spirv` | the SPIR-V emitter of `compl` | a module is written; it has not been validated |
| every other ISA | table-driven lowering | not yet known to give output that assembles |

What a target cannot do is an error that names it:

- `riscv32` and `powerpc` build firmware: no system calls. Floating point there needs a float unit named by the chip (`riscv32`), or the integer-only functions of `library/core/soft_float.vtra` called by the program (see [pbc-routines.md](pbc-routines.md), "Floating point on a core with no float unit"); a float operation with neither ends in `unknown vbf/dcvbf command`.
- Atomic operations that the core has no instruction for are done under a lock (the cell `vx_atomic_lock`): the 16 byte operations of `compl` on every target, the 8 byte ones on `riscv32` and `powerpc`, every size on `powerpc` (its memory is kept little endian). They are atomic against each other only.
- Reading the time counter is taken from the reference table on `riscv32` and `powerpc`.
- SIMD gather, scatter and masked load or store in block form are split into one access for each lane (written in the layer that makes the intermediate form; the front ends in this tree do not deliver them to this layer, so this is not run).
- GPU operations need a GPU target.
- An unknown chip name is refused. A chip whose memory sizes depend on the board needs a description of your own that takes it as its base:

```
base: fe310
code.size: 4M
```

SIMD operations on two blocks use SSE2 on `x86_64` and NEON on `arm64`; everything else goes lane by lane. Exceptions work on all five core architectures.

GPU operations travel in a container as calls to native imports in namespace 3, one for each operation.

Building the lowering program links the sources of `mvc`, whose back ends are in `translational/_to/vbf_asm/native/`. The translation from VBF into their intermediate form is in `translational/_to/vbf_asm/adapter/`.

---

## Quick Usage

### 1. From High-Level Vetra (`compl`)
```sh
# Step 1: Compile high-level Vetra (generics, structs, classes, floats, etc.) to 64-bit VBF
compl app.vtra -o app.vbf

# Step 2: Lower 64-bit VBF directly to chip-native assembly
pbc emit-asm app.vbf --target=x86_64 -o app.s
pbc emit-asm app.vbf --target=arm64 -o app_arm64.s
pbc emit-asm app.vbf --target=armv7em -o app_m7.s
pbc emit-asm app.vbf --chip=imxrt1062 -o app_imxrt.s
pbc emit-asm app.vbf --chip=atmega328p -o app_avr.s
```

### 2. From Systems Vetra (`mvc`)
```sh
# Direct native build on core systems architectures (x86_64, arm64, powerpc, riscv64, riscv32)
mvc build --profile=kernel --target=arm64 -S kernel.vtra -o kernel.s

# Or emit verified 64-bit VBF from mvc and lower to any of the 29 ISAs / 140 chips
mvc build --emit-vbf driver.vtra -o driver.vbf
pbc emit-asm driver.vbf --target=riscv32 -o driver.s
```

---

## Supported ISAs in `pbc emit-asm` (All 29)

| Tier | Architectures | Word / Ptr Width |
|---|---|---|
| **Core Systems (also in `mvc`)** | `x86_64` (`amd64`), `arm64` (`aarch64`), `powerpc` (`ppc`), `riscv64` (`rv64`), `riscv32` (`rv32`) | 64-bit / 32-bit |
| **32-bit / 64-bit Embedded & DSP** | `thumb` (`armv6m`, `armv7m`, `armv7em`, `armv8m-base`, `armv8m-main`, `armv7a`, `armv7r`), `x86` (`i386`), `xtensa`, `mipsel`, `sparc`, `m68k` (`coldfire`), `loongarch64`, `hexagon`, `wasm32`, `c2000`, `sh4` (`superh`), `rx`, `tricore`, `arc`, `pru` | 32-bit / 64-bit |
| **8-bit / 16-bit MCUs** | `msp430`, `pic24`, `maxq`, `avr` (`avr2`, `avrrc`), `8051` (`mcs51`), `stm8`, `pic10`, `pic16`, `pic18` | 16-bit / 8-bit |

---

## Architecture Location
- Table-driven VBF → Assembly lowering: `vetra/vdk/tools/vetrac/pbc/translate/_to/vbf_asm/`
- CLI entrypoint (`pbc emit-asm`): `vetra/vdk/tools/vetrac/pbc/translate/_from/command/program.vtra`
- `mvc --emit-vbf` container writer: `vetra/vdk/tools/vetrac/mvc/output/container.vtra` (from mvc's own intermediate form; what a container cannot carry yet is refused by name: assembly blocks, floating point, exception handling, attributes of functions and variables, symbols of other objects, targets that are not 64 bit)

---

## The assembler and the linker of pbc

`pbc assemble <file.s> --target <isa> [--flags=N] -o <file.o>` and `pbc build` use pbc's own assembler for `x86_64`, `x86`, `arm64`, `arm` (ARM and Thumb), `riscv64` and `riscv32` (`vetrac/pbc/shared/image/assembler/`). No external `as` is run. Objects were compared byte for byte with the output of LLVM's assembler on generated and on compiler written sources.

| ISA | What is encoded |
|---|---|
| `x86_64`, `x86` | the integer, x87 and SSE instructions, VEX and EVEX (AVX, AVX2, AVX-512 with masks, zeroing, broadcast, rounding and VSIB), BMI, mask registers, in AT&T and Intel syntax; `.p2align` pads with the multi byte NOPs |
| `arm64` | integer, floating point, SIMD, LSE atomics and the cryptographic instructions; mapping symbols `$x` and `$d` |
| `arm` | ARM and Thumb including NEON; mapping symbols `$a`, `$t` and `$d`; literal pools |
| `riscv64`, `riscv32` | every ratified extension in `.dmp/.risc-v`; with the compression flag, instructions are written in their 16 bit form when one exists, and branches and jumps are relaxed until the sizes settle; `.option push/pop/rvc/norvc`, `.attribute arch` and the `.riscv.attributes` section |

`--flags` carries the object flags: for RISC-V bit 0 asks for compressed instructions (`1`, `5` with floating point), as `-march=...c` does.

The linker of pbc (`--ld=mvc`) needs no script for a hosted program: when none is given (`-T`, `--chip`) it places the code, the constants, the data and the zeroed data on pages from the usual base address of the target (`0x400000`; `0x10000` for RISC-V and Arm; `0x8048000` for `x86`), with `_start` as the entry, and the image may be run. A script or a chip still takes precedence.
