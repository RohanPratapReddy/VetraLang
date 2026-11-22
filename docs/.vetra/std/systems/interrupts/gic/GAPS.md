# interrupts/gic: coverage

Status: subset. GICv2, GICv3 distributor, redistributor wake and the ITS command set used by drivers (MAPD, MAPC, MAPTI, MOVI, SYNC) run against a RegBus. Blocked on hardware: the ICC system registers need the mrs and msr instructions (no intrinsic), so the CPU interface runs on the simulated bus only. Not built: LPI property and pending tables, GICv4 virtual interrupts, redistributor per CPU PPI configuration.

Module wide table of blockers: `../GAPS.md`.
