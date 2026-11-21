#!/bin/sh
# lint_names_test.sh : unit cases for platform/vdk/tools/lint_names.sh. Every rule is proven with a seeded violation (fixtures are built
# at run time in a scratch tree, never committed, so they cannot trip the real tree's lint); clean input is accepted.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init lint_names
LN=$TOOLS/lint_names.sh
# words under test are assembled from pieces so this file itself stays free of the banned spellings
W_PH=ph; W_PH=${W_PH}ase
W_PL=pl; W_PL=${W_PL}an
W_ST=sta; W_ST=${W_ST}ge
W_DMP=.d; W_DMP=${W_DMP}mp

fresh() { R=$T_DIR/tree.$1; rm -rf "$R"; mkdir -p "$R/platform/vdk/compiler/parts" "$R/docs"; : > "$T_DIR/noallow"; }
mkf() { mkdir -p "$(dirname "$R/$1")"; printf '%s\n' "$2" > "$R/$1"; }
lint() { t_exec sh "$LN" --root "$R" --allow "${ALLOWF:-$T_DIR/noallow}" "$@"; }
# viol <name> <rule> <path regexp>: exit 1 and an output line carrying the rule and the path
viol() {
    t_assert_rc "$1.rc" 1
    t_assert_out_re "$1.line" "$3.*\\[$2\\]"
}

# ---- clean tree
fresh clean
mkf platform/vdk/compiler/parts/foundation/runtime/state.vtra '# PART state
$fn:"st_get"(int64 slot) -> int64 { $ret slot; }
$fn:"st_six"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f) -> int64 { $ret a; }'
mkf docs/x86_64.md 'uses uint8 and x86_64 and ERR_BOOT_002; an explanation of planets and stages and the planner'
mkf docs/notes.md 'nothing special'
lint; t_assert_rc clean_tree 0
t_assert_eq clean_tree_prints_nothing "$(cat "$T_DIR/out")" ''

# ---- file and folder names
fresh n1; mkf platform/vdk/compiler/parts/01_state.vtra 'x'
lint --names-only; viol numeric_prefixed_file name-prefix '01_state.vtra'
fresh n2; mkf 2-notes/readme.md 'x'
lint --names-only; viol numeric_prefixed_folder name-prefix '2-notes'
fresh n3; mkf bootstrap/${W_ST}1_boot.vtra 'x'
lint --names-only; viol stage_digit_file name-word "${W_ST}1_boot"
fresh n4; mkf docs/${W_PH}_notes.md 'x'
lint --names-only; viol phase_word_file name-word "${W_PH}_notes"
fresh n5; mkf docs/${W_PL}.md 'x'
lint --names-only; viol plan_word_file name-word "docs/${W_PL}.md"
fresh n6; mkf ${W_PH}0/control.vtra 'x'
lint --names-only; viol phase_digit_folder name-word "${W_PH}0"
fresh n7; mkf bootstrap/s1_core.vtra 'x'
lint --names-only; viol s_digit_file name-word 's1_core'
fresh n8; mkf bootstrap/l2a_ast.vtra 'x'
lint --names-only; viol rung_name_file name-word 'l2a_ast'
fresh n9; mkf bootstrap/part08_lexer.vtra 'x'
lint --names-only; viol part_digit_file name-word 'part08_lexer'
fresh n10; mkf tests/${W_ST}1/run.sh 'x'
lint --names-only; viol tests_names_are_checked name-word "tests/${W_ST}1"
fresh n11; mkf docs/${W_PL}etary.md 'x'; mkf docs/stages.md 'x'; mkf docs/explanation.md 'x'; mkf docs/primitive_x86_64.asm 'x'
lint --names-only; t_assert_rc name_substrings_and_spec_digits_ok 0
fresh n12; mkf docs/Phase-Notes.md 'x'
lint --names-only; viol name_rule_is_case_insensitive name-word 'Phase-Notes'

# ---- text of files
fresh t1; mkf bootstrap/boot.asm "; the ${W_ST}2 loader"
lint; viol stage_digit_in_comment text-word 'bootstrap/boot.asm:1'
fresh t2; mkf docs/guide.md "line one
This is the $W_PH of the work"
lint; viol phase_in_doc text-word 'docs/guide.md:2'
fresh t3; mkf docs/guide.md "see the $W_PL here"
lint; viol plan_in_doc text-word 'docs/guide.md:1'
fresh t4; mkf bootstrap/tool.sh "# notes live under ${W_DMP}/notes"
lint; viol notes_folder_reference text-dmp 'bootstrap/tool.sh:1'
fresh t5; mkf bootstrap/tool.sh "# the ${W_ST}_3 and ${W_ST}-4 and ${W_ST} 5 variants"
lint; viol stage_forms_in_text text-word 'bootstrap/tool.sh:1'
fresh t6; mkf tests/layer/run.sh "# the $W_PH $W_PL ${W_ST}1 words are fine in test sources ${W_DMP}/x"
lint; t_assert_rc test_sources_exempt_from_text_rules 0
fresh t7; mkf docs/guide.md "The $(echo $W_PL | tr a-z A-Z) and the $(echo $W_PH | tr a-z A-Z)"
lint; viol uppercase_words_caught text-word 'docs/guide.md:1'
fresh t8; mkf docs/guide.md "an explanation, planets, stages, staged, phased, planned, planner, a ${W_ST} left"
lint; t_assert_rc substrings_and_plain_stage_ok 0
fresh t9; printf 'plain\0binary %s data\n' "$W_PH" > /dev/null; mkdir -p "$R/docs"; printf 'a\000b %s c\n' "$W_PH" > "$R/docs/blob.bin"
lint; t_assert_rc binary_files_skipped 0
fresh t10; mkf bootstrap/a.sh "# $W_PH one
# clean
# $W_PL two"
lint; t_assert_eq line_numbers_reported "$(sed 's/: .*//' "$T_DIR/out" | tr '\n' ' ')" 'bootstrap/a.sh:1 bootstrap/a.sh:3 '

# ---- output order and determinism
fresh o1; mkf docs/b.md "$W_PH"; mkf docs/a.md "$W_PL"; mkf bootstrap/01_x 'x'
lint; cp "$T_DIR/out" "$T_DIR/o1.first"; lint
t_assert_cmp output_deterministic "$T_DIR/o1.first" "$T_DIR/out"
if LC_ALL=C sort -c "$T_DIR/out" 2>/dev/null; then t_pass output_sorted; else t_fail output_sorted; fi
t_assert_eq three_violations_listed "$(wc -l < "$T_DIR/out" | tr -d ' ')" 3

# ---- exceptions file
fresh e1; mkf docs/guide.md "the $W_PL"; mkf docs/other.md "the $W_PH"
printf '# comment\ntext-word docs/guide.md   # reason\n' > "$T_DIR/allow1"
ALLOWF=$T_DIR/allow1; lint
t_assert_out_re exception_exact_path_silences_only_that_file 'docs/other.md:1'
t_assert_out_no exception_exact_path_hides_listed_file 'docs/guide.md'
printf 'text docs/\n' > "$T_DIR/allow2"; ALLOWF=$T_DIR/allow2; lint
t_assert_rc exception_group_and_prefix_silence 0
printf '* docs/guide.md\ntext-dmp docs/other.md\n' > "$T_DIR/allow3"; ALLOWF=$T_DIR/allow3; lint
t_assert_out_re exception_wrong_rule_does_not_silence 'docs/other.md:1'
t_assert_out_no exception_star_rule_silences 'docs/guide.md'
unset ALLOWF
lint --allow "$T_DIR/missing-allow-file"; t_assert_rc missing_allow_file_means_none 1

# ---- style rules on part files
fresh s1
mkf platform/vdk/compiler/parts/p.vtra '# PART p
$fn:"pp_six"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f) -> int64 { $ret a; }
$fn:"pp_seven"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f, int64 g) -> int64 { $ret a; }'
lint --style-only; viol seven_parameters style-params 'p.vtra:3'
t_assert_out_no six_parameters_accepted 'p.vtra:2'
fresh s2
mkf platform/vdk/compiler/parts/p.vtra '# PART p
$fn:"pp_f"(int64 a,
   int64 b, int64 c, int64 d,
   int64 e, int64 f, int64 g, int64 h) -> int64 { $ret a; }'
lint --style-only; viol multiline_signature_params style-params 'p.vtra:2'
fresh s3
L60=$(printf 'p%.0s' $(seq 1 54)); N60=pp_${L60}x_y; N61=${N60}z
mkf platform/vdk/compiler/parts/p.vtra "# PART p
\$fn:\"$N60\"() -> int64 { \$ret 1; }
\$fn:\"$N61\"() -> int64 { \$ret 1; }"
lint --style-only; viol identifier_61_chars style-length 'p.vtra:3'
t_assert_out_no identifier_60_chars_accepted 'p.vtra:2'
t_assert_eq name60_is_60 "${#N60}" 60
fresh s4
mkf platform/vdk/compiler/parts/p.vtra '# PART p
$fn:"__pp_main__"() -> int64 { $ret 1; }
$buf[uint8:8] __dd__;
$fn:"pp_ok__x"() -> int64 { $ret 1; }'
lint --style-only; viol dunder_function style-dunder 'p.vtra:2'
t_assert_out_re dunder_buffer 'p.vtra:3.*style-dunder'
t_assert_out_no inner_double_underscore_is_not_a_dunder 'p.vtra:4.*style-dunder'
fresh s5
mkf platform/vdk/compiler/parts/p.vtra '# PART p
$fn:"helper"() -> int64 { $ret 1; }
$buf[uint8:8] scratch;
$struct: Args { int64 q; }'
lint --style-only; viol function_without_prefix style-global 'p.vtra:2'
t_assert_out_re buffer_without_prefix 'p.vtra:3.*style-global'
t_assert_out_re struct_without_prefix 'p.vtra:4.*style-global'
fresh s6
mkf platform/vdk/compiler/parts/p.vtra '# PART p
$fn:"pp_f"(int64 my_arg, int64 Big) -> int64 {
    $var: int64 tmp_val <- 1;
    $var: int64 ok <- 2;
    $ret ok;
}'
lint --style-only; viol param_with_underscore style-local 'p.vtra:2'
t_assert_out_re param_with_uppercase 'p.vtra:2.*"Big"'
t_assert_out_re local_with_underscore 'p.vtra:3.*"tmp_val"'
t_assert_out_no one_word_local_accepted 'p.vtra:4'
fresh s7
{ echo '# PART p'; echo '$fn:"pp_long"() -> int64 {'; i=0; while [ $i -lt 117 ]; do echo '    $var: int64 vv <- 1;'; i=$((i + 1)); done; echo '    $ret 1;'; echo '}'; } > "$R/platform/vdk/compiler/parts/p.vtra"
lint --style-only; t_assert_rc function_of_120_lines_accepted 0
{ echo '# PART p'; echo '$fn:"pp_long"() -> int64 {'; i=0; while [ $i -lt 118 ]; do echo '    $var: int64 vv <- 1;'; i=$((i + 1)); done; echo '    $ret 1;'; echo '}'; } > "$R/platform/vdk/compiler/parts/p.vtra"
lint --style-only; viol function_of_121_lines style-fnlines 'p.vtra:2'
fresh s8
mkf platform/vdk/compiler/parts/p.vtra '# PART p
# $fn:"commented"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f, int64 g) -> int64 { }
/? $fn:"blockcommented"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f, int64 g) -> int64 { }
?/
$fn:"pp_ok"() -> int64 { $ret "$fn:\"in_string\"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f, int64 g)"; }'
lint --style-only; t_assert_rc commented_out_code_ignored 0
fresh s9
mkf platform/vdk/compiler/parts/p.vtra '# PART p
$fn:"bad"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f, int64 g) -> int64 { $ret 1; }'
lint --names-only; t_assert_rc names_only_skips_style 0
lint --style-only; t_assert_rc style_only_runs_style 1
fresh s10
mkf platform/vdk/compiler/parts/p.vtra '# PART p
$fn:"bad"() -> int64 { $ret 1; }'
mkdir -p "$R/elsewhere"; cp "$R/platform/vdk/compiler/parts/p.vtra" "$R/elsewhere/q.vtra"
lint --style-only --parts "$R/elsewhere"; viol parts_option_selects_directory style-global 'elsewhere/q.vtra:2'
fresh s11
mkf platform/vdk/compiler/parts/p.vtra '# PART p
$fn:"bad"() -> int64 { $ret 1; }'
printf 'style-global platform/vdk/compiler/parts/p.vtra   # reason\n' > "$T_DIR/allow4"; ALLOWF=$T_DIR/allow4; lint --style-only
t_assert_rc style_exception_silences 0
unset ALLOWF

# ---- usage and the real tree
t_exec sh "$LN" --bogus; t_assert_rc usage_error 2
t_exec sh "$LN" --root "$T_DIR/does-not-exist"; t_assert_rc missing_root 2
t_exec sh "$LN"
t_assert_rc real_tree_is_clean 0
if [ ! -s "$T_DIR/out" ]; then t_pass real_tree_prints_nothing; else t_fail real_tree_prints_nothing; fi
t_summary
