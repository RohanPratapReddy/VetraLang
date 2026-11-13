# STANDARD FIRMWARE DEVELOPMENT TOOLS LIBRARY ($std::devtools::firmware)

- **NOTE**: This specification defines **`$std::devtools::firmware`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.firmware" get .`).
- **NOTE**: Complements bare-metal runtime primitives in [`$std::firmware`](../systems/std-firmware-library.md), [`$std::driver`](../systems/std-driver-library.md), [`$std::bus`](../systems/std-bus-library.md), and [`$std::interrupts`](../systems/std-interrupts-library.md) (`ArmNvic`, `RiscvClint`/`RiscvPlic`, `CustomInterruptBuilder`, `InterruptSimulator` for QEMU/Renode HIL & WCET stack analysis) with complete compile-time, build-time, image-packaging, on-chip debug, static safety analysis, and Hardware-in-the-Loop (HIL) development tooling: cross-target ISA profiles, `LinkerScriptBuilder` & ELF `.map` bloat/watermark analysis, CMSIS-SVD -> zero-cost MMIO `$struct` codegen, DeviceTree (`.dts`/`.dtb`) + pin-mux/PLL clock-tree validation, `.bin`/`.hex`/`.srec`/`.uf2`/DFU converters, MCUboot (`SHA-256` + `Ed25519`/`ECDSA-P256`/`ML-DSA` via [`$std::crypto::pq`](../crypto/std-crypto-pq-protocols-library.md)) image signing & A/B OTA rollback state machine, SWD/JTAG/OpenOCD flasher + `RTT`/ITM/SWO/`defmt`/Semihosting telemetry, Static Call-Graph **Worst-Case Stack Depth** & **WCET** analyzer, and QEMU/Renode HIL runner.
- **NOTE (execution model)**: These are **host-side** tools that run inside the Vetra toolchain (`vetra flash`, `vetra size`, `vetra test --hil`) and obey the Hyper-Async model. Anything touching a USB probe, serial port, child process (Renode/QEMU), file or network is `ASYNC` (`$handle[Result[T, DevtoolsFirmwareError]]`, completion via `$intr`/`$intr_cycle`, cancellation by dropping the handle which aborts the in-flight probe transfer). Pure analysis (linker-script emission, SVD parsing from a loaded buffer, PLL solving, ELF section accounting on a mapped image, WCET/stack graph analysis, defmt frame decoding, TLV encoding) is `COMPUTE`. The only `SYNC-GATE`s are (a) constant-time zeroization of private signing keys and key material after `sign_mcuboot`, and (b) the strict durability fence (`fsync`/`FlushFileBuffers`) that makes a signed image / generated register module durable before its path is reported. No tool call blocks an OS thread. Section 1.1 tabulates every group. The first-round `Result[T, string]` signatures are replaced by the typed [`DevtoolsFirmwareError`](#8-typed-error-model-devtoolsfirmwareerror).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## Table of contents
1. Architecture, memory tiers & execution classes
2. Target profiles, linker scripts & ELF memory bloat
3. CMSIS-SVD register codegen, DeviceTree & clock-tree solver
4. Image conversion, MCUboot signing & A/B OTA
5. Debug probe (SWD/JTAG), flash programming, RTT/ITM/`defmt`, semihosting, GDB server
6. Static stack/WCET analysis & Hardware-in-the-Loop
7. Unified `$export` manifest
8. Typed error model (`DevtoolsFirmwareError`)
9. Ownership, thread-safety & complexity
10. Cross-language mapping & migration tables
11. Performance & platform notes
12. Testing & benchmark guidance
13. Worked examples
14. Addendum `$export`

---

# 1. ARCHITECTURE, MEMORY TIERS & EXECUTION CLASSES

| Module | Responsibility | Host memory tier |
| :--- | :--- | :--- |
| `firmware::linker`, `firmware::elf` | target profiles, linker script emission, ELF/`.map` analysis, build diff | mapped ELF `$tier5_storage` (mmap, read-only); symbol tables `$tier2_dram` |
| `firmware::codegen`, `firmware::dts` | SVD -> MMIO modules, `.dts` -> `.dtb`, pin-mux, clock-tree | AST arenas `$tier2_dram` |
| `firmware::image` | format conversion, MCUboot TLV/sign/verify, delta, OTA FSM | image buffers `$tier2_dram`; keys `$tier1_secure_sram` alias or mlock-ed `$tier2_dram` |
| `firmware::probe` | DAP/SWD/JTAG, flash algorithms, RTT/SWO/defmt, GDB RSP | transfer buffers DMA-coherent `$tier2_dram`; streams via `$chan` |
| `firmware::safety` | call-graph, stack depth, WCET, HIL (Renode/QEMU) | graphs `$tier2_dram` |

Target-side memory regions described by these tools (`FLASH`, `SRAM`, `DTCM`, `ITCM`, `CCM`, backup SRAM, external PSRAM/QSPI-XIP) are **device** memories, distinct from the host `$vmem` tiers above; where a target region corresponds to a Vetra tier on the device (`$tier0_cache`/TCM, `$tier1_vram`/SRAM, `$tier5_storage`/flash), `MemoryRegionDef.vmem_tier` records it (Section 2.2).

## 1.1 Execution class of every API group

| API group | Class | Notes |
| :--- | :--- | :--- |
| `TargetProfile::lookup`, `LinkerScriptBuilder::*`, `ElfReport::format_memory_bars/assert_fits_budget`, `ElfAnalyzer::diff`, `WcetAnalyzer` graph math, `DeviceTreeAndClockValidator::solve_pll_dividers/check_pinmux_conflicts`, `DefmtDecoder::decode`, `McubootTlv::encode/parse` | `COMPUTE` | pure over buffers already in memory |
| `ElfAnalyzer::analyze*`, `SvdCodegen::generate_mmio_module`, `compile_dts_to_dtb`, `FirmwareImageTool::*` (file in/out) | `ASYNC` | file I/O through `$std::fs` async path |
| `SwdProbe::open_*`, `flash_elf`, `erase`, `read_mem_*`, `write_mem_*`, `halt/resume/step/reset`, `set_breakpoint`, `rtt_*`, `swo_*`, `start_gdb_server` | `ASYNC` | USB bulk/HID transfers; never blocks a thread; each DAP command batch is one `$handle` |
| `HilHarness::boot_*`, `wait_rtt_pattern`, `inject_*` | `ASYNC` | child-process + pipe/socket I/O |
| Key zeroization after signing; durability fence after writing signed images | `SYNC-GATE` | the only gates in this library |

---

# 2. TARGET PROFILES, LINKER SCRIPTS & ELF MEMORY BLOAT (`firmware::linker`, `firmware::elf`)

## 2.1 Target profiles

```vetra
$enum: TargetArch {
    ArmThumbV6M,                 # Cortex-M0 / M0+ (ARMv6-M)
    ArmThumbV7M,                 # Cortex-M3 (ARMv7-M, no FPU)
    ArmThumbV7EM,                # Cortex-M4 soft-float / no FPU
    ArmThumbV7EM_HF,             # Cortex-M4F / M7 hard-float (VFPv4-SP / FPv5)
    ArmThumbV8M_Base,            # Cortex-M23
    ArmThumbV8M_Main,            # Cortex-M33 / M35P / M55 / M85 (Armv8-M Mainline, optional DSP/FPU/Helium)
    ArmV7R,                      # Cortex-R4/R5/R7/R8 (A32 + T32, MPU)
    RiscV32Imac, RiscV32Gc, RiscV32Imc, RiscV64Gc,
    XtensaEsp32, XtensaEsp32S3,
    AArch64Bare                  # Cortex-A bare-metal / EL3 firmware
}

$enum: FloatAbi { Soft, SoftFp, Hard }
$enum: Endianness { Little, Big }

$struct: TargetProfile {
    TargetArch arch;
    string triple;                # e.g. "thumbv7em-none-eabihf", "riscv32imac-unknown-none-elf"
    FloatAbi float_abi;
    Endianness endian <- Endianness::Little;
    string cpu;                   # "cortex-m4", "cortex-m33", "sifive-e31"
    $list<string> features;       # "dsp", "fpv5-d16", "mve.fp", "zicsr", "zba"
    u32 nvic_priority_bits;       # 2..8 (number of implemented NVIC priority bits)
    u32 num_irqs;
    bool has_mpu;
    u32 mpu_regions;
    bool has_cache;
    u32 flash_wait_state_default;
    $list<MemoryRegionDef> default_regions;
    $fn:"lookup"(string chip_or_cpu) -> Result[TargetProfile, DevtoolsFirmwareError];    # COMPUTE: builtin table + user-registered targets
}
```

The built-in table covers the CMSIS/`probe-rs` target families most used in firmware (STM32F0/F1/F3/F4/F7/H7/L0/L4/G0/G4/U5/WB, nRF51/52/53/91, RP2040/RP2350, SAMD/SAME, LPC8xx/LPC55, i.MX RT10xx, ESP32/ESP32-S3/C3, GD32V, SiFive E/U); unknown names return `ERR_DEVTOOLS_FIRMWARE_TARGET_UNKNOWN(name)`. Profiles are data (TOML under `$std::devtools::firmware::targets`) so users register boards without touching the library.

## 2.2 Memory regions and linker scripts

```vetra
$struct: MemoryRegionDef {
    string name;             # e.g., "FLASH", "SRAM", "DTCM", "ITCM", "DMA_NOCACHE"
    u64 origin_addr;
    u64 length_bytes;
    string attributes;       # "rx", "rwx", "rw"
    Option[string] vmem_tier;     # "$tier0_cache" (TCM), "$tier1_vram" (SRAM), "$tier5_storage" (flash); informational for the Vetra runtime
    bool cacheable <- true;       # drives MPU attribute emission
    bool dma_capable <- true;
}

$struct: SectionPlacement {
    string section;                 # ".text", ".rodata", ".ramfunc", ".noinit", ".vector_table", ".bss.dma"
    string vma_region;              # runtime address region
    Option[string] lma_region;      # load address region (e.g. ".data" LMA in FLASH, VMA in SRAM)
    u64 align_bytes <- 4u64;
    bool keep <- false;             # KEEP(...) so --gc-sections never drops it
    bool noload <- false;           # (NOLOAD) for .noinit / .bss.dma
}

$class: "LinkerScriptBuilder" {
    $fn:"new"(TargetArch arch) -> LinkerScriptBuilder;
    $fn:"from_profile"(&TargetProfile p) -> LinkerScriptBuilder;
    $fn:"add_region"(&mut self, MemoryRegionDef region) -> void;
    $fn:"place_section"(&mut self, SectionPlacement placement) -> void;
    $fn:"set_entry"(&mut self, string symbol) -> void;                                            # "Reset_Handler"
    $fn:"set_stack_and_heap"(&mut self, u32 main_stack_bytes, u32 heap_bytes, bool enable_stack_canary_paint) -> void;
    $fn:"set_stack_region"(&mut self, string region_name, bool grows_down <- true) -> void;
    $fn:"set_vector_table_align"(&mut self, u64 align_bytes) -> void;                             # >= 4 * (16 + N_irq) rounded up to power of two (VTOR rule)
    $fn:"reserve_bootloader_slots"(&mut self, u64 boot_bytes, u64 slot_bytes, u32 slot_count, u64 scratch_bytes) -> Result[void, DevtoolsFirmwareError];   # MCUboot layout
    $fn:"validate"(&self) -> $list<Diagnostic>;                                                   # overlap / alignment / VTOR / MPU-granule checks
    $fn:"emit_gnu_ld"(&self) -> string;
    $fn:"emit_lld"(&self) -> string;                                                              # LLD accepts the same dialect; PROVIDE/ASSERT lines retained
}
```

`validate` rules: regions must not overlap; each region origin aligned to its MPU granule (32 B on v7-M, 64 B on v8-M ... and power-of-two size for v7-M MPU regions); the vector table alignment follows `VTOR` (`TBLOFF` bits [31:7] -> 128 B minimum, next power of two of `4 * (16 + irqs)`); `FLASH` + `.data` LMA must fit; stack must not overlap `.bss`; if `enable_stack_canary_paint`, the startup file paints `0xDEADBEEF` over the stack region (used by the watermark analyzer in Section 5.4). `emit_*` is deterministic and ends with `ASSERT(__flash_used <= LENGTH(FLASH), "image exceeds flash")` and `ASSERT(ADDR(.stack_dummy) ...)` guard lines so overflow fails at link time, not at flash time. Emitted symbols (`__data_load`, `__data_start`, `__data_end`, `__bss_start`, `__bss_end`, `__stack_top`, `__heap_start`, `__heap_end`) are consumed by [`std-firmware-library.md`](../systems/std-firmware-library.md) startup code.

## 2.3 ELF analysis, bloat attribution and build diff

```vetra
$struct: ElfSymbolBloat { string symbol_name; string section_name; u64 size_bytes; string object_file; Option[string] crate_or_module; }

$struct: ElfSectionInfo { string name; u64 vma; u64 lma; u64 size; u32 flags; string region; }

$struct: ElfReport {
    u64 text_bytes;
    u64 rodata_bytes;
    u64 data_bytes;
    u64 bss_bytes;
    u64 flash_capacity_bytes;
    u64 ram_capacity_bytes;
    $list<ElfSymbolBloat> top_flash_symbols;
    $list<ElfSymbolBloat> top_ram_symbols;
    $list<ElfSectionInfo> sections;
    $map<string, u64> bytes_by_module;      # Vetra module / dependency attribution via DWARF + symbol prefix

    $fn:"format_memory_bars"(&self) -> string;
    $fn:"format_sysv_size"(&self) -> string;                                      # GNU `size -A` compatible
    $fn:"format_berkeley_size"(&self) -> string;                                  # GNU `size` text/data/bss
    $fn:"assert_fits_budget"(&self) -> Result[void, Diagnostic];
}

$struct: ElfDiffEntry { string symbol; i64 delta_bytes; string section; }

$class: "ElfAnalyzer" {
    $fn:"analyze"(string elf_path) -> $handle[Result[ElfReport, DevtoolsFirmwareError]];
    $fn:"analyze_with_map"(string elf_path, string map_path) -> $handle[Result[ElfReport, DevtoolsFirmwareError]];
    $fn:"diff"(&ElfReport before, &ElfReport after) -> $list<ElfDiffEntry>;       # COMPUTE: CI "size regression" report, sorted by |delta|
    $fn:"stack_watermark"(&mut SwdProbe probe, u64 stack_lo, u64 stack_hi) -> $handle[Result[u32, DevtoolsFirmwareError]];   # scans for the 0xDEADBEEF paint, returns bytes ever used
}
```

Accounting rules: `text` = alloc+exec sections (`.text`, `.vector_table`, `.ramfunc` LMA), `rodata` = alloc read-only, `data` = `.data` (counts toward **both** flash via LMA and RAM via VMA - the report adds it to flash usage), `bss`/`.noinit` count only RAM. Template instantiation/monomorphisation attribution uses the symbol's demangled Vetra path. Budgets (`flash_capacity_bytes`, `ram_capacity_bytes`) come from the linker script regions so `assert_fits_budget` returns `ERR_DEVTOOLS_FIRMWARE_BUDGET_EXCEEDED(region, used, capacity)` with a `Diagnostic` listing the top 10 contributors. `format_memory_bars` renders the familiar `FLASH: [########--] 81.2% (417 KiB / 512 KiB)` bars.

---

# 3. CMSIS-SVD REGISTER CODEGEN, DEVICETREE & CLOCK-TREE SOLVER (`firmware::codegen`, `firmware::dts`)

## 3.1 CMSIS-SVD parsing and MMIO generation

```vetra
$enum: SvdAccess { ReadOnly, WriteOnly, ReadWrite, WriteOnce, ReadWriteOnce }
$enum: SvdModifiedWrite { OneToClear, OneToSet, OneToToggle, ZeroToClear, ZeroToSet, ZeroToToggle, Clear, Set, Modify }
$enum: SvdReadAction { Clear, Set, Modify, ModifyExternal }

$struct: SvdFieldSpec { string name; u8 bit_offset; u8 bit_width; SvdAccess access; Option[SvdModifiedWrite] modified_write; Option[SvdReadAction] read_action; $list<(string, u64)> enumerated_values; }
$struct: SvdRegisterSpec { string name; u64 address_offset; u8 size_bits; SvdAccess access; u64 reset_value; u64 reset_mask; $list<SvdFieldSpec> fields; Option[(u32, u32)] dim_count_increment; }   # dim arrays expanded

$struct: SvdPeripheralSpec {
    string name;
    u64 base_address;
    u32 register_count;
    $list<u32> irq_numbers;
    Option[string] derived_from;                     # derivedFrom peripherals share the register map
    $list<SvdRegisterSpec> registers;
}

$struct: CodegenOptions {
    bool emit_safe_wrappers <- true;                 # typed read-modify-write closures, field enums
    bool emit_peripheral_singletons <- true;         # take-once ownership token per peripheral (no aliasing)
    bool emit_reset_value_asserts <- true;
    bool emit_irq_enum <- true;
    string module_prefix <- "pac";
    u8 default_access_width <- 32u8;
}

$class: "SvdCodegen" {
    # Parses ARM/RISC-V CMSIS-SVD XML and emits zero-cost typed volatile MMIO $struct banks + bitfields
    $fn:"parse_svd"(string svd_xml_path) -> $handle[Result[$list<SvdPeripheralSpec>, Diagnostic]];
    $fn:"parse_svd_str"(&string xml) -> Result[$list<SvdPeripheralSpec>, Diagnostic];                    # COMPUTE
    $fn:"generate_mmio_module"(string svd_xml_path, string out_vtra_path) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"generate_with"(string svd_xml_path, string out_vtra_path, &CodegenOptions opts) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"patch_svd"(string svd_xml_path, string yaml_patch_path, string out_svd_path) -> $handle[Result[u32, DevtoolsFirmwareError]];   # svdtools-style fixes for vendor SVD bugs
}
```

Generated code is **pure Vetra** (no unsafe escape in user code): every register is a `$struct` with `volatile` access methods (`read`, `write`, `modify`), every field a typed accessor with enumerated-value enums, access modes enforced at compile time (`ReadOnly` has no `write`; `WriteOnce` gives a one-shot token), and peripheral singletons `take()` once (second call returns `None`) so two drivers cannot alias the same MMIO block. `derivedFrom` peripherals share one register type with different base addresses; `dim`/`dimIncrement` arrays become `$arr` of register structs; `<cluster>` becomes a nested `$struct`. Malformed SVD (overlapping fields, `bitRange` outside register size, missing `addressOffset`) returns `ERR_DEVTOOLS_FIRMWARE_SVD_MALFORMED(path:line)` with a Diagnostic span; the strict durability fence applies to the output module.

## 3.2 DeviceTree compile, pin-mux and clock-tree solver

```vetra
$struct: PllConfigSolution {
    u32 pll_m;
    u32 pll_n;
    u32 pll_p;
    u32 pll_q;
    float64 achieved_sysclk_hz;
    float64 error_ppm;
    float64 vco_hz;
    float64 usb_hz;
}

$struct: PllLimits { float64 vco_min_hz; float64 vco_max_hz; float64 pfd_min_hz; float64 pfd_max_hz; (u32, u32) m_range; (u32, u32) n_range; $list<u32> p_values; (u32, u32) q_range; }

$struct: ClockNode { string name; Option[string] parent; float64 min_hz; float64 max_hz; Option[(u32, u32)] divider_range; Option[(u32, u32)] multiplier_range; }
$struct: ClockTreeSolution { $map<string, float64> frequencies_hz; $list<string> violated_constraints; u32 flash_wait_states; u32 voltage_scale; }

$class: "DeviceTreeAndClockValidator" {
    $fn:"compile_dts_to_dtb"(string dts_path, string out_dtb_path) -> $handle[Result[void, $list<Diagnostic>]];
    $fn:"decompile_dtb"(string dtb_path) -> $handle[Result[string, DevtoolsFirmwareError]];
    $fn:"apply_overlay"(string base_dtb, string overlay_dtbo, string out_dtb) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"check_pinmux_conflicts"(string dts_path) -> $list<Diagnostic>;          # Detects dual peripheral claim on same GPIO pin
    $fn:"solve_pll_dividers"(float64 hse_hz, float64 target_sysclk_hz, float64 usb_48mhz_tol) -> Result[PllConfigSolution, DevtoolsFirmwareError];
    $fn:"solve_pll_with"(float64 src_hz, float64 target_hz, &PllLimits limits, Option[float64] usb_target_hz, float64 usb_tol_ppm) -> Result[PllConfigSolution, DevtoolsFirmwareError];
    $fn:"solve_clock_tree"(&$list<ClockNode> nodes, &$map<string, float64> targets, &TargetProfile profile) -> Result[ClockTreeSolution, DevtoolsFirmwareError];
}
```

`compile_dts_to_dtb` follows `dtc` semantics: `/include/` and C-preprocessor `#include` of `.dtsi`, `/delete-node/`, `/delete-property/`, label/phandle resolution, `/dts-v1/` required, `/plugin/` overlays with `__fixups__`/`__local_fixups__`; reg/ranges cells are validated against `#address-cells`/`#size-cells`. `check_pinmux_conflicts` walks every `pinctrl-N` / `pinmux` group and flags (a) one pin claimed by two enabled nodes, (b) an alternate function not present in the SoC mux table, (c) a pin used as GPIO and as an alternate function simultaneously; the offending pins and nodes are in the `Diagnostic`. `solve_pll_dividers` enumerates `(M, N, P, Q)` within `PllLimits` (default STM32F4: VCO 192-432 MHz, PFD 1-2 MHz, `M 2..63`, `N 50..432`, `P in {2,4,6,8}`, `Q 2..15`), picks the smallest `|f - target|` in ppm, ties broken by lower VCO (lower power); when a USB 48 MHz requirement exists it is a **hard** constraint within `usb_48mhz_tol` ppm, else `ERR_DEVTOOLS_FIRMWARE_PLL_NO_VALID_SOLUTION`. `solve_clock_tree` additionally derives the **flash wait states** from HCLK and supply voltage (e.g. STM32F4 @ 3.3 V: 30 MHz per wait state, so 168 MHz -> 5 WS) and the required voltage scale/overdrive, failing if a bus maximum (APB1 <= 42 MHz, APB2 <= 84 MHz on F4) is exceeded.

---

# 4. IMAGE CONVERSION, CRYPTOGRAPHIC SIGNING & A/B OTA (`firmware::image`)

## 4.1 Binary formats, MCUboot signing & delta updates

```vetra
$enum: FirmwareImageFormat { RawBin, IntelHex, MotorolaSrec, MicrosoftUf2, Dfu, ElfStripped }
$enum: BootSignatureAlg    { Ed25519, EcdsaP256Sha256, EcdsaP384Sha384, Rsa3072Pss, MlDsa65 }
$enum: SwapStrategy        { Overwrite, SwapUsingScratch, SwapUsingMove, DirectXip, RamLoad }

$struct: McubootSignConfig {
    string version_semver; # "1.4.2+9"
    u64 slot_align_bytes;  # e.g., 4096
    u32 header_size_bytes; # e.g., 512
    BootSignatureAlg sig_alg;
    string private_key_pem_path;
    Option[string] encrypt_pubkey_pem_path;   # AES-128-CTR image encryption (key wrapped with ECIES-X25519 / RSA-OAEP)
    u32 security_counter <- 0u32;             # rollback-protection counter (TLV 0x50)
    Option[$list<(u8, string)>] dependencies; # (image_index, min_version)
    bool pad_to_slot <- true;
    u8 erased_value <- 0xFFu8;                # 0xFF typical NOR flash; 0x00 for some MRAM/EEPROM
}

$struct: McubootTlv { u16 tlv_type; $buf[u8] value; bool protected; }

$struct: McubootImageInfo {
    u32 magic;                 # 0x96f3b83d
    u32 load_addr; u16 hdr_size; u16 protect_tlv_size; u32 img_size; u32 flags;
    string version; $list<McubootTlv> tlvs; $buf[u8] sha256;
}

$class: "FirmwareImageTool" {
    $fn:"convert_from_elf"(string elf_path, FirmwareImageFormat fmt, Option[u32] uf2_family_id, string out_path) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"sign_mcuboot"(string raw_bin_path, McubootSignConfig cfg, string out_signed_bin) -> $handle[Result[string, DevtoolsFirmwareError]]; # Returns SHA-256 hex
    $fn:"verify_signed_image"(string signed_bin_path, string public_key_pem) -> $handle[Result[bool, DevtoolsFirmwareError]];
    $fn:"inspect_image"(string signed_bin_path) -> $handle[Result[McubootImageInfo, DevtoolsFirmwareError]];
    $fn:"build_delta_patch"(string old_bin_path, string new_bin_path, string out_patch_path) -> $handle[Result[u64, DevtoolsFirmwareError]];
    $fn:"apply_delta_patch"(string old_bin_path, string patch_path, string out_bin_path) -> $handle[Result[u64, DevtoolsFirmwareError]];
    $fn:"merge_images"(&$list<(u64, string)> addr_and_paths, u8 fill, string out_path) -> $handle[Result[u64, DevtoolsFirmwareError]];   # bootloader + slots -> one factory image
    $fn:"compress"(string in_path, string out_path, string algo) -> $handle[Result[u64, DevtoolsFirmwareError]];                          # "lz4" | "heatshrink" | "zstd"
}
```

**MCUboot image layout (normative, matches upstream)**: `struct image_header` (32 B: `ih_magic = 0x96f3b83d`, `ih_load_addr`, `ih_hdr_size`, `ih_protect_tlv_size`, `ih_img_size`, `ih_flags`, `ih_ver{major,minor,revision,build_num}`) padded to `header_size_bytes`, then the payload, then the protected TLV area (`IMAGE_TLV_PROT_INFO_MAGIC = 0x6908`, covered by the hash and signature: dependencies `0x40`, security counter `0x50`), then the unprotected TLV area (`IMAGE_TLV_INFO_MAGIC = 0x6907`) containing `SHA256 (0x10)`, `KEYHASH (0x01)`, and the signature TLV: `ECDSA_SIG 0x22`, `ED25519 0x24`, `RSA3072_PSS 0x23`; encrypted images carry `ENC_EC256 0x32`/`ENC_X25519 0x33`. The hash covers header + payload + protected TLVs. `sign_mcuboot` pads the image to `slot_align_bytes` with `erased_value`, computes the SHA-256 over header+payload+protected TLVs, signs the **digest** (ECDSA/RSA-PSS) or the **message hash** for Ed25519 per the "pure" rule, appends the TLVs and the swap trailer area reservation; `verify_signed_image` rejects any trailing unauthenticated bytes, wrong magic, TLV length overruns, a `KEYHASH` not matching the supplied public key, and a SHA mismatch. `MlDsa65` (FIPS 204) signs via [`$std::crypto::pq`](../crypto/std-crypto-pq-protocols-library.md) and uses a vendor TLV (`0x80 + 0x01`, outside upstream's reserved range) - flagged as a Vetra extension. **UF2** blocks: 512 bytes, `magicStart0 = 0x0A324655`, `magicStart1 = 0x9E5D5157`, `magicEnd = 0x0AB16F30`, 256-byte payload, `familyID` in the flags-bit-0x2000 form (e.g. RP2040 `0xe48bff56`, STM32F4 `0x57755a57`, nRF52840 `0xada52840`).

## 4.2 A/B OTA slot and bootloader state machine (`$stmac`)

```vetra
$struct: $state_ota_slot_a_confirmed  { u32 active_slot; string fw_version; }
$struct: $state_ota_downloading       { u32 target_slot; float64 pct_complete; u64 bytes_written; }
$struct: $state_ota_staging_verified  { u32 pending_slot; string sha256_digest; }
$struct: $state_ota_trial_boot        { u32 trial_slot; u32 watchdog_boots_left; }
$struct: $state_ota_rolled_back       { u32 restored_slot; string failure_reason; }
$struct: $state_ota_crypto_sig_fault  {
    u32 rejected_slot;
    string invalid_signature_reason;
}

$stmac: ($name <- "firmware_ota_ab_fsm"; $model <- finite-state-machines) {
    $states: [
        $struct:$state_ota_slot_a_confirmed, $struct:$state_ota_downloading,
        $struct:$state_ota_staging_verified, $struct:$state_ota_trial_boot,
        $struct:$state_ota_rolled_back, $struct:$state_ota_crypto_sig_fault
    ];
    $init: $struct:$state_ota_slot_a_confirmed;
    $transition: (from: $state_ota_slot_a_confirmed, to: $state_ota_downloading,      on: start_ota);
    $transition: (from: $state_ota_downloading,      to: $state_ota_staging_verified, on: sig_verified, if: $state_ota_downloading.pct_complete >= 100.0);
    $transition: (from: $state_ota_downloading,      to: $state_ota_crypto_sig_fault, on: sig_rejected);
    $transition: (from: $state_ota_crypto_sig_fault, to: $state_ota_slot_a_confirmed, on: discard_image);
    $transition: (from: $state_ota_staging_verified, to: $state_ota_trial_boot,       on: reboot_pending);
    $transition: (from: $state_ota_trial_boot,       to: $state_ota_slot_a_confirmed, on: health_confirm);
    $transition: (from: $state_ota_trial_boot,       to: $state_ota_rolled_back,      on: wdt_timeout);
    $transition: (from: $state_ota_rolled_back,      to: $state_ota_slot_a_confirmed, on: rollback_complete);
}
```

`sig_rejected` is raised by the bootloader when the signature TLV, hash, security counter (`ERR_DEVTOOLS_FIRMWARE_ROLLBACK_PROTECTION_VIOLATION(counter)`) or dependency check fails; a rejected image never reaches `staging_verified`. `rolled_back` models MCUboot's *revert* (the swap is undone on the next boot when the new image was not marked `confirmed`). The FSM is a host-side model for tests/simulation; the device bootloader implements the same table (see [`std-firmware-library.md`](../systems/std-firmware-library.md)).

---

# 5. DEBUG PROBE (`SWD`/`JTAG`), FLASH, `RTT`/`defmt`, SEMIHOSTING & GDB (`firmware::probe`)

## 5.1 Probe discovery and the debug transport

```vetra
$enum: ProbeDriverKind { CmsisDap, StLinkV3, JLink, OpenOcdGdb, BlackMagic, EspUsbJtag, FtdiMpsse }
$enum: DebugTransport { Swd, Jtag, Cjtag }
$enum: ResetKind { Hardware, SysResetReq, VectReset, CoreOnly }
$enum: CoreState { Running, Halted, Sleeping, Locked, LockedUp }

$struct: ProbeInfo { ProbeDriverKind kind; string serial; string vid_pid; string name; }
$struct: ChipInfo { string name; u32 idcode; u32 dpidr; string core; u32 flash_bytes; u32 ram_bytes; bool readout_protected; }

$struct: DefmtFrame {
    u64 timestamp_us;
    u32 string_index;
    string formatted_line;
    string level; # "TRACE", "DEBUG", "INFO", "WARN", "ERROR"
}

$class: "SwdProbe" {
    $field: string chip_name;
    $field: ProbeDriverKind driver;
    $field: u32 swd_clock_khz;

    $fn:"list_probes"() -> $handle[Result[$list<ProbeInfo>, DevtoolsFirmwareError]];
    $fn:"open_first"(string chip_name) -> $handle[Result[SwdProbe, DevtoolsFirmwareError]];
    $fn:"open_serial"(string serial, string chip_name, DebugTransport transport) -> $handle[Result[SwdProbe, DevtoolsFirmwareError]];
    $fn:"chip_info"(&mut self) -> $handle[Result[ChipInfo, DevtoolsFirmwareError]];
    $fn:"set_clock_khz"(&mut self, u32 khz) -> $handle[Result[u32, DevtoolsFirmwareError]];      # returns the achieved clock
    $fn:"connect_under_reset"(&mut self) -> $handle[Result[void, DevtoolsFirmwareError]];        # recovers targets that remap SWD pins

    $fn:"flash_elf"(&mut self, string elf_path, bool verify) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"flash_bin"(&mut self, string bin_path, u64 addr, bool verify) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"erase_all"(&mut self) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"erase_range"(&mut self, u64 addr, u64 len) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"verify_range"(&mut self, u64 addr, &$buf[u8] expected) -> $handle[Result[void, DevtoolsFirmwareError]];

    $fn:"reset_and_halt"(&mut self) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"reset"(&mut self, ResetKind kind) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"halt"(&mut self) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"resume"(&mut self) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"step"(&mut self) -> $handle[Result[u64, DevtoolsFirmwareError]];                       # returns new PC
    $fn:"core_state"(&mut self) -> $handle[Result[CoreState, DevtoolsFirmwareError]];
    $fn:"read_core_reg"(&mut self, u16 reg) -> $handle[Result[u64, DevtoolsFirmwareError]];
    $fn:"write_core_reg"(&mut self, u16 reg, u64 value) -> $handle[Result[void, DevtoolsFirmwareError]];

    $fn:"read_mem_u32"(&mut self, u64 addr, u32 word_count) -> $handle[Result[$list<u32>, DevtoolsFirmwareError]];
    $fn:"write_mem_u32"(&mut self, u64 addr, $list<u32> words) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"read_mem_u8"(&mut self, u64 addr, u32 len) -> $handle[Result[$buf[u8], DevtoolsFirmwareError]];
    $fn:"write_mem_u8"(&mut self, u64 addr, &$buf[u8] bytes) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"set_breakpoint"(&mut self, u64 addr) -> $handle[Result[u32, DevtoolsFirmwareError]];     # FPB hardware comparator id (Cortex-M: 4-8)
    $fn:"clear_breakpoint"(&mut self, u32 id) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"set_watchpoint"(&mut self, u64 addr, u8 len, bool on_read, bool on_write) -> $handle[Result[u32, DevtoolsFirmwareError]];   # DWT comparator

    $fn:"rtt_attach"(&mut self, Option[u64] control_block_addr) -> $handle[Result[RttInfo, DevtoolsFirmwareError]];
    $fn:"rtt_read_channel"(&mut self, u32 channel_idx) -> $handle[Result[$list<u8>, DevtoolsFirmwareError]];
    $fn:"rtt_write_channel"(&mut self, u32 channel_idx, $list<u8> bytes) -> $handle[Result[u32, DevtoolsFirmwareError]];
    $fn:"swo_start"(&mut self, u32 trace_clk_hz, u32 baud_hz) -> $handle[Result[$chan[ItmPacket], DevtoolsFirmwareError]];
    $fn:"decode_defmt_stream"(&mut self, string elf_path) -> $handle[Result[$list<DefmtFrame>, DevtoolsFirmwareError]];
    $fn:"semihosting_poll"(&mut self) -> $handle[Result[Option[SemihostingCall], DevtoolsFirmwareError]];
    $fn:"start_gdb_server"(&mut self, u16 port) -> $handle[Result[void, DevtoolsFirmwareError]];
}

$struct: RttInfo { u64 control_block; $list<(u32, string, u32)> up_channels; $list<(u32, string, u32)> down_channels; }   # (index, name, buffer size)
$struct: ItmPacket { u8 port; $buf[u8] payload; u64 timestamp_cycles; }
$struct: SemihostingCall { u32 op; u64 param_block; }          # SYS_WRITE0 0x04, SYS_WRITEC 0x03, SYS_OPEN 0x01, SYS_EXIT 0x18 ...
```

## 5.2 Flash algorithms and verify

Flash programming uses **flash algorithms**: position-independent loader blobs (CMSIS-Pack `FlashAlgo` / `probe-rs` target YAML) that run on the target core from RAM with `Init`, `UnInit`, `EraseSector`, `ProgramPage`, `EraseChip`, `Verify` entry points. `flash_elf` (1) parses PT_LOAD segments, (2) groups them into erase sectors (sector map from the algorithm descriptor, e.g. STM32F4 `4x16K, 1x64K, 7x128K`), (3) erases only sectors that differ from the on-chip contents when `incremental` (CRC32 per sector), (4) streams pages with double-buffered RAM (`DAP_TransferBlock`/`TAR auto-increment` limited to 1 KiB per ADIv5 TAR wrap), (5) verifies by readback or the on-target CRC32 entry (faster than readback by ~5-10x). A mismatch returns `ERR_DEVTOOLS_FIRMWARE_FLASH_VERIFY_MISMATCH(first_bad_addr)`; an unsupported flash controller returns `ERR_DEVTOOLS_FIRMWARE_FLASH_ALGO_UNSUPPORTED(chip)`; a readout-protected (RDP level 1/2) target returns `ERR_DEVTOOLS_FIRMWARE_PROBE_TARGET_LOCKED` unless `erase_all` (mass erase, which clears RDP1) is chosen.

## 5.3 `defmt` wire format, RTT and semihosting

`defmt` (deferred formatting) transmits `(string_index: varint, args: raw)` over an RTT up-channel; the format strings live only in the ELF (`.defmt` section, symbols whose *address* is the index). The decoder reconstructs lines on the host:

```vetra
$struct: DefmtTable { $map<u32, DefmtEntry> entries; string version; Option[string] timestamp_format; }
$struct: DefmtEntry { string format; string level; string file; u32 line; $list<string> arg_types; }

$class: "DefmtDecoder" {
    $fn:"load_table"(string elf_path) -> $handle[Result[DefmtTable, DevtoolsFirmwareError]];
    $fn:"decode"(&DefmtTable t, &$buf[u8] stream) -> Result[$list<DefmtFrame>, DevtoolsFirmwareError];    # COMPUTE: handles rzCOBS or raw framing, LEB128 varints, bitfield-packed bools
}
```

Encoding facts used by the decoder: unsigned integers are LEB128; signed use zigzag; `bool`s in one frame are packed into a shared byte; `{=str}` is length-prefixed; `{=[u8]}` length-prefixed; timestamps are the second implicit argument; framing is `rzCOBS` (zero-run-length COBS) or none on RTT (RTT is already a byte stream with frame boundaries from the encoder). A table/version mismatch (ELF newer than the running firmware) returns `ERR_DEVTOOLS_FIRMWARE_DEFMT_DECODE_FAILED("version")` instead of garbage lines. RTT: the control block (`SEGGER RTT`, ID string `"SEGGER RTT"`) is located by scanning the RAM ranges for the 16-byte ID (or the address from the ELF symbol `_SEGGER_RTT`) and read **without halting** (`MEM-AP` background access); `NoBlockSkip`/`NoBlockTrim`/`BlockIfFIFOFull` channel modes are honoured (blocking mode stalls firmware when no host is attached - the decoder warns). Semihosting: `BKPT 0xAB` (Thumb) / `HLT 0xF000` (A64) / `ebreak` sequence (RISC-V) traps; the host services `SYS_WRITE0`, `SYS_WRITEC`, `SYS_OPEN/READ/WRITE/CLOSE`, `SYS_EXIT`, `SYS_EXIT_EXTENDED`.

## 5.4 GDB server and stack watermark

`start_gdb_server` exposes the GDB Remote Serial Protocol (packets `qSupported`, `g/G`, `m/M`, `Z0/Z1/Z2/Z3`, `vFlashErase/vFlashWrite/vFlashDone`, `qXfer:memory-map:read`, `qRcmd` for `monitor reset halt`), so `gdb-multiarch`/`lldb` attach as if to OpenOCD. `ElfAnalyzer::stack_watermark` reads the painted stack region and reports the deepest address that no longer contains the `0xDEADBEEF` pattern; combined with the static bound of Section 6.1 this brackets real stack use from both sides.

---

# 6. STATIC STACK / WCET ANALYSIS & HARDWARE-IN-THE-LOOP (`firmware::safety`)

## 6.1 Static worst-case stack depth and WCET

```vetra
$struct: StackDepthReport {
    string root_entry_fn;   # e.g., "Reset_Handler" or "SysTick_Handler"
    u32 max_stack_bytes;
    u32 configured_stack_budget;
    bool has_unbounded_recursion;
    $list<string> critical_call_chain;
    $list<string> indirect_call_sites;      # unresolved fn-pointer calls included conservatively
}

$struct: WcetReport {
    string isr_or_fn;
    u64 worst_case_cycles;
    float64 worst_case_us_at_clk;
    bool exceeds_deadline;
    $list<string> longest_path;             # basic-block labels
    bool bounded;                           # false if a loop lacks a bound
}

$struct: WcetAnnotations {
    $map<string, u32> loop_bounds;                  # "fn::loop_label" -> max iterations (from user input, not the compiler)
    $map<string, $list<string>> indirect_targets;   # call-site -> possible callees
    u32 flash_wait_states <- 0u32;
    bool icache_enabled <- false;
    bool assume_worst_case_cache <- true;           # every access misses unless the cache model proves a hit
    u32 isr_preemption_depth_max <- 0u32;           # adds the nested-interrupt frames to stack analysis
}

$class: "WcetAnalyzer" {
    $fn:"analyze_worst_case_stack"(string elf_path, u32 stack_budget_bytes) -> $handle[Result[$list<StackDepthReport>, $list<Diagnostic>]];
    $fn:"analyze_stack_with"(string elf_path, u32 stack_budget_bytes, &WcetAnnotations ann) -> $handle[Result[$list<StackDepthReport>, $list<Diagnostic>]];
    $fn:"analyze_isr_wcet"(string elf_path, string isr_symbol, float64 cpu_mhz, float64 deadline_us) -> $handle[Result[WcetReport, DevtoolsFirmwareError]];
    $fn:"analyze_isr_wcet_with"(string elf_path, string isr_symbol, float64 cpu_mhz, float64 deadline_us, &WcetAnnotations ann) -> $handle[Result[WcetReport, DevtoolsFirmwareError]];
}
```

**Method**: stack depth = longest path in the call graph weighted by per-function frame sizes (taken from `.stack_sizes` / DWARF CFI `DW_CFA_def_cfa_offset` maxima), plus the exception-entry frame (32 B Cortex-M basic, 104 B with FPU lazy-stacking + 8 B alignment) for every preemption level; recursion is a graph cycle (reported, `has_unbounded_recursion`). Indirect calls are resolved from `WcetAnnotations.indirect_targets` or, failing that, **all address-taken functions with a matching signature** (conservative) and listed in `indirect_call_sites` with a `SafetyHazard` diagnostic. WCET is the longest-path IPET (implicit path enumeration, ILP) over the CFG with per-instruction cycle tables of the profile's core (Cortex-M0+/M3/M4/M7/M33 timing models; load/store wait-state penalty `flash_wait_states`); loops require a bound from `loop_bounds` (no bound -> `bounded == false`, `ERR_DEVTOOLS_FIRMWARE_UNBOUNDED_RECURSION_DETECTED` only for recursion, loops only fail the `bounded` flag). > **PENDING CONVENTION (R2-G2-07)**: loop bounds are supplied as data (`WcetAnnotations.loop_bounds`) because conventions define no in-source bound attribute; a proposed `@loop_bound(n)` attribute on `for`/`while` statements would populate the same map at compile time (precedent: aiT/OTAWA annotation files, `__builtin_loop_bound`-style pragmas, Rust `#[kani::unwind]`).

The numbers are **safe upper bounds only under the stated hardware model**; on cores with caches, branch predictors or bus contention (Cortex-M7, A-class) results are reported with `assume_worst_case_cache` pessimism and must not be used as certification evidence without measurement cross-checks (DWT `CYCCNT` trace in HIL).

## 6.2 Hardware-in-the-Loop harness (Renode / QEMU)

```vetra
$enum: HilBackend { Renode, QemuSystem, QemuUser, RealBoard }

$struct: HilConfig { HilBackend backend; string platform_script; string elf_path; u64 boot_timeout_ms <- 30000u64; bool deterministic_time <- true; bool gdb_stub <- false; }
$struct: HilGpioEdge { string pin; bool level; u64 virtual_time_us; }

$class: "HilHarness" {
    # Boots firmware in QEMU/Renode with virtual UART, SPI, I2C, CAN, GPIO fault injection
    $fn:"boot_renode"(string repl_platform_script, string elf_path) -> $handle[Result[HilHarness, DevtoolsFirmwareError]];
    $fn:"boot_with"(HilConfig cfg) -> $handle[Result[HilHarness, DevtoolsFirmwareError]];
    $fn:"set_virtual_gpio"(&mut self, string pin_name, bool high) -> void;
    $fn:"gpio_trace"(&self, string pin_name) -> $list<HilGpioEdge>;
    $fn:"inject_uart_rx"(&mut self, u8 port, $list<u8> bytes) -> void;
    $fn:"inject_i2c_nack"(&mut self, u16 addr, u32 after_bytes) -> void;
    $fn:"inject_bit_flip"(&mut self, u64 addr, u8 bit) -> void;                         # SEU / ECC-fault injection
    $fn:"advance_virtual_time"(&mut self, u64 microseconds) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"wait_rtt_pattern"(&mut self, string pattern, u64 timeout_ms) -> $handle[Result[string, DevtoolsFirmwareError]];
    $fn:"snapshot"(&mut self) -> $handle[Result[$buf[u8], DevtoolsFirmwareError]];      # save machine state
    $fn:"restore"(&mut self, &$buf[u8] snap) -> $handle[Result[void, DevtoolsFirmwareError]];
    $fn:"shutdown"(self) -> $handle[Result[i32, DevtoolsFirmwareError]];
}
```

With `deterministic_time == true` Renode runs with a virtual clock (`--disable-xwt`, `-p`), so two runs of the same input produce the same GPIO/RTT traces cycle-for-cycle - the basis for golden-trace regression tests. `wait_rtt_pattern` returns `ERR_DEVTOOLS_FIRMWARE_HIL_TIMEOUT(timeout_ms)` on expiry. Fault injection must be applied while the machine is paused (`advance_virtual_time` semantics) to stay reproducible.

```vetra
$test: "firmware_stack_budget_and_pll_smoke" {
    $var: PllConfigSolution pll <- DeviceTreeAndClockValidator::solve_pll_dividers(8.0e6, 480.0e6, 500.0)?;
    assert_true(pll.error_ppm < 100.0);

    $var: LinkerScriptBuilder ld <- LinkerScriptBuilder::new(TargetArch::ArmThumbV7EM_HF);
    ld.add_region(MemoryRegionDef { name: "FLASH", origin_addr: 0x08000000u64, length_bytes: 2048u64 * 1024u64, attributes: "rx",
                                    vmem_tier: Some("$tier5_storage"), cacheable: true, dma_capable: false });
    ld.add_region(MemoryRegionDef { name: "DTCM",  origin_addr: 0x20000000u64, length_bytes: 128u64 * 1024u64,  attributes: "rwx",
                                    vmem_tier: Some("$tier0_cache"), cacheable: false, dma_capable: false });
    assert_true(ld.emit_gnu_ld().contains("ORIGIN = 0x08000000"));
}
```

---

# 7. UNIFIED `$export` MANIFEST

```vetra
$export: {
    TargetArch, FloatAbi, Endianness, TargetProfile, MemoryRegionDef, SectionPlacement, LinkerScriptBuilder,
    ElfSymbolBloat, ElfSectionInfo, ElfReport, ElfDiffEntry, ElfAnalyzer,
    SvdAccess, SvdModifiedWrite, SvdReadAction, SvdFieldSpec, SvdRegisterSpec, SvdPeripheralSpec, CodegenOptions, SvdCodegen,
    PllConfigSolution, PllLimits, ClockNode, ClockTreeSolution, DeviceTreeAndClockValidator,
    FirmwareImageFormat, BootSignatureAlg, SwapStrategy, McubootSignConfig, McubootTlv, McubootImageInfo, FirmwareImageTool,
    ProbeDriverKind, DebugTransport, ResetKind, CoreState, ProbeInfo, ChipInfo, DefmtFrame, RttInfo, ItmPacket,
    SemihostingCall, SwdProbe, DefmtTable, DefmtEntry, DefmtDecoder,
    StackDepthReport, WcetReport, WcetAnnotations, WcetAnalyzer, HilBackend, HilConfig, HilGpioEdge, HilHarness,
    BudgetOverrun, PinConflict, WcetViolation,
    firmware_ota_ab_fsm,
    $state_ota_slot_a_confirmed, $state_ota_downloading,
    $state_ota_staging_verified, $state_ota_trial_boot,
    $state_ota_rolled_back, $state_ota_crypto_sig_fault
};
```

---

# 8. TYPED ERROR MODEL (`DevtoolsFirmwareError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DevtoolsFirmwareError` -> `@error_band("E10580..E10599")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
$struct: BudgetOverrun { string region_name; u64 used_bytes; u64 capacity_bytes; }
$struct: PinConflict { string pin_name; string conflicting_peripherals; }
$struct: WcetViolation { string isr_or_fn; float64 worst_case_us; }

@error_band("E10580..E10599")
$enum: DevtoolsFirmwareError : u16 {
    ERR_DEVTOOLS_FIRMWARE_ELF_PARSE_FAILED(string),               # 10580
    ERR_DEVTOOLS_FIRMWARE_BUDGET_EXCEEDED(BudgetOverrun),         # 10581: (region_name, used_bytes, capacity_bytes)
    ERR_DEVTOOLS_FIRMWARE_SVD_MALFORMED(string),                  # 10582
    ERR_DEVTOOLS_FIRMWARE_PINMUX_CONFLICT(PinConflict),           # 10583: (pin_name, conflicting_peripherals)
    ERR_DEVTOOLS_FIRMWARE_PLL_NO_VALID_SOLUTION = 10584,
    ERR_DEVTOOLS_FIRMWARE_PROBE_NOT_FOUND(string),                # 10585
    ERR_DEVTOOLS_FIRMWARE_PROBE_SWD_PROTOCOL_FAULT = 10586,
    ERR_DEVTOOLS_FIRMWARE_MCUBOOT_SIGN_FAILED(string),            # 10587
    ERR_DEVTOOLS_FIRMWARE_UNBOUNDED_RECURSION_DETECTED(string),   # 10588
    ERR_DEVTOOLS_FIRMWARE_WCET_DEADLINE_EXCEEDED(WcetViolation),  # 10589: (isr_or_fn, worst_case_us)
    ERR_DEVTOOLS_FIRMWARE_DTS_COMPILE_FAILED(u32),                # 10590: diagnostic count
    ERR_DEVTOOLS_FIRMWARE_FLASH_VERIFY_MISMATCH(u64),             # 10591: first mismatching address
    ERR_DEVTOOLS_FIRMWARE_FLASH_ALGO_UNSUPPORTED(string),         # 10592
    ERR_DEVTOOLS_FIRMWARE_TARGET_UNKNOWN(string),                 # 10593
    ERR_DEVTOOLS_FIRMWARE_HIL_TIMEOUT(u64),                       # 10594: ms waited
    ERR_DEVTOOLS_FIRMWARE_IMAGE_VERIFY_FAILED(string),            # 10595
    ERR_DEVTOOLS_FIRMWARE_ROLLBACK_PROTECTION_VIOLATION(u32),     # 10596: offending security counter
    ERR_DEVTOOLS_FIRMWARE_LINKER_SCRIPT_INVALID(string),          # 10597
    ERR_DEVTOOLS_FIRMWARE_DEFMT_DECODE_FAILED(string),            # 10598
    ERR_DEVTOOLS_FIRMWARE_PROBE_TARGET_LOCKED = 10599             # readout protection active (band is now fully allocated)
}

$fn:"devtools_firmware_error_message"(DevtoolsFirmwareError err) -> string;
$fn:"devtools_firmware_error_is_retryable"(DevtoolsFirmwareError err) -> bool;   # PROBE_NOT_FOUND, PROBE_SWD_PROTOCOL_FAULT, HIL_TIMEOUT
```

Rename table from round one: `ErrElfParseFailed` -> `ERR_DEVTOOLS_FIRMWARE_ELF_PARSE_FAILED`, `ErrBudgetExceeded` -> `..._BUDGET_EXCEEDED`, `ErrSvdMalformed` -> `..._SVD_MALFORMED`, `ErrPinmuxConflict` -> `..._PINMUX_CONFLICT`, `ErrPllNoValidSolution` -> `..._PLL_NO_VALID_SOLUTION`, `ErrProbeNotFound` -> `..._PROBE_NOT_FOUND`, `ErrProbeSwdProtocolFault` -> `..._PROBE_SWD_PROTOCOL_FAULT`, `ErrMcubootSignFailed` -> `..._MCUBOOT_SIGN_FAILED`, `ErrUnboundedRecursionDetected` -> `..._UNBOUNDED_RECURSION_DETECTED`, `ErrWcetDeadlineExceeded` -> `..._WCET_DEADLINE_EXCEEDED` (deprecated aliases for one release). Registry (§8.12) count: 20 of 20 slots.

**Edge cases**
- `WcetAnalyzer.analyze_worst_case_stack` flags indirect function pointers (`fn_ptr`) with a `SafetyHazard` diagnostic unless annotated with bounded call targets; `has_unbounded_recursion == true` fails CI gates immediately.
- `DeviceTreeAndClockValidator.solve_pll_dividers` enforces hardware VCO frequency bounds and USB 48 MHz tolerance (`usb_48mhz_tol` in ppm) before returning a solution.
- `FirmwareImageTool.sign_mcuboot` pads the image to `slot_align_bytes` and computes the SHA-256 TLV before signing with Ed25519 or ECDSA-P256; `verify_signed_image` rejects any trailing unauthenticated bytes.
- `SwdProbe.rtt_read_channel` scans SRAM for the `_SEGGER_RTT` control block magic string and reads locklessly without halting the target CPU.
- A `SwdProbe` handle dropped while a flash operation is in flight aborts the DAP transfer, leaves the sector erased-or-old (never half-programmed past the current page), and the next `flash_elf` resumes via the incremental sector CRC.
- Private signing keys are read once into a zeroizing buffer; the file path is never logged; the buffer is wiped by the SYNC-GATE zeroization even on error paths.

---

# 9. OWNERSHIP, THREAD-SAFETY & COMPLEXITY

| Type | Send | Sync | Ownership | Time Complexity | Class |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `LinkerScriptBuilder` | yes | no | Owns memory region list | `O(R)` emit (`R` regions) | COMPUTE |
| `ElfAnalyzer` | yes | yes (stateless parser) | Returns owned `ElfReport` | `O(S)` where `S` = ELF sections/symbols | ASYNC (I/O) |
| `SvdCodegen` | yes | yes | Parses XML -> emits `.vtra` | `O(P * R)` (`P` peripherals, `R` regs) | ASYNC (I/O) |
| `FirmwareImageTool` | yes | yes | Owns key buffers (zeroized) | `O(n)` hash/sign over image bytes | ASYNC |
| `SwdProbe` | yes | no | Exclusive USB HID/WinUSB probe handle | USB-FS/HS bounded (~1-12 MB/s SWD) | ASYNC |
| `WcetAnalyzer` | yes | yes | Static call-graph & CFG analyzer | `O(V + E)` call-graph DAG; IPET ILP exponential worst case, bounded by `ilp_timeout_ms` | ASYNC (load) / COMPUTE |
| `HilHarness` | yes | no | Owns child process + pipes | boot + simulated-time bound | ASYNC |

Memory: ELF files are mmap-ed read-only (no copy); `SvdCodegen` streams peripherals so a 10 MB vendor SVD uses `O(largest peripheral)` AST memory; image tools allocate `2 x image_size` at most (input + output); probe transfers use 1 KiB DAP packets (CMSIS-DAP v2 bulk up to 64 packets in flight).

---

# 10. CROSS-LANGUAGE MAPPING & MIGRATION TABLES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| ELF bloat / stack | `arm-none-eabi-size` / `bloaty` / `puncover` | `pyelftools` | `cargo-bloat` / `flip-link` / `cargo-call-stack` | none | `ElfAnalyzer`, `WcetAnalyzer` |
| Linker script generation | hand-written `.ld` / `ldgen` | none | `memory.x` + `cortex-m-rt` `link.x` | none | `LinkerScriptBuilder` |
| SVD -> MMIO codegen | `svdconv` | `cmsis-svd` | `svd2rust` / `chiptool` | none | `SvdCodegen` |
| DeviceTree | `dtc` | `pylibfdt` / `dtschema` | `fdt` / `dts-parser` | none | `DeviceTreeAndClockValidator` |
| SWD / RTT / `defmt` | OpenOCD / J-Link SDK / SEGGER RTT | `pyocd` / `pylink` | `probe-rs` / `defmt` / `probe-run` | none | `SwdProbe`, `DefmtDecoder` |
| MCUboot / UF2 / DFU | `imgtool.py` / `uf2conv.py` / `dfu-util` | `imgtool` | `uf2` / `mcuboot` crate | none | `FirmwareImageTool` |
| WCET | aiT / OTAWA / Chronos | none | `cargo-call-stack` (stack only) | none | `WcetAnalyzer` |
| HIL | Renode / QEMU / Zephyr `twister` | `renode-test` (Robot) | `renode` + `embedded-test` | none | `HilHarness` |

**Not provided (consciously)**: an IDE-integrated debugger UI (the GDB RSP server covers existing front ends); vendor-proprietary tracing (J-Trace streaming ETM decode, Lauterbach TRACE32) - only ITM/SWO and MTB are specified, ETM is a documented extension point; closed-source flash loaders (`.FLM`) are consumed but never redistributed; automatic WCET *certification* - results are advisory.

| `cargo` / `make` firmware idiom | Vetra |
| :--- | :--- |
| `cargo size -- -A` | `vetra size --sysv` (`ElfReport::format_sysv_size`) |
| `cargo flash --chip STM32F407VGTx` | `vetra flash --chip STM32F407VGTx` (`SwdProbe::flash_elf`) |
| `cargo embed` (RTT + defmt) | `vetra run --rtt` (`rtt_attach`, `DefmtDecoder`) |
| `arm-none-eabi-objcopy -O binary` | `FirmwareImageTool::convert_from_elf(RawBin)` |
| `imgtool sign --key k.pem --align 4 ...` | `sign_mcuboot(McubootSignConfig)` |
| `renode-test suite.robot` | `$test:` with `HilHarness` + `vetra test --hil` |

---

# 11. PERFORMANCE & PLATFORM NOTES

- **`defmt` Wire Efficiency**: `DefmtFrame` transmits only a 32-bit string index + raw binary arguments over RTT (~10x smaller and >20x faster than `snprintf` on Cortex-M0/M4), decoding format strings on the host using `.elf` DWARF/string tables.
- **Flash throughput**: CMSIS-DAP v2 over USB HS reaches ~600-900 KB/s program speed on STM32F4 at 24 MHz SWD (flash-page-limited); ST-Link V3 ~1.3 MB/s; use on-target CRC verify rather than readback. Incremental flash skips unchanged sectors (typical re-flash after a small change: < 1 s).
- **SWD clock**: start at 1 MHz, probe up to the target's `SWCLK` limit (usually `f_cpu / 5`); lower to 100 kHz in `connect_under_reset`/low-power wake-up cases.
- **Platforms**: Linux requires `udev` rules for non-root USB access to CMSIS-DAP / ST-Link / J-Link probes (`MODE="0666"`/`TAG+="uaccess"`); Windows uses WinUSB/HID; macOS uses IOKit USB. Renode/QEMU must be on `PATH` (or `VETRA_HIL_*` overrides); Windows hosts run Renode natively.
- **Determinism**: all emitters sort symbols and sections lexicographically; no timestamps are embedded in generated linker scripts, SVD modules or signed images (reproducible builds, bit-identical on x86-64 and ARM64 hosts).

---

# 12. TESTING & BENCHMARK GUIDANCE

- Run `HilHarness.boot_renode` in headless CI to test flash-to-RTT boot, GPIO fault injection, and `firmware_ota_ab_fsm` A/B rollback on watchdog timeout without physical boards.
- Mandatory test matrix: (1) ELF Flash/RAM budget overflow detection, (2) SVD codegen round-trip compile (generated module compiles and register offsets equal the SVD), (3) pin-mux conflict detection, (4) MCUboot tampered-byte verification failure (every byte flip in header/payload/TLV is detected), (5) static stack recursion hazard, (6) PLL solver vs brute-force reference on 1000 random targets, (7) UF2 round trip (`bin -> uf2 -> bin`), (8) security-counter rollback rejection, (9) `defmt` decode golden traces, (10) incremental flash skips identical sectors.
- Fuzz: SVD XML parser, DTS parser, ELF/TLV parser (no panics, no unbounded allocation; allocation caps enforced at 256 MiB per file).
- Benchmarks: `sign_mcuboot` MB/s for each `BootSignatureAlg`, `ElfAnalyzer.analyze` on a 50 MB debug ELF (< 1 s with mmap), `solve_pll_dividers` (< 1 ms).

```vetra
$test: "mcuboot_tamper_detected" {
    $var: McubootSignConfig cfg <- McubootSignConfig(
        version_semver: "1.0.0+1", slot_align_bytes: 4096u64, header_size_bytes: 512u32,
        sig_alg: BootSignatureAlg::Ed25519, private_key_pem_path: "test/keys/ed25519.pem",
        encrypt_pubkey_pem_path: None, security_counter: 1u32, dependencies: None, pad_to_slot: true, erased_value: 0xFFu8
    );
    $await FirmwareImageTool::sign_mcuboot("test/fw.bin", cfg, "test/fw.signed.bin")?;
    assert_true($await FirmwareImageTool::verify_signed_image("test/fw.signed.bin", "test/keys/ed25519.pub.pem")?);
    flip_byte("test/fw.signed.bin", 700u64);
    assert_false($await FirmwareImageTool::verify_signed_image("test/fw.signed.bin", "test/keys/ed25519.pub.pem")?);
}

$bench: "solve_pll_stm32f4_168mhz" {
    black_box(DeviceTreeAndClockValidator::solve_pll_dividers(8.0e6, 168.0e6, 500.0));
}
```

---

# 13. WORKED EXAMPLES

## 13.1 Build budget + MCUboot sign + WCET gate

```vetra
at $env:$path::$default <- "std.devtools.firmware" get {
    "ElfAnalyzer", "ElfReport", "FirmwareImageTool", "FirmwareImageFormat",
    "McubootSignConfig", "BootSignatureAlg", "WcetAnalyzer", "DevtoolsFirmwareError"
}

$async $fn:"ci_firmware_release_gate"(string elf_path, string key_pem) -> Result[string, DevtoolsFirmwareError] {
    $var: ElfReport rep <- $await ElfAnalyzer::analyze(elf_path)?;
    $var: WcetReport wcet <- $await WcetAnalyzer::analyze_isr_wcet(elf_path, "SysTick_Handler", 168.0, 20.0)?;
    $if (wcet.exceeds_deadline) {
        $ret Err(DevtoolsFirmwareError::ERR_DEVTOOLS_FIRMWARE_WCET_DEADLINE_EXCEEDED(WcetViolation { isr_or_fn: "SysTick_Handler", worst_case_us: wcet.worst_case_us_at_clk }));
    }
    $await FirmwareImageTool::convert_from_elf(elf_path, FirmwareImageFormat::RawBin, None, "build/app.bin")?;
    $var: McubootSignConfig cfg <- McubootSignConfig(
        version_semver: "1.0.0+1", slot_align_bytes: 4096u64,
        header_size_bytes: 512u32, sig_alg: BootSignatureAlg::Ed25519,
        private_key_pem_path: key_pem, encrypt_pubkey_pem_path: None, security_counter: 1u32,
        dependencies: None, pad_to_slot: true, erased_value: 0xFFu8
    );
    $ret $await FirmwareImageTool::sign_mcuboot("build/app.bin", cfg, "build/app.signed.bin");
}
```

## 13.2 Flash, attach RTT and decode `defmt` live

```vetra
$async $fn:"flash_and_log"(string elf_path) -> Result[void, DevtoolsFirmwareError] {
    $var: SwdProbe probe <- $await SwdProbe::open_first("STM32F407VGTx")?;
    $await probe.flash_elf(elf_path, true)?;
    $await probe.reset(ResetKind::SysResetReq)?;
    $var: DefmtTable table <- $await DefmtDecoder::load_table(elf_path)?;
    $var: RttInfo rtt <- $await probe.rtt_attach(None)?;
    $loop {
        $var: $list<u8> bytes <- $await probe.rtt_read_channel(0u32)?;
        $var: $list<DefmtFrame> frames <- DefmtDecoder::decode(&table, &$buf[u8]::from_list(bytes))?;
        for f in frames { $std::io::println("[{f.level}] {f.formatted_line}"); }
        $var: Result[$void, TimeError] _slept <- $await $std::time::sleep(Duration::from_millis(5u64));   # TimeError is deliberately not propagated: a cancelled sleep just ends the poll pause
    }
}
```

## 13.3 Clock tree with flash wait states

```vetra
$fn:"plan_168mhz_clocks"(&TargetProfile profile) -> Result[ClockTreeSolution, DevtoolsFirmwareError] {
    $var: $list<ClockNode> nodes <- [
        ClockNode { name: "HSE", parent: None, min_hz: 4.0e6, max_hz: 26.0e6, divider_range: None, multiplier_range: None },
        ClockNode { name: "SYSCLK", parent: Some("HSE"), min_hz: 1.0e6, max_hz: 168.0e6, divider_range: None, multiplier_range: None },
        ClockNode { name: "APB1", parent: Some("SYSCLK"), min_hz: 0.0, max_hz: 42.0e6, divider_range: Some((1u32, 16u32)), multiplier_range: None }
    ];
    $var: $map<string, float64> targets <- { "SYSCLK": 168.0e6, "APB1": 42.0e6 };
    $ret DeviceTreeAndClockValidator::solve_clock_tree(&nodes, &targets, profile);
}
```

---

# 14. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { DevtoolsFirmwareError };
    $fn: { devtools_firmware_error_message, devtools_firmware_error_is_retryable }
}
```
