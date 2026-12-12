# VBF 64-Bit Bytecode → Chip Assembly Lowering (`vtra_lower emit-asm`)

Vetra uses **64-bit portable VBF (VIR bytecode)** as the canonical boundary between frontends (`compl` and `mvc`) and chip backends:

- **`mvc`** is dedicated to **OS, Firmware, Kernels, and Drivers** on the **4 core systems architectures**: `x86_64`, `arm64` (`aarch64`), `powerpc`, and `riscv64` / `riscv32`. It also supports `--emit-vbf` to emit verified 64-bit VBF after running all `mvc` safety, borrow, and static checks.
- **`vtra_lower emit-asm`** (the lowering modules in `vetrac/pbc/compile/lowering/` and `vetrac/pbc/compile/machine/from_vbf/`; the program is built by `translational/_from/build_lowering.sh`) lowers any verified 64-bit VBF container directly to chip-native assembly via a **table-driven ISA Instruction Linker Table** — covering **all 29 ISAs** (including `x86_64`, `arm64`, `powerpc`, `riscv64`, `riscv32`, and all 24 embedded MCU/MPU/DSP ISAs) and all **140 `.chip` definitions**. What each target is verified to do is in the table below.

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

- `riscv32` and `powerpc` build firmware: no floating point and no system calls. `powerpc` also has no atomic operations here, because the program keeps its memory little endian.
- 16 byte atomic operations are not lowered: `compl` leaves the code section out of a container that holds one, so the lowering refuses it.
- 8 byte atomic operations are refused on `riscv32` and `powerpc`; reading the time counter is refused there too and works on the 64 bit targets.
- SIMD gather, scatter and masked load or store in block form are refused.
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
vtra_lower emit-asm app.vbf --target=x86_64 -o app.s
vtra_lower emit-asm app.vbf --target=arm64 -o app_arm64.s
vtra_lower emit-asm app.vbf --target=armv7em -o app_m7.s
vtra_lower emit-asm app.vbf --chip=imxrt1062 -o app_imxrt.s
vtra_lower emit-asm app.vbf --chip=atmega328p -o app_avr.s
```

### 2. From Systems Vetra (`mvc`)
```sh
# Direct native build on core systems architectures (x86_64, arm64, powerpc, riscv64, riscv32)
mvc build --profile=kernel --target=arm64 -S kernel.vtra -o kernel.s

# Or emit verified 64-bit VBF from mvc and lower to any of the 29 ISAs / 140 chips
mvc build --emit-vbf --compl=/path/to/compl driver.vtra -o driver.vbf
vtra_lower emit-asm driver.vbf --target=riscv32 -o driver.s
```

---

## Supported ISAs in `vtra_lower emit-asm` (All 29)

| Tier | Architectures | Word / Ptr Width |
|---|---|---|
| **Core Systems (also in `mvc`)** | `x86_64` (`amd64`), `arm64` (`aarch64`), `powerpc` (`ppc`), `riscv64` (`rv64`), `riscv32` (`rv32`) | 64-bit / 32-bit |
| **32-bit / 64-bit Embedded & DSP** | `thumb` (`armv6m`, `armv7m`, `armv7em`, `armv8m-base`, `armv8m-main`, `armv7a`, `armv7r`), `x86` (`i386`), `xtensa`, `mipsel`, `sparc`, `m68k` (`coldfire`), `loongarch64`, `hexagon`, `wasm32`, `c2000`, `sh4` (`superh`), `rx`, `tricore`, `arc`, `pru` | 32-bit / 64-bit |
| **8-bit / 16-bit MCUs** | `msp430`, `pic24`, `maxq`, `avr` (`avr2`, `avrrc`), `8051` (`mcs51`), `stm8`, `pic10`, `pic16`, `pic18` | 16-bit / 8-bit |

---

## Architecture Location
- Table-driven VBF → Assembly lowering: `vetra/vdk/tools/vetrac/translational/_to/vbf_asm/`
- CLI entrypoint (`vtra_lower emit-asm`): `vetra/vdk/tools/vetrac/translational/_from/command/program.vtra`
- `mvc --emit-vbf` container emitter: `vetra/vdk/tools/vetrac/mvc/output/vbf.vtra`
