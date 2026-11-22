# interrupts/hostsig: coverage

Status: done for the synchronous forms. Blocked: asynchronous handlers (the SA_RESTORER trampoline), per thread masks for other threads, real time signal payloads (siginfo values beyond the signal number).

Module wide table of blockers: `../GAPS.md`.
