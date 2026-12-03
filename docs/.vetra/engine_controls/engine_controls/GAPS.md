# engine_controls: coverage and open points

Status values: `done`, `subset` (implemented with the deviations named), `blocked` (needs a compiler feature or a missing specification; nothing invented).

| Specification part | Status | Notes |
| :--- | :--- | :--- |
| dunder conventions, closed registry of 70 entries (names, 16 bit codes of the registry appendix, width class) | done | table copied into `tests/engine_controls/registry.table`; name and code lookup, subsystem nibble, class counts 50, 16, 4 |
| registry element kind, default, range, required flag per entry | subset | kinds and ranges are provisional: the engine documents fix the schema of few entries; defaults of controls with no documented schema are neutral words (`auto`, `host`) or on/off; records are opaque |
| classification (registry, E0805, E0806, E0807, lexer run, not a dunder) | done | order of section 9.2; scope audit E0801..E0803, E0808, export check ERR_MOD_501 and token pasting rules belong to the compiler (`anti_dunder_audit`), not built |
| width law 12, 28, 60 and total byte limits 16, 32, 64 | done | boundary lengths tested; singleton format check |
| legacy ban table (section 4.3) | subset | lower case names of the table; the replacement fix-it text is not produced |
| flat control block (`__name__ <- value;`, keyed tier form) | subset | unsigned decimals, quoted words, on/off, opaque braced records; no `$const` references, no arithmetic folding, no unit suffixes, no tuple or array literals, no `$tierN` names as values |
| duplicate, unknown, type and range rejection | done | 804, 805, 806, 807, 1000; first error stops; offset reported |
| module-local versus root precedence, package-root-only singletons, dependency crates (sections 8.2, 10.2) | blocked | needs the module graph of the compiler driver |
| bootstrap-stage availability (section 10.4, proposed) | blocked | the stage subset is a pending convention |
| `__pipeline__` ring 0 supervisory waitlist evaluation | subset | the waitlist and worker scheduler are built (`vetra/vdk/tools/vetrac/kernels/priority/__pipeline__`: lanes, dependencies, top half, rate limiter, dynamic capacity, scheduler, supervision hooks, signed orders, fallback, routing; ledger `docs/engines/ledger/pipeline.tsv`); `ctl_eval` itself still only requires the binding and does not feed control values to the kernel |
| `__tc_rings__`, `__stackpointer__`, `__vetragot__`, `__mk_*__` value schemas | blocked | schemas live in the engine documents; values are kept as opaque records |
| `$vmem` tier descriptors 0..5, aliases, size strings | subset | binary multiples of 1024 for B..PB; `$tier1_sram` resolves to tier 0 (the device dependent choice is not modelled) |
| address mode and width pairing, partition map (1 to 8 fields adding up to 256 bits) | subset | field names and the compact_64 tag and colour bit positions are not checked |
| policy enumerations, direct I/O, zram codec, tier 0 coherence | done | section 2.4 enumerations |
| boot hot checkpoint zone reservation | subset | the zone must be non-zero and fit tier 5 when checkpoints are on; no document gives its size |
| `__mk_vmem_build_tier_policy_descriptor__`, `__vmem_tier5_nvme_direct_io_partition_table__`, `__vmem_addr_partition_map__` schemas | blocked | no schema in the documents; opaque records |
| anonymous test arena through `$sys_mmap` | blocked | the model makes no system call; no document requires an arena |

Rigorous tests needed later: every legacy name of the ban table, all 70 names in all three modes, malformed block fuzzing (unterminated strings and braces, 64 bit overflow edges), keyed alias forms, every state transition pair of the startup machine, a differential check against the compiler pass that evaluates controls once it exists, and the contract and mutation layers of the module gate.
