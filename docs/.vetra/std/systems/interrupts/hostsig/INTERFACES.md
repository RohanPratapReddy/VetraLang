# interrupts/hostsig: interfaces

Hosted interrupt source: POSIX signals on Linux x86_64 through `$sys_call`. A signal set is a 64 bit word, bit n - 1 stands for signal n; a blocked signal is a masked interrupt line.

| Function | Behaviour |
| :--- | :--- |
| `host_sig_bit`, `host_sigset_add`, `_del`, `_has`, `_first`, `_count` | set algebra |
| `host_sigmask_block`, `_unblock`, `_replace`, `_get`; `host_sigpending` | mask and pending set (SIGKILL and SIGSTOP are never blocked) |
| `host_signal_disposition(sig, 0 or 1, &old)` | default or ignore, own `rt_sigaction` call with a full size old buffer; a handler address is refused |
| `host_signal_raise`, `host_signal_send(pid, sig)` | raise and kill |
| `irq_wait(set, timeout_ns, &sig)` | consumes one pending signal of set; timeout below zero waits without limit; `ERR_INTR_WAIT_TIMEOUT` on expiry |
| `cpu_halt_until_irq(timeout_ns, &sig)` | the hosted halt: returns on the first pending blocked signal |
| `host_signalfd_open(set)`, `_read(fd, &sig)`, `_close` | readable descriptor; `ERR_INTR_QUEUE_EMPTY` when nothing is pending |
