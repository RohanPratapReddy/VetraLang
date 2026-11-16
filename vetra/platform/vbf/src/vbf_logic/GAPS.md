# vbf_logic: status

Done: the parts listed in INTERFACES.md (smoke tests in `tests/platform/vbf/check_fill.vtra`).
Blocked: vector, atomic and domain operations; per-ABI repr(C); zstd; the canonicalizer; real lowering stages; recompile step bodies.
Open: rigorous tests (overflow boundaries, every layout case against a C oracle), registry numbers for the local error codes.
