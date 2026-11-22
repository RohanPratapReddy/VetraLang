# interrupts/riscv: interfaces

RISC-V controller drivers over `RegBus`; the IMSIC reaches its registers through the indirect CSRs siselect (0x150) and sireg (0x151), stopei is 0x15C (a bus address stands for a CSR number). The identity number is the priority of an IMSIC interrupt, so `riscv_imsic_enable_id` has no priority argument.

| Source | Functions |
| :--- | :--- |
| `plic` | `PlicHw`, `riscv_plic_init(&bus, &p, sources, context)`, `riscv_plic_hw_enable_source`, `_disable_source`, `_set_threshold`, `_claim`, `_complete` (the `Plic` model functions of `model` keep their names) |
| `clint` | `ClintHw`, `riscv_clint_init`, `_set_timer_cmp`, `_raise_ipi`, `_clear_ipi`, `_read_time` |
| `aia` | `Imsic`, `riscv_imsic_init`, `_enable_id`, `_claim`, `riscv_imsic_eiid_of`, `riscv_imsic_msi_address(base, hart, guest)`; `Aplic`, `riscv_aplic_init`, `_set_domain_mode` (0 direct, 1 MSI), `_configure_source` |
