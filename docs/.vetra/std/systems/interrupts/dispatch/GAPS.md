# interrupts/dispatch: coverage

Status: subset. See the module table of blockers: cooperative worker ring instead of an OS thread, expression closures only, no unwinding for real faults, blocking forms instead of `$handle`. The IPI service, NMI watchdog and affinity manager are in process models of the per CPU state (they do not drive an interrupt controller; the controller drivers of pc_hardware, gic and riscv do that).

Module wide table of blockers: `../GAPS.md`.
