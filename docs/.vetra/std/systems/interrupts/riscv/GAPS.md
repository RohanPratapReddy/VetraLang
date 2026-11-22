# interrupts/riscv: coverage

Status: subset. PLIC, CLINT, AIA IMSIC and APLIC register protocols run against a RegBus. Blocked on hardware: the IMSIC needs csrr and csrw (no intrinsic), simulated bus only. Not built: APLIC MSI address configuration registers (mmsiaddrcfg), delegation to child domains, IMSIC guest interrupt files beyond the address computation.

Module wide table of blockers: `../GAPS.md`.
