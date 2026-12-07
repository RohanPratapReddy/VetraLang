# VBF 64-Bit Bytecode → Chip Assembly Lowering (`vtra_lower emit-asm`)

Vetra uses **64-bit portable VBF (VIR bytecode)** as the canonical boundary between frontends (`compl` and `mvc`) and chip backends:

- **`mvc`** is dedicated to **OS, Firmware, Kernels, and Drivers** on the **4 core systems architectures**: `x86_64`, `arm64` (`aarch64`), `powerpc`, and `riscv64` / `riscv32`. It also supports `--emit-vbf` to emit verified 64-bit VBF after running all `mvc` safety, borrow, and static checks.
- **`vtra_lower emit-asm`** (`translational/_to/vbf_asm/`) lowers any verified 64-bit VBF container directly to chip-native assembly via a **table-driven ISA Instruction Linker Table** — covering **all 29 ISAs** (including `x86_64`, `arm64`, `powerpc`, `riscv64`, `riscv32`, and all 24 embedded MCU/MPU/DSP ISAs) and all **140 `.chip` definitions** with zero source-level workarounds.

---

## Quick Usage

### 1. From High-Level Vetra (`compl`)
```sh
# Step 1: Compile high-level Vetra (generics, structs, classes, floats, etc.) to 64-bit VBF
compl --emit-vbf app.vbf app.vtra -o app_host

# Step 2: Lower 64-bit VBF directly to chip-native assembly
vtra_lower emit-asm app.vbf --target=x86_64 -o app.s
vtra_lower emit-asm app.vbf --target=arm64 -o app_arm64.s
vtra_lower emit-asm app.vbf --target=armv7em -o app_m7.s
vtra_lower emit-asm app.vbf --chip=vetra/vdk/tools/vetrac/mvc/library/chips/imxrt1062.chip -o app_imxrt.s
vtra_lower emit-asm app.vbf --chip=vetra/vdk/tools/vetrac/mvc/library/chips/atmega328p.chip -o app_avr.s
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
