# interrupts/pc_hardware: interfaces

Register level drivers over `RegBus` for the PC platform (x86 CPUs). Register maps are quoted in the head comment of each source from the Intel SDM volume 3 chapter 10, the 82093AA and ICH IO-APIC documentation, the IA-PC HPET specification, the PCI Local Bus Specification 3.0 section 6.8.2 and the Intel VT-d specification 4.1.

| Source | Functions |
| :--- | :--- |
| `cpuflags` | `cpu_flags_contains(text, flag)`, `host_cpu_flags_load(&buf)`, `intr_fred_check(text)` |
| `apic` | `Apic` state (`apic_new(&a, x2)`), `apic_reg_read/write`, `apic_icr_send`, `local_apic_start_oneshot_timer`, `_start_periodic_timer`, `_stop_timer`, `_broadcast_nmi_excluding_self`, `_broadcast_tlb_shootdown`, `_send_ipi_physical`, `x2_apic_enable`, `_eoi`, `_send_ipi_logical`, `_send_self_ipi`, `_set_spurious_vector` |
| `ioapic` | `IoApicDev`, `io_apic_map_mmio`, `io_apic_program_gsi` (written masked first, high half before the low half), `io_apic_hw_set_mask` |
| `timers` | `Hpet`, `hpet_map`, `_enable_counter`, `_enable_legacy_replacement`, `_read_counter`, `_periodic`; `pit8254_program_oneshot`; `apic_timer_calibrate`, `apic_timer_hz_from`, `apic_timer_supports_tsc_deadline`, `apic_timer_arm_deadline` |
| `msix` | `MsixCap`, `msi_xtable_attach_pci_cap(cfg, &cap)`, `msix_control_word`, `msix_hw_configure_entry`, `msix_hw_mask_entry` |
| `remap` | `Remapper`, `interrupt_remapper_enable(&bus, &rm, irt_phys, entries_log2, eim)` |
