# Diagnostics module: status per section of std-diagnostics-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 traceback functions | subset | format_list, format_tb, format_exception, format_exception_only, format_exc empty form over caller frames; extract, walk, clear_frames, source_line blocked (runtime frames, lang_services) |
| 3.1 FrameSummary | subset | four fields; no columns, no locals |
| 3.2 StackSummary | subset | limit and repeat collapse; no colorize |
| 3.3 TracebackException | subset | cause and context chain; no exception groups, notes, syntax error fields |
| 4.1 categories, filters, actions | done | fourteen categories (flat hierarchy under Warning), defaults, filter table |
| 4.2 functions | subset | filterwarnings, simplefilter, resetwarnings, -W option parse, decision with once, module, default registries, formatwarning; warn, showwarning, deprecated blocked (call stack, output) |
| 4.3 classes | subset | `catch_warnings` as enter and exit over a saved table; WarningMessage not built |
| 5 faulthandler | subset | state, header and dump text, timeout and signal checks; handlers, timers, native stack, injection are stubs |
| 6 error band | subset | numbers PENDING in the doc; 14610..14622 taken here |
| tests | later | repeat collapse boundaries, chain depth, filter order, once registry, option parse errors |
