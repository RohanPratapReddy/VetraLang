#!/bin/sh
# cover_test.sh : cover.sh on a synthetic vetra tree and the fixture documents. A passing configuration is mutated one way at a time and
# every mutation must produce exactly the violation code named for it; the empty trace must fail on all sections.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init cover
export DOC_DIRS="cli std"
D=$FIX/docs
V=$T_DIR/v; MAPD=$T_DIR/maps
printf 'sample_library|W1|1c|G7\nsample_cli|W2|1c|G2a\n' > "$T_DIR/waves.table"
export COVER_WAVES=$T_DIR/waves.table
sh "$TOOLS/doc_examples.sh" manifest "$D" "$T_DIR/scratch" 2> /dev/null > "$T_DIR/manifest"

build() {   # build a passing tree and map
    rm -rf "$V" "$MAPD"; mkdir -p "$V/std/core/src" "$V/cli/src" "$V/tests/stdlib/core/sample" "$V/tests/cli/sample" "$MAPD"
    cat > "$V/std/core/src/sample.vtra" <<'EOT'
$struct: Alpha { int32 a; }
$struct: Beta { int32 b; }
$fn:"run_it"() -> int32 { <- 0; }
$fn:"stop_it"() -> int32 { <- 1; }
$enum: SampleError : u16 {
    ERR_SAMPLE_BAD = 1001,
    ERR_SAMPLE_WORSE = 10020,
    ERR_SAMPLE_ENUM = 1005,
    ERR_SAMPLE_OTHER = 1006
}
# codes: E1001 E10020
EOT
    printf '$fn:"main"() -> int32 { <- 0; }\n' > "$V/cli/src/cli_main.vtra"
    printf 'ok run_it\n' > "$V/tests/stdlib/core/sample/case.expect"
    printf 'ok flag\n' > "$V/tests/cli/sample/case.expect"
    cat > "$MAPD/ok.map" <<'EOT'
# trace map of the synthetic tree
sample_library|sample_library#table-of-contents|auto|-|*|-|informative|A
sample_library|sample_library#1|auto|-|*|-|informative|A
sample_library|sample_library#1.*|auto|std/core/src/sample.vtra|*|stdlib/core/sample|gated:G9|A
sample_library|sample_library#*|auto|std/core/src/sample.vtra|*|stdlib/core/sample|done|A
sample_cli|sample_cli#*|auto|cli/src/cli_main.vtra|*|cli/sample|done|B
EOT
}
cover() {   # cover <args...>: output in $T_DIR/out, status in T_RC
    t_exec sh "$TOOLS/cover.sh" -d "$D" -m "$MAPD" -r "$V" -M "$T_DIR/manifest" "$@"
}
expect_code() {   # name code [args]: the run fails and reports the code
    n=$1; c=$2; shift 2
    cover "$@"
    if [ "$T_RC" = 1 ] && grep -q "^$c " "$T_DIR/out"; then t_pass "$n"; else t_fail "$n" "want exit 1 and $c; exit $T_RC: $(grep -v '^summary' "$T_DIR/out" | head -5 | tr '\n' '|')"; fi
}
count_of() { grep -c "^$1 " "$T_DIR/out"; }

build
cover
t_assert_rc passing_tree 0
t_assert_out_re passing_summary '^summary docs 2 uncovered 0$'
t_assert_out_re passing_total '^summary all done=[0-9]+ partial=0 gated=3 informative=2 external=0 unmapped=0 total=17$'
t_assert_out_re passing_line "^cover: 0 violations"
cp "$T_DIR/out" "$T_DIR/pass1"
cover; t_assert_cmp deterministic "$T_DIR/pass1" "$T_DIR/out"
# expected-failing mode: a passing gate is an error, a failing one is accepted
cover -e; t_assert_rc expect_fail_but_passes 1

# empty trace: every section unmapped, every document uncovered
rm -f "$MAPD/ok.map"
cover -e
t_assert_rc empty_trace_expected_failure 0
t_assert_out_re empty_all_sections '^summary all done=0 partial=0 gated=0 informative=0 external=0 unmapped=17 total=17$'
t_assert_out_re empty_uncovered '^summary docs 2 uncovered 2$'
cover; t_assert_rc empty_trace_fails 1
t_assert_eq empty_unmapped_lines "$(count_of UNMAPPED)" 17

# mutations
build; rm "$V/std/core/src/sample.vtra"; expect_code nomodule NOMODULE
build; rm "$V/tests/stdlib/core/sample/case.expect"; expect_code notest NOTEST
build; echo 'sample_library|sample_library#9*|auto|std/core/src/sample.vtra|*|stdlib/core/sample|done|A' >> "$MAPD/ok.map"; expect_code orphan_rule ORPHAN
build; echo 'nodoc|nodoc#*|auto|std/core/src/sample.vtra|*|stdlib/core/sample|done|A' >> "$MAPD/ok.map"; expect_code orphan_unknown_doc ORPHAN
build; printf '$fn:"x"() -> int32 { <- 0; }\n' > "$V/std/core/src/extra.vtra"; expect_code orphan_module ORPHANMODULE
build; mkdir -p "$V/std/core/src/sample"; printf '$fn:"part"() -> int32 { <- 0; }\n' > "$V/std/core/src/sample/part.vtra"; cover; t_assert_rc part_of_module_is_not_orphan 0
build; mkdir -p "$V/engines/regex_parser/rules"; : > "$V/engines/regex_parser/rules/table.vtra"; expect_code orphan_rules_file ORPHANMODULE
build; sed -i 's/|done|A$/|partial|A/' "$MAPD/ok.map"; expect_code stale_partial STALEPARTIAL -w 3
build; sed -i 's/|done|A$/|partial|A/' "$MAPD/ok.map"; cover -w 1; t_assert_rc partial_in_own_wave_ok 0
printf '1c|available|x\nG9|available|x\n' > "$T_DIR/rungs.open"
build; COVER_RUNGS=$T_DIR/rungs.open expect_code gate_open GATEOPEN
build; sed -i 's/ \$fn:"run_it"/ $fn:"renamed"/; s/^\$struct: Beta.*$//' "$V/std/core/src/sample.vtra"; expect_code missing_symbol MISSINGSYM
build; sed -i 's/ERR_SAMPLE_OTHER/ERR_SAMPLE_RENAMED/' "$V/std/core/src/sample.vtra"; expect_code missing_code MISSINGCODE
build; sed -i 's/E10020//' "$V/std/core/src/sample.vtra"; sed -i 's/ERR_SAMPLE_WORSE = 10020/ERR_SAMPLE_WORSE = 7/' "$V/std/core/src/sample.vtra"; expect_code missing_numeric_code MISSINGCODE
build; echo 'sample_library|sample_library#appendix|auto|-|*|-|informative|A' > "$MAPD/first.map"; expect_code bad_informative BADINFO
build; echo 'sample_library|sample_library#appendix|informative:short closing note|-|*|-|informative|A' > "$MAPD/first.map"; cover; t_assert_rc justified_informative_ok 0
build; echo 'sample_library|sample_library#1|auto|std/core/src/sample.vtra' >> "$MAPD/ok.map"; expect_code badrule_fields BADRULE
build; echo 'sample_library|sample_library#9|auto|std/core/src/sample.vtra|*|stdlib/core/sample|bogus|A' >> "$MAPD/ok.map"; expect_code badrule_status BADRULE
build; echo 'sample_library|sample_library#9|auto|std/core/src/sample.vtra|*|stdlib/core/sample|done|Z' >> "$MAPD/ok.map"; expect_code badrule_lane BADRULE
# first matching rule wins: an earlier rule with a different test folder decides
build; cat > "$MAPD/a.map" <<'EOT'
sample_library|sample_library#2.1|auto|std/core/src/sample.vtra|*|stdlib/core/absent|done|A
EOT
expect_code first_rule_wins NOTEST
# scope: wave one leaves the second document out, with its rules ignored
build; cover -w 1
t_assert_rc wave_scope_passes 0
t_assert_out_re wave_scope_docs '^summary docs 1 uncovered 0$'
build; rm "$V/cli/src/cli_main.vtra"; cover -w 1; t_assert_rc wave_scope_ignores_other_wave 0
# planned table: external and gated rows may name paths that do not exist yet
build; echo 'sample_cli|sample_cli#none|auto|cli/src/later.vtra|*|cli/later|external:other|B' >> "$MAPD/ok.map"
sed -i '/sample_cli#\*/d' "$MAPD/ok.map"; printf 'sample_cli|sample_cli#*|auto|cli/src/later.vtra|*|cli/later|external:other|B\n' >> "$MAPD/ok.map"
expect_code unplanned_external NOMODULE
printf 'cli/src/later.vtra|built elsewhere\ncli/later|suite elsewhere\n' > "$MAPD/expected_paths.table"
cover; t_assert_out_no planned_external_no_nomodule '^NOMODULE'
t_assert_out_no planned_external_no_notest '^NOTEST'
# example check is part of the gate
build; sed 's/^\(sample_cli#1:1|program|unrun|\)[0-9a-f]*/\10000/' "$T_DIR/manifest" > "$T_DIR/m.bad"; cover -M "$T_DIR/m.bad"
t_assert_rc example_drift_fails_gate 1
t_assert_out_re example_drift_reported '^EXAMPLES DRIFT sample_cli#1:1$'
build; cover -M "$T_DIR/none"; t_assert_rc missing_manifest_fails 1
t_assert_out_re missing_manifest_reported '^EXAMPLES NOMANIFEST '
# quiet mode prints no violation lines
build; rm "$V/std/core/src/sample.vtra"; cover -q; t_assert_out_no quiet_no_violation_lines '^NOMODULE'
t_assert_out_re quiet_counts '^count NOMODULE [0-9]+$'
t_summary
