#!/bin/sh
# tests/platform/vdk/compiler/backend/selftest.sh : proof that the backend layer can fail. Each mutant is a copy of the compiler parts
# with ONE deliberate defect (or a copy of the template table with one wrong byte); run.sh (QUICK=1) must then fail with the named
# failure line, while the untouched parts must pass. Usage: sh selftest.sh        POSIX sh + coreutils + awk.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../tools/lib.sh"
. "$HERE/../core/partlib.sh"
t_init backend-selftest
t_primitive || { t_fail setup "cannot build the primitive compiler"; t_summary; exit 1; }
export PRIMITIVE
SRC=$ROOT/platform/vdk/compiler/parts
TABLE=$ROOT/platform/vdk/compiler/spec/primitive_templates.table
PARTS="state strings syscalls hashing messages diagnostics regions levels emitter templates template_extensions image codegen codegen_extensions runtime_stubs memory_templates memory_codegen constants"

srcof() { case $1 in *.vtra) part_file "$SRC" "${1%.vtra}" ;; *) echo "$SRC/$1" ;; esac; }
MEMONLY=
# mutant NAME FILE SED-EXPRESSION EXPECTED-FAILURE-REGEX
mutant() {
    n=$1; file=$2; expr=$3; want=$4
    d=$T_DIR/m_$n; rm -rf "$d"; mkdir -p "$d"
    for p in $PARTS; do
        f=$p.vtra; [ "$p" = constants ] && f=constants.tbl
        cp "$(srcof "$f")" "$d/$f"
    done
    sed "$expr" "$d/$file" > "$d/$file.new" && mv "$d/$file.new" "$d/$file"
    if cmp -s "$(srcof "$file")" "$d/$file"; then t_fail "$n" "the mutation changed nothing"; return; fi
    BACKEND_PARTS=$d MEMORY_ONLY=$MEMONLY QUICK=1 FAST=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
    rc=$?
    if [ $rc = 0 ]; then t_fail "$n" "run.sh passed with the defect"; return; fi
    if grep -Eq -- "$want" "$T_DIR/m.out"; then t_pass "$n"; else t_fail "$n" "run.sh failed but not with /$want/: $(grep -m 2 '^FAIL' "$T_DIR/m.out" | tr '\n' '|' | head -c 300)"; fi
}

mutant template_byte templates.vtra 's/\\x48\\x01\\xD8/\\x48\\x01\\xD9/' '^FAIL backend/row/binary_add'
mutant signed_less codegen.vtra 's/cc <- CC_L;/cc <- CC_B;/' '^FAIL backend/row/compare_less_signed'
mutant no_alignment_pad codegen.vtra 's/pad <- st_get(SL_CG_DEPTH) & 1;/pad <- st_get(SL_CG_DEPTH) \& 2;/' '^FAIL backend/row/call_alignment_pad_odd_depth'
mutant literal_form emitter.vtra 's/at <- em_mov_rax_simm32(v);/at <- em_mov_rax_imm64(v);/' '^FAIL backend/row/literal_simm32_wrapped_hex'
mutant bss_address image.vtra 's/ + (filesz \& (ELF_PAGE - 1))//' '^FAIL backend/case/buf_address'
mutant data_address image.vtra 's/ELF_BASE + st_get(SL_IM_RODATA)/ELF_BASE + st_get(SL_IM_RODATA) + 1/' '^FAIL backend/case/string_literal_address'
mutant entry_point constants.tbl 's/^ELF_ENTRY 0x4000B0/ELF_ENTRY 0x4000B1/' '^FAIL backend/(codegen|disasm|end_to_end)/'
mutant loop_limit constants.tbl 's/^LOOP_MAX 64 /LOOP_MAX 65 /' '^FAIL backend/case/loops_too_deep'
mutant frame_rounding codegen.vtra 's/(slots \* 8 + 15) \& ~15/(slots * 8 + 7) \& ~7/' '^FAIL backend/row/frame_nine_slots_rounds_to_eighty'
mutant break_target codegen.vtra 's/em_chain_resolve(load_i64(fr + 8), em_cur());/em_chain_resolve(load_i64(fr + 8), load_i64(fr));/' '^FAIL backend/row/statement_break_continue'

# language level 1a: defects in the new parts must be caught by the ladder groups
mutant ladder_template_byte template_extensions.vtra 's/\\x48\\x0f\\xbe\\xc0/\\x48\\x0f\\xbe\\xc1/' '^FAIL backend/ladder_row/narrow_int8'
mutant ladder_signed_range codegen_extensions.vtra 's/skip <- xt_jl_rel32();/skip <- xt_jb_rel32();/' '^FAIL backend/ladder/switch_signed_range_with_a_negative_bound'
mutant ladder_call_pad codegen_extensions.vtra 's/\$var: int64 pad <- (cg_depth() + s) \& 1;/$var: int64 pad <- 0;/' '^FAIL backend/ladder_call/'
mutant ladder_stack_store codegen_extensions.vtra 's/\$var: int64 disp <- 8 \* MAX_ARGS + 8/$var: int64 disp <- 8 * 5 + 8/' '^FAIL backend/ladder(_call)?/'
mutant ladder_stub_target runtime_stubs.vtra 's/em_chain_resolve(st_get(SL_RS_HEAD + STUB_PANIC), at);/em_chain_resolve(st_get(SL_RS_HEAD + STUB_PANIC), at + 1);/' '^FAIL backend/ladder/panic_with_a_string_literal'
mutant ladder_for_continue codegen_extensions.vtra 's/em_chain_resolve(load_i64(side + 8), em_cur());/em_chain_resolve(load_i64(side + 8), em_cur() + 1);/' '^FAIL backend/ladder/for_(inclusive_)?continue'
mutant ladder_for_last_condition codegen_extensions.vtra 's/xt_assert_skip()));/xt_je_rel32()));/' '^FAIL backend/ladder/for_inclusive'
mutant ladder_param_displacement codegen_extensions.vtra 's/\$var: int64 disp <- 16 + 8/$var: int64 disp <- 24 + 8/' '^FAIL backend/ladder/stack_parameter'

# typed memory features: defects in the memory parts must be caught by the memory groups (the groups run after the ladder groups)
MEMONLY=1
mutant memory_template_byte memory_templates.vtra 's/\\x48\\x8b\\x00/\\x48\\x8b\\x01/' '^FAIL backend/memory_row/load_word'
mutant memory_bounds_jump memory_codegen.vtra 's/    rs_use_jae(STUB_BOUNDS);/    rs_use_ja(STUB_BOUNDS);/' '^FAIL backend/memory(_gen)?/index_'
mutant memory_slice_default_high memory_codegen.vtra 's/xm_imm(xv_load_rax_stack_d8(), 8, 1);/xm_imm(xv_load_rax_stack_d8(), 16, 1);/' '^FAIL backend/memory/slice_range_open_high'
mutant memory_slice_depth memory_codegen.vtra 's/st_add(SL_CG_DEPTH, -3);/st_add(SL_CG_DEPTH, -2);/' '^FAIL backend/memory'
mutant memory_stub_target runtime_stubs.vtra 's/em_chain_resolve(st_get(SL_RS_HEAD + STUB_BOUNDS), at);/em_chain_resolve(st_get(SL_RS_HEAD + STUB_BOUNDS), at + 1);/' '^FAIL backend/memory'
mutant memory_fat_slot memory_codegen.vtra 's/xm_rdx_slot(1, slot);/xm_rdx_slot(1, slot + 1);/' '^FAIL backend/memory'
mutant memory_string_negate memory_codegen.vtra 's/    \$if (negate != 0) {/    $if (negate == 0) {/' '^FAIL backend/memory'
mutant memory_param_slots memory_codegen.vtra 's/st_set(SL_CG_SLOTS, slot + 2);/st_set(SL_CG_SLOTS, slot + 1);/' '^FAIL backend/memory'
MEMONLY=
awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "load_word" { $3 = "488b01" } { print }' "$ROOT/platform/vdk/compiler/spec/ladder_templates_b.table" > "$T_DIR/memory.bad"
BACKEND_MEMORY_TABLE=$T_DIR/memory.bad MEMORY_ONLY=1 QUICK=1 FAST=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
if [ $? != 0 ] && grep -q '^FAIL backend/memory_row/load_word' "$T_DIR/m.out"; then t_pass wrong_memory_row; else t_fail wrong_memory_row "run.sh did not fail on a wrong memory table byte"; fi

# a deliberately wrong ladder table: one wrong byte in one row must fail that row against GNU as
awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "narrow_int8" { $3 = "480fbec1" } { print }' "$ROOT/platform/vdk/compiler/spec/ladder_templates.table" > "$T_DIR/ladder.bad"
BACKEND_LADDER_TABLE=$T_DIR/ladder.bad QUICK=1 FAST=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
if [ $? != 0 ] && grep -q '^FAIL backend/ladder_row/narrow_int8' "$T_DIR/m.out"; then t_pass wrong_ladder_row; else t_fail wrong_ladder_row "run.sh did not fail on a wrong ladder table byte"; fi

# a deliberately wrong expectation: a template table with one wrong byte must fail the rows
awk -F'\t' 'BEGIN { OFS = "\t" } /^binary_add\t/ { sub(/4801D8/, "4801D9", $2) } { print }' "$TABLE" > "$T_DIR/table.bad"
BACKEND_TABLE=$T_DIR/table.bad QUICK=1 FAST=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
if [ $? != 0 ] && grep -q '^FAIL backend/row/binary_add' "$T_DIR/m.out"; then t_pass wrong_table_row; else t_fail wrong_table_row "run.sh did not fail on a wrong table byte"; fi

# payload enum back end: defects in sum_codegen and sum_walker must be caught by the sum group (the whole part set is copied; SUM_ONLY=1)
sumutant() {
    n=$1; file=$2; expr=$3; want=$4
    d=$T_DIR/s_$n; rm -rf "$d"; mkdir -p "$d"
    part_flat_copy "$SRC" "$d"
    sed "$expr" "$d/$file" > "$d/$file.new" && mv "$d/$file.new" "$d/$file"
    if cmp -s "$(srcof "$file")" "$d/$file"; then t_fail "$n" "the mutation changed nothing"; return; fi
    BACKEND_PARTS=$d SUM_ONLY=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
    rc=$?
    if [ $rc = 0 ]; then t_fail "$n" "run.sh passed with the defect"; return; fi
    if grep -Eq -- "$want" "$T_DIR/m.out"; then t_pass "$n"; else t_fail "$n" "run.sh failed but not with /$want/: $(grep -m 2 '^FAIL' "$T_DIR/m.out" | tr '\n' '|' | head -c 300)"; fi
}
sumutant sum_tag_value sum_codegen.vtra 's/em_put(xv_mov_ecx_imm32(), tag, 4);/em_put(xv_mov_ecx_imm32(), tag + 1, 4);/' '^FAIL backend/sum/tag_store'
sumutant sum_tag_load sum_codegen.vtra 's/        xv_load_uint32();/        xv_load_word();/' '^FAIL backend/sum/arm_test_and_int64_binding'
sumutant sum_skip_jump sum_codegen.vtra 's/\$ret xt_jne_rel32();/$ret xt_je_rel32();/' '^FAIL backend/sum/'
sumutant sum_end_chain sum_codegen.vtra 's/em_chain_resolve(load_i64(fr + 8), em_cur());/em_chain_resolve(load_i64(fr + 8), em_cur() + 1);/' '^FAIL backend/sum/(four_arms|run_)'
sumutant sum_frame_stack sum_codegen.vtra 's/st_set(SL_XU_TOP, load_i64(fr));/st_set(SL_XU_TOP, 0);/' '^FAIL backend/sum/'
sumutant sum_binding_offset sum_codegen.vtra 's/    xc_field_address(offset);/    xc_field_address(offset + 8);/' '^FAIL backend/sum/'
sumutant sum_walker_tag sum_walker.vtra 's/    xu_tag_store(slot, m, nd_get(node, NF_B));/    xu_tag_store(slot, m, 0);/' '^FAIL backend/sum/walker_'
sumutant sum_walker_last_arm sum_walker.vtra 's/    \$if (last == 0) {/    $if (last == 2) {/' '^FAIL backend/sum/'
sumutant sum_walker_hidden_slot sum_walker.vtra 's/    cg_local_store(slot);/    cg_local_store(slot + 1);/' '^FAIL backend/sum/'
# a deliberately wrong expectation in the cases file must fail its case
awk '/^@case tag_store_after_zero_fill_tag_one/ { f = 1 } f && /^mov ecx, 1$/ { print "mov ecx, 2"; f = 0; next } { print }' "$HERE/sum/cases.txt" > "$T_DIR/cases.bad"
SUM_CASES=$T_DIR/cases.bad SUM_ONLY=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
if [ $? != 0 ] && grep -q '^FAIL backend/sum/tag_store_after_zero_fill_tag_one' "$T_DIR/m.out"; then t_pass wrong_sum_listing; else t_fail wrong_sum_listing "run.sh did not fail on a wrong listing"; fi

# the untouched parts pass
QUICK=1 FAST=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
if [ $? = 0 ]; then t_pass faithful; else t_fail faithful "run.sh failed on the untouched parts: $(grep -m 2 '^FAIL' "$T_DIR/m.out" | tr '\n' '|')"; fi
t_summary
