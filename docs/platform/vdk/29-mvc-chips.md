# `mvc` chips: descriptions, start up code, linker scripts and the state of each

> **Changed.** `mvc` writes the VBF container only. The options and verbs for assembly, objects, linking and running (`-S`, `-c`, `--link`, `run`, `--as`, `--ld`, `--clang`, `--pic`, `--format`, `--entry`, `-T`, `--gc-sections`, `--code-model`, `--startup-out`, `--script-out`, object arguments) are refused with `error[moved_to_pbc]`; `pbc` (pbc) makes assembly, objects, images and programs from the container. See `docs/cli/compl-pbc-split.md`. What this page says about those commands describes the behaviour before the change.

Owner order of 2026-12-05: "build for all popular chips in the market", then, the same day, write all of it first and test afterwards. Companion of
[28-mvc-target-matrix.md](28-mvc-target-matrix.md).

**Nothing on this page has run on any chip or emulator.** The labels, used strictly:

| Label | Meaning |
| :--- | :--- |
| image links | an image was linked with LLD before the order to stop testing (2026-12-05); parts of it may have been read as disassembly, as the notes say |
| written, untested | source exists; not built, not assembled, not linked, not run |
| run | executed on the chip. No entry carries this label |

Compiler changes written after that order (Xtensa chips, the null pointer test, the exercised record, the budgets) compile with the compiler (syntax
check of 2026-12-05: a probe program was compiled to assembly for the chips; no image was linked or run). They also
touch the compiler that builds for the chips marked "image links": that state is the one before them, and the null pointer test makes development
images larger.

## 1. Use

```
mvc build --chip=NAME program.vtra -o image --ld=/path/to/ld.lld
```

| Option | Meaning |
| :--- | :--- |
| `--chip=NAME`, `--chip=FILE.chip` | the shipped description `library/chips/NAME.chip`, or a file of your own; sets the target and the firmware profile |
| `--chip-folder=DIR` | a folder of your descriptions, searched first |
| `--chip-set=KEY=VALUE` | replaces one setting for this build (for instance the size of the flash of a board) |
| `--startup-out=FILE`, `--script-out=FILE` | also writes the start up code and the linker script, to read or to use with other objects |
| `-c`, `-S` | objects and assembly for the chip; no linker needed |
| `-T SCRIPT` | your own linker script in place of the generated one |

An image gets the start up code and the script of the chip; its entry is `runtime_reset`, which calls `main`. The profile is firmware unless
`--profile=kernel` is written. Refused by name: `unknown_chip`, `chip_key` (unknown setting), `chip_value` (a setting that is missing, marked
`unestablished` or unusable), `chip_conflict` (another target, the user profile), `chip_entry` (`--entry`, or no `main`), `chip_format`.
Nothing is guessed.

## 2. Description format

Lines `key: value`; `#` starts a comment. `base: NAME`, first, takes another description's settings; later lines replace them.

| Keys | Contents |
| :--- | :--- |
| `target`, `cpu`, `riscv.isa`, `xtensa.abi`, `avr.calls` | back end and core options (`xtensa.abi`: `windowed`, `call0`; `avr.calls`: `long`, `short`) |
| `code.origin`, `code.size`, `data.origin`, `data.size` | memory regions; sizes take `K` and `M` |
| `data.load` | `copy` (initial values in flash) or `loaded` (a loader places the whole image in memory) |
| `rodata`, `rodata.map` | AVR: constants `copied` to data memory, or `mapped` into the data space at an address |
| `stack.least`, `stack.margin` | stack the script reserves at least; room below the stack limit |
| `startup` | `avr`, `cortex-m`, `riscv`, `xtensa`, `none` |
| `vectors`, `vector.words`, `vtor` | number of interrupt vectors; whether Cortex-M has a vector table offset register |
| `reset`, `trap`, `trap.align` | RISC-V: `plain` or `aliased` reset; `direct`, `table` or `wch` trap entry |
| `vector.align`, `vector.window`, `vector.exceptions` | Xtensa: alignment, six window handler offsets or `none`, other vectors as `NAME=OFFSET` |
| `boot`, `boot.words` | `rp2040` (boot block with its CRC), `rp2350` (image definition block), `imxrt` (flash configuration block, then image vector table), `none` |
| `startup` (further kinds) | `msp430`, `pic32mx`, `arm`, `multiboot`, `sparc-v8`, `powerpc`, `loongarch64` (Section 4.1) |
| `vector.origin`, `vector.size`, `vector.first` | a vector table in a memory of its own; MSP430: the places below `vector.first` are written erased |
| `watchdog.hold` | MSP430: `ADDRESS VALUE`, a 16 bit write before memory is set up, or `none` |
| `bootflash.origin`, `bootflash.size`, `config.origin`, `config.size` | PIC32MX: the boot memory of the reset code; the configuration words of the section `.devcfg` |
| `stack.exception`, `arm.vectors`, `arm.boot_size` | ARM state: bytes of each exception mode stack; `origin`, `copy` (to address 0) or `vbar`; `yes` puts the image size into the sixth vector |
| `windows`, `sparc.index` | SPARC: register windows; whether `%asr17` gives the processor number |
| `iram.size`, `sp.margin` | 8051, `startup: 8051` (Section 4.3) |
| `image.esp` | the chip number of the image header of `--format=esp`, or `short` (ESP8266) |
| `image.esp.mode`, `image.esp.speed`, `image.esp.size`, `image.esp.digest` | flash settings of that header and the appended digest (below the tables of Section 4.1); `--chip-set` changes them for a board |
| `flash.code.origin`, `flash.code.size`, `flash.data.origin`, `flash.data.size` | the Espressif descriptions that run from flash: the windows code and constants in flash are reached through (Section 4.2); `esp8266-flash` names the code window alone |
| `esp.cache` | `esp32s2`: the start up code configures the caches that the boot loader of that chip leaves to the application |

## 3. Handlers and development reports

A handler is a function of the program with the handler's name; names without one stand for the common handler, which in a development build
reports kind 8 through `runtime_trap_report` (Section 6 of page 28) and then stays in a loop; a production build stays in a loop.

| Family | Names | Form of a handler |
| :--- | :--- | :--- |
| AVR | `runtime_vector_N` | `@naked`, ending in `reti` (vector names are the device's; `mvc` uses numbers). Report address: none |
| Cortex-M | `runtime_nmi`, `runtime_hard_fault`, `runtime_mem_manage`, `runtime_bus_fault`, `runtime_usage_fault`, `runtime_secure_fault`, `runtime_svc_call`, `runtime_debug_monitor`, `runtime_pend_sv`, `runtime_sys_tick`, `runtime_irq_N` | ordinary functions; faults default to `runtime_fault_entry` in development |
| RISC-V | `trap: direct`: `runtime_trap_handler`; `table`: `runtime_exception`, `runtime_irq_N`; `wch`: `runtime_nmi`, `runtime_hard_fault`, `runtime_sys_tick`, `runtime_software`, `runtime_irq_N` | `@interrupt` functions |
| Xtensa | `mvc_level2` and the other names of `vector.exceptions` | `@naked`, ending in the return instruction of the level |

## 4. Chips

| Chip (`--chip=`) | Core as built | Image | State |
| :--- | :--- | :--- | :--- |
| `atmega328p` | AVRe+ | flash | image links; reset, vectors and data copy read |
| `atmega2560` | AVRe+, 22 bit program counter | flash | image links (before Section 11's placement of functions whose address is taken, which is not linked) |
| `atmega32u4` | AVRe+ | flash | image links |
| `attiny85` | AVR 2.5 (no `CALL`, `JMP`, `MUL`) | flash | image links for a small program only: the larger test program exceeded the 8 KiB by 2024 bytes in development; reset and vectors read |
| `attiny1614` | AVRxt | flash | image links; sections read |
| `atmega168`, `atmega328pb` | AVRe+ | flash | written; a probe compiled to an object, never linked |
| `atmega16u2` | AVR 3.5 (`CALL`, `JMP`, no `MUL`) | flash | the same |
| `atmega8` | AVR 4 (no `CALL`, `JMP`) | flash | the same |
| `attiny84`, `attiny2313a` | AVR 2.5 | flash | the same; the smaller one holds little |
| `atmega1284p`, `atmega128a`, `atmega1280` | AVR 5.1 (128 KiB) | flash | `atmega1284p` probe compiled to object; `atmega128a` and `atmega1280` probes linked with `--ld=mvc` (untested, nothing run) |
| `attiny3216`, `atmega4809` | AVRxt | flash | the same |
| `atmega164a`, `atmega324a`, `atmega644a` | AVRe+ | flash | untested: device parts and the chip probe compiled to objects; nothing linked or run |
| `atmega32a` | enhanced core with `MUL`, internal memory from 0x60 | flash | the same |
| `atmega8u2`, `atmega32u2` | AVR 3.5 (`CALL`, `JMP`, no `MUL`) | flash | the same |
| `attiny4313` | AVR 2.5 | flash | the same |
| `attiny13a` | AVR 2.5, 8 bit stack pointer; 1 KiB and 64 bytes of data | flash | the same; only very small programs fit |
| `attiny212`, `attiny214`, `attiny412`, `attiny414`, `attiny416` | AVRxt, `RJMP` in the vectors (8 KiB or less) | flash | the same; 128 or 256 bytes of data |
| `avr128da48`, `avr128db48`, `avr64da48`, `avr64dd32`, `avr32db32` | AVRxt (AVR-Dx) | flash | objects assembled; `avr64da48` probe linked with `--ld=mvc` (untested, nothing run) |
| `attiny26` | original AVR, 8 bit stack pointer | flash | a probe assembled; nothing linked |
| `attiny4`, `attiny5`, `attiny9`, `attiny10`, `attiny20`, `attiny40`, `attiny102`, `attiny104` | AVRrc (Section 11) | flash | a probe and the start up text assembled for `attiny40`; nothing linked |
| `atxmega32a4u`, `atxmega128a1u` | AVRxm | flash | probes assembled; nothing linked |
| `esp8266` | LX106, CALL0 | RAM | written, untested |
| `esp32` | LX6, windowed, first core | RAM | written, untested |
| `esp32s2` | LX7, windowed | RAM | written, untested; the split of internal memory is `mvc`'s choice for a 16 KiB cache |
| `esp32s3` | LX7, windowed, first core | RAM | written, untested |
| `esp32-flash`, `esp32s2-flash`, `esp32s3-flash`, `esp32c3-flash`, `esp32c6-flash`, `esp8266-flash` | as the RAM description of the same name | flash and internal memory (Section 4.2) | objects and start up text assembled; nothing linked |
| `esp32c3` | RV32IMC | RAM | image links (development and production) |
| `esp32c6` | RV32IMAC, high performance core | RAM | image links |
| `ch32v003` | RV32EC | flash | image links; one `ilp32e` call compared with `clang`; software multiply and divide and the masked atomics never run |
| `gd32vf103cb` | RV32IMAC | flash | image links; parts read. Interrupts need the program to set up the controller |
| `fe310` | RV32IMAC | flash | image links; `code.size` depends on the board |
| `rp2350-riscv` | Hazard3 as RV32IMAC, one core | flash | image links; parts read; `code.size` depends on the board |
| `rp2350-riscv-sram` | Hazard3 as RV32IMAC, one core | SRAM (256 KiB code / 264 KiB data) | probe linked with `--ld=mvc` (untested, nothing run) |
| `stm32f030r8` | Cortex-M0 | flash | image links |
| `stm32l053r8` | Cortex-M0+ | flash | probe linked with `--ld=mvc` (untested, nothing run) |
| `stm32f103c8` | Cortex-M3 | flash | image links |
| `stm32f407vg` | Cortex-M4 (integer code) | flash | image links |
| `stm32f411ce`, `stm32g431cb` | Cortex-M4 (integer code) | flash | probe linked with `--ld=mvc` (untested, nothing run) |
| `stm32g071rb` | Cortex-M0+ | flash | image links |
| `stm32l476rg` | Cortex-M4 (integer code) | flash | image links |
| `stm32f746ng` | Cortex-M7 (integer code) | flash | probe linked with `--ld=mvc` (untested, nothing run) |
| `stm32h743zi` | Cortex-M7 (integer code) | flash | image links |
| `stm32u575zi` | Cortex-M33 (integer code, 768 KiB contiguous SRAM1–3) | flash | probe linked with `--ld=mvc` (untested, nothing run) |
| `rp2040` | Cortex-M0+, one core | flash | image links; boot block CRC recomputed separately and equal; `code.size` depends on the board |
| `rp2350` | Cortex-M33, one core | flash | image links; `code.size` depends on the board |
| `rp2350-sram` | Cortex-M33, one core | SRAM (256 KiB code / 264 KiB data) | probe linked with `--ld=mvc` (untested, nothing run) |
| `nrf52810` | Cortex-M4 (no FPU) | flash | probe linked with `--ld=mvc` (untested, nothing run) |
| `nrf52832`, `nrf52833` | Cortex-M4 (integer code) | flash | probe linked with `--ld=mvc` (untested, nothing run) |
| `nrf52840` | Cortex-M4 (integer code) | flash | image links |
| `nrf5340-application` | Cortex-M33, Secure | flash | image links |
| `nrf5340-network` | Cortex-M33 | flash | image links |
| `samd21g18a` | Cortex-M0+ | flash | image links |
| `samd51j19a` | Cortex-M4 (integer code) | flash | image links |
| `imxrt1062` | Cortex-M7 | RAM | image links; no flash configuration block |

### 4.1 Further families (written 2026-12-05; each unit assembled with the start up code, `/bin/true` in place of the linker; nothing linked or run)

| Chip (`--chip=`) | Core as built | Image | Notes |
| :--- | :--- | :--- | :--- |
| `msp430g2553`, `msp430g2452`, `msp430f149` | MSP430 | flash | watchdog held at the start (`msp430f149` probe linked with `--ld=mvc`, untested) |
| `msp430f5529`, `msp430f2618` | MSP430X below 64 KiB | flash | the flash above `0xffff` is not used (`msp430f2618` probe linked with `--ld=mvc`, untested) |
| `msp430fr5969`, `msp430fr2433`, `msp430fr2355`, `msp430fr6989` | MSP430X below 64 KiB | FRAM | the signature words from `0xff80` stay erased (`msp430fr2355`, `msp430fr6989` probes linked with `--ld=mvc`, untested) |
| `pic32mx795f512l`, `pic32mx250f128b` | MIPS32 release 2 | flash | reset code in the boot flash; the program supplies the configuration words (`.devcfg`) |
| `pic32mz2048efh144`, `pic32mz2048efm144` | MIPS32 release 2 (microAptiv/M5150) | flash (2 MiB @ `0x9d000000`, 512 KiB SRAM @ `0x80000000`) | reuses `pic32mx` start up (caches, prefetch and TLB stay at reset state); `.devcfg` at `0xbfc0ffc0`; probes linked with `--ld=mvc` (untested) |
| `rm48l952`, `cortex-r5` | Cortex-R4F / Cortex-R5 (`armv7r-arm`) | flash (RM48L952: 3 MiB @ `0x00000000`, 256 KiB SRAM @ `0x08000000`; `cortex-r5`: sizes via `--chip-set`) | `startup: arm`, low vectors (`arm.vectors: origin`); clocks, MPU, ECC and VIM left to the program; probes linked with `--ld=mvc` (untested) |
| `bcm2835` | ARM1176 (`armv6k`) | RAM, `kernel.img` | with `--format=binary`; vectors copied to 0 |
| `sam9x60` | ARM926 (`armv5te`) | internal SRAM, boot ROM | image size in the sixth vector; below 32 KiB |
| `sama5d27` | Cortex-A5 (`armv7a-arm`) | internal SRAM | for a debugger or loader; the boot ROM's rules were not read (the maker's site refused the data sheet) |
| `pc-multiboot` | 80486 and later | ELF for a Multiboot loader | `runtime_boot_magic()`, `runtime_boot_info()`; memory places are `mvc`'s choice |
| `gr712rc` | LEON3FT, SPARC V8 | external memory | the memories of the board with `--chip-set`; trap table and window handlers written; the second processor waits |
| `mpc860` | PowerPC (MPC8xx) | the board's | every memory with `--chip-set`; classic exception offsets |
| `loongarch64-reset` | LA64 | from reset at `0x1c000000` | every size with `--chip-set` |

| Start up | Handlers of the program |
| :--- | :--- |
| MSP430 | `@interrupt` functions `runtime_irq_N`, N the priority number of the data sheet |
| PIC32MX | `@interrupt` functions `runtime_exception`, `runtime_irq_N` (vector spacing 32 bytes; without the multiple vector mode every interrupt is vector 0) |
| ARM state | `@naked` functions `runtime_undefined`, `runtime_svc_call`, `runtime_prefetch_abort`, `runtime_data_abort`, `runtime_irq`, `runtime_fiq`; IRQ and FIQ masked at the start |
| Multiboot | `@interrupt` functions `runtime_vector_N`; interrupts stay off |
| SPARC | `@naked` functions `runtime_trap_N` (PSR in `%l0`, trapped instructions in `%l1`, `%l2`), `runtime_further_processor` |
| PowerPC | `@interrupt` functions `runtime_NAME` of `vector.exceptions` |
| LoongArch64 | `runtime_exception` (`@interrupt`), `runtime_tlb_refill`, `runtime_machine_error` (`@naked`) |

Left to the program there: clocks, caches, memory management, interrupt controllers, memory controllers, and every watchdog but MSP430's.

Not written for any chip: caches (but the set up of `esp32s2-flash`, Section 4.2), floating point and DSP instructions. Clocks, watchdogs, peripheral registers and second cores are in the
libraries of Section 13 only; start up code touches none of them but the MSP430 watchdog.

`imxrt1062-flash` (`boot: imxrt`, written 2026-12-05, nothing linked): the image boots from serial NOR flash and runs there. The program's
description supplies the board's flash configuration block (`boot.words`) and flash size (`code.size`); mvc writes the image vector table and boot
data at 4 KiB, as the maker's boot header sources lay them out, without device configuration data or signature.

`--format=esp` (written 2026-12-05, syntax compiled only, no image has been made) turns the linked ELF of `esp32`, `esp32s2`, `esp32s3`, `esp32c3` or
`esp32c6` into the image of the ROM boot loader as the maker's `esp_app_format.h` describes it: 24 byte header (chip number from the key
`image.esp`), one segment for each group of neighbouring sections, checksum, and unless `image.esp.digest: no` the SHA-256 digest of those bytes,
announced in the header (`output/digest.vtra`; its constants were compared with computed values by static assertions, the function was never run).
It needs a linker like any image. A conversion that is refused removes the linked ELF, the object and the linker script made for the build. For
`esp8266` (`image.esp: short`) the header is the 8 byte one of `esp_image_format.h` of the maker's ESP8266_RTOS_SDK, without a digest. Whether a
ROM accepts these images is unconfirmed.

| Key | `esp32` family | `esp8266` |
| :--- | :--- | :--- |
| `image.esp.mode` | `qio`, `qout`, `dio` (default), `dout` | the same |
| `image.esp.speed` | `div1`, `div2` (default), `div3`, `div4` of the source clock | `80m`, `40m` (default), `26m`, `20m` |
| `image.esp.size` | `1M`, `2M`, `4M` (default), `8M`, `16M`, `32M`, `64M`, `128M` | `256K`, `512K`, `1M`, `2M`, `4M` (default), `2M-c1`, `4M-c1`, `8M`, `16M` |
| `image.esp.digest` | `yes` (default), `no` | `yes` is refused |

### 4.2 Espressif chips running from flash (written 2026-12-05; objects and start up text assembled, no image linked, nothing run)

The `-flash` descriptions of `esp32`, `esp32s2`, `esp32s3`, `esp32c3` and `esp32c6` describe a program that is started by the
**maker's second stage boot loader** (`esp-idf`, release/v5.4): the owner of the board puts that loader and a partition table into flash, and writes the image of `--format=esp` to an application partition. The
loader sets up the flash, the cache and its map, loads the internal memories and jumps to `runtime_reset`. `mvc` writes no second stage loader of
its own and no image for the ROM loader that runs from flash: the set up of the flash interface that such a loader does was not established.

| Subject | What `mvc` does |
| :--- | :--- |
| internal memory | the vector table or trap code, the reset code, the common handler, every function with `@section(".iram1")` or a section name beginning `.iram1.`, initialised and zeroed data. Any other `@section` on a function is refused (`unsupported_target`) |
| flash | every other function (code window), constants and strings (data window) |
| calls | Xtensa: every call goes through a register (`movi a9`, `callx8`; `a0` and `callx0` on `esp8266-flash`), as the two memories are farther apart than the direct calls reach |
| literals | Xtensa: each function has a section of its own and the section of its literals is listed before it, so that each block lies right before its function (`L32R` reaches 256 KiB back) |
| handlers of the vector table | must be in `.iram1` (`chip_section` otherwise): the table jumps to them |
| application description | the start up code holds the 256 bytes of `esp_app_desc_t`: magic word, empty texts, any eFuse block revision; the script puts them first among the constants |
| image | first one segment with the constants (its bytes at offset `0x20`, as `flash.data.origin` is `0x20` past a page), then internal memory, then a segment of zeros at address 0 that fills the way, then one segment with the code; checksum and digest. `--format=binary` and `.efi` are refused |
| watchdogs | the boot loader leaves the watchdog of the RTC block running: the program switches it off or feeds it (`devices/esp_watchdog`) |
| caches | as the boot loader leaves them; on the `esp32s3` their sizes are not changed. On the `esp32s2` the start up code calls the ROM functions the maker's start up uses (`esp.cache`) before `main` |
| code that runs with the cache off | the program's own duty: it must lie in `.iram1`, call nothing in flash and read no constant. Nothing checks this, and the multiply routine and the report of a development build lie in flash |
| `esp32s3`, `esp32c3` windows | code at `0x42000020`, constants at `0x3c400020`; on the `esp32s3` the two share one map of pages, so they are kept 4 MiB apart in it |
| `esp32c6` windows | one window: constants at `0x42000020`, code at `0x42400020`; its loader expects exactly these two flash segments, constants first |
| `esp32c3`, `esp32c6` | RISC-V: trap table or direct trap code and the handlers in internal memory, the application description first among the constants |

`esp8266-flash` is for the **second stage loader of the maker's ESP8266_RTOS_SDK** (version 3), which maps one megabyte of flash at `0x40200000`,
loads nothing and calls the entry with the place of the image. The image holds the code of the flash window first (`0x40210010`, an application at
offset `0x10000`), then the segments of internal memory, which the reset code copies by words. Constants stay in data memory, because flash can be
read by words alone; there is no application description, and the loader switches no watchdog for the program (`devices/esp_watchdog`).

Unconfirmed: that the maker's loaders accept the images, that a linker keeps the order of the input sections as the scripts expect (none for Xtensa
is on the development host, and no RISC-V image of these forms was linked), and everything the program does after the jump.

### 4.3 The 8051 (written 2026-12-05; images linked by mvc's linker and some bytes read, nothing run)

Back end and conventions: [34](34-mvc-assembler-and-objects.md), Section 8. `startup: 8051`.

| Chip | Memories | From |
| :--- | :--- | :--- |
| `msc1210y5` | 32 KiB program memory at 0; on chip SRAM `0x0002` to `0x03FF` of the data memory; 256 bytes internal; 13 vectors | Texas Instruments SBAU077, default hardware configuration |
| `mcs51` | 128 bytes internal, 5 vectors; `code.size`, `data.origin` (at least 1) and `data.size` by `--chip-set` | the generic part: the Atmel instruction set document and the vector places of SBAU077 |
| `mcs52` | as `mcs51`, 256 bytes internal, 6 vectors | the same |

#### 4.4 The STM8 (`chip/stm8.vtra`)

Written 2026-12-05 (**untested**; images linked and vectors/startup read as bytes against PM0044, nothing run). Program memory begins at `0x8000` (32 vectors of `int`, 4 bytes each) and ends at 64 KiB or below; RAM starts at `0x0020` or higher (the first 32 bytes belong to `mvc`'s routines). `stack.region`, when given, reserves that many bytes at the top of RAM for the hardware stack so variables end below it.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `stm8s003f3` | 8 KiB flash at `0x8000`; 1 KiB RAM (`data.origin` `0x0020`, `data.size` `0x03e0`); `stack.region` 512; 30 interrupt vectors | STMicroelectronics DS7147 Rev 10 and PM0044 Rev 3 |
| `stm8` | generic STM8 at `0x8000`, `data.origin` `0x0020`, 30 vectors; `code.size` and `data.size` (and `stack.region` if needed) by `--chip-set` | STMicroelectronics PM0044 Rev 3 |

#### 4.5 The PIC18 (`chip/pic18.vtra`)

Written 2026-12-05 (**untested**; images linked and vectors/startup read as bytes against Microchip DS40001412G, nothing run). Program memory begins at `0x0000` (reset at `0x0000`, high-priority interrupt `runtime_irq_high` at `0x0008`, low-priority interrupt `runtime_irq_low` at `0x0018`) and ends at 64 KiB or below; RAM starts at `0x0020` or higher (the first 32 bytes of Access RAM belong to `mvc`'s routines) and ends at or below `0x0F60`. Constants (`.rodata`) are copied with `.data` from flash into RAM via `TBLRD*+` at startup.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `pic18f45k22` | 32 KiB flash at `0x0000`; 1536 bytes SRAM (`data.origin` `0x0020`, `data.size` `0x05e0`); 2 interrupt vectors | Microchip DS40001412G, Section 5 |
| `pic18` | generic PIC18 at `0x0000`, `data.origin` `0x0020`, 2 vectors; `code.size` and `data.size` by `--chip-set` | Microchip DS40001412G, Section 5 |

#### 4.6 The PIC24 / dsPIC (`chip/pic24.vtra`)

Written 2026-12-05 (**untested**; images linked and reset/IVT/startup bytes read against Microchip DS70000157G, nothing run). Program memory begins at `0x0000` (2-word `GOTO runtime_reset` at PC `0x0000`, followed by the Interrupt Vector Table from PC `0x0004`: 8 hardware trap vectors including `runtime_oscillator_fail`, `runtime_address_error`, `runtime_stack_error`, `runtime_math_error`, then `vectors` peripheral interrupt vectors `runtime_irq_0`..`runtime_irq_{N-1}`, each stored as a 4-byte little-endian 24-bit PC word with phantom `0x00`). RAM starts at `0x0800` or higher (even, above the SFR region); the hardware stack `W15` grows **upward** from `__runtime_stack_base` (after `.bss`) toward `__runtime_stack_top`, with `SPLIM` (`0x0020`) set to `__runtime_stack_top - 2` and `__runtime_stack_limit = __runtime_stack_top - stack.margin`. Constants (`.rodata`) are copied with `.data` from program memory into RAM via `TBLRDL.B` at startup.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `pic24fj64ga002` | 64 KiB ELF code window (16384 24-bit instruction words, PC `0x0000`..`0x7FFE`); 8 KiB SRAM (`data.origin` `0x0800`, `data.size` `8K`); 118 peripheral interrupt vectors | Microchip DS70000157G |
| `pic24` | generic PIC24/dsPIC at `0x0000`, `data.origin` `0x0800`, 118 vectors; `code.size` and `data.size` by `--chip-set` | Microchip DS70000157G |

#### 4.7 The TI C2000 / TMS320C28x (`chip/c2000.vtra`)

Written 2026-12-06 (**untested**; images linked and vector table/startup/LCR main/.data bytes read against Texas Instruments SPRU430F, nothing run). Addresses in chip descriptions and ELF sections are **byte addresses** (C28x 16-bit word address = `byte_addr >> 1`). Program memory begins at `code.origin` (32 CPU interrupt vectors = 128 bytes = 64 words, each a 4-byte little-endian 22-bit PC word address written via `pc22()`: vector 0 = `runtime_reset`, vectors 1..31 = `runtime_irq_1`..`runtime_irq_31`, with `runtime_nmi` on vector 18 and `runtime_illegal` on vector 19 if defined). Data memory lies at or below `0x20000` ELF bytes (low 64K 16-bit words) so the 16-bit hardware stack pointer `SP` reaches the entire stack, growing **upward** from `__runtime_stack_base >> 1` toward `__runtime_stack_top >> 1`. Constants (`.rodata`) are copied with `.data` from program memory into RAM via unified 16-bit word moves at startup after switching from reset C27x mode to C28x mode (`C28OBJ`, `C28ADDR`, `C28MAP`). No watchdog, PLL, PIE controller, or flash wait-state register is touched.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `tms320f28379d` | 512 KiB Flash Bank 0 (`code.origin` `0x100000` = word `0x080000`); 24 KiB LS0..LS5 RAM (`data.origin` `0x10000` = word `0x008000`, `data.size` `24K`); 31 CPU interrupt vectors | Texas Instruments SPRU430F and TMS320F2837xD memory map |
| `c2000` | generic TMS320C28x at `0x0000`, `data.origin` `0x10000`, 31 vectors; `code.size` and `data.size` by `--chip-set` | Texas Instruments SPRU430F |

#### 4.8 The Renesas SuperH / SH-4 (`chip/sh4.vtra`)

Written 2026-12-06 (**untested**; images linked and vector stubs/startup/literal pools/`RTE`/`.data` bytes read against Renesas SH-4 Software Manual Rev. 6.00, nothing run). Program memory begins at `code.origin` (`0xA0000000` on SH-4 hardware reset, Area 0 P2 uncached boot ROM) with the SH-4 exception/interrupt vector table (`+0x000`: reset entry stub to `runtime_reset`; `+0x100`: `VBR + H'0100` general exception vector to `runtime_exception` if defined else `runtime_default_vector`; `+0x400`: `VBR + H'0400` TLB miss vector to `runtime_tlb_miss` if defined else `runtime_default_vector`; `+0x600`: `VBR + H'0600` interrupt vector to `runtime_irq` if defined else `runtime_default_vector`). Startup sets `VBR` to `__runtime_vectors` (`ldc r0,vbr`), initializes downward-growing `r15` (`sp`) to `__runtime_stack_top`, copies `.data` from `__runtime_data_load` to `__runtime_data_start..__runtime_data_end` (when `data.load = copy`), clears `.bss`, calls `main`, and halts with `SR.IMASK = 15`. No MMU, cache, bus state controller, watchdog, or clock register is touched.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `sh7750` | 2 MiB Area 0 P2 boot ROM at hardware reset vector `0xA0000000`; 16 MiB Area 3 P1 SDRAM at `0x8C000000` | Renesas SH-4 Software Manual Rev. 6.00 and SH7750 memory map |
| `sh4` | generic SH-4 at `0xA0000000`, `data.origin` `0x8C000000`; `code.size` and `data.size` by `--chip-set` | Renesas SH-4 Software Manual Rev. 6.00 |

#### 4.9 The PIC16 Mid-Range 14-Bit Core (`chip/pic16.vtra`)

Written 2026-12-06 (**untested**; images linked and reset/IRQ vectors, startup sequence, and `.data` bytes read against Microchip DS39582C, nothing run). Program memory begins at `0x0000` (reset vector `goto runtime_reset` at word `0x0000` = byte `0x0000`; interrupt vector `goto runtime_irq` at word `0x0004` = byte `0x0008`) and ends at `16K` ELF bytes (`8K` 14-bit words, 2 little-endian bytes per word) or below. Bank 0 GPR (`data.origin` `0x0020`, `data.size` up to `0x0050`) holds `.data`, `.rodata`, and `.bss`; Common RAM (`0x70..0x7F`, 16 bytes) is reserved for `mvc`. Optional `bank1.origin`/`bank1.size` (`0x00A0..0x00EF`) places main-side static function frames (`.p16frame`) in Bank 1, and optional `bank2.origin`/`bank2.size` (`0x0110..0x016F`) places interrupt-side static frames and IRQ scratch save (`.p16irqframe`) in Bank 2. Startup copies `.data`/`.rodata` from `__runtime_data_load >> 1` via PIC16F87XA program memory read (`EEADR`/`EEADRH`/`EECON1.EEPGD`/`EEDATA`/`EEDATH`), clears `.bss`, `.p16frame`, and `.p16irqframe`, and calls `main`. No watchdog, clock, or configuration word is touched.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `pic16f877a` | 8K x 14-bit words flash (`code.size` `16K` ELF bytes at `0x0000`); Bank 0 GPR `0x0020..0x006F` (`0x50` B), Common RAM `0x0070..0x007F` (`mvc`), Bank 1 GPR `0x00A0..0x00EF` (`0x50` B, `.p16frame`), Bank 2 GPR `0x0110..0x016F` (`0x60` B, `.p16irqframe`); 1 interrupt vector (`0x0004`) | Microchip DS39582C, Section 2 |
| `pic16` | generic mid-range PIC16 at `0x0000`, `data.origin` `0x0020`, 1 vector; `code.size` and `data.size` (and optional `bank1.*`/`bank2.*`) by `--chip-set` | Microchip DS39582C, Section 2 |

#### 4.10 The PIC10 Baseline 12-Bit Core (`chip/pic10.vtra`)

Written 2026-12-06 (**untested**; images linked and reset vector, startup sequence, `.runtime.data_init`, `CALL main`, and all 33 opcodes read against Microchip DS40001239F, nothing run). Program memory begins at `0x0000` (effective reset vector `goto runtime_reset` after the factory OSCCAL `MOVLW` at `0x0FF` on PIC10F200 or `0x1FF` on PIC10F202 rolls over to `0x000`) and reserves the top OSCCAL word (`code.size` = `510` = 255 words on `pic10f200`, `1022` = 511 words on `pic10f202`, 2 little-endian bytes per 12-bit word). Baseline PIC10 has no interrupt hardware (`vectors: 0`). GPR `0x1A..0x1F` (6 bytes) is reserved for `mvc` scratch; user `.bss` and static frames (`.p10frame`) occupy `0x10..0x19` (10 bytes on `pic10f200`) or `0x08..0x19` (18 bytes on `pic10f202`). Startup clears `.bss` and `.p10frame` via `FSR`/`INDF` (masking `FSR<7:5>` with `andlw 0x1f` per DS40001239F Section 4.10), falls through into `.runtime.data_init` (`movlw`/`movwf` initializers for non-zero globals), calls `main`, and halts. No watchdog, `OSCCAL`, `OPTION`, or configuration word is touched.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `pic10f200` | 255 usable x 12-bit words flash (`code.size` `510` ELF bytes at `0x0000`, preserving OSCCAL at `0x0FF`); 16 bytes GPR (`0x10..0x19` user `0x0a` B, `0x1A..0x1F` `mvc`); 0 vectors | Microchip DS40001239F, Section 4 |
| `pic10f202` | 511 usable x 12-bit words flash (`code.size` `1022` ELF bytes at `0x0000`, preserving OSCCAL at `0x1FF`); 24 bytes GPR (`0x08..0x19` user `0x12` B, `0x1A..0x1F` `mvc`); 0 vectors | Microchip DS40001239F, Section 4 |
| `pic10` | generic baseline PIC10 at `0x0000`, `data.origin` `0x08`, 0 vectors; `code.size` (up to `1022`) and `data.size` (up to `0x12`) by `--chip-set` | Microchip DS40001239F, Section 4 |

#### 4.11 The Renesas RX / RXv1–RXv2 (`chip/rx.vtra`)

Written 2026-12-06 (**untested**; images linked and Fixed/Relocatable Vector Tables, startup sequence, `bsr.a main`, `rte`, and `.data` bytes read against Renesas R01US0032EJ0120 Rev. 1.20 and R01UH0033EJ0130 Rev. 1.30, nothing run). Program ROM ends at `code.origin + code.size` (`0xFFFFFFFF` on RX62N: 512 KiB ROM at `0xFFF80000..0xFFFFFFFF`). The Fixed Vector Table (`.fixed_vectors`, 48 bytes) sits in the top 48 bytes (`0xFFFFFFD0..0xFFFFFFFF`: privileged instruction exception `runtime_privileged` at `0xFFFFFFD0`, access exception `runtime_access` at `0xFFFFFFD4`, undefined instruction `runtime_undefined` at `0xFFFFFFDC`, floating-point `runtime_fpu` at `0xFFFFFFE4`, NMI `runtime_nmi` at `0xFFFFFFF8`, and Reset `runtime_reset` at `0xFFFFFFFC`). The Relocatable Vector Table (`.vectors`, 256 x 4 = 1024 bytes, `runtime_irq_0`..`mvc_irq_255`) sits at `code.origin` and is loaded into `INTB` (`mvtc #__runtime_vectors,intb`) at startup. On-chip RAM starts at `data.origin` (`0x00000004` on RX62N, keeping address 0 null); downward-growing `r0` (`sp`/ISP) is initialized to `__runtime_stack_top`, `.data` is copied from `__runtime_data_load` to `__runtime_data_start..__runtime_data_end` (when `data.load = copy`), `.bss` is cleared, `main` is called via `bsr.a main`, and interrupts are masked (`clrpsw i`) on return. No clock, flash, watchdog, or peripheral I/O register is touched.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `rx62n` | 512 KiB on-chip program ROM (`0xFFF80000..0xFFFFFFFF`, Fixed Vector Table `0xFFFFFFD0..0xFFFFFFFF`, reset `0xFFFFFFFC`); 96 KiB on-chip RAM (`data.origin` `0x00000004`, `data.size` `0x17FFC` keeping address 0 null); 256 relocatable interrupt vectors (`INTB`) | Renesas R01UH0033EJ0130 Rev. 1.30 (RX62N/RX621 Hardware Manual), Figs. 2.8 and 4.1 |
| `rx` | generic RX at `0xFFF80000`, `data.origin` `0x00000004`; `code.size` and `data.size` by `--chip-set` | Renesas R01US0032EJ0120 Rev. 1.20 |

#### 4.12 The Infineon TriCore / TC1.6.x AURIX (`chip/tricore.vtra`)

Written 2026-12-06 (**untested**; images linked and reset entry, CSA free-list init, `.traps`/`.vectors` tables, `call main`, `svlcx`/`rslcx`/`rfe`, `disable d13`/`restore d13`, and `.data` bytes read against Infineon TriCore TC1.6.2 Core Architecture Manual Vol. 2 V1.2.2, nothing run). Program flash begins at `code.origin` (`0x80000000` on AURIX TC275 cached PFLASH0; uncached mirror `0xA0000000`) with `runtime_reset` at `code.origin`, followed by `.text`, the 256-byte-aligned Trap Vector Table `.traps` (`BTV = 0xFE24`, 8 trap classes x 32 bytes: `runtime_trap_mmu`, `runtime_trap_protection`, `runtime_trap_instruction`, `runtime_trap_context`, `runtime_trap_bus`, `runtime_trap_assertion`, `runtime_trap_syscall`, `runtime_nmi`), and the 8192-byte-aligned Interrupt Vector Table `.vectors` (`BIV = 0xFE20`, `vectors` x 32 bytes: `runtime_irq_0`..`runtime_irq_{N-1}`). Data RAM (`DSPR`, `0x70000000` on TC275, keeping address 0 null) begins with the 64-byte-aligned Context Save Area pool `.csa` (64 CSAs x 64 bytes = 4096 bytes). Startup masks interrupts, sets `PSW` (`0x0980`), `a10`/`ISP` (`__runtime_stack_top`), `PCXI = 0`, `BTV`, and `BIV`, chains the 64 CSAs into `FCX` (`0xFE38`) and `LCX` (`0xFE3C`, 2 CSAs before end) with `dsync; isync`, copies `.data` (when `data.load = copy`), clears `.bss`, calls `main`, and masks interrupts on return. No clock, PLL, flash wait-state, safety watchdog, or peripheral register is touched.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `tc275` | 4 MiB cached PFLASH0 (`0x80000000..0x803FFFFF`); 112 KiB CPU0 DSPR (`0x70000000..0x7001BFFF`, first 4 KiB `.csa` for 64 CSAs); 64 interrupt vectors (`BIV`) + 8 trap classes (`BTV`) | Infineon TriCore TC1.6.2 Vol. 2 V1.2.2 and AURIX TC275 memory map |
| `tricore` | generic TriCore at `0x80000000`, `data.origin` `0x70000000`, 64 vectors; `code.size` and `data.size` by `--chip-set` | Infineon TriCore TC1.6.2 Vol. 2 V1.2.2 |

#### 4.13 The Synopsys ARC / ARCv2 HS & EM (`chip/arc.vtra`)

Written 2026-12-06 (**untested**; images linked and vector table, `INT_VECTOR_BASE` (`sr r0, [0x25]`), middle-endian `limm` words, `bl main`, `rtie`, `clri r12`/`seti r12`, and `.data` bytes read against Synopsys ARCv2 ISA PRM Ver. 6359-004, ARCv2 ABI Ver. 4092-006, and HSDK User Guide Ver. 5793-002, nothing run). The 1024-byte-aligned Interrupt/Exception Vector Table `.vectors` sits at `code.origin` (`0x80000000` on `arc_hsdk`, in the upper 2 GiB non-translated DDR[0] region as required when an MMU is configured) and holds 32-bit little-endian handler addresses (not branch instructions, ARCv2 PRM Table 5-3): vector 0 = `runtime_reset`, vectors 1..14 = `runtime_mem_error`, `runtime_inst_error`, `runtime_machine_check`, `runtime_itlb_miss`, `runtime_dtlb_miss`, `runtime_prot_v`, `runtime_privilege_v`, `runtime_swi`, `runtime_trap`, `runtime_extension`, `runtime_div_zero`, `runtime_dc_error`, `runtime_misaligned`, `runtime_vec_unit`, vector 15 unused, vectors 16..`N-1` = `runtime_irq_16`..`runtime_irq_{N-1}`. Startup masks interrupts (`clri`), initializes the downward stack pointer `sp` (`r28`) to `__runtime_stack_top`, writes `__runtime_vectors` to `INT_VECTOR_BASE` (aux `0x25`), copies `.data` (when `data.load = copy`), clears `.bss`, calls `main` (`bl main`), and masks interrupts on return. No clock, cache, MMU, or peripheral register is touched.

| Chip | Memory | Basis |
| :--- | :--- | :--- |
| `arc_hsdk` | 256 KiB code (`0x80000000..0x8003FFFF`) and 256 KiB data/BSS/stack (`0x80040000..0x8007FFFF`) in HSDK non-translated DDR[0]; 64 vectors (`INT_VECTOR_BASE` aux `0x25`) | Synopsys DesignWare ARC HSDK User Guide Ver. 5793-002, Section 4.1 Figure 23 |
| `arc` | generic ARCv2 HS / EM at `0x80000000`, `data.origin` `0x80040000`, 64 vectors; `code.size` and `data.size` by `--chip-set` | Synopsys ARCv2 ISA PRM Ver. 6359-004 and ARCv2 ABI Ver. 4092-006 |

| Key | Meaning |
| :--- | :--- |
| `iram.size` | 128 or 256 |
| `sp.margin` | bytes of internal memory left above the highest stack pointer a function may be entered with |
| `vectors` | interrupt vectors, 8 bytes apart from address 3; handlers are `@interrupt` functions `runtime_irq_0` and on |

The script places the vectors at 0, then code; constants and initialised data are loaded behind the code and copied into external memory by
the start up code, which also clears `.bss`, sets both stack pointers, leaves interrupts off and calls `main`. An interrupt without a handler
masks interrupts and stays (development: reported as kind 8). **No watchdog, clock, memory control register or hardware configuration is
touched.**

## 5. Firmware development checks added for chips (written, untested)

On by default in the development build; `--build=production` leaves them out.

| Check | Behaviour |
| :--- | :--- |
| null pointer | in the firmware profile, a plain load, store, copy or atomic access whose address does not name a variable or a string traps (kind 9) when the address is below `--null-below` (default 32). Volatile accesses and `$asm` are never tested: use them where address 0 is meant. The kernel profile has no such test |
| record of exercised functions | define `runtime_exercised_report(bool ran, *char8 name)`, build with `--exercised`, call `runtime_exercised_dump()` |
| time budget | define `runtime_budget_exceeded(uint32 what)`, call `runtime_budget_tick(per_second)` from a periodic timer interrupt; `--budget-seconds` (60); `runtime_budget_restart()` starts it again |
| memory budget | the same hook; the program's allocator calls `runtime_budget_take(bytes)` and `runtime_budget_give(bytes)`; `--budget-memory` (default: `data.size` of the chip, without a chip the largest value of a word) |

Not for `wasm32` (refused). No leak report is made by itself for firmware; `runtime_budget_outstanding()` answers the bytes taken and not given back
(0 in production), for the program to test where it should hold nothing.

## 6. Written and untested

| Item | Where |
| :--- | :--- |
| CALL0 convention of Xtensa (calls, frames, stack test, runtime) | `back/xtensa/` |
| Xtensa vector table, window handlers, reset code, literal placement in the script; the assembler features `+exception`, `+interrupt`, `+rvector` | `chip/startup.vtra`, `chip/script.vtra`, `output/artifact.vtra` |
| `esp8266`, `esp32`, `esp32s2`, `esp32s3` | `library/chips/` |
| null pointer test | `middle/pointer_test.vtra` |
| exercised record and budgets of firmware and kernel programs | `middle/hooks.vtra`, `library/development/{exercised,budget,budget_off}.vtra` |
| tests `run/chips`, `run/firmware_checks` | `tests/vdk/tools/mvc/` |
| the regression tests after the Cortex-M, RISC-V, Xtensa and firmware check changes | not repeated (last: 458 passed, 0 failed, after the AVR chips) |

## 7. Known limits found while linking

- AVR without `CALL` and `JMP` (`atmega8`, `attiny85` and the others with `avr.calls: short`): `RCALL` and `RJMP` carry 12 bits of a distance in
  words, which reaches every place of 8 KiB when the distance wraps around the end (instruction set manual, `RJMP`). LLD writes the low 12 bits
  without a range test (read in `lld/ELF/Arch/AVR.cpp`, release 21), which is that wrap; GNU `ld` refuses unless given its wrap option. A
  description with these calls and more than 8 KiB of `code.size` is refused (`chip_value`), where the cut distance would be wrong. No image
  with such a call has been run.

- LLD does not accept `--require-defined`, so `--entry` fails with it (chip builds do not use that option).
- `--format=binary` with LLD fails for the AVR chip script (a section does not fit its region); the host `objcopy` does not read AVR.
- No linker for Xtensa is on the development host.
- On RISC-V cores without `M`, multiply and divide mnemonics are assembler macros that call routines, in `$asm` text too.
- The smallest parts hold little: development checks cost program memory.

## 8. Families that are not built

| Family | What it needs |
| :--- | :--- |
| enhanced mid-range PIC16 | a back end from the instruction set manual, a calling convention, an assembler and linker, device descriptions (baseline PIC10 is built in Section 4.10; mid-range PIC16 in Section 4.9; PIC18 in Section 4.5; PIC24/dsPIC in Section 4.6) |
| PIC32MZ (cache/TLB init, microMIPS), PIC32MM and other little endian MIPS32 release 2 parts | PIC32MX and PIC32MZ EF (`pic32mz2048efh144`, `pic32mz2048efm144`, reusing `pic32mx` startup with caches/TLB at reset state) are described (Section 4.1); PIC32MZ cache/TLB initialization and PIC32MM microMIPS code are not built |
| 8051 derivatives | the back end and three descriptions are written (Section 4.3); further parts need descriptions, and banked or extended memories their own forms |
| MSP430X large model | not built; five MSP430 parts are described for the small model (Section 4.1) |
| STM8 | the back end and two descriptions (`stm8`, `stm8s003f3`) are written (Section 4.4); further parts need descriptions, and code above 64 KiB (medium/large models) is not built |
| other parts with ARM instruction set cores (ARM7TDMI as the LPC2000 and SAM7 parts, XScale, BCM2836 and later in 32 bit mode, other Cortex-R) | a description; for BCM2836 and later the mode the maker's firmware starts them in, and their further cores, were not established; Cortex-R has `rm48l952` and generic `cortex-r5` (Section 4.1). StrongARM and other ARMv4 parts without Thumb are not selected by any target |
| 32 bit x86 microcontrollers and PC firmware (Quark, Vortex86, BIOS option and boot sectors) | a Multiboot image is described (Section 4.1); legacy 16 bit code is excluded (owner); other starts need their own start up |
| LoongArch64 parts | only the reset state form (Section 4.1): the parts found boot through firmware that sets up their memory; the owner names the boards and gives the documents. LA32 parts need a back end |
| Hexagon cores | no document of a system start, event vectors or memory map was found on the maker's open site; the owner provides the system level specification and the part's memory map |
| other PowerPC (32 bit) parts (e200 automotive, e300, e500) | their reference manuals were not retrievable at the addresses tried (MPC5554 and others answered 404); Book E parts need their own exception registers and often VLE code, which is not built |
| other SPARC V8 parts (GR740, UT699, AT697) | a description each; their memory maps were not read |
| m68k and ColdFire chips | the back end is written (Section 15); chip descriptions, start up code and a linker are not |
| RX, SuperH, TriCore, ARC, C2000 | back ends |
| other chips of a built family | a description file; for a new vector or boot scheme, start up code |

Application processors of 64 bits (Cortex-A with AArch64, x86-64, RV64) are covered by the architecture targets (`--target=arm64`, `x86_64`,
`riscv64`, page 28), not by chip descriptions: boards differ in firmware and memory maps, and `mvc` writes no start up code for them. AArch64 and
RV64 output has not been run on this host.

## 9. Sources of the facts

Read into a folder that git ignores; no text, table or figure of them is in the repository. No login or licence acceptance was met.

| Maker | Source | Licence note |
| :--- | :--- | :--- |
| Microchip | device packs from packs.download.microchip.com | Apache-2.0 |
| STMicroelectronics | `cmsis-device-*` and `STM32_open_pin_data` repositories | Apache-2.0; BSD-3-Clause |
| Raspberry Pi | RP2040 and RP2350 data sheets | CC BY-ND 4.0 |
| Nordic | `nrfx` repository | BSD-3-Clause |
| NXP | `mcux-devices-rt` repository | BSD-3-Clause |
| Espressif | `esp-idf` (release/v5.4) and `ESP8266_RTOS_SDK` repositories; ESP32-C3 and C6 technical reference manuals | Apache-2.0; core configuration headers carry a Tensilica copyright with a permissive notice; the manuals are the maker's copyright |
| WCH | `ch32v003` repository (linker script, start up file) | the repository states no licence; file headers restrict software and binaries to the maker's chips |
| GigaDevice | GD32VF103 data sheet | copyright notice, no licence granted |
| SiFive | `freedom-e-sdk` repository | Apache-2.0 and MIT |
| Cadence | Xtensa instruction set manual already in the repository's private folder | proprietary: reference only |
| Texas Instruments | MSP430x2xx Family User's Guide (SLAU144K), MSP430 Embedded Application Binary Interface (SLAA534A), from www.ti.com | the maker's copyright: reference only |
| Microchip | PIC32 Family Reference Manual, Section 2 (DS61113E), MPLAB XC32 C/C++ Compiler User's Guide (DS50001686J), from ww1.microchip.com | the maker's copyright: reference only |
| Loongson | LoongArch Reference Manual Volume 1 and the procedure call standard, from the `loongson` repositories `LoongArch-Documentation` and `la-abi-specs` | the maker's copyright: reference only |
| Qualcomm | Hexagon Application Binary Interface User Guide (80-N2040-23), Hexagon V68 Programmer's Reference Manual (80-N2040-46), from docs.qualcomm.com | the maker's copyright: reference only |
| NXP | PowerPC e500 ABI User's Guide, PowerPC Embedded ABI, AltiVec Technology Programming Interface Manual, from www.nxp.com | the maker's copyright: reference only |
| SPARC International | The SPARC Architecture Manual, Version 8; System V ABI, SPARC Processor Supplement, third edition, from sparc.org | copyrighted: reference only |
| Texas Instruments | data sheets of MSP430G2553, G2452, F5529, FR5969 and FR2433; family guides SLAU208, SLAU367, SLAU445, from www.ti.com | the maker's copyright: reference only |
| Microchip | PIC32MX_DFP 1.7.380, SAM9X6_DFP, SAMA5D2_DFP packs; SAM9X60 data sheet (DS60001579) | Apache-2.0 (packs); the maker's copyright |
| Raspberry Pi | BCM2835 ARM Peripherals; the `documentation` repository (`legacy_config_txt/boot.adoc`) | the maker's copyright; CC BY-SA 4.0 |
| Free Software Foundation | Multiboot Specification, from www.gnu.org | reference only |
| Intel | Software Developer's Manual, volume 3, from cdrdv2.intel.com | the maker's copyright: reference only |
| Frontgrade Gaisler | GR712RC User's Manual, version 2.17, from download.gaisler.com | the maker's copyright: reference only |
| NXP | MPC860 PowerQUICC Family User's Manual | the maker's copyright: reference only |
| Arm | `CMSIS_6` repository (`cmsis_os2.h`) | Apache-2.0 |
| FreeRTOS | `FreeRTOS-Kernel` repository, tag V11.1.0 (`task.h`, `queue.h`, `semphr.h`, `projdefs.h`) | MIT |

## 10. Real time systems (written, syntax compiled only)

Added 2026-12-05. Declarations written from the published headers; nothing has been linked with a system. Probes compiled to objects for
`armv6m`, `armv7m`, `riscv32` and `xtensa`.

| Library | Contents | Assumptions and limits |
| :--- | :--- | :--- |
| `library/rtos/cmsis.vtra` | CMSIS-RTOS2: kernel, threads, delays, mutexes, semaphores, message queues; thread attributes record | 32 bit pointers, `uint32_t` and enumerations |
| `library/rtos/freertos.vtra` | FreeRTOS kernel: static and dynamic task creation, delays, queues, mutexes, counting semaphores; the header macros as `mvc_freertos_*` functions | `BaseType_t`, ticks and stack depth of 32 bits; each function needs the configuration that compiles it; not the ESP-IDF form |
| `library/rtos/threadx.vtra` | Eclipse ThreadX: threads, sleep, mutexes, semaphores, message queues (`_txe_` names, the checked defaults of the header) | `ULONG` and `UINT` of 32 bits; no multi error checking, no modules; the program states the size of each control block; the task adapter only on targets with 32 bit pointers |
| `library/rtos/rtthread.vtra` | RT-Thread: threads, delays, mutexes, semaphores, message queues in the program's storage (`rt_*_init`) | the sizes of the kernel's records are not checked by anything: the program must supply records at least that large; no heap forms |

Calls of the system's own functions need `$unsafe`. Each library has a thread or task that drives one asynchronous task, sleeping a tick at each
suspension (`runtime_cmsis_task_start`, `runtime_freertos_task_start`, `runtime_threadx_task_start`, `runtime_rtthread_task_start`), an await inside a thread,
and an asynchronous wait that does not block. Tracked locks, channels, futures and promises of `mvc` stay inside one thread. ThreadX and
RT-Thread sources: `tx_api.h`, `ports/cortex_m4/gnu/inc/tx_port.h` of `eclipse-threadx/threadx` (MIT); `include/rtthread.h`, `rttypes.h`,
`rtdef.h` of `RT-Thread/rt-thread` (Apache-2.0), both read 2026-12-05.

Added the same day (objects compiled for `armv7m` and `riscv32`, nothing linked): event flags, timers and memory pools of CMSIS-RTOS2, ThreadX
(block pools) and RT-Thread; event groups and software timers of FreeRTOS (`event_groups.h`, `timers.h`; FreeRTOS has no pool); the `FromISR`
calls of FreeRTOS (the switch request at the end of a handler is a macro of the port and stays the program's); `rt_interrupt_enter` and
`rt_interrupt_leave`. CMSIS-RTOS2 and ThreadX use the same calls in handlers, without waiting. Each library has an asynchronous wait for event
flags. Not written: interfaces of systems not named here.

**Stack limit of each thread** (written 2026-12-05; objects assembled for the targets with a stack test, nothing linked or run).
`--thread-stack-limit` makes the stack test of every function compare with the word `runtime_stack_limit` instead of the linker symbol
`__runtime_stack_limit`; the word starts as that symbol, and a report of a passed limit puts the symbol back before it moves to the first stack.
Targets: the 32 bit targets, AVR, MSP430, LoongArch64 and, written 2026-12-05 (objects built, nothing linked or run), `x86_64`, `arm64` and
`riscv64`. Those three have no stack test in firmware and kernel code otherwise: with the option a development build tests at the entry of
every function that is not `@naked` that its frame, 16 bytes for each argument of its widest call and 64 bytes more stay above the word, and
executes an undefined instruction when they do not. There is no report and no change of stack: the program's exception setup decides what
happens, and its handler needs room under the limit or a stack of its own above it. The word starts as `__runtime_stack_limit` where the program
or its script defines the symbol, else as 0, which every stack passes. Refused by name (`thread_stack_limit`) in the user profile, on
`wasm32`, which always reads a word of that name, and for a program that imports the library without the option. On the reduced AVR core
(written 2026-12-05, objects built, nothing linked or run) the word is two bytes of its small data memory, read through Z before the frame is
taken; `library/rtos/stack_word` holds the word and its setter alone, which is what that core can import, because the table of threads takes
more argument bytes than it passes. `library/rtos/stack_limit` imports it and adds a table of threads in the program's storage and the rules
of the switch hook;
`library/rtos/rtthread_stacks` installs it through `rt_scheduler_sethook`. The other bound systems take switch hooks from their configuration in
C or assembly, or declare none (CMSIS-RTOS2), so the program writes those few lines. Not covered: several cores (they have an option of their
own, Section 14), code of other compilers, and overflow of an interrupt stack that lies above the limit in force.

| Library | Contents | Assumptions and limits |
| :--- | :--- | :--- |
| `library/rtos/zephyr.vtra` | Zephyr: threads, sleep, mutexes, semaphores, message queues, timers, events, memory slabs, an asynchronous task adapter (`zephyrproject-rtos/zephyr`, tag v4.1.0, Apache-2.0) | binds the implementation functions (`z_impl_*`) behind the inline wrappers: supervisor mode threads only; `CONFIG_TIMEOUT_64BIT`; kernel records are the program's storage |
| `library/rtos/nuttx.vtra` | Apache NuttX: tasks, scheduling calls, `usleep`, semaphores, an asynchronous wait (`apache/nuttx`, tag nuttx-12.8.0, Apache-2.0) | not `errno`, not message queues (`mq_open` takes variable arguments), no adapter that starts a task with a pointer |

## 11. AVR program memory

| Item | Behaviour |
| :--- | :--- |
| `@section(".progmem.data")` on a global array | stays in the program memory; the chip script places it behind the load image of `.data` and refuses one that ends past 64 KiB |
| `library/core/flash` | `runtime_flash_u8`, `runtime_flash_u16`, `runtime_flash_copy` (`LPM`). A plain read or write of such a variable would reach the data memory instead |
| plain accesses (every build) | refused where the address is formed from the variable's name in the same function (`progmem_access`); warned through a local variable that received the address (`progmem_pointer`) and where the address leaves the test's sight: an argument of another function, a result, other memory, static data (`progmem_address`). Past a warning nothing is checked |
| `library/core/flashfar` | `runtime_flash_far_u8(address)` with `ELPM` and `RAMPZ`; chips above 64 KiB only (others fail in the assembler). `mvc` cannot form the address of an object up there |

AVR-Dx (written 2026-12-05 from the maker's AVR-Dx device pack, objects assembled, nothing linked): `avr128da48`, `avr128db48`, `avr64dd32`,
`avr32db32`. Constants are copied to RAM; the 32 KiB flash window of the data space (`NVMCTRL.CTRLB` `FLMAP`) is left as the chip resets it.

Further AVR cores and large memories (written 2026-12-05, probes assembled with `clang`, nothing linked or run):

| Item | Behaviour |
| :--- | :--- |
| original instruction set | `--target=avr2`, or `avr.core: original` in a description: two `MOV` in place of `MOVW`, `LPM` into `r0` alone, `RCALL` and `RJMP` unless the description says `avr.calls: long`. `avr.sp: 8` for a stack pointer of one byte (data memory below 256). Chip `attiny26`. `--target=avr1` is refused: no data memory for a stack |
| constants above 64 KiB | `@section(".progmem.far.data")`; the address is `runtime_flash_address(name)` (`uint32`); `library/core/flashfar` reads bytes, words and runs. A plain address of such a variable, in code or static data, is refused (`progmem_far`). The script places the section behind the code |
| function addresses beyond 128 KiB | on a chip with more than 128 KiB of program memory the functions whose address `mvc` sees taken (code and static data) go first in the code, and the script refuses an image where they end past 128 KiB. Not seen: addresses written in `$asm`, functions of other objects, functions with their own `@section` |
| XMEGA | `avr.core: xmega`, chips `atxmega32a4u`, `atxmega128a1u`; `RAMPD`, `RAMPX`, `RAMPY`, `RAMPZ` and `EIND` stay zero for compiled code; `library/core/farmemory` (predicate `target_feature = "avr-xmega"`) reaches data memory by a 24 bit address with interrupts masked. The external bus, clocks and the interrupt controller are the program's |

The reduced core (AVRrc; written 2026-12-05, objects and start up text assembled with `clang`, nothing linked or run): `--target=avrrc`, or
`avr.core: reduced` in a description (`back/avr/reduced.vtra`). Chips `attiny4`, `attiny5`, `attiny9`, `attiny10` (32 bytes of data),
`attiny20` (128), `attiny40` (256), `attiny102`, `attiny104` (32).

| Item | Behaviour |
| :--- | :--- |
| instructions | the AVRrc column of the instruction set manual; no `MOVW`, `ADIW`, `SBIW`, `LDD`, `STD`, `LPM`, `CALL`, `JMP`, `MUL`; `LDS` and `STS` are not used. The assembler of `clang` 21 leaves `ICALL` out of its reduced family, so `mvc` switches the feature on |
| registers, calls | section "Reduced Tiny" of the avr-gcc ABI page: `r16` temporary, `r17` zero, `r18`, `r19`, `r28`, `r29` kept; arguments and results in `r25` down to `r20` |
| values | 8, 16 and 32 bits; a temporary takes the size of its values. 64 bits are refused, and with them what needs them: the time types, a pointer offset of 32 bits with the bounds checks on, `core/memory` and other library files written with `int64` |
| refused as not fitting | arguments beyond `r25` to `r20` (their stack places are not stated); a frame that, with the saved registers and the return address, exceeds the data memory of the chip, or 250 bytes |
| products, quotients | two routines of the object, written when used; a checked product of 32 bits is confirmed by a division |
| development build | every check and the stack limit at every function entry. The report is `runtime_trap_report(uint8 kind, *char8 file, uint16 line)`: the form of the other targets does not fit the argument registers. With `--thread-stack-limit` the test reads the word of `library/rtos/stack_word` |
| constants, program memory | the program memory is read in the data space from 0x4000: constants stay there (`rodata: mapped`), the start up code copies `.data` with `LD`, and `library/core/flash` reads `.progmem.data` through the same window. `runtime_flash_address` is refused |
| room | the code is large (every access to a slot forms its address in `Z`): the 512 byte and 1 KiB parts hold little, a development build less still. The stack margin and least stack of the descriptions are choices of `mvc` |

## 12. Families without a back end: what stands in the way (2026-12-05)

The host linker (GNU `ld` 2.46) links x86 formats only; for every other target an image needs a linker the owner installs, or `--ld`. The pass that
wrote this list retrieved no documents for these families, so nothing is said about the terms of their makers' sites.

| Family | Assembler on the host | Blocked | What the owner must provide |
| :--- | :--- | :--- | :--- |
| MSP430 | `clang` (marked experimental there) | no: back end written 2026-12-05 | to go beyond objects: a linker; device files for chip descriptions |
| MIPS, PIC32 | `clang` (`mips`, `mipsel`) | no: little endian MIPS32 release 2 back end written 2026-12-05 | a linker; for PIC32 the maker's device files and family manuals |
| LoongArch64 | `clang` | no: back end written 2026-12-05 | a linker; the parts and boards that matter |
| Hexagon | `clang` | no: scalar back end written 2026-12-05 | a linker; the parts and systems that matter |
| PowerPC, 32 bit | `clang` | no: back end written 2026-12-05 | the base System V PowerPC Processor Supplement from a source of its owners or makers (none was found); a linker; the parts and boards that matter |
| SPARC Version 8 | `clang` | no: back end written 2026-12-05 | a linker; the parts and boards that matter |
| m68k, ColdFire | `clang` (`m68k`), unreliable | no: back end written 2026-12-05 on the owner's decision to follow `clang` (Section 15) | a linker; to follow a standard instead, the System V ABI Motorola 68000 Processor Family Supplement or a ColdFire ABI |
| 8051 and derivatives | none | no: assembler, linker and back end of `mvc`'s own written 2026-12-05 ([34](34-mvc-assembler-and-objects.md)) | to check them: an independent assembler or simulator, or a board |
| PIC10, PIC12, PIC16, PIC18 | none | yes | the maker's assembler (its licence is the owner's to accept) or another one, or the same order for an own assembler; a decision on the banked memory and the hardware call stack |
| PIC24, dsPIC | none | yes | an assembler and linker; the maker's programmer reference and device files |
| STM8 | none | yes | an assembler and linker, or the same order; the programming manual and reference manuals |
| RX, SuperH, TriCore, ARC, C2000 | none | yes | the maker's or another assembler and linker, with the owner's acceptance of any licence; instruction set and calling convention documents |

## 13. Device libraries: watchdogs, pins, clocks and second cores (written 2026-12-05; assembled for the chips, nothing linked or run)

`$import: devices/NAME;`. Every wait takes a bound from the program; addresses are constants of the library, the program picks those of its part.
No library sets up a phase locked loop, flash wait states or a system clock tree: those depend on the board.

| Library | Parts | Watchdog | Pins | Clock | Second core |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `devices/stm32` | the six STM32 chips of Section 4 | independent watchdog: start, feed, window (F0, G0, L4, H7); window watchdog: clock, start, feed, counter, early warning | port clock; input, output, set, read (F1 form separate) | external high speed oscillator | none on these parts as described |
| `devices/rp2040` | `rp2040` | start, feed (erratum RP2040-E1 counted) | reset release, input, output, set, read | crystal oscillator | `core/pico_second` |
| `devices/rp2350` | `rp2350`, `rp2350-riscv` | start, feed | the same, with the pad isolation lifted | crystal oscillator | `core/pico_second`, both architectures |
| `devices/nrf` | `nrf52840`, `nrf5340-*` (secure addresses on the application core) | start, feed | input, output, set, read | high frequency crystal | `nrf5340_network_core` releases or holds the network core; `nrf5340_network_core_release_long` is the sequence of the maker's reset driver for silicon with erratum 161 (the program decides whether its silicon has it) |
| `devices/esp32c3` | `esp32c3` | switches off the three watchdogs of a flash boot | `devices/esp_pins` | `devices/esp_clock` | single core |
| `devices/msp430` | the MSP430 chips | hold, start, feed | port 1; `msp430_pins_unlock` for FR parts | calibrated oscillator of the G2xx parts | single core |
| `devices/pic32mx` | the PIC32MX chips | on, off, feed | port B | oscillator control behind the system key (interrupts off around each write): source switch, peripheral bus and fast oscillator dividers, secondary oscillator | single core |
| `devices/arm_state` | `bcm2835`, `sam9x60`, `sama5d27` | disable (SAM parts); SAM9X60: window and early interrupt | BCM2835; SAM9X60: direction, peripheral function, pull, set, read; SAMA5D27: line security, configuration, set, read | SAM9X60 and SAMA5D27: peripheral clock gates, main crystal; BCM2835 counter read | single core |
| `devices/gr712rc` | `gr712rc` | timer 4: start, feed | serial port 1: start, send | timer scaler | `gr712rc_second_processor` |
| `devices/mpc860` | `mpc860` | disable (write once), feed | ports A to D: input, output, set, read | the dividers of `SCCR` behind its key register, clock output, time base source | single core |
| `devices/avr_watchdog` | ATmega48A to 328P, 640 to 2560, 16U4, 32U4, 164A to 1284P, 8U2/16U2/32U2, ATtiny25/45/85, 24A/44A/84A, 13A, 2313A/4313; ATmega8A, 32A, ATtiny26; ATtiny212/214/412/414/416, 1614/1616/1617, 3216/3217, AVR128DB, AVR32DB, AVR64DD; XMEGA AU (four designs, functions of their own) | start, set, off, feed (timed sequences with interrupts masked); window on XMEGA AU | `devices/avr_pins`: input, output, set, read (classic and port module forms) | `devices/avr_clock`: the clock prescaler (not ATmega8A, 32A, ATtiny26) | single core |
| `devices/avr_reduced` | `attiny4`, `attiny5`, `attiny9`, `attiny10`, `attiny20` | start, set, off, feed | direction, set, pull up, read | the clock prescaler | single core |
| `devices/esp_pins` | `esp32`, `esp32s2`, `esp32s3`, `esp32c3`, `esp32c6`, `esp8266` (functions named after the part) | see `devices/esp_watchdog` | input, output, set, read | none | none |
| `devices/samd21` | `samd21g18a` | start, off, feed, window, early warning; clock channel from a generator the program runs | input, output, set, read | bus clock gates and dividers, 8 MHz oscillator, both crystals, generators, peripheral channels | single core |
| `devices/samd51` | `samd51j19a` | start, off, feed, window, early warning | input, output, set, read | bus clock gates, processor divider, crystals, generators, peripheral channels | single core |
| `devices/ch32v003` | `ch32v003` | independent watchdog: start (with the low speed oscillator), feed; window watchdog: start, feed, counter, early warning | port clock; input, output, set, read | the watchdog's oscillator only | single core |
| `devices/gd32vf103` | `gd32vf103cb` | free watchdog: start (with the 40 kHz oscillator), feed; window watchdog: start, feed, counter, early warning | port clock; input, output, set, read | the watchdog's oscillator only | single core |
| `devices/fe310` | `fe310` | start, off, feed | input, output, set, read | crystal oscillator, loop bypassed | single core |
| `devices/imxrt1062` | `imxrt1062`, `imxrt1062-flash` | the two older watchdogs: start, feed, early interrupt; RTWDOG: start (also with interrupt), off, feed | pin multiplexer, input selection, pad settings, fast port selection; direction, set, read | clock gates, 24 MHz crystal | single core |
| `devices/esp_watchdog` | `esp32`, `esp32s2`, `esp32s3`, `esp32c6`, `esp8266` | switches off the watchdogs that guard a start; ESP8266: off, feed | `devices/esp_pins` | `devices/esp_clock` | `devices/esp_second` for `esp32` and `esp32s3` |
| `devices/esp_clock` | `esp32`, `esp32s2`, `esp32s3`, `esp32c3`, `esp32c6`, `esp8266` (functions named after the part) | none | none | processor clock from the crystal divided down, and back to the saved setting; ESP8266: processor clock doubled or not | none |
| `devices/esp_second` | `esp32`, `esp32s3` | none | none | the second processor's clock gate | `esp32_second_start`, `esp32s3_second_start` through the ROM function the maker's start up code uses; for programs built with `--chip`; programs that run from flash (Section 4.2) take `esp32_second_start_from_flash`, which first gives the second processor of an ESP32 the first one's flash map and buses and turns its cache on through the ROM functions, or `esp32s3_second_start_from_flash`, which opens the second processor's buses to the shared caches from internal memory, with the caches off, if the boot loader left them shut (assembled only); the second stack must lie above `__runtime_stack_limit` in a development build |

Not written, and why:

| Item | Reason |
| :--- | :--- |
| watchdog of ATmega4808/4809, ATmega328PB, ATmega16A, ATtiny40, ATtiny102/104 and AVR128DA (and for the reduced core ones among them pins and clock) | the maker's server refused their data sheets |
| watchdog, pins and clocks of other AVR parts (among them XMEGA outside the AU family) | their documents were not read; codable where they can be had |
| window mode of the i.MX RT `RTWDOG` | its reference manual was not obtained |
| window of the SAMA5D2 watchdog | only the captions of the device file were obtained; the data sheet was refused |
| window of the PIC32MX watchdog | the maker's server refused the family manual's watchdog section |
| a check of the SAM D21 window, early warning and clock functions and of the SAMA5D27 pin and clock functions against a data sheet | refused; they follow the device files and component headers alone |
| always-on and fuse or option settings of watchdogs; interrupt stages of the Espressif timer group watchdogs | codable from maker documents; not written |
| phase locked loops (also a return to the Espressif loop other than by restoring the saved setting), flash wait states, voltage levels, clock trees | depend on the board; not written |
| further clock functions: root multiplexers and dividers of the i.MX RT, processor and bus clock selection of the SAM9X60 and SAMA5D2, peripheral clock gates of the Espressif parts, peripheral module disable of the PIC32MX | codable; not written, the libraries are kept small |
| second cores of `stm32h7` dual core parts | no such chip is described |

Sources of these (2026-12-05, reference only where the maker's copyright holds): AVR data sheets and device files; the SAM D21 and D51 device
packs; `openwch/ch32v003` headers and drivers; the GD32VF103 User Manual 1.4 from the maker's site; `sifive/freedom-metal` drivers and the
`freedom-e-sdk` platform header; `nxp-mcuxpresso` device headers (`mcux-devices-rt`) and watchdog drivers (`mcuxsdk-core`); register headers,
`cpu_start.c`, `cpu_utility_ll.h` and ROM linker scripts of `esp-idf` release/v5.4 and `eagle_soc.h` of `ESP8266_RTOS_SDK`.

Sources added: `nrfx` bit field headers and `hal/nrf_reset.h` (BSD-3-Clause, now at `nordicsemi/nrfx`); `stm32f4xx_hal_iwdg.h` of the maker's HAL
driver repository (BSD-3-Clause); the ESP32-C3 Technical Reference Manual (the maker's copyright: reference only); the data sheets and manuals
of Section 9; `esp32/rom/cache.h` and the ESP32's `hal/cache_ll.h` of `esp-idf` release/v5.4 for the flash view of the second processor.
For Section 4.2 (same repository and release): `bootloader_utility.c`, `esp_image_format.c`, `bootloader_common_loader.c`, `esp_app_desc.h`,
`soc.h`, the linker script templates of the two chips, and for the ESP32-S3 `hal/cache_ll.h`, `rom/cache.h`, `extmem_reg.h` and the ROM linker
script.

Sources added later the same day: for the other flash forms `cpu_start.c`, `spi_flash/cache_utils.c`, `rom/cache.h`, the ROM linker script of the
ESP32-S2, loader sources and linker script templates of `esp-idf` release/v5.4, and the boot loader and start up sources of `ESP8266_RTOS_SDK`;
pin registers `gpio_reg.h`, `io_mux_reg.h`, `gpio_sig_map.h`, `reg_base.h` of `esp-idf` and `gpio_register.h`, `pin_mux_register.h` of
`ESP8266_RTOS_SDK`; data sheets and manuals of ATmega8A, ATtiny26, ATtiny3216, AVR128DB, AVR32DB, AVR64DD and XMEGA AU from the maker's site;
`ch32v00x_wwdg.c` of `openwch/ch32v003`; `sifive_fe310-g000_pll.c` and `_hfxosc.c` of `sifive/freedom-metal`.

Sources added for the window watchdogs, clocks, pins and further AVR parts: the window and independent watchdog drivers of the maker's STM32 HAL
repositories; the SAM D5x/E5x family data sheet; the device files and component headers of the SAM D21, SAM D51, SAM9X60 and SAMA5D27 packs;
the SAM9X60 data sheet; the MPC860 user's manual; `PERI_CCM.h`, `PERI_CCM_ANALOG.h`, `PERI_IOMUXC*.h`, `fsl_clock.h`, `fsl_clock.c` and
`fsl_iomuxc.h` of `mcux-devices-rt`; the PIC32 family manual's oscillator section (DS61112H) and device files; `clk_tree_ll.h`, `rtc_clk.c` and
the register headers of `esp-idf` release/v5.4; data sheets and device files of ATmega164A to 1284P, 8U2/16U2/32U2, 32A, ATtiny13A,
2313A/4313, 212 to 416, 4/5/9/10 and 20.

## 14. The stack limit on several cores (decided and written 2026-12-05; assembled, nothing linked or run)

Decided: each core finds its limit through a register of the core that the program's start up code sets. `--thread-stack-limit=core` (firmware and
kernel builds). The register holds the address of the core's **record**, three words: the lowest address of the stack in force, the lowest
address of the report stack of this core, and the top of that report stack. Every stack test reads the first word through the register. A
development report of a passed limit moves to the core's own report stack, so it does not run on the first core's stack.

| Target | Register | Test reads | Source of the register |
| :--- | :--- | :--- | :--- |
| `x86_64` | base of GS (`IA32_GS_BASE`, MSR `0xC0000101`) | `%gs:0` | Intel Software Developer's Manual, volume 3 |
| 32 bit x86 | base of GS, through a descriptor of the program | `%gs:0` | the same; no setter, and refused with a chip |
| `arm64` | `TPIDR_EL1` | `mrs`, then a load | Arm's Trusted Firmware-A (`arch_helpers.h`, the register accessors) |
| `armv6k`, `armv7a`, `armv7r` and their ARM instruction set forms | `TPIDRPRW` (CP15 `c13, c0, 4`) | `mrc`, then a load | FreeBSD `sys/arm/include/sysreg.h`: "PL1 only Thread ID Register" |
| `riscv32`, `riscv64` | `tp` | `0(tp)` | RISC-V calling convention: the thread pointer; compiled code never uses it |
| `loongarch64` | `$tp` (`$r2`) | `$tp, 0` | LoongArch procedure call standard: thread pointer, not allocatable |
| `xtensa` | `THREADPTR` | `rur.threadptr`, then a load | Xtensa instruction set manual (Thread Pointer Option); Espressif core configuration headers: ESP32, S2, S3 have it, the ESP8266 has not. Needs a chip description that says `xtensa.threadptr: yes` |
| `hexagon` | `UGP` | `r7 = ugp`, then a load | Hexagon V68 Programmer's Reference Manual, Section 2.2.7 |
| `powerpc` | `SPRG3` (SPR 275) | `mfspr`, then a load | MPC860 user's manual: registers available for general purposes |
| `sparc` | `%g7` | `[%g7]` | System V ABI, SPARC supplement: reserved for system software |

Refused (`thread_stack_limit`): Cortex-M (no such register in Arm's core headers; ARMv8-M has the hardware limits `MSPLIM` and `PSPLIM`, which a
program may set itself and which this option does not touch), ARMv4T, ARMv5TE, AVR, MSP430, MIPS32 (its user local register is optional and no
document read here states it for the PIC32MX), `wasm32`, and `xtensa` without a chip that states the option. This leaves out the RP2040 and the
Cortex-M33 cores of the RP2350 (its RISC-V cores are covered).

**Who sets the register.** The start up code mvc writes for a chip points the first core at the weak record `runtime_stack_limit` (the limit of the
linker script twice, then `__runtime_stack_top`) before it calls `main`. Everything else is the program's: without a chip the first core too; with
any, every further core. `library/rtos/core_stack` holds the record type `MvcCoreStack`, `runtime_core_stack_init`, `runtime_core_stack_limit` and the
`@naked` setter `runtime_core_stack_register`. A further core starts in a `@naked` function of the program: stack pointer, record address into the
argument register, call of the setter, then its first function. Code that mvc compiles and tests before the register is set reads through
whatever the register holds. **Nothing detects an unset or overwritten register.**

| Limit | Meaning |
| :--- | :--- |
| registers that lower privilege can write | `tp`, `$tp`, `THREADPTR`, `UGP`, `%g7`, and GS on x86: every entry from such code restores the register in assembly before any tested function, `@interrupt` functions included |
| `arm64` above EL1 | `TPIDR_EL1` may be written by a system running below; firmware at EL2 or EL3 beside one must restore it |
| the one word libraries | `rtos/stack_word`, `rtos/stack_limit` and `rtos/rtthread_stacks` are refused with `=core`; a table of threads for several cores is not written |
| `core/pico_second` | its entry function is tested at its first instruction: on the RISC-V cores of the RP2350 it must be a `@naked` function that sets `tp` first |
| further processor of the GR712RC | `runtime_further_processor` (`@naked`) sets `%g7` |
| faults before `main` | a fault of the first core before the start up code has set the register is not reported reliably |

Test sources `run/thread_stack_limit`, `run/parts/core_stack` and cases `thread_stack_core_*` (not run). Sources added for this section, read
2026-12-05, reference only: `include/arch/aarch64/arch_helpers.h` of `ARM-software/arm-trusted-firmware` (BSD-3-Clause), `sys/arm/include/sysreg.h`
of FreeBSD (BSD-2-Clause), `cmsis_gcc.h`, `m-profile/cmsis_gcc_m.h` and the Cortex-M0, M0+ and M33 core headers of `ARM-software/CMSIS_6`
(Apache-2.0), `riscv-cc.adoc` of `riscv-non-isa/riscv-elf-psabi-doc` (CC BY 4.0).

## 15. The 68000 family and ColdFire (decided and written 2026-12-05; assembled, nothing linked or run)

`--target=m68k` (also spelled `m68000`, `coldfire`): firmware and kernel builds, integer code, objects and assembly. One code serves both
families: the instructions that the 68000 and ColdFire `ISA_A` share (M68000 and ColdFire programmer's reference manuals).

**The calling convention follows `clang`, not a standard.** Decided: the back end does what the build host's `clang` (21.1.8,
`--target=m68k-unknown-elf -mcpu=M68000`) does, established by compiling C to assembly. No document of an owner of this convention was read;
GCC and a maker's ColdFire compiler may differ, and a later `clang` may change.

| Item | As `clang` does it, and `mvc` with it |
| :--- | :--- |
| arguments | all on the stack, lowest address first, each in words of 4 bytes; narrower values in the low (last) bytes; 64 bit values high word first, not aligned to 8 |
| results | `d0`; 64 bit: `d0` high, `d1` low; **pointers and function pointers in `a0`** (`mvc` functions return them in `d0` too) |
| kept by the called function | `d2` to `d7`, `a2` to `a6`; `mvc` saves `d2` to `d7` and uses none of `a2` to `a5` |
| structures by value | not part of this: `mvc` does not copy aggregates by value, and its own layout is **not** that of `clang`: `clang` aligns 32 bit values to 2 bytes on m68k, `mvc` to 4. A structure shared with C needs `@repr(packed)` with explicit padding, or a matching option on the C side |
| stack alignment | `clang` states 2 bytes; locals that ask for more than 2 may not get it, certainly not below an exception frame |

**What the host assembler cannot be trusted with.** The m68k assembler of `clang` 21 refuses many forms (`tst`, `link`, `mulu.w`, `swap`, `jmp`
to a symbol, `cmpa`, `addq`, `dbra`) and **assembles accesses to the status register wrongly without a diagnostic** (`move.w %sr, %d0` becomes
`move.w %d0, %d0`; `move.w #x, %sr` writes `d0`). A conditional branch beyond 32 KiB ends the assembler with a crash. `mvc` therefore writes
only forms whose bytes were compared with their disassembly (683 distinct instruction lines of `run/parts/m68k_words`, no difference of
encoding), the missing instructions (`SWAP`, `MULU.W`, `ILLEGAL`, `NOP`, `MOVE #x,SR`, `JMP` absolute) as `.2byte` words, and every jump between
labels as an absolute `JMP`. In `$asm` blocks `%sr`, `%ccr` and `%usp` are refused; **every other instruction a program writes there goes to
that assembler unchecked: compare its disassembly with the manual.**

| Limit | Meaning |
| :--- | :--- |
| multiplication and division | 32 bit products are composed from `MULU.W`; every division and wider or checked product calls `library/core/wide` (added by itself): slow |
| atomics | loads and stores up to 32 bits (aligned; a development build traps an odd address); on the 68000 a 32 bit access is two bus cycles another bus master may divide. Read and write in one step is refused (`CAS` is not in the shared set). No masking form is provided |
| alignment | volatile word and long accesses must be even (68000: address error); others move byte by byte |
| interrupts | `@interrupt` saves `d0`, `d1`, `a0`, `a1` and ends in `RTE`; its pointer parameter points at those four words, the exception frame (which differs between the processors) behind them |
| development reports | mask with `MOVE #0x2700,SR` (supervisor state); `runtime_fault_entry` passes no address |
| ColdFire | no `clang` ColdFire target exists on the host: the subset rests on the manual; the object's ELF flags name a 68000, which a ColdFire linker may object to; no ColdFire `MAC`, `EMAC`, hardware divide or later `ISA` is used |
| code | position dependent; every temporary in memory (about as large and slow as the other narrow back ends, or worse) |
| not written | chip descriptions, start up code, vectors, a linker; `--thread-stack-limit=core` (no per core register) |

Test sources `run/m68k_target`, `run/parts/m68k_words`, cases `m68k_*` (not run).
