#!/bin/sh
# spec_ledger_test.sh : the requirements ledger tool (platform/vdk/tools/spec_ledger) on small fixture documents (extraction kinds, ids, determinism, append only ids,
# retired rows, status filling, coverage arithmetic) and the committed ledgers of docs/engines/ledger (header, 10 columns, unique ids, vocabulary, id format).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init spec_ledger
SL=$TOOLS/../platform/vdk/tools/spec_ledger
[ -d "$SL" ] || SL=$VETRA/platform/vdk/tools/spec_ledger
LEDGER=$VETRA/../docs/engines/ledger
KINDS=" api type rule error diagnostic table invariant algorithm protocol test_obligation open_item "
STATUSES=" built subset stub blocked not_started out_of_scope "
HDR=$(printf 'id\tdoc\tsection\ttitle\tkind\trequirement\tmodule\tstatus\ttest\tnotes')
validate() {   # validate FILE NAME
    f=$1; n=$2
    if [ "$(head -1 "$f")" = "$HDR" ]; then t_pass "$n/header"; else t_fail "$n/header" "header differs"; fi
    t_assert_eq "$n/columns" "$(awk -F'\t' 'NR > 1 && NF != 10 { c++ } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/unique_ids" "$(awk -F'\t' 'NR > 1 { if ($1 in s) c++; s[$1] = 1 } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/id_format" "$(awk -F'\t' 'NR > 1 && $1 !~ /^(ms|vs):[0-9]+(\.[0-9]+)*:[0-9]+$/ { c++ } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/kind_vocabulary" "$(awk -F'\t' -v ok="$KINDS" 'NR > 1 && index(ok, " " $5 " ") == 0 { c++ } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/status_vocabulary" "$(awk -F'\t' -v ok="$STATUSES" 'NR > 1 && index(ok, " " $8 " ") == 0 { c++ } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/nonempty_key" "$(awk -F'\t' 'NR > 1 && ($1 == "" || $3 == "" || $5 == "" || ($4 == "" && $6 == "")) { c++ } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/built_has_test" "$(awk -F'\t' 'NR > 1 && $8 == "built" && $9 == "" { c++ } END { print c + 0 }' "$f")" 0
}
mkdocs() {   # mkdocs DIR EXTRA_ROW
    mkdir -p "$1"
    {
        printf '# TITLE\n\n## Table of Contents\n- skipped\n\n# 1. FIRST\n\n## 1.1 Rules\n\n'
        printf '| Symbol | Signature | Exec |\n| :--- | :--- | :---: |\n| `vmem_alloc` | `$fn:"vmem_alloc"(usize n) -> int64` | COMPUTE |\n%s\n\n' "$2"
        printf '1. **Never** trust a length.\n2. A plain item.\n\nThe engine MUST reject a bad tier.\n\n'
        printf '```vetra\n$fn:"slot"(usize i) -> int64 {\n    $ret 0;\n}\n$enum: E : uint16 {\n    ERR_VMEM_X = 8340,\n    ERR_VMEM_Y,\n}\n```\n\n'
        printf '## 1.2 Codes\n\n| Code | Name | Trigger |\n| :-- | :-- | :-- |\n| `E8301` | `Stale` | dereference after free |\n\n'
        printf '> **PENDING CONVENTION (R2-B1-01)**: names a number.\n\n### 1.2.1 Open items\n\n| Id | Item |\n| :-: | :-- |\n| OI-1 | nothing yet |\n'
    } > "$1/memory-safety.md"
    printf '# NOTE\n\n## 1. Core\n\n1. **Every length is checked.**\n' > "$1/vmem-compressed-succinct-store-note.md"
}
EV=$T_DIR/evidence; printf 'vmem_alloc\tplatform/vvm/memory/store.vtra\n' > "$EV"
mkdocs "$T_DIR/d1" '| `vmem_free` | `$fn:"vmem_free"(h) -> int64` | COMPUTE |'
t_exec sh "$SL/spec_ledger.sh" -o "$T_DIR/o1" -d "$T_DIR/d1" -e "$EV" -c
t_assert_rc fixture_run 0
for f in memory_safety vmem_store; do validate "$T_DIR/o1/$f.tsv" "fixture_$f"; done
M=$T_DIR/o1/memory_safety.tsv
kindcount() { awk -F'\t' -v k="$1" 'NR > 1 && $5 == k { c++ } END { print c + 0 }' "$M"; }
t_assert_eq fixture_api_rows "$(kindcount api)" 3
t_assert_eq fixture_type_rows "$(kindcount type)" 1
t_assert_eq fixture_error_rows "$(kindcount error)" 3
t_assert_eq fixture_open_item_rows "$(kindcount open_item)" 2
t_assert_eq fixture_toc_skipped "$(awk -F'\t' 'NR > 1 && $6 ~ /skipped/ { c++ } END { print c + 0 }' "$M")" 0
t_assert_eq fixture_rule_rows "$(kindcount rule)" 3
t_assert_eq fixture_evidence_status "$(awk -F'\t' '$4 == "vmem_alloc" && $5 == "api" { print $8 " " $7 }' "$M")" "subset platform/vvm/memory/operations/store"
t_assert_eq fixture_unknown_name_not_started "$(awk -F'\t' '$4 == "vmem_free" { print $8 }' "$M")" not_started
t_assert_eq fixture_rule_row_not_started "$(awk -F'\t' '$5 == "rule" && $8 != "not_started" { c++ } END { print c + 0 }' "$M")" 0
# determinism
t_exec sh "$SL/spec_ledger.sh" -o "$T_DIR/o2" -d "$T_DIR/d1" -e "$EV" -c
for f in memory_safety.tsv vmem_store.tsv coverage.md; do t_assert_cmp "determinism/$f" "$T_DIR/o1/$f" "$T_DIR/o2/$f"; done
# append only: a new row in front keeps every old id, takes the next number of its section
mkdocs "$T_DIR/d2" '| `vmem_new` | `$fn:"vmem_new"() -> int64` | COMPUTE |
| `vmem_free` | `$fn:"vmem_free"(h) -> int64` | COMPUTE |'
t_exec sh "$SL/spec_ledger.sh" -o "$T_DIR/o1" -d "$T_DIR/d2" -p "$T_DIR/o1" -e "$EV"
t_assert_rc append_run 0
t_assert_eq append_old_ids_kept "$(awk -F'\t' 'FNR == NR { id[$4 SUBSEP $5] = $1; next } ($4 SUBSEP $5) in id && id[$4 SUBSEP $5] != $1 { c++ } END { print c + 0 }' "$T_DIR/o2/memory_safety.tsv" "$T_DIR/o1/memory_safety.tsv")" 0
t_assert_eq append_new_id "$(awk -F'\t' '$4 == "vmem_new" { print $1 }' "$T_DIR/o1/memory_safety.tsv" | sed 's/:[0-9]*$//')" "ms:1.1"
t_assert_eq append_new_id_is_last_number "$(awk -F'\t' '$3 == "1.1" { m = $1; sub(/^.*:/, "", m); if (m + 0 > mx) mx = m + 0; if ($4 == "vmem_new") nw = m + 0 } END { print (nw == mx) }' "$T_DIR/o1/memory_safety.tsv")" 1
# retired: a row that vanished stays with its id
mkdocs "$T_DIR/d3" ''
t_exec sh "$SL/spec_ledger.sh" -o "$T_DIR/o1" -d "$T_DIR/d3" -p "$T_DIR/o1" -e "$EV"
t_assert_eq retired_rows_kept "$(awk -F'\t' '$4 == "vmem_new" && $10 ~ /retired/ { c++ } END { print c + 0 }' "$T_DIR/o1/memory_safety.tsv")" 1
validate "$T_DIR/o1/memory_safety.tsv" fixture_after_retire
# coverage arithmetic: total row count of coverage.md equals the ledgers
rows=$(( $(wc -l < "$T_DIR/o2/memory_safety.tsv") - 1 + $(wc -l < "$T_DIR/o2/vmem_store.tsv") - 1 ))
t_assert_eq coverage_total_rows "$(awk -F'|' '/^\| \*\*total\*\*/ { gsub(/ /, "", $3); print $3; exit }' "$T_DIR/o2/coverage.md")" "$rows"
# the committed ledgers
if [ -z "${T_QUICK:-}" ] && [ -d "$LEDGER" ]; then
    validate "$LEDGER/memory_safety.tsv" memory_safety
    validate "$LEDGER/vmem_store.tsv" vmem_store
    t_assert_eq committed_docs_in_sync "$(awk -F'\t' 'NR > 1 && $10 !~ /retired/ { c++ } END { print c + 0 }' "$LEDGER/memory_safety.tsv")" "$(awk -F'\t' -v prefix=ms -v doc=memory-safety.md -f "$SL/extract.awk" "$VETRA/../docs/engines/memory-safety.md" | wc -l | tr -d ' ')"
fi
t_summary
