#!/bin/sh
# tests/platform/vdk/compiler/ladder/intrinsics/selftest.sh : proves that the corpus of language level 3 and its layer can fail. Usage: sh selftest.sh
# (needs PRIMITIVE; builds it when unset; about three minutes). Part one: copies of the compiler parts with one planted defect each are amalgamated, built
# by the primitive compiler and run over the categories that must notice it; every defect must make ladder_levels/run.sh fail. Part two: copies of the
# cases with one wrong expectation each (a status, an output, a rejection line, a code dump, a token dump, a constant of a generated check) must fail the
# harness. The faithful candidate (CANDIDATE, default: the committed unit built by the primitive compiler) must pass the same categories.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
LEVELS=$HERE/../levels
SRC=$ROOT/platform/vdk/compiler/parts
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
. "$HERE/../../core/partlib.sh"
t_init ladder_intrinsics_selftest
W=$T_DIR/m; mkdir -p "$W"
if [ -z "${CANDIDATE:-}" ]; then
    "$PRIMITIVE" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$W/real" --arena-mb 64 > "$W/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit"; t_summary; exit 1; }
    CANDIDATE=$W/real
fi
CATS="raw_system_calls tokens_level_three atomic_operations atomic_threads processor_operations narrow_memory narrow_addresses std_root_import array_arguments byte_templates_intrinsics level_selection_three intrinsic_interactions level_two_unchanged_at_level_three"
run_levels() { # candidate cases-dir categories...
    c=$1; d=$2; shift 2
    CANDIDATE=$c CASES=$d sh "$LEVELS/run.sh" "$@" > "$W/run.out" 2>&1
}
if run_levels "$CANDIDATE" "$LEVELS/cases" $CATS; then t_pass faithful_passes; else t_fail faithful_passes "$(grep -c '^FAIL' "$W/run.out") failures, first: $(grep -m1 '^FAIL' "$W/run.out")"; fi
# ---- part one: planted defects in the compiler parts
mutant() { # name file sed-expression categories
    name=$1; file=$2; expr=$3; shift 3
    rm -rf "$W/p"; mkdir -p "$W/p"
    part_flat_copy "$SRC" "$W/p"
    sed "$expr" "$W/p/$file" > "$W/p/$file.new" && mv "$W/p/$file.new" "$W/p/$file"
    if cmp -s "$W/p/$file" "$(part_file "$SRC" "${file%.vtra}")"; then t_fail "mutant/$name" "the defect changed nothing"; return; fi
    if ! sh "$ROOT/platform/vdk/tools/amalgam.sh" --dir "$W/p" --out "$W/p/unit.vtra" --arena-mb 48 --entry dr_run > "$W/p/amalgam.log" 2>&1; then t_fail "mutant/$name" "amalgam: $(tail -n 2 "$W/p/amalgam.log" | tr '\n' '|')"; return; fi
    if ! "$PRIMITIVE" "$W/p/unit.vtra" -o "$W/p/cand" --arena-mb 24 > "$W/p/pc.out" 2>&1; then t_fail "mutant/$name" "the defective unit does not build: $(head -c 200 "$W/p/pc.out")"; return; fi
    if run_levels "$W/p/cand" "$LEVELS/cases" "$@"; then t_fail "mutant/$name" "the corpus accepted the defect"; else t_pass "mutant/$name"; fi
}
mutant syscall_argument_order intrinsic_codegen.vtra 's/    \$if (idx == 1) { tp_pop_rdi(); }/    $if (idx == 1) { tp_pop_rsi(); }/' raw_system_calls byte_templates_intrinsics
mutant syscall_fourth_register intrinsic_codegen.vtra 's/    \$if (idx == 4) { xn_pop_r10(); }/    $if (idx == 4) { tp_pop_rcx(); }/' raw_system_calls byte_templates_intrinsics
mutant syscall_count intrinsic_expressions.vtra 's/count > RAWSYS_ARGS_MAX/count > 6/' raw_system_calls
mutant fetch_add_width intrinsic_codegen.vtra 's/    \$if (width == 4) { xn_add_word(); }/    $if (width == 4) { xn_add_half(); }/' atomic_operations byte_templates_intrinsics
mutant store_without_exchange intrinsic_codegen.vtra 's/        \$if (width == 4) { xn_exchange_word(); }\n        \$ret 0;/XX/; 0,/xn_exchange_word/s/xn_exchange_word/xn_plain_store_word/' atomic_operations byte_templates_intrinsics
mutant and_does_the_work_of_or intrinsic_expressions.vtra 's/    \$if (idx == 12) { \$ret AO_AND; }/    $if (idx == 12) { $ret AO_OR; }/; s/    \$if (idx == 13) { \$ret AO_OR; }/    $if (idx == 13) { $ret AO_AND; }/' atomic_operations
mutant sub_without_negation intrinsic_walker.vtra 's/        tp_neg_rax();/        tp_pop_rcx(); tp_push_rax();/' atomic_operations byte_templates_intrinsics
mutant compare_exchange_flag intrinsic_walker.vtra 's/xf_compare_exchange(width, op == AO_CASOK)/xf_compare_exchange(width, 0)/' atomic_operations byte_templates_intrinsics
mutant store_release_order intrinsic_expressions.vtra 's/    \$if (idx == 5) { \$ret AORD_RELEASE; }/    $if (idx == 5) { $ret AORD_SEQ; }/' byte_templates_intrinsics atomic_operations
mutant narrow_load_sign intrinsic_codegen.vtra 's/    \$if (op == NM_LOAD_I16) { xn_load_signed_half(); }/    $if (op == NM_LOAD_I16) { xn_load_half(); }/' narrow_memory byte_templates_intrinsics
mutant narrow_store_width intrinsic_codegen.vtra 's/    \$if (op == NM_STORE_U32) { xn_store_word(); }/    $if (op == NM_STORE_U32) { xn_store_half(); }/' narrow_memory byte_templates_intrinsics
mutant narrow_load_result_type intrinsic_expressions.vtra 's/    \$if (op == NM_LOAD_I8) { \$ret TY_INT8; }/    $if (op == NM_LOAD_I8) { $ret TY_UINT8; }/' narrow_memory
mutant marked_local_is_not_narrowed intrinsic_walker.vtra 's/    cg_narrow(nk);/    nk <- nk;/' narrow_addresses byte_templates_intrinsics
mutant marks_are_never_cleared intrinsic_walker.vtra 's/^    xi_clear_marks();/    nk0 <- 0;/;s/^\$fn:"xh_function_done"() -> int64 {/$fn:"xh_function_done"() -> int64 {\n    $var: int64 nk0 <- 0;/' narrow_addresses byte_templates_intrinsics
mutant address_of_narrow_is_always_rejected intrinsic_expressions.vtra 's/    \$if (lv_on_three(FT_NARROWADDRESS) == 0 || nd_get(child, NF_KIND) != ND_LOCAL) {/    $if (1 == 1) {/' narrow_addresses
mutant array_argument_length intrinsic_expressions.vtra 's/    nd_set(node, NF_B, nd_new_full(ND_INT, line, TY_LIT, count, 0, 0));/    nd_set(node, NF_B, nd_new_full(ND_INT, line, TY_LIT, count - 1, 0, 0));/' array_arguments intrinsic_interactions
mutant array_argument_gate intrinsic_expressions.vtra 's/    \$if (lv_on_three(FT_ARRAYARGUMENTS) == 0 || ty_kind(tw) != TY_SLICE/    $if (ty_kind(tw) != TY_SLICE/' array_arguments level_two_unchanged_at_level_three
mutant std_root_gate_off units_loader.vtra 's/sr_eq(path + 1, "std", 3) != 0 \&\& lv_on_three(FT_STDROOT) == 0/sr_eq(path + 1, "std", 3) != 0 \&\& 1 == 1/' std_root_import
mutant std_root_gate_on units_loader.vtra 's/sr_eq(path + 1, "std", 3) != 0 \&\& lv_on_three(FT_STDROOT) == 0/sr_eq(path + 1, "std", 3) != 0 \&\& 0 == 1/' std_root_import
mutant level_gate levels.vtra '/^\$fn:"lv_on_three"/,/^}/s/< 3/< 2/' level_selection_three raw_system_calls level_two_unchanged_at_level_three atomic_operations processor_operations narrow_memory std_root_import array_arguments narrow_addresses
mutant keyword_level token_extensions.vtra '/^\$fn:"xk_minlevel"/,/^}/s/\$ret 3;/$ret 2;/' level_selection_three raw_system_calls
mutant reserved_names_off intrinsic_expressions.vtra 's/    \$ret xi_kind(name, len) != 0;/    $ret 0;/' atomic_operations processor_operations narrow_memory
mutant atomic_width_suffix intrinsic_expressions.vtra 's/    \$if (sr_ends(name, len, "_u16", 4) != 0) { \$ret 2; }/    $if (sr_ends(name, len, "_u16", 4) != 0) { $ret 4; }/' atomic_operations byte_templates_intrinsics
mutant rdtsc_type intrinsic_expressions.vtra 's/            \$ret nd_new_full(ND_CPUOP, line, TY_UINT64, op, 0, 0);/            $ret nd_new_full(ND_CPUOP, line, TY_VOID, op, 0, 0);/' processor_operations byte_templates_intrinsics
mutant operand_check_off intrinsic_expressions.vtra 's/^    xi_operands(args);$/    args <- args;/' raw_system_calls atomic_operations narrow_memory
mutant intrinsic_table_lock_prefix intrinsic_templates.vtra 's/\\xf0\\x0f\\xc1\\x01/\\x90\\x0f\\xc1\\x01/' atomic_operations atomic_threads byte_templates_intrinsics
mutant intrinsic_table_pause intrinsic_templates.vtra 's/\\xf3\\x90/\\x90\\x90/' byte_templates_intrinsics
# ---- part two: wrong expectations planted in copies of the cases
rm -rf "$W/c"; mkdir -p "$W/c"
for cat in $CATS; do cp -R "$LEVELS/cases/$cat" "$W/c/$cat"; done
tamper() { # name category file-pattern command
    name=$1; cat=$2; pat=$3; shift 3
    rm -rf "$W/t"; mkdir -p "$W/t"; cp -R "$W/c/$cat" "$W/t/$cat"
    f=$(ls "$W/t/$cat"/$pat 2> /dev/null | head -n 1)
    [ -n "$f" ] || { t_fail "tamper/$name" "no file matches $cat/$pat"; return; }
    "$@" "$f"
    if run_levels "$CANDIDATE" "$W/t" "$cat"; then t_fail "tamper/$name" "the harness accepted a wrong expectation"; else t_pass "tamper/$name"; fi
}
set_status() { printf '99\n' > "$1"; }
add_output() { printf 'x' >> "$1"; }
move_line() { awk -F'\t' 'BEGIN { OFS = "\t" } { $3 = $3 + 1; print }' "$1" > "$1.new" && mv "$1.new" "$1"; }
flip_hex() { sed '1s/^./f/' "$1" > "$1.new" && mv "$1.new" "$1"; }
cut_line() { sed '1d' "$1" > "$1.new" && mv "$1.new" "$1"; }
bump_constant() { awk 'done == 0 && /!= [0-9]+\)/ { sub(/!= [0-9]+\)/, "!= 12345678901)"); done = 1 } { print }' "$1" > "$1.new" && mv "$1.new" "$1"; }
tamper status raw_system_calls 'exit_group_through_the_raw_form_sets_the_status.rc' set_status
tamper output raw_system_calls 'write_through_the_raw_form_prints_the_bytes.out' add_output
tamper rejection_line raw_system_calls 'reject_no_operand_at_all.rej' move_line
tamper rejection_line_operand raw_system_calls 'reject_a_void_call_as_an_operand.rej' move_line
tamper code_dump byte_templates_intrinsics 'fence_full_is_mfence.hex' flip_hex
tamper code_dump_loop byte_templates_intrinsics 'atomic_fetch_and_of_a_half_is_a_compare_exchange_loop.hex' flip_hex
tamper token_dump tokens_level_three 'dump_tokens_of_the_raw_system_call_form.tok' cut_line
tamper generated_atomic atomic_operations 'generated_add_u8.vtra' bump_constant
tamper generated_atomic_cas atomic_operations 'generated_cas_u64.vtra' bump_constant
tamper generated_narrow narrow_memory 'generated_load_i16.vtra' bump_constant
tamper generated_threads atomic_threads 'generated_four_threads_add_to_one_u32_cell.vtra' bump_constant
tamper narrow_status narrow_addresses 'signed_word_store_of_four_bytes_through_the_address.vtra' bump_constant
tamper out_threads atomic_threads 'generated_futex_wait_wakes_when_the_worker_stores_and_wakes.out' add_output
tamper std_rejection std_root_import 'reject_std_without_a_root_named_std.case/main.rej' move_line
tamper selection_status level_selection_three 'pragma_three_selects_level_three.rc' set_status
t_summary
