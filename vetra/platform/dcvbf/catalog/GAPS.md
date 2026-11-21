# dcvbf_catalog: status

| Item | Status |
| :--- | :--- |
| identification of a DCVBF entity, alternatives (RALT), derivative source (RDER) | done |
| module without the pure subset | the hash recorded in RALT (flags 7) is used; other flags are not mapped |
| recompile check of the returned alternatives | left to `dcv_alt_recompile` (needs the front end) |
| cross check RALT against SEMH and RDER against GRAD | only the RALT hash against the recomputed hash is checked |
