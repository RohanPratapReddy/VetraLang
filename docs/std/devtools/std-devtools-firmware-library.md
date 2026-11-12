# STANDARD FIRMWARE DEVELOPMENT TOOLS LIBRARY ($std::devtools::firmware)

- **NOTE**: This specification defines **`$std::devtools::firmware`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.firmware" get .`).
- **NOTE**: Complements bare-metal runtime primitives in [`$std::firmware`](../systems/std-firmware-library.md), [`$std::driver`](../systems/std-driver-library.md), [`$std::bus`](../systems/std-bus-library.md), and [`$std::interrupts`](../systems/std-interrupts-library.md) (`ArmNvic`, `RiscvClint`/`RiscvPlic`, `CustomInterruptBuilder`, `InterruptSimulator` for QEMU/Renode HIL & WCET stack analysis) with complete compile-time, build-time, image-packaging, on-chip debug, static safety analysis, and Hardware-in-the-Loop (HIL) development tooling: cross-target ISA profiles, `LinkerScriptBuilder` & ELF `.map` bloat/watermark analysis, CMSIS-SVD -> zero-cost MMIO `$struct` codegen, DeviceTree (`.dts`/`.dtb`) + pin-mux/PLL clock-tree validation, `.bin`/`.hex`/`.srec`/`.uf2` converters, MCUboot (`SHA-256` + `Ed25519`/`ECDSA-P256`/`ML-DSA` via [`$std::crypto::pq`](../crypto/std-crypto-pq-protocols-library.md)) image signing & A/B OTA rollback state machine, SWD/JTAG/OpenOCD flasher + `RTT`/ITM/SWO/`defmt`/Semihosting telemetry, Static Call-Graph **Worst-Case Stack Depth** & **WCET** analyzer, and QEMU/Renode HIL runner.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. TARGET PROFILES, LINKER SCRIPTS & ELF MEMORY BLOAT (`firmware::linker`, `firmware::elf`)

```vetra
$enum: TargetArch { ArmThumbV6M, ArmThumbV7EM_HF, ArmThumbV8M_Main, RiscV32Imac, RiscV32Gc, XtensaEsp32, AArch64Bare }

$struct: MemoryRegionDef {
    string name;             # e.g., "FLASH", "SRAM", "DTCM", "ITCM", "DMA_NOCACHE"
    u64 origin_addr;
    u64 length_bytes;
    string attributes;       # "rx", "rwx", "rw"
}

$class: "LinkerScriptBuilder" {
    $fn:"new"(TargetArch arch) -> LinkerScriptBuilder;
    $fn:"add_region"(&mut $self, MemoryRegionDef region) -> void;
    $fn:"set_stack_and_heap"(&mut $self, u32 main_stack_bytes, u32 heap_bytes, bool enable_stack_canary_paint) -> void;
    $fn:"emit_gnu_ld"($self_ref) -> string;
}

$struct: ElfSymbolBloat { string symbol_name; string section_name; u64 size_bytes; string object_file; }

$struct: ElfReport {
    u64 text_bytes;
    u64 rodata_bytes;
    u64 data_bytes;
    u64 bss_bytes;
    u64 flash_capacity_bytes;
    u64 ram_capacity_bytes;
    $list<ElfSymbolBloat> top_flash_symbols;
    $list<ElfSymbolBloat> top_ram_symbols;

    $fn:"format_memory_bars"($self_ref) -> string;
    $fn:"assert_fits_budget"($self_ref) -> Result<void, Diagnostic>;
}

$class: "ElfAnalyzer" {
    $fn:"analyze"(string elf_path) -> Result<ElfReport, string>;
    $fn:"analyze_with_map"(string elf_path, string map_path) -> Result<ElfReport, string>;
}
```

---

# 2. CMSIS-SVD REGISTER CODEGEN, DEVICETREE & CLOCK-TREE SOLVER (`firmware::codegen`, `firmware::dts`)

```vetra
$struct: SvdPeripheralSpec {
    string name;
    u64 base_address;
    u32 register_count;
    $list<u32> irq_numbers;
}

$class: "SvdCodegen" {
    # Parses ARM/RISC-V CMSIS-SVD XML and emits zero-cost typed volatile MMIO $struct banks + bitfields
    $fn:"parse_svd"(string svd_xml_path) -> Result<$list<SvdPeripheralSpec>, Diagnostic>;
    $fn:"generate_mmio_module"(string svd_xml_path, string out_vtra_path) -> Result<void, string>;
}

$struct: PllConfigSolution {
    u32 pll_m;
    u32 pll_n;
    u32 pll_p;
    u32 pll_q;
    float64 achieved_sysclk_hz;
    float64 error_ppm;
}

$class: "DeviceTreeAndClockValidator" {
    $fn:"compile_dts_to_dtb"(string dts_path, string out_dtb_path) -> Result<void, $list<Diagnostic>>;
    $fn:"check_pinmux_conflicts"(string dts_path) -> $list<Diagnostic>; # Detects dual peripheral claim on same GPIO pin
    $fn:"solve_pll_dividers"(float64 hse_hz, float64 target_sysclk_hz, float64 usb_48mhz_tol) -> Result<PllConfigSolution, string>;
}
```

---

# 3. IMAGE CONVERSION, CRYPTOGRAPHIC SIGNING & A/B OTA (`firmware::image`)

## 1. Binary Formats, MCUboot Ed25519/ECDSA Signing & Delta Updates

```vetra
$enum: FirmwareImageFormat { RawBin, IntelHex, MotorolaSrec, MicrosoftUf2 }
$enum: BootSignatureAlg    { Ed25519, EcdsaP256Sha256, Rsa3072Pss }

$struct: McubootSignConfig {
    string version_semver; # "1.4.2+9"
    u64 slot_align_bytes;  # e.g., 4096
    u32 header_size_bytes; # e.g., 512
    BootSignatureAlg sig_alg;
    string private_key_pem_path;
}

$class: "FirmwareImageTool" {
    $fn:"convert_from_elf"(string elf_path, FirmwareImageFormat fmt, Option<u32> uf2_family_id, string out_path) -> Result<void, string>;
    $fn:"sign_mcuboot"(string raw_bin_path, McubootSignConfig cfg, string out_signed_bin) -> Result<string, string>; # Returns SHA-256 hex
    $fn:"verify_signed_image"(string signed_bin_path, string public_key_pem) -> Result<bool, string>;
    $fn:"build_delta_patch"(string old_bin_path, string new_bin_path, string out_patch_path) -> Result<u64, string>;
}
```

## 2. A/B OTA Slot & Bootloader State Machine (`$stmac`)

```vetra
$struct: $state_ota_slot_a_confirmed  { u32 active_slot; string fw_version; }
$struct: $state_ota_downloading       { u32 target_slot; float64 pct_complete; u64 bytes_written; }
$struct: $state_ota_staging_verified  { u32 pending_slot; string sha256_digest; }
$struct: $state_ota_trial_boot        { u32 trial_slot; u32 watchdog_boots_left; }
$struct: $state_ota_rolled_back       { u32 restored_slot; string failure_reason; }

$stmac: ($name <- "firmware_ota_ab_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_ota_slot_a_confirmed, $struct:$state_ota_downloading,
        $struct:$state_ota_staging_verified, $struct:$state_ota_trial_boot,
        $struct:$state_ota_rolled_back
    ];
    $init: $struct:$state_ota_slot_a_confirmed;
    $transition: (from: $state_ota_slot_a_confirmed, to: $state_ota_downloading,      on: start_ota);
    $transition: (from: $state_ota_downloading,      to: $state_ota_staging_verified, on: sig_verified, if: $state_ota_downloading.pct_complete >= 100.0);
    $transition: (from: $state_ota_staging_verified, to: $state_ota_trial_boot,       on: reboot_pending);
    $transition: (from: $state_ota_trial_boot,       to: $state_ota_slot_a_confirmed, on: health_confirm);
    $transition: (from: $state_ota_trial_boot,       to: $state_ota_rolled_back,      on: wdt_timeout);
}
```

---

# 4. ON-CHIP PROBE (`SWD`/`JTAG`), `RTT`/`defmt`, STATIC `WCET`/STACK & `HIL` (`firmware::probe`, `firmware::safety`)

## 1. Debug Probe, Flash Programmer, `RTT` / `ITM` / `defmt` & Semihosting

```vetra
$enum: ProbeDriverKind { CmsisDap, StLinkV3, JLink, OpenOcdGdb }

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

    $fn:"open_first"(string chip_name) -> Result<SwdProbe, string>;
    $fn:"flash_elf"(&mut $self, string elf_path, bool verify) -> Result<void, string>;
    $fn:"reset_and_halt"(&mut $self) -> Result<void, string>;
    $fn:"read_mem_u32"(&mut $self, u64 addr, u32 word_count) -> Result<$list<u32>, string>;
    $fn:"write_mem_u32"(&mut $self, u64 addr, $list<u32> words) -> Result<void, string>;
    $fn:"rtt_read_channel"(&mut $self, u32 channel_idx) -> $list<u8>;
    $fn:"rtt_write_channel"(&mut $self, u32 channel_idx, $list<u8> bytes) -> Result<u32, string>;
    $fn:"decode_defmt_stream"(&mut $self, string elf_path) -> $list<DefmtFrame>;
    $fn:"start_gdb_server"(&mut $self, u16 port) -> Result<void, string>;
}
```

## 2. Static Worst-Case Stack Depth, `WCET` & QEMU/Renode Hardware-in-the-Loop Harness

```vetra
$struct: StackDepthReport {
    string root_entry_fn;   # e.g., "Reset_Handler" or "SysTick_Handler"
    u32 max_stack_bytes;
    u32 configured_stack_budget;
    bool has_unbounded_recursion;
    $list<string> critical_call_chain;
}

$struct: WcetReport {
    string isr_or_fn;
    u64 worst_case_cycles;
    float64 worst_case_us_at_clk;
    bool exceeds_deadline;
}

$class: "WcetAnalyzer" {
    $fn:"analyze_worst_case_stack"(string elf_path, u32 stack_budget_bytes) -> Result<$list<StackDepthReport>, $list<Diagnostic>>;
    $fn:"analyze_isr_wcet"(string elf_path, string isr_symbol, float64 cpu_mhz, float64 deadline_us) -> Result<WcetReport, string>;
}

$class: "HilHarness" {
    # Boots firmware in QEMU/Renode with virtual UART, SPI, I2C, CAN, GPIO fault injection
    $fn:"boot_renode"(string repl_platform_script, string elf_path) -> Result<HilHarness, string>;
    $fn:"set_virtual_gpio"(&mut $self, string pin_name, bool high) -> void;
    $fn:"inject_uart_rx"(&mut $self, u8 port, $list<u8> bytes) -> void;
    $fn:"wait_rtt_pattern"(&mut $self, string pattern, u64 timeout_ms) -> Result<string, string>;
}

$test: "firmware_stack_budget_and_pll_smoke" {
    $var: PllConfigSolution pll <- DeviceTreeAndClockValidator::solve_pll_dividers(8.0e6, 480.0e6, 500.0)?;
    assert_true(pll.error_ppm < 100.0);

    $var: LinkerScriptBuilder ld <- LinkerScriptBuilder::new(TargetArch::ArmThumbV7EM_HF);
    ld.add_region(MemoryRegionDef { name: "FLASH", origin_addr: 0x08000000u64, length_bytes: 2048u64 * 1024u64, attributes: "rx" });
    ld.add_region(MemoryRegionDef { name: "DTCM",  origin_addr: 0x20000000u64, length_bytes: 128u64 * 1024u64,  attributes: "rwx" });
    assert_true(ld.emit_gnu_ld().contains("ORIGIN = 0x08000000"));
}
```

---

# 5. OTA SIGNATURE REJECTION FAULT STATE & UNIFIED `$export` MANIFEST

```vetra
$struct: $state_ota_crypto_sig_fault {
    u32 rejected_slot;
    string invalid_signature_reason;
}

$export: {
    TargetArch, MemoryRegionDef, LinkerScriptBuilder, ElfSymbolBloat,
    ElfReport, ElfAnalyzer, SvdPeripheralSpec, SvdCodegen,
    PllConfigSolution, DeviceTreeAndClockValidator, FirmwareImageFormat,
    BootSignatureAlg, McubootSignConfig, FirmwareImageTool, ProbeDriverKind,
    DefmtFrame, SwdProbe, StackDepthReport, WcetReport, WcetAnalyzer,
    HilHarness, firmware_ota_ab_fsm,
    $state_ota_slot_a_confirmed, $state_ota_downloading,
    $state_ota_staging_verified, $state_ota_trial_boot,
    $state_ota_rolled_back, $state_ota_crypto_sig_fault
};
```
