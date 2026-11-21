# Diagnostic sub-module of errors (code: vetra/std/core/errors/diagnostic): built parts and blockers

| Part | Status | Notes |
| :--- | :--- | :--- |
| traceback formatting | done | `diag_format_frame`, `diag_format_frames` (limits, repeat collapse, captured locals), `diag_format_exception` with chains |
| `source_line` | done | `diag_source_line`: linecache.getline over a file (LF, CR LF, CR) |
| `frame_tables` | done | `diag_extract_tb`, `diag_extract_stack` (positive limit: first N for a traceback, newest N for a stack), `diag_walk_tb`, `diag_walk_stack`, `diag_clear_frames`, `diag_fill_lines` over caller frame tables |
| `print_exception` | done | `diag_print_exception`, `diag_format_exc_current`, `diag_print_exc` (current error or `NoneType: None`) to a descriptor |
| `warn_emit` | done | `diag_showwarning`, `diag_warn` (stacklevel over a frame table, filters, once and module registries), `diag_deprecated_warn`, `diag_warn_unawaited` |
| `fault_injection` | done | `diag_inject_segv`, `diag_inject_abort`, `diag_inject_fpe`, `diag_inject_stack_overflow`: real signals and a real guard page fault, tested in forked children |
| faulthandler handlers | blocked | `enable` with a native handler, `register`, `unregister`, `dump_traceback_later` and the native stack dump: the system interface offers `rt_sigaction` with the default or ignore disposition only (a handler needs `SA_RESTORER` and an alternate stack, see docs/std/language-feature-requests.md); the enable state, header, dump text and argument checks are built |
| live frame capture | blocked | the running program's own frames are not readable (no frame or register access): the tables are filled by the caller |
