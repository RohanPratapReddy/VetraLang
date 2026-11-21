# stub_audit: the repeatable stub and placeholder audit

Code: `vetra/platform/vdk/tools/stub_audit/` (POSIX sh, awk, grep, find; no other language). Result and method: `docs/.vetra/stubs-and-placeholders.tsv` and `docs/.vetra/stubs-and-placeholders.md`.

## Run

    sh vetra/platform/vdk/tools/stub_audit/run_audit.sh [-r VETRA] [-d DOCS] [-o OUTDIR]
    sh vetra/platform/vdk/tools/stub_audit/selftest.sh      # 8 known-answer checks on a miniature tree

`run_audit.sh` is read-only on the repository, keeps its scratch in `OUTDIR/work` (default `$TMPDIR/stub_audit_out`, set `TMPDIR=/root/.tmp/...`, never a RAM disk), and writes `stubs-and-placeholders.tsv`, `counts.txt` and the raw finding file of every scanner under `OUTDIR/raw/`. A full run takes about 90 seconds. To refresh the committed table, run it and copy `OUTDIR/stubs-and-placeholders.tsv` to `docs/.vetra/`.

## Scanners (one finding file each, columns `path line symbol kind severity method detail`)

| File | Method |
| :--- | :--- |
| `fn_scan.awk` | parses every `$fn` of every `.vtra` (name, parameters, body size, flags: constant return, forwarder, unused parameters, stub identifier) |
| `fn_classify.awk`, `fn_stubnames.awk` | function findings: sole stub or unsupported answers, stub files, partial stubs, forwarders to a stub |
| `fn_extra.awk` | fixed value regardless of parameters, always-ok verifiers, passthrough codecs, transitive forwarders |
| `fn_focus.awk` | stub-named files: two-way fixed answers, bodies that only return zero |
| `scan_text.sh`, `scan_extra.sh` | text patterns over every source type (markers, claim words, stand-in wording), archetype modules without method bodies, scripts that swallow failures |
| `scan_errors.sh` | error constants named not implemented / unsupported / nosys with their call-site counts, message strings that say not built |
| `scan_docs.sh`, `doc_names.awk` | claims in `docs/.vetra/**` (GAPS, INTERFACES, README ...) and documented function names with no definition |
| `scan_ledgers.sh` | std and engine ledger rows (stub, blocked, subset, not started, partial), handler table todo rows, pending rungs, unresolved compiler requests |
| `scan_tests.sh`, `scan_pass4.sh` | empty expectations, tests that pin stub answers, runners that never configure the interpreter path, host-tool skips, folders without oracle files, waiver lists, support request tables |
| `scan_structure.sh` | `layout.allow` MISSING rows, empty folders, dictionary targets with fewer lowering files, stub-named files, non-ok dictionary rows; real test doubles go to a separate list |
| `export_check.awk` | names in `$export` lists that no file defines |
| `merge.awk`, `merge.sh` | merge, area, doc reference, state (open or in_flight), ids |

The audit does not report on its own folder. States: `in_flight` marks compression, `vgr_gradient_store`, front end and compiler paths (and the tests, docs and ledger rows of those areas): other agents are building there.
