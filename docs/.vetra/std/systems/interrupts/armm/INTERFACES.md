# interrupts/armm: interfaces

Cortex-M system control space over `RegBus` (SCS addresses 0xE000E000 and up).

| Source | Functions |
| :--- | :--- |
| `vector_table` | `IvtBuilder`, `ivt_builder_new(&b, count)`, `_set_stack_top`, `_register_slot` (Thumb bit required), `_alignment` (power of two of at least 128 bytes covering the table), `ivt_builder_install_vector_base(&scs, &mem, &b, base)` (table words first, VTOR second) |
| `system` | `arm_nvic_trigger_pendsv(&scs)`, `cortex_msys_tick_configure(&scs, reload, core_clock, tickint)` (reload is the 24 bit RELOAD register value), `cortex_msys_tick_current_value` |
