# spec_ledger: requirements ledger of the memory safety documents

POSIX sh and awk only. Reads `docs/engines/memory-safety.md` and `docs/engines/vmem-compressed-succinct-store-note.md` and writes `docs/engines/ledger/memory_safety.tsv`, `vmem_store.tsv` and `coverage.md`.

Run: `sh spec_ledger.sh -c` (options `-o` output folder, `-d` documents folder, `-v` vetra folder, `-p` previous ledger folder, `-e` ready evidence index). Set `TMPDIR` to a disk folder.

Columns: `id doc section title kind requirement module status test notes`. Ids are `ms:<section>:<n>` and `vs:<section>:<n>`; the previous ledger supplies the ids (key: section, kind, first 100 letters and digits of title and text), a new item takes the next number of its section, an item that vanished from the document stays at the end with the note `retired`. Kinds: api, type, rule, error, diagnostic, table, invariant, algorithm, protocol, test_obligation, open_item. Statuses: built, subset, stub, blocked, not_started, out_of_scope.

Files:
- `extract.awk` one row per table row, list item, normative paragraph, code declaration, note.
- `status.table` curated rules (first match wins) giving module, status, test, notes from evidence; rows of kind api, error, diagnostic, type or test_obligation without a rule get `subset` when `evidence_index.sh` finds the name in code or tests of the folders of `evidence_dirs.list`, all others `not_started`.
- `section_waves.table`, `waves.table` map sections to the build waves of docs/engines; `coverage.sh` writes the counts, percentages and the work list in dependency order.
- Test: `vetra/tests/tools/spec_ledger_test.sh`.

Update procedure after building a part: edit `status.table` (new rule or changed status with the test name), run `spec_ledger.sh -c`, commit both ledgers.
