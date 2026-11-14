#!/bin/sh
# tests/bootstrap_compiler/backend/selftest.sh : proof that the backend layer can fail. Each mutant is a copy of the compiler parts
# with ONE deliberate defect (or a copy of the template table with one wrong byte); run.sh (QUICK=1) must then fail with the named
# failure line, while the untouched parts must pass. Usage: sh selftest.sh        POSIX sh + coreutils + awk.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../tools/lib.sh"
t_init backend-selftest
t_primitive || { t_fail setup "cannot build the primitive compiler"; t_summary; exit 1; }
export PRIMITIVE
SRC=$ROOT/bootstrap/src/compiler
TABLE=$ROOT/bootstrap/spec/primitive_templates.table
PARTS="state strings syscalls hashing messages diagnostics regions emitter templates image codegen constants"

# mutant NAME FILE SED-EXPRESSION EXPECTED-FAILURE-REGEX
mutant() {
    n=$1; file=$2; expr=$3; want=$4
    d=$T_DIR/m_$n; rm -rf "$d"; mkdir -p "$d"
    for p in $PARTS; do
        f=$p.vtra; [ "$p" = constants ] && f=constants.tbl
        cp "$SRC/$f" "$d/$f"
    done
    sed "$expr" "$d/$file" > "$d/$file.new" && mv "$d/$file.new" "$d/$file"
    if cmp -s "$SRC/$file" "$d/$file"; then t_fail "$n" "the mutation changed nothing"; return; fi
    BACKEND_PARTS=$d QUICK=1 FAST=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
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

# a deliberately wrong expectation: a template table with one wrong byte must fail the rows
awk -F'\t' 'BEGIN { OFS = "\t" } /^binary_add\t/ { sub(/4801D8/, "4801D9", $2) } { print }' "$TABLE" > "$T_DIR/table.bad"
BACKEND_TABLE=$T_DIR/table.bad QUICK=1 FAST=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
if [ $? != 0 ] && grep -q '^FAIL backend/row/binary_add' "$T_DIR/m.out"; then t_pass wrong_table_row; else t_fail wrong_table_row "run.sh did not fail on a wrong table byte"; fi

# the untouched parts pass
QUICK=1 FAST=1 sh "$HERE/run.sh" > "$T_DIR/m.out" 2>&1
if [ $? = 0 ]; then t_pass faithful; else t_fail faithful "run.sh failed on the untouched parts: $(grep -m 2 '^FAIL' "$T_DIR/m.out" | tr '\n' '|')"; fi
t_summary
