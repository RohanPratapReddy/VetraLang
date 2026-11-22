# interrupts/regbus: interfaces

`RegBus` is the one register access bridge of every controller driver. Kind 0 is a simulated register file: a sparse table of 96 addresses, a 64 entry write log, and per register options (`regbus_sim_autoinc` makes a free running counter, `regbus_sim_readonly` ignores writes, `regbus_sim_alias` makes a register read as another one). Kind 1 is a device file opened with `regbus_device_open(&bus, path, base)` and accessed with the pread and pwrite system calls at `base + address`, so MMIO (`/dev/mem`, base = physical address), MSRs (`/dev/cpu/N/msr`, address = MSR number) and port I/O (`/dev/port`, address = port) need no pointer dereference.

| Function | Behaviour |
| :--- | :--- |
| `regbus_read(&bus, addr, width, &out)`, `regbus_write(&bus, addr, width, value)` | width 1, 2, 4 or 8; status 0, `ERR_INTR_ARGUMENT_INVALID` (width), `ERR_INTR_NOT_INITIALIZED` (closed), `ERR_INTR_BUS_IO_FAILED` (short transfer, full simulation table) |
| `regbus_update(&bus, addr, width, mask, value)` | read modify write of the bits in mask |
| `regbus_device_open`, `regbus_close` | `ERR_INTR_HOST_CALL_FAILED` when the file cannot be opened (read write first, then read only) |
| `regbus_sim_new`, `_preset`, `_peek`, `_autoinc`, `_readonly`, `_alias`, `regbus_log_count`, `_log_addr`, `_log_value`, `_log_clear` | simulation and inspection |
