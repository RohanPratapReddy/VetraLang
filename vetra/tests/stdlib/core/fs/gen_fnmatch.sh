#!/bin/sh
# gen_fnmatch.sh [--check] : fs_fnmatch (the glob matcher of std-fs-library section 6: * ? [set] [!set] [^set] \escape over one name) against bash pattern matching (`case`), on
# 600 random pattern and name pairs from the fixed generator state 99, plus hand typed rows for fs_glob_match (** crosses components, every other component is matched alone:
# the rows are those of the Python PurePath.full_match documentation).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
command -v bash > /dev/null || { echo "SKIP(bash)"; exit 0; }
OUT=$HERE
if [ "${1:-}" = "--check" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/genglob.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
gen_init glob_match "$OUT"
gen_import '$stdlib::fs;'
gen_group fnmatch_against_bash
awk -v seed=99 '
function rnd(n) { seed = (seed * 16807) % 2147483647; return seed % n }
BEGIN {
    nt = split("a b c . - * ? [ab] [a-c] [!a] [^b] [b-c] \\* \\? \\[ ab a* *b", T, " ")
    na = split("a b c . -", A, " ")
    for (i = 1; i <= 600; i++) {
        pl = rnd(5) + 1; pat = ""
        for (k = 0; k < pl; k++) pat = pat T[rnd(nt) + 1]
        nl = rnd(7); name = ""
        for (k = 0; k < nl; k++) name = name A[rnd(na) + 1]
        print pat "\t" name
    }
}' > "$OUT/glob.cases"
n=0
while IFS='	' read -r pat name; do
    n=$((n + 1))
    want=$(bash -c 'case "$2" in $1) printf 1 ;; *) printf 0 ;; esac' _ "$pat" "$name")
    gen_u "case_$n" "fs_fnmatch($(gen_lit "$pat"), $(gen_lit "$name")) as uint64" "$want"
done < "$OUT/glob.cases"
rm -f "$OUT/glob.cases"
gen_group fnmatch_literals
gen_t star_matches_empty 'fs_fnmatch("*", "")'
gen_t question_needs_a_byte '!fs_fnmatch("?", "")'
gen_t unclosed_bracket_is_literal 'fs_fnmatch("a[b", "a[b")'
gen_t unclosed_bracket_is_not_a_set '!fs_fnmatch("a[b", "ab")'
gen_t bracket_first_close_is_literal 'fs_fnmatch("[]a]", "]")'
gen_t bracket_range_end_dash_is_literal 'fs_fnmatch("[a-]", "-")'
gen_t negated_set '!fs_fnmatch("[!abc]", "b")'
gen_t negated_set_other 'fs_fnmatch("[!abc]", "d")'
gen_t escaped_star 'fs_fnmatch("a\\*", "a*")'
gen_t escaped_star_is_not_a_wildcard '!fs_fnmatch("a\\*", "abc")'
gen_t trailing_star_run 'fs_fnmatch("a***", "abcdef")'
gen_t star_in_the_middle 'fs_fnmatch("a*c*e", "abcde")'
gen_t star_backtracks 'fs_fnmatch("*ab*ab", "xabxabab")'
gen_t pattern_longer_than_name '!fs_fnmatch("abc", "ab")'
gen_t name_longer_than_pattern '!fs_fnmatch("ab", "abc")'
gen_group glob_match_paths
for row in '**/*.py|a/b.py|1' '**/*.py|b.py|1' '**/*.py|a/b/c.py|1' '**/*.py|a/b.txt|0' 'a/**/c|a/c|1' 'a/**/c|a/b/c|1' 'a/**/c|a/b/d/c|1' 'a/**/c|a/b|0' \
           '*|a/b|0' '*/*|a/b|1' '*|a|1' '/a/**|/a/b/c|1' '/a/**|/a|1' 'a/*|a|0' '**|x/y/z|1' 'a//b|a/b|1' '*.txt|dir/f.txt|0' '**/f.txt|dir/f.txt|1' 'a/?/c|a/b/c|1' 'a/?/c|a/bb/c|0'; do
    pat=${row%%|*}; rest=${row#*|}; path=${rest%%|*}; want=${rest##*|}
    gen_u "glob_$(printf '%s' "$pat" | tr -c 'A-Za-z0-9' _)_$(printf '%s' "$path" | tr -c 'A-Za-z0-9' _)" "fs_glob_match($(gen_lit "$pat"), $(gen_lit "$path")) as uint64" "$want"
done
gen_finish
if [ "${1:-}" = "--check" ]; then gen_compare glob_match "$OUT" "$HERE" || exit 1; echo "gen_fnmatch: current"; fi
