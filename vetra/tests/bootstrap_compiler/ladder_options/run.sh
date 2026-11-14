#!/bin/sh
# tests/bootstrap_compiler/ladder_options/run.sh : the command-line options and the limits of the language levels (--lang, --feat, --root,
# the pragma without an option, the unit count limit). Format: FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE
#   (reference, release), TMPDIR. POSIX sh + coreutils + awk only. One line FAIL ladder_options/<name>: <detail> per failure and a last line
#   with the counts.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../primitive" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_options
REF=$PRIMITIVE
[ -x "$REF" ] || { echo "FAIL ladder_options: no executable reference compiler: $REF"; exit 99; }
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/bootstrap/src/bootstrap_compiler.vtra" -o "$T_DIR/candidate" --arena-mb 24 > "$T_DIR/build.out" 2>&1 \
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
usage lang_two ok.vtra -o o --lang 2
usage lang_three ok.vtra -o o --lang 3
usage lang_negative ok.vtra -o o --lang -1
usage lang_empty ok.vtra -o o --lang ""
usage lang_fraction ok.vtra -o o --lang 1.0
usage lang_hex ok.vtra -o o --lang 0x1
usage lang_leading_blank ok.vtra -o o --lang " 1"
usage lang_trailing_blank ok.vtra -o o --lang "1 "
usage lang_plus ok.vtra -o o --lang +1
usage lang_huge ok.vtra -o o --lang 99999999999999999999
usage lang_last_value_wins_and_is_bad ok.vtra -o o --lang 1 --lang 7
usage lang_value_looks_like_an_option ok.vtra -o o --lang --dump-tokens
usage feat_without_value ok.vtra -o o --feat
usage feat_zero ok.vtra -o o --feat F1.00
usage feat_thirteen ok.vtra -o o --feat F1.13
usage feat_one_digit ok.vtra -o o --feat F1.1
usage feat_other_family ok.vtra -o o --feat F2.01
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
