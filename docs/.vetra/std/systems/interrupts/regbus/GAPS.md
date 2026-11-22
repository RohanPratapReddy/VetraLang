# interrupts/regbus: coverage

Status: done. Device files need root and a kernel that exposes them (/dev/mem is limited by STRICT_DEVMEM, /dev/cpu/N/msr by the msr module); a host without them gets ERR_INTR_HOST_CALL_FAILED at open and the tests record the reason on standard error. Not built: 128 bit MSR or wide register reads, DMA mappings.

Module wide table of blockers: `../GAPS.md`.
