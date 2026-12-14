# Tests that were taken out of mvc's tree (2026-12-13)

They are in `.dmp/.vbf/mvc_retired_tests` (not in git; the originals are in the history before the removal of mvc's native output). This list is
the ledger that the pass did not write. The reason for all of them: they drove mvc as a compiler that runs programs and links, which it no
longer does.

Self-driving run tests (`run/`, 35): `arm_state_target`, `avr_cores`, `avr_target`, `avrrc_target`, `boot_formats`, `chips`, `compare_c`,
`cross_targets`, `damaged_input`, `development_findings`, `firmware_checks`, `link_images`, `loongarch_target`, `m68k_target`,
`mcs51_images`, `mips_target`, `msp430_target`, `nano_debug`, `narrow_targets`, `own_assembler`, `own_linker`, `powerpc_target`,
`riscv_float`, `rtos_forms`, `sparc_target`, `system_targets`, `systems_requirements`, `thread_stack_limit`, `toolchain`, `vectors_absent`,
`wasm_target`, `wide_call`, `x86_target`, `xtensa_target`, and the folder `parts/` (three helper modules).

Linker comparison (`link/`): `own_linker_lld.vtra`. Replaced by `tests/vdk/tools/pbc/link/lld_compare.py` (written, not run).

Refusal cases of removed options (`refuse_cases_of_removed_options.txt`, 20): `efi_user`, `binary_user`, `efi_object`, `binary_object`,
`mips_position_independent`, `loongarch_position_independent`, `hexagon_position_independent`, `powerpc_position_independent`,
`m68k_position_independent`, `sparc_position_independent`, `msp430_position_independent`, `avr_linked`, `avr_position_independent`,
`xtensa_linked`, `xtensa_position_independent`, `wasm_linked`, `narrow_position_independent`, `x86_position_independent`, `wasm_linker`,
`system_macos_sections`.

What replaces them: a program is made with `mvc build` then `pbc build`; the tests that keep a purpose should be rewritten as shell or
Vetra tests of that route (`tests/vdk/tools/mvc/run_tests.sh` is the model). None of this was done.
