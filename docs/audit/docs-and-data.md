# Documents, data and work that is not in git

## Design only (nothing implemented unless the compiler history says so)
- Lowering of C/C++, Java, JavaScript, TypeScript, Go, Ruby and Python: `docs/platform/vdk/translational/`. Words are hand written and unverified. The proposed operation
  sub-domains, operand layouts and error ranges differ between languages and need one shared set; classifier `0x25` conflicts.
- Bypass tags: `docs/conventions/bare-metal-bypass.md` and companions (the compiler work for them is in `ee88eed1`; coverage not audited here).
- Sync tags: `docs/conventions/sync-regions.md` and companions. Not implemented; 19 open questions in its section 18.
- VNDI: `docs/platform/vndi/`.

## Only on the original machine
| Item | State |
| :--- | :--- |
| `tests/vetrac`, `tests/vdk/kernels` (about 4.6 MB) | kept out of git on purpose; needed for the compiler and kernel test layers |
| `_base/math/kernel/*.vtra` (1,060 lines) | uncommitted; `real` and `cplx` compiled once, `poly` and `modular` never |
| `docs/std/ledger` (22 edited files) | uncommitted, awaiting owner review |
| `.dmp/.adv-math/` (142 workbooks, 74 MB) | ignored by git; manifest inside |
| compiler edits in progress | uncommitted until the compiler agent commits them |

## Ledger caveats
Done 2026-12-04 (owner decision): the 56,333 rows named below are back on their committed `vetra_module`; 51,783 ledger rows keep a new one. The ledger stays
uncommitted. The 13 files as they were before are in `/root/vetra_backups/ledger-2026-12-04/` on the original machine.

The uncommitted ledger edits set a new `vetra_module` on 108,116 rows: 233 verified by name, 26,793 by package or overlap evidence, 81,090 by family folder only (56,333 of
those point to folders that define none of the old names; reverting those was recommended). The new library is not the old one moved: 1,046 of 35,042 names carry over.

## Math workbooks
In the original `derivatives.xlsx`, where its generator found no clean equation it filled `name(x)` and `d/dx[name(x)]`: 11,831 of 48,961 rows from `derivatives.md`. The
regenerated copy keeps the source text. Seed row 15 differs (`f( C + x)` generated, `f( C * x)` in the file). Cut off table rows: `inv-fourier-transforms.md` lines 173, 221,
643 and `inv-laplace-transforms.md` line 138.
