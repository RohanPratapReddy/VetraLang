# vetragot progress (2026-12-02)

## done
- modules: core, got, plane, exec, residency, controller, ports, adapters, kernel (registry binding), vpi
- ledger docs/engines/ledger/vetragot.tsv (82 rows, all tested), decisions vetragot-decisions.md (18)
- tests (not committed) tests/vdk/kernels/vetragot: 17 programs incl. t_kernel (registry boot, dispatch, apply_config), t_compress (rANS stage), t_int_hooks (controller hook shapes, signals, orders), t_int_vmem (vmem bridge + unit + table, adapters in the real slots)
- suite on /root/.tmp/compl_stable: 17/17 (runner /root/.tmp/vgp/runall.sh); no regression vs compl_v39
- commits 4b49911f, 81f56b9d, 23dcab39, a5e914d3 (pushed, staging)

## decisions
see vetragot-decisions.md (privilege lattice, rANS via vmem store, transfer semantics, registry repair)

## parked
- the controller bridge (vctrl/bridge.vtra, user layer calling ring0 modules) must import ports::port_* instead of plane::sup_*; the vmem bridge should bind adapters::ad_* with vm_adapter_got_replace (only rotate is real today)
- pipeline has no adapter section yet (routing.vtra part 5 absent): nothing to wire from this side
- hypercompression beyond the store codecs: none missing
