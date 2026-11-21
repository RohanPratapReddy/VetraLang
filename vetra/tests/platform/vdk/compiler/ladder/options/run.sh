#!/bin/sh
# tests/platform/vdk/compiler/ladder/options/run.sh : the command-line options and the limits of the language levels (--lang, --feat, --root,
# the pragma without an option, the unit count limit). Format: docs/.vetra/tests/platform/vdk/compiler/ladder/options/FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE
#   (reference, release), TMPDIR. POSIX sh + coreutils + awk only. One line FAIL ladder_options/<name>: <detail> per failure and a last line
#   with the counts.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_options
REF=$PRIMITIVE
[ -x "$REF" ] || { echo "FAIL ladder_options: no executable reference compiler: $REF"; exit 99; }
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
[ -x "$CANDIDATE" ] || { echo "FAIL ladder_options: no executable candidate: $CANDIDATE"; exit 99; }
W=$T_DIR/w
mkdir -p "$W"
cd "$W" || exit 99

printf '$fn:"main"() -> int64 { $ret 7; }\n' > ok.vtra
printf "\$fn:\"main\"() -> int64 { \$ret 'A'; }\n" > chr.vtra
printf "\$lang: 1;\n\$fn:\"main\"() -> int64 { \$ret 'A'; }\n" > pragma.vtra
printf "\$lang: 1\n\$fn:\"main\"() -> int64 {\n    \$ret 'A'\n}\n" > pragma_eol.vtra
printf '$fn:"main"() -> int64 {\n    $ret 0;\n}\n$loop { }\n' > loop.vtra

# the usage text of the primitive compiler (an unknown option)
env -i "$REF" ok.vtra -o o --bogus > /dev/null 2> usage.want </dev/null
[ "$(wc -c < usage.want)" -gt 50 ] || { t_fail reference_usage "the reference printed no usage text"; t_summary; exit 1; }

# usage NAME ARGS... : the candidate ends with exit status 2, nothing on standard output, the usage text on standard error and no output file
usage() {
    un=$1; shift
    rm -f o; env -i "$CANDIDATE" "$@" > u.out 2> u.err </dev/null; ur=$?
    [ "$ur" = 2 ] || { t_fail "usage.$un" "exit status $ur, want 2 ($(head -c 150 u.err | tr '\n' '|'))"; return; }
    [ -s u.out ] && { t_fail "usage.$un" "unexpected standard output"; return; }
    cmp -s u.err usage.want || { t_fail "usage.$un" "the usage text differs from the primitive compiler's"; return; }
    [ -e o ] && { t_fail "usage.$un" "output file created"; return; }
    t_pass "usage.$un"
}
# accept NAME SRC WANT ARGS... : compiles SRC (exit 0, no stderr) and the program exits with status WANT
accept() {
    an=$1; as=$2; aw=$3; shift 3
    rm -f o; env -i "$CANDIDATE" "$as" -o o "$@" > a.out 2> a.err </dev/null; ar=$?
    [ "$ar" = 0 ] || { t_fail "accept.$an" "exit status $ar ($(head -c 200 a.err | tr '\n' '|'))"; return; }
    [ -s a.err ] && { t_fail "accept.$an" "unexpected standard error"; return; }
    ( env -i ./o > /dev/null 2>&1 </dev/null ); ap=$?
    [ "$ap" = "$aw" ] || { t_fail "accept.$an" "program exit $ap, want $aw"; return; }
    t_pass "accept.$an"
}
# reject NAME SRC WANTLINE ARGS... : the candidate rejects with exactly this diagnostic line (exit 1, no output file)
reject() {
    rn=$1; rs=$2; rw=$3; shift 3
    rm -f o; env -i "$CANDIDATE" "$rs" -o o "$@" > r.out 2> r.err </dev/null; rr=$?
    [ "$rr" = 1 ] || { t_fail "reject.$rn" "exit status $rr, want 1 ($(head -c 150 r.err | tr '\n' '|'))"; return; }
    [ "$(cat r.err)" = "$rw" ] || { t_fail "reject.$rn" "diagnostic '$(head -c 200 r.err)', want '$rw'"; return; }
    [ -e o ] && { t_fail "reject.$rn" "output file created"; return; }
    t_pass "reject.$rn"
}

# ---- usage errors: bad values of the ladder options
usage lang_without_value ok.vtra -o o --lang
usage lang_word ok.vtra -o o --lang x
accept lang_two ok.vtra 7 --lang 2
usage lang_four ok.vtra -o o --lang 16
usage lang_negative ok.vtra -o o --lang -1
usage lang_empty ok.vtra -o o --lang ""
usage lang_fraction ok.vtra -o o --lang 1.0
usage lang_hex ok.vtra -o o --lang 0x1
usage lang_leading_blank ok.vtra -o o --lang " 1"
usage lang_trailing_blank ok.vtra -o o --lang "1 "
usage lang_plus ok.vtra -o o --lang +1
usage lang_huge ok.vtra -o o --lang 99999999999999999999
usage lang_last_value_wins_and_is_bad ok.vtra -o o --lang 1 --lang 16
usage lang_value_looks_like_an_option ok.vtra -o o --lang --dump-tokens
usage feat_without_value ok.vtra -o o --feat
usage feat_zero ok.vtra -o o --feat F1.00
usage feat_thirteen ok.vtra -o o --feat F1.13
usage feat_one_digit ok.vtra -o o --feat F1.1
usage feat_other_family ok.vtra -o o --feat F16.01
usage profile_other ok.vtra -o o --profile wide
usage profile_without_value ok.vtra -o o --profile
accept profile_std ok.vtra 7 --profile std
accept profile_std_with_level ok.vtra 7 --lang 3 --profile std
accept feat_stdprofile_name ok.vtra 7 --feat stdprofile
accept feat_float_and_string_and_generic_ids ok.vtra 7 --feat F13.02,F14.01,F15.01
usage feat_fourteen_two ok.vtra -o o --feat F14.02
usage feat_fifteen_two ok.vtra -o o --feat F15.02
usage feat_level_two_unknown_id ok.vtra -o o --feat F2.08
usage feat_level_two_zero ok.vtra -o o --feat F2.00
usage feat_level_three_unknown_id ok.vtra -o o --feat F3.08
usage feat_level_three_zero ok.vtra -o o --feat F3.00
usage feat_empty ok.vtra -o o --feat ""
usage feat_trailing_comma ok.vtra -o o --feat level,
usage feat_leading_comma ok.vtra -o o --feat ,level
usage feat_double_comma ok.vtra -o o --feat level,,sized
usage feat_unknown_name ok.vtra -o o --feat nosuch
usage feat_capitals ok.vtra -o o --feat LEVEL
usage feat_lowercase_id ok.vtra -o o --feat f1.01
usage feat_bad_item_after_good_ones ok.vtra -o o --feat level,imports,bogus
usage root_without_value ok.vtra -o o --root
usage root_without_equals ok.vtra -o o --root pkg
usage root_without_name ok.vtra -o o --root =dir
usage root_without_directory ok.vtra -o o --root pkg=
usage root_name_with_a_hyphen ok.vtra -o o --root a-b=dir
usage root_name_with_a_dot ok.vtra -o o --root a.b=dir
usage root_name_with_a_blank ok.vtra -o o --root "a b=dir"
usage root_name_with_a_dollar ok.vtra -o o --root '$pkg=dir'
roots17=
for n in a b c d e f g h i j k l m n o p q; do roots17="$roots17 --root r$n=dir"; done
# shellcheck disable=SC2086
usage roots_seventeen_entries ok.vtra -o o $roots17
# the unknown options stay usage errors
usage unknown_option ok.vtra -o o --bogus
usage lang_spelled_with_one_dash ok.vtra -o o -lang 1
usage lang_in_capitals ok.vtra -o o --LANG 1
usage lang_with_an_equals_sign ok.vtra -o o --lang=1
usage langs ok.vtra -o o --langs 1
usage options_before_the_output ok.vtra --lang 1 -o o
usage root_second_entry_without_value ok.vtra -o o --root a=b --root
# ---- accepted values
accept lang_zero ok.vtra 7 --lang 0
accept lang_one ok.vtra 7 --lang 1
accept lang_with_leading_zero ok.vtra 7 --lang 01
accept lang_one_then_zero_is_level_zero ok.vtra 7 --lang 1 --lang 0
accept lang_zero_then_one_is_level_one chr.vtra 65 --lang 0 --lang 1
reject lang_one_then_zero_rejects_a_character_literal chr.vtra "[ERR_BOOT_001] invalid character in source (chr.vtra:1)" --lang 1 --lang 0
reject no_option_is_level_zero chr.vtra "[ERR_BOOT_001] invalid character in source (chr.vtra:1)"
accept lang_one_accepts_a_character_literal chr.vtra 65 --lang 1
accept feat_single_id ok.vtra 7 --lang 1 --feat F1.01
accept feat_all_ids ok.vtra 7 --lang 1 --feat F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12
accept feat_all_names ok.vtra 7 --lang 1 --feat level,imports,constants,sized,casts,literals,assignops,inference,loops,switch,manyparams,traps
accept feat_level_three_ids ok.vtra 7 --lang 3 --feat F3.01,F3.02,F3.03,F3.04,F3.05,F3.06,F3.07
accept feat_level_three_names ok.vtra 7 --lang 3 --feat syscallform,atomics,cpuops,narrowmemory,narrowaddress,stdroot,arrayarguments
accept feat_repeated_item ok.vtra 7 --lang 1 --feat level,level,F1.01
accept feat_without_lang_is_accepted ok.vtra 7 --feat F1.06
accept feat_second_list_replaces_the_first chr.vtra 65 --lang 1 --feat F1.01 --feat F1.06
reject feat_first_list_without_literals_leaves_the_character_invalid chr.vtra "[ERR_BOOT_001] invalid character in source (chr.vtra:1)" --lang 1 --feat F1.01
accept feat_with_literals_on_accepts_the_character chr.vtra 65 --lang 1 --feat F1.06
reject feat_with_loops_only_keeps_character_invalid chr.vtra "[ERR_BOOT_001] invalid character in source (chr.vtra:1)" --lang 1 --feat F1.09
accept root_single_entry ok.vtra 7 --root pkg=dir
accept root_name_with_digits_and_underscore ok.vtra 7 --root pkg_1=dir
roots16=
for n in a b c d e f g h i j k l m n o p; do roots16="$roots16 --root r$n=dir"; done
# shellcheck disable=SC2086
accept roots_sixteen_entries ok.vtra 7 $roots16
accept root_same_name_sixteen_times ok.vtra 7 --root a=1 --root a=2 --root a=3 --root a=4 --root a=5 --root a=6 --root a=7 --root a=8 --root a=9 --root a=10 --root a=11 --root a=12 --root a=13 --root a=14 --root a=15 --root a=16
usage root_same_name_seventeen_times ok.vtra -o o --root a=1 --root a=2 --root a=3 --root a=4 --root a=5 --root a=6 --root a=7 --root a=8 --root a=9 --root a=10 --root a=11 --root a=12 --root a=13 --root a=14 --root a=15 --root a=16 --root a=17
accept options_in_any_order_after_the_output ok.vtra 7 --root pkg=dir --arena-mb 24 --lang 1 --eol-semicolons --feat level
accept ladder_options_do_not_disturb_the_arena_option ok.vtra 7 --lang 1 --arena-mb 17
# ---- the features of language level 1b: ids F1.20 .. F1.26 and their names (the hole F1.13 .. F1.19 stays invalid)
usage feat_id_nineteen ok.vtra -o o --feat F1.19
usage feat_id_twenty_seven ok.vtra -o o --feat F1.27
usage feat_id_twenty_one_digit ok.vtra -o o --feat F1.2
usage feat_id_twenty_trailing_comma ok.vtra -o o --feat F1.20,
usage feat_name_pointers_in_capitals ok.vtra -o o --feat POINTERS
usage feat_name_pointer_singular ok.vtra -o o --feat pointer
usage feat_name_slices_capitalised ok.vtra -o o --feat Slices
usage feat_name_sizeof_with_parentheses ok.vtra -o o --feat 'sizeof()'
usage feat_good_level_one_b_id_then_a_bad_one ok.vtra -o o --feat F1.20,F1.26,F1.35
accept feat_id_pointers ok.vtra 7 --lang 1 --feat F1.20
accept feat_id_buffers ok.vtra 7 --lang 1 --feat F1.21
accept feat_id_arrays ok.vtra 7 --lang 1 --feat F1.22
accept feat_id_slices ok.vtra 7 --lang 1 --feat F1.23
accept feat_id_strings ok.vtra 7 --lang 1 --feat F1.24
accept feat_id_sizeof ok.vtra 7 --lang 1 --feat F1.25
accept feat_id_foreach ok.vtra 7 --lang 1 --feat F1.26
accept feat_name_pointers ok.vtra 7 --lang 1 --feat pointers
accept feat_name_buffers ok.vtra 7 --lang 1 --feat buffers
accept feat_name_arrays ok.vtra 7 --lang 1 --feat arrays
accept feat_name_slices ok.vtra 7 --lang 1 --feat slices
accept feat_name_strings ok.vtra 7 --lang 1 --feat strings
accept feat_name_sizeof ok.vtra 7 --lang 1 --feat sizeof
accept feat_name_foreach ok.vtra 7 --lang 1 --feat foreach
accept feat_all_level_one_b_ids ok.vtra 7 --lang 1 --feat F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26
accept feat_all_level_one_b_names ok.vtra 7 --lang 1 --feat pointers,buffers,arrays,slices,strings,sizeof,foreach
accept feat_ids_and_names_of_both_rungs_mixed ok.vtra 7 --lang 1 --feat F1.01,sized,F1.20,arrays,F1.26,traps
accept feat_level_one_b_id_without_lang ok.vtra 7 --feat F1.23
# ---- the features of language level 2: ids F2.01 .. F2.07 and their names (F2.00 and F2.08 stay invalid)
accept feat_level_two_ids ok.vtra 7 --lang 2 --feat F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07
accept feat_level_two_names ok.vtra 7 --lang 2 --feat payloadenums,constructors,matches,exhaustiveness,preludes,methods,overloads
accept feat_level_two_id_without_lang ok.vtra 7 --feat F2.07
accept feat_both_series_mixed ok.vtra 7 --lang 2 --feat F1.01,F2.03,pointers,overloads
usage feat_good_level_two_id_then_a_bad_one ok.vtra -o o --feat F2.01,F2.07,F2.08
accept feat_level_one_b_name_at_level_zero_is_accepted ok.vtra 7 --lang 0 --feat slices
accept feat_repeated_level_one_b_id_and_name ok.vtra 7 --lang 1 --feat F1.24,strings,F1.24
printf '$fn:"main"() -> int64 { $ret $sizeof(int64); }\n' > fs_sizeof.vtra
printf '$fn:"main"() -> int64 { $var: int64 x <- 5; $var: &int64 p <- &x; $ret *p; }\n' > fs_pointers.vtra
printf '$fn:"main"() -> int64 {\n    $var: Arr[int64:4] a;\n    a[1] <- 9;\n    $ret a[1];\n}\n' > fs_arrays.vtra
printf '$buf[int32:4] b;\n$fn:"main"() -> int64 {\n    b[1] <- 3;\n    $ret b[1];\n}\n' > fs_buffers.vtra
printf '$buf[uint8:8] b;\n$fn:"main"() -> int64 {\n    $var: &[uint8] s <- $slice(b, 3);\n    $ret s.len;\n}\n' > fs_slices.vtra
printf '$fn:"main"() -> int64 {\n    $var: str s <- "abc";\n    $ret s.len;\n}\n' > fs_strings.vtra
printf '$fn:"main"() -> int64 {\n    $var: Arr[int64:3] a;\n    $var: int64 n <- 0;\n    $for (x in a) { n <- n + 1; }\n    $ret n;\n}\n' > fs_foreach.vtra
accept feat_sizeof_on_gives_the_size fs_sizeof.vtra 8 --lang 1 --feat F1.25
reject feat_sizeof_off_is_an_unknown_keyword fs_sizeof.vtra "[ERR_BOOT_001] unknown \$-keyword (fs_sizeof.vtra:1)" --lang 1 --feat F1.01
accept feat_pointers_on_dereferences fs_pointers.vtra 5 --lang 1 --feat F1.20
reject feat_pointers_off_is_the_level_zero_type_error fs_pointers.vtra "[ERR_BOOT_001] expected identifier (fs_pointers.vtra:1)" --lang 1 --feat F1.01
accept feat_arrays_on_indexes fs_arrays.vtra 9 --lang 1 --feat F1.20,F1.22
reject feat_arrays_off_leaves_arr_unknown fs_arrays.vtra "[ERR_BOOT_001] unknown type name (fs_arrays.vtra:2)" --lang 1 --feat F1.20
accept feat_buffers_on_takes_wide_elements fs_buffers.vtra 3 --lang 1 --feat F1.20,F1.21,F1.22,F1.04
reject feat_buffers_off_wants_bytes fs_buffers.vtra "[ERR_BOOT_001] buffer element type must be uint8 (fs_buffers.vtra:1)" --lang 1 --feat F1.20,F1.22,F1.04
accept feat_slices_on_makes_a_slice fs_slices.vtra 3 --lang 1 --feat F1.20,F1.23
reject feat_slices_off_is_an_unknown_keyword fs_slices.vtra "[ERR_BOOT_001] unknown \$-keyword (fs_slices.vtra:3)" --lang 1 --feat F1.20
accept feat_strings_on_takes_the_type fs_strings.vtra 3 --lang 1 --feat F1.20,F1.23,F1.24
reject feat_strings_off_leaves_str_unknown fs_strings.vtra "[ERR_BOOT_001] unknown type name (fs_strings.vtra:2)" --lang 1 --feat F1.20,F1.23
accept feat_foreach_on_iterates fs_foreach.vtra 3 --lang 1 --feat F1.09,F1.20,F1.22,F1.26
reject feat_foreach_off_keeps_the_range_loop_message fs_foreach.vtra "[ERR_BOOT_001] expected '..' (fs_foreach.vtra:4)" --lang 1 --feat F1.09,F1.20,F1.22
printf '$fn:"main"() -> int64 {\n    $var: Arr[int64:4] a;\n    $ret a[1:3].len;\n}\n' > fs_slicing.vtra
accept feat_slicing_with_slices_on fs_slicing.vtra 2 --lang 1 --feat F1.20,F1.22,F1.23
reject feat_slicing_with_slices_off_is_an_index_error fs_slicing.vtra "[ERR_BOOT_001] expected ']' (fs_slicing.vtra:3)" --lang 1 --feat F1.20,F1.22
# ---- a pragma without any level option
accept pragma_alone_selects_level_one pragma.vtra 65
reject pragma_alone_and_lang_zero_exceeds pragma.vtra "[ERR_BOOT_001] language level pragma exceeds --lang (pragma.vtra:1)" --lang 0
accept pragma_with_lang_one pragma.vtra 65 --lang 1
reject pragma_malformed_without_the_eol_option pragma_eol.vtra "[ERR_BOOT_001] malformed language level pragma (pragma_eol.vtra:1)"
accept pragma_without_semicolon_under_the_eol_option pragma_eol.vtra 65 --eol-semicolons
env -i "$CANDIDATE" pragma.vtra -o o --dump-tokens > d.out 2> d.err </dev/null; dr=$?
printf 'KW_FN 2\nOP_COLON 2\nSTR 2 4 "main"\n' > d.want
if [ "$dr" = 0 ] && head -n 3 d.out | cmp -s - d.want; then t_pass dump.pragma_alone_selects_level_one; else t_fail dump.pragma_alone_selects_level_one "exit $dr, $(head -n 3 d.out | tr '\n' '|')"; fi
if grep -q '^CHAR 2 65$' d.out; then t_pass dump.pragma_alone_scans_the_character; else t_fail dump.pragma_alone_scans_the_character "no CHAR token"; fi
reject level_zero_keeps_the_unknown_keyword loop.vtra "[ERR_BOOT_001] unknown \$-keyword (loop.vtra:4)"
# ---- a level-0 program compiles to the same bytes at every level setting, and as the primitive compiler does
env -i "$REF" ok.vtra -o ref.bin > /dev/null 2>&1 </dev/null
printf '$lang: 1;\n$fn:"main"() -> int64 { $ret 7; }\n' > ok_pragma.vtra
printf '$lang: 0;\n$fn:"main"() -> int64 { $ret 7; }\n' > ok_pragma_zero.vtra
same_bytes() {
    sb=$1; src=$2; shift 2
    rm -f o; env -i "$CANDIDATE" "$src" -o o "$@" > /dev/null 2>&1 </dev/null
    if cmp -s o ref.bin; then t_pass "bytes.$sb"; else t_fail "bytes.$sb" "binary differs from the primitive compiler's"; fi
}
same_bytes no_option ok.vtra
same_bytes lang_zero ok.vtra --lang 0
same_bytes lang_one ok.vtra --lang 1
same_bytes lang_one_feat_level ok.vtra --lang 1 --feat F1.01
same_bytes lang_one_all_features_off_but_one ok.vtra --lang 1 --feat F1.12
same_bytes pragma_one ok_pragma.vtra
same_bytes pragma_zero ok_pragma_zero.vtra
same_bytes pragma_one_and_lang_one ok_pragma.vtra --lang 1
same_bytes pragma_zero_and_lang_one ok_pragma_zero.vtra --lang 1
same_bytes with_roots ok.vtra --lang 1 --root a=b
# ---- import paths relative to the root directory and root entries with trailing slashes
mkdir -p lib/sub
printf '$import: ./sub/b;\n$fn:"fa"() -> int64 { $ret fb() + 1; }\n' > lib/a.vtra
printf '$fn:"fb"() -> int64 { $ret 40; }\n' > lib/sub/b.vtra
printf '$import: $v::a;\n$fn:"main"() -> int64 { $ret fa(); }\n' > viaroot.vtra
accept root_directory_plain viaroot.vtra 41 --lang 1 --root v=lib
accept root_directory_with_trailing_slash viaroot.vtra 41 --lang 1 --root v=lib/
accept root_directory_with_dot_prefix viaroot.vtra 41 --lang 1 --root v=./lib
accept root_directory_absolute viaroot.vtra 41 --lang 1 --root v="$W/lib"
accept root_directory_with_dotdot viaroot.vtra 41 --lang 1 --root v=lib/sub/..
reject root_unknown_name_with_roots_given viaroot.vtra "[ERR_BOOT_001] unknown import root (viaroot.vtra:1)" --lang 1 --root w=lib
reject root_missing_directory viaroot.vtra "[ERR_BOOT_006] cannot read imported unit: errno 2 (viaroot.vtra:1)" --lang 1 --root v=nodir
# ---- language level 2: --lang 2, the pragma, the tokens of the new constructs with the features on and off, the unit-level rule
# dumpcase NAME SRC ARGS... : the token dump of SRC (the expectation is the file d2.want, written by the caller) is exactly that, exit status 0
dumpcase() {
    dn=$1; ds=$2; shift 2
    env -i "$CANDIDATE" "$ds" -o o "$@" --dump-tokens > d2.out 2> d2.err </dev/null; dq=$?
    if [ "$dq" = 0 ] && cmp -s d2.out d2.want; then t_pass "dump.$dn"; else t_fail "dump.$dn" "exit $dq, $(head -c 150 d2.out | tr '\n' '|') $(head -c 100 d2.err)"; fi
}
printf '$lang: 2;\n$fn:"main"() -> int64 { $ret 7; }\n' > ok_pragma2.vtra
printf '$lang: 16;\n$fn:"main"() -> int64 { $ret 7; }\n' > p4.vtra
printf '$lang: 1;\n$fn:"main"() -> int64 {\n    $match: 1 { _ => { } }\n    $ret 7;\n}\n' > p1m.vtra
printf '$lang: 2;\n$fn:"main"() -> int64 { $ret 65; }\n' > p2.vtra
accept pragma_two_alone p2.vtra 65
accept pragma_two_with_lang_two p2.vtra 65 --lang 2
reject pragma_two_exceeds_lang_one p2.vtra "[ERR_BOOT_001] language level pragma exceeds --lang (p2.vtra:1)" --lang 1
reject pragma_two_exceeds_lang_zero p2.vtra "[ERR_BOOT_001] language level pragma exceeds --lang (p2.vtra:1)" --lang 0
reject pragma_four_is_not_available p4.vtra "[ERR_BOOT_001] language level is not available in this compiler (p4.vtra:1)"
reject pragma_four_with_lang_two_is_not_available p4.vtra "[ERR_BOOT_001] language level is not available in this compiler (p4.vtra:1)" --lang 2
reject pragma_four_with_lang_one_is_not_available p4.vtra "[ERR_BOOT_001] language level is not available in this compiler (p4.vtra:1)" --lang 1
accept pragma_one_below_lang_two pragma.vtra 65 --lang 2
reject pragma_one_keeps_match_unknown_at_lang_two p1m.vtra "[ERR_BOOT_001] unknown \$-keyword (p1m.vtra:3)" --lang 2
reject lang_one_keeps_match_unknown p1m.vtra "[ERR_BOOT_001] unknown \$-keyword (p1m.vtra:3)" --lang 1
reject level_two_features_off_keep_match_unknown p1m.vtra "[ERR_BOOT_001] unknown \$-keyword (p1m.vtra:3)" --lang 2 --feat F1.01,F1.06,F1.09,F2.01,F2.02,F2.04,F2.05,F2.06,F2.07
printf '$fn:"main"() -> int64 { $ret 7 @ 1; }\n' > fs_at.vtra
reject lang_one_keeps_at_an_invalid_character fs_at.vtra "[ERR_BOOT_001] invalid character in source (fs_at.vtra:1)" --lang 1
reject level_two_with_preludes_off_keeps_at_invalid fs_at.vtra "[ERR_BOOT_001] invalid character in source (fs_at.vtra:1)" --lang 2 --feat F2.01,F2.02,F2.03,F2.04,F2.06,F2.07
printf '$fn:"main"() -> int64 { $ret 7 => 1; }\n' > fs_arrow.vtra
reject lang_one_keeps_the_arrow_as_two_tokens fs_arrow.vtra "[ERR_BOOT_001] expected ';' (fs_arrow.vtra:1)" --lang 1
reject level_two_with_matches_off_keeps_the_arrow_as_two_tokens fs_arrow.vtra "[ERR_BOOT_001] expected ';' (fs_arrow.vtra:1)" --lang 2 --feat F1.34,F2.01,F2.02,F2.04,F2.05,F2.06,F2.07
printf '$match => @ ==> <= >= != > =\n' > t2.vtra
printf 'KW_MATCH 1\nOP_FATARROW 1\nOP_AT 1\nOP_EQ 1\nOP_GT 1\nOP_LE 1\nOP_GE 1\nOP_NE 1\nOP_GT 1\nOP_ASSIGN 1\nEOF 2\n' > d2.want
dumpcase tokens_at_lang_two t2.vtra --lang 2
dumpcase tokens_with_the_three_features_by_name t2.vtra --lang 2 --feat matches,preludes,enumerations
printf '$match => ==> <= >= != >\n' > t2m.vtra
printf 'KW_MATCH 1\nOP_FATARROW 1\nOP_EQ 1\nOP_GT 1\nOP_LE 1\nOP_GE 1\nOP_NE 1\nOP_GT 1\nEOF 2\n' > d2.want
dumpcase tokens_with_only_matches_on t2m.vtra --lang 2 --feat matches
printf '@ @ ==>\n' > t2a.vtra
printf 'OP_AT 1\nOP_AT 1\nOP_EQ 1\nOP_GT 1\nEOF 2\n' > d2.want
dumpcase tokens_with_only_preludes_on t2a.vtra --lang 2 --feat preludes
printf 'OP_AT 1\nOP_AT 1\nOP_EQ 1\nOP_GT 1\nEOF 2\n' > d2.want
dumpcase tokens_with_both_names_and_ids t2a.vtra --lang 2 --feat F2.05,F2.03
printf '$match\n' > t2k.vtra
printf 'KW_MATCH 1\nEOF 2\n' > d2.want
dumpcase keyword_with_the_id_of_the_feature t2k.vtra --lang 2 --feat F2.03
dumpcase keyword_with_the_name_of_the_feature t2k.vtra --lang 2 --feat matches
reject keyword_needs_level_two_even_with_the_feature t2k.vtra "[ERR_BOOT_001] unknown \$-keyword (t2k.vtra:1)" --lang 1 --feat F2.03
printf '= > ==\n' > t2e.vtra
printf 'OP_ASSIGN 1\nOP_GT 1\nOP_EQ 1\nEOF 2\n' > d2.want
dumpcase equals_and_greater_are_unchanged_at_lang_two t2e.vtra --lang 2
dumpcase equals_and_greater_are_unchanged_at_lang_one t2e.vtra --lang 1
printf '<= >=\n' > t2l.vtra
printf 'OP_LE 1\nOP_GE 1\nEOF 2\n' > d2.want
dumpcase comparison_operators_are_unchanged_at_lang_two t2l.vtra --lang 2
# units: an imported unit's pragma is at least 1 and at most the effective level
mkdir -p ul
printf '$lang: 1;\n$fn:"lone"() -> int64 { $ret 5; }\n' > ul/one.vtra
printf '$lang: 2;\n$fn:"ltwo"() -> int64 { $ret 6; }\n' > ul/two.vtra
printf '$lang: 3;\n$fn:"lthree"() -> int64 { $ret 6; }\n' > ul/three.vtra
printf '$lang: 0;\n$fn:"lzero"() -> int64 { $ret 6; }\n' > ul/zero.vtra
printf '$fn:"lnone"() -> int64 { $ret 8; }\n' > ul/none.vtra
for u in one two three zero none; do
    printf '$import: ./ul/%s;\n$fn:"main"() -> int64 { $ret 0; }\n' "$u" > imp_$u.vtra
    printf '$lang: 1;\n$import: ./ul/%s;\n$fn:"main"() -> int64 { $ret 0; }\n' "$u" > imp1_$u.vtra
    printf '$lang: 2;\n$import: ./ul/%s;\n$fn:"main"() -> int64 { $ret 0; }\n' "$u" > imp2_$u.vtra
done
accept unit_pragma_one_in_a_lang_two_root imp_one.vtra 0 --lang 2
accept unit_pragma_two_in_a_lang_two_root imp_two.vtra 0 --lang 2
accept unit_without_pragma_in_a_lang_two_root imp_none.vtra 0 --lang 2
accept unit_pragma_one_in_a_pragma_two_root imp2_one.vtra 0
accept unit_pragma_two_in_a_pragma_two_root imp2_two.vtra 0
accept unit_pragma_one_in_a_pragma_one_root imp1_one.vtra 0
reject unit_pragma_two_in_a_lang_one_root imp_two.vtra "[ERR_BOOT_001] unit level differs from the root (ul/two.vtra:1)" --lang 1
reject unit_pragma_two_in_a_pragma_one_root imp1_two.vtra "[ERR_BOOT_001] unit level differs from the root (ul/two.vtra:1)"
reject unit_pragma_three_in_a_lang_two_root imp_three.vtra "[ERR_BOOT_001] unit level differs from the root (ul/three.vtra:1)" --lang 2
reject unit_pragma_zero_in_a_lang_two_root imp_zero.vtra "[ERR_BOOT_001] unit level differs from the root (ul/zero.vtra:1)" --lang 2
# a level-0 program and a level-1 program compile to the same bytes at level 2
same_bytes lang_two ok.vtra --lang 2
same_bytes lang_two_with_every_level_two_feature ok.vtra --lang 2 --feat F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07
same_bytes lang_two_with_only_one_feature ok.vtra --lang 2 --feat F2.07
same_bytes pragma_two ok_pragma2.vtra
env -i "$CANDIDATE" pragma.vtra -o b1.bin --lang 1 > /dev/null 2>&1 </dev/null
env -i "$CANDIDATE" pragma.vtra -o b2.bin --lang 2 > /dev/null 2>&1 </dev/null
if cmp -s b1.bin b2.bin; then t_pass bytes.level_one_program_at_lang_two_equals_lang_one; else t_fail bytes.level_one_program_at_lang_two_equals_lang_one "binaries differ"; fi
# ---- the unit count limit: 4096 units in all
mkdir -p many
awk 'BEGIN { for (i = 0; i < 4097; i++) { n = sprintf("%c%c%c", 97 + int(i / 676), 97 + int(i / 26) % 26, 97 + i % 26); print "$fn:\"get_" n "\"() -> int64 { $ret 1; }" > ("many/u" n ".vtra"); close("many/u" n ".vtra") } }'
mkmany() { # COUNT: root with COUNT imports (one per line from line 2) and a main
    awk -v c="$1" 'BEGIN { print "$fn:\"main\"() -> int64 { $ret 0; }"; for (i = 0; i < c; i++) printf "$import: ./many/u%c%c%c;\n", 97 + int(i / 676), 97 + int(i / 26) % 26, 97 + i % 26 }' > "$2"
}
mkmany 4095 many_ok.vtra
mkmany 4096 many_over.vtra
accept units_exactly_at_the_limit many_ok.vtra 0 --lang 1 --arena-mb 64
reject units_one_beyond_the_limit many_over.vtra "[ERR_BOOT_002] more than 4096 units (many_over.vtra:4097)" --lang 1 --arena-mb 64
# the same unit imported again and again is one unit
awk 'BEGIN { print "$fn:\"main\"() -> int64 { $ret get_aaa(); }"; for (i = 0; i < 6000; i++) print "$import: ./many/uaaa;" }' > many_same.vtra
accept same_unit_imported_six_thousand_times many_same.vtra 1 --lang 1 --arena-mb 64
t_summary
