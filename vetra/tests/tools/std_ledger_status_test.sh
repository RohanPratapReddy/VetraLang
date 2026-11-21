#!/bin/sh
# std_ledger_status_test.sh : the status tool of the std ledger (platform/vdk/tools/std_ledger/status_fill.sh) on a small fixture tree (export lists, parts, GAPS.md, tests, out of scope rules),
# determinism, "no status without evidence", column integrity, and the committed ledgers of docs/std/ledger (statuses, evidence notes, sample rows, reports).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init std_ledger_status
SL=$TOOLS/../platform/vdk/tools/std_ledger
[ -d "$SL" ] || SL=$VETRA/platform/vdk/tools/std_ledger
LEDGER=$VETRA/../docs/std/ledger
STATUSES=" unmapped built subset stub blocked out_of_scope "
TAB=$(printf '\t')

# --- fixture: a std tree with one module, its tests and a ledger of eight rows ---
F=$T_DIR/fx; mkdir -p "$F/std/mod" "$F/tests/mod" "$F/docs"
cat > "$F/std/mod/vpi.vtra" <<'EOT'
$lang: 1;
$module: part;
$export: { mod_known, mod_untested, mod_stubfn };
EOT
cat > "$F/std/mod/part.vtra" <<'EOT'
$lang: 1;
$fn:"mod_known"(int64 x) -> int64 { $ret x; }
$fn:"mod_untested"(int64 x) -> int64 { $ret x; }
$fn:"mod_hidden"(int64 x) -> int64 { $ret x; }
$fn:"mod_stubfn"() -> int64 { $ret ERR_MOD_NOT_IMPLEMENTED; }
EOT
cat > "$F/std/mod/GAPS.md" <<'EOT'
# mod: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| `mod_future` | blocked | blocked-by-rung 2f (floats) |
| `mod_gone` | out of scope | by design |
EOT
printf '$lang: 1;\n$fn:"main"() -> int64 { $ret mod_known(1); }\n' > "$F/tests/mod/case.vtra"
HDR=$(printf 'id\tlanguage\tunit\tname\tkind\tsignature\tarity\tarea\tvetra_module\tvetra_name\tstatus\ttest\tnotes')
row() { printf 'python:%s:%s\tpython\t%s\t%s\tfunction\t%s()\t0\ttext\tmod\t\t%s\t\tsource=fixture\n' "$1" "$2" "$1" "$2" "$2" "$3"; }
{
    echo "$HDR"
    row mod mod_known unmapped
    row mod mod_untested built
    row mod mod_hidden unmapped
    row mod mod_stubfn unmapped
    row mod mod_future unmapped
    row mod mod_gone unmapped
    row mod mod_nothing built
    row tkinter Tk unmapped
} > "$F/fx.tsv"
cp "$F/fx.tsv" "$F/in.tsv"
t_exec sh "$SL/status_fill.sh" -R -s "$F/std" -g "$F/std" -t "$F/tests" -d "$F/docs" "$F/fx.tsv"
t_assert_rc fixture_runs 0
st() { awk -F'\t' -v id="python:mod:$1" '$1 == id { print $11 }' "$F/fx.tsv"; }
t_assert_eq fixture_exported_and_tested_is_built "$(st mod_known)" built
t_assert_eq fixture_exported_without_test_is_subset "$(st mod_untested)" subset
t_assert_eq fixture_defined_not_exported_is_subset "$(st mod_hidden)" subset
t_assert_eq fixture_registered_stub_is_stub "$(st mod_stubfn)" stub
t_assert_eq fixture_checklist_blocked "$(st mod_future)" blocked
t_assert_eq fixture_checklist_out_of_scope "$(st mod_gone)" out_of_scope
t_assert_eq fixture_no_evidence_is_unmapped_even_if_input_says_built "$(st mod_nothing)" unmapped
t_assert_eq fixture_rule_out_of_scope "$(awk -F'\t' '$3 == "tkinter" { print $11 }' "$F/fx.tsv")" out_of_scope
t_assert_eq fixture_test_column "$(awk -F'\t' '$4 == "mod_known" { print $12 }' "$F/fx.tsv")" mod/case.vtra
t_assert_eq fixture_vetra_name "$(awk -F'\t' '$4 == "mod_known" { print $10 }' "$F/fx.tsv")" mod_known
t_assert_eq fixture_no_test_note "$(awk -F'\t' '$4 == "mod_untested" && $13 ~ /vstat=export-no-test/ { print "yes" }' "$F/fx.tsv")" yes
t_assert_eq fixture_blocked_reason_kept "$(awk -F'\t' '$4 == "mod_future" && $13 ~ /vwhy=.*blocked-by-rung 2f/ { print "yes" }' "$F/fx.tsv")" yes
t_assert_eq fixture_columns "$(awk -F'\t' '{ if (NF != 13) c++ } END { print c + 0 }' "$F/fx.tsv")" 0
t_assert_eq fixture_ids_and_order_kept "$(cut -f1 "$F/fx.tsv" | md5sum)" "$(cut -f1 "$F/in.tsv" | md5sum)"
t_assert_eq fixture_columns_one_to_eight_kept "$(cut -f1-8 "$F/fx.tsv" | md5sum)" "$(cut -f1-8 "$F/in.tsv" | md5sum)"
t_assert_eq fixture_built_has_test_and_name "$(awk -F'\t' '$11 == "built" && ($12 == "" || $10 == "") { c++ } END { print c + 0 }' "$F/fx.tsv")" 0
cp "$F/fx.tsv" "$F/run1.tsv"
t_exec sh "$SL/status_fill.sh" -R -s "$F/std" -g "$F/std" -t "$F/tests" -d "$F/docs" "$F/fx.tsv"
t_assert_cmp fixture_second_run_identical "$F/run1.tsv" "$F/fx.tsv"
# without the test file the built row degrades to subset (no status upgrade without evidence)
rm -f "$F/tests/mod/case.vtra"; printf '$lang: 1;\n' > "$F/tests/mod/empty.vtra"
t_exec sh "$SL/status_fill.sh" -R -s "$F/std" -g "$F/std" -t "$F/tests" -d "$F/docs" "$F/fx.tsv"
t_assert_eq fixture_no_test_no_built "$(st mod_known)" subset
t_assert_eq fixture_no_test_column_empty "$(awk -F'\t' '$4 == "mod_known" { print $12 }' "$F/fx.tsv")" ""
# without the definition it is unmapped again
rm -f "$F/std/mod/part.vtra"; printf '$lang: 1;\n' > "$F/std/mod/part.vtra"
t_exec sh "$SL/status_fill.sh" -R -s "$F/std" -g "$F/std" -t "$F/tests" -d "$F/docs" "$F/fx.tsv"
t_assert_eq fixture_no_definition_no_subset "$(st mod_known)" unmapped
t_assert_eq fixture_name_column_cleared "$(awk -F'\t' '$4 == "mod_known" { print $10 }' "$F/fx.tsv")" ""
t_assert_eq fixture_module_restored "$(awk -F'\t' '$4 == "mod_known" { print $9 }' "$F/fx.tsv")" mod
# the dry run writes nothing
cp "$F/in.tsv" "$F/dry.tsv"
t_exec sh "$SL/status_fill.sh" -n -s "$F/std" -g "$F/std" -t "$F/tests" -d "$F/docs" "$F/dry.tsv"
t_assert_rc dry_run 0
t_assert_cmp dry_run_writes_nothing "$F/in.tsv" "$F/dry.tsv"
t_exec sh "$SL/status_fill.sh" -R "$F/nonexistent.tsv"
t_assert_rc missing_file_refused 2

# --- committed ledgers ---
if [ -f "$LEDGER/c.tsv" ] && [ -f "$LEDGER/coverage.md" ]; then
    for f in "$LEDGER"/*.tsv; do
        case $f in */pdf_inventory.tsv) continue ;; esac
        b=$(basename "$f" .tsv)
        t_assert_eq "committed_${b}_columns" "$(awk -F'\t' 'NR > 1 && NF != 13 { c++ } END { print c + 0 }' "$f")" 0
        t_assert_eq "committed_${b}_status_vocabulary" "$(awk -F'\t' -v ok="$STATUSES" 'NR > 1 && index(ok, " " $11 " ") == 0 { c++ } END { print c + 0 }' "$f")" 0
        t_assert_eq "committed_${b}_built_has_evidence" "$(awk -F'\t' 'NR > 1 && $11 == "built" && ($12 == "" || $10 == "" || $13 !~ /vstat=export-test/) { c++ } END { print c + 0 }' "$f")" 0
        t_assert_eq "committed_${b}_subset_has_evidence" "$(awk -F'\t' 'NR > 1 && $11 == "subset" && $13 !~ /vstat=/ { c++ } END { print c + 0 }' "$f")" 0
        t_assert_eq "committed_${b}_unmapped_has_no_test" "$(awk -F'\t' 'NR > 1 && $11 == "unmapped" && $12 != "" { c++ } END { print c + 0 }' "$f")" 0
        t_assert_eq "committed_${b}_out_of_scope_has_reason" "$(awk -F'\t' 'NR > 1 && $11 == "out_of_scope" && $13 !~ /vstat=(rule-oos:|gaps-oos)/ { c++ } END { print c + 0 }' "$f")" 0
    done
    t_assert_eq committed_ids_unique_across_files "$(for f in "$LEDGER"/*.tsv; do case $f in */pdf_inventory.tsv) continue ;; esac; awk -F'\t' 'FNR > 1 { print $1 }' "$f"; done | sort | uniq -d | wc -l)" 0
    # sample rows: a known built function, a known stub, a known unmapped one
    t_assert_eq sample_built_c_strlen "$(awk -F'\t' '$1 == "c:string.h:strlen" { print $11 "/" $10 }' "$LEDGER/c.tsv")" built/c_strlen
    t_assert_eq sample_blocked_c_fopen "$(awk -F'\t' '$1 == "c:stdio.h:fopen" { print $11 }' "$LEDGER/c.tsv")" blocked
    t_assert_eq sample_stub_python_tomllib "$(awk -F'\t' '$1 ~ /^python:tomllib:/ && $11 == "stub" { c++ } END { print (c > 0) }' "$LEDGER/python.tsv")" 1
    t_assert_eq sample_unmapped_java "$(awk -F'\t' '$1 == "java:java.util:ArrayList.add" { print $11 }' "$LEDGER/java.tsv")" unmapped
    t_assert_eq sample_out_of_scope_tkinter "$(awk -F'\t' '$3 == "tkinter" && $11 != "out_of_scope" { c++ } END { print c + 0 }' "$LEDGER/python.tsv")" 0
    # reports
    grep -q '^## Per language$' "$LEDGER/coverage.md" && t_pass coverage_has_language_table || t_fail coverage_has_language_table "section missing"
    grep -q '^## Top 50 units by unmapped rows$' "$LEDGER/coverage.md" && t_pass coverage_has_top_units || t_fail coverage_has_top_units "section missing"
    grep -q '^## Rows claimed per Vetra module$' "$LEDGER/coverage.md" && t_pass coverage_has_modules || t_fail coverage_has_modules "section missing"
    t_assert_eq coverage_top_units_count "$(awk '/^## Top 50 units/ { on = 1; next } /^## / { on = 0 } on && /^\| [a-z]/ && !/^\| Language/ { c++ } END { print c + 0 }' "$LEDGER/coverage.md")" 50
    t_assert_eq counts_match_ledgers "$(awk -F'\t' 'NR > 1 { s += $4 } END { print s }' "$LEDGER/reports/status_counts.tsv")" "$(for f in "$LEDGER"/*.tsv; do case $f in */pdf_inventory.tsv) continue ;; esac; awk -F'\t' 'FNR > 1' "$f"; done | wc -l | tr -d ' ')"
    DOC=$VETRA/../docs/std
    [ -f "$DOC/language-feature-requests.md" ] && t_pass feature_requests_exists || t_fail feature_requests_exists "docs/std/language-feature-requests.md missing"
    [ -f "$DOC/migration-plan.md" ] && t_pass migration_plan_exists || t_fail migration_plan_exists "docs/std/migration-plan.md missing"
    grep -q '^### Compiler agent$' "$DOC/language-feature-requests.md" && t_pass feature_requests_agent_sections || t_fail feature_requests_agent_sections "compiler section missing"
    # the generators are deterministic
    t_exec sh "$SL/feature_requests.sh" -o "$T_DIR/fr.md" "$LEDGER/c.tsv" "$LEDGER/python.tsv"
    t_assert_rc feature_requests_runs 0
    cp "$T_DIR/fr.md" "$T_DIR/fr1.md"
    t_exec sh "$SL/feature_requests.sh" -o "$T_DIR/fr.md" "$LEDGER/c.tsv" "$LEDGER/python.tsv"
    t_assert_cmp feature_requests_deterministic "$T_DIR/fr1.md" "$T_DIR/fr.md"
    t_exec sh "$SL/migration_waves.sh" -o "$T_DIR/mp.md" "$LEDGER/c.tsv" "$LEDGER/python.tsv"
    t_assert_rc migration_plan_runs 0
else
    t_skip committed_ledgers "statuses and coverage.md not committed"
fi
t_summary
