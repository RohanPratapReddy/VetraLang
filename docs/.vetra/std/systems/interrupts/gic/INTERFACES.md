# interrupts/gic: interfaces

ARM GIC drivers over `RegBus`. The GICv3 CPU interface is a set of system registers: a bus address stands for the encoded register number (op0 << 14 | op1 << 11 | CRn << 7 | CRm << 3 | op2): ICC_PMR_EL1 0xC230, ICC_SGI1R_EL1 0xC65D, ICC_IAR1_EL1 0xC660, ICC_EOIR1_EL1 0xC661, ICC_SRE_EL1 0xC665, ICC_IGRPEN1_EL1 0xC667.

| Source | Functions |
| :--- | :--- |
| `version_two` | `gic_v2_controller_init(&gicd, &gicc, &g)`, `_enable_irq`, `_acknowledge(&gicc, &id, &cpu)`, `gic_v2_is_spurious`, `_end_interrupt`, `_send_sgi` |
| `version_three` | `gic_v3_controller_init(&gicd, &gicr, &sys, &g)`, `_enable_spi`, `_acknowledge_iar1`, `gic_v3_is_spurious`, `_end_interrupt_eoir1`, `_send_sgi` (target list in the ICC_SGI1R field positions), `_send_sgi_all_but_self`, `gic_v3_router_value` |
| `translation` | `Its`, `gic_v3_its_init(&its_bus, &its, queue_pa, pages)`, `_map_device`, `_map_collection`, `_map_event`, `_move_event`, `_sync`; the command queue words are written through a second window (`mem`), completion is CREADR reaching the new write offset |
