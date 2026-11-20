# dcvbf_logic: status

Done: the parts listed in INTERFACES.md (smoke tests in `tests/platform/dcvbf/check_fill.vtra`).
Blocked: the AEAD cipher, key hierarchy and wraps, the DCVM byte layout, seal binding, the front end for the recompile input.
Open: rigorous tests; the DCVM feature bit mask (`recovery_features` above bit 8 refused) must be checked against doc 17.
