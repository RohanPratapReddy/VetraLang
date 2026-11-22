# interrupts/pc_hardware: coverage

Status: subset. Complete register protocols for the local APIC (both modes), IO-APIC, HPET, PIT, MSI-X, VT-d enable. Not built: the VT-d interrupt remapping table entries and invalidation queue (the in memory IRTE model covers allocation), HPET 32 bit counter wrap handling in periodic mode, x2APIC cluster id derivation from CPUID, the AMD-Vi remapping unit. The cpuid instruction is not available: feature flags come from /proc/cpuinfo.

Module wide table of blockers: `../GAPS.md`.
