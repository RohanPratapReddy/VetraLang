# interrupts/armm: coverage

Status: subset. Vector table builder and VTOR install, PendSV, SysTick over a RegBus (the SCS is memory mapped, so a real target works through a memory window). Not built: NVIC priority grouping (PRIGROUP) and BASEPRI helpers beyond the model in model.vtra.

Module wide table of blockers: `../GAPS.md`.
