#!/bin/sh
# run.sh [--selftest] : the gate of std/math/math.vtra (the integer part of the math module).
#   1. contract      every symbol of contract.table is declared in the module or its parts, and every $export symbol of the document that
#                    is not declared is named in math/GAPS.md (UNACCOUNTED otherwise)
#   2. generated     stamp_check (generated parts equal their templates) and gen_tables.sh --check (generated units equal the oracle output)
#   3. cases         every unit with an expect file, built with build_unit.sh (path A); path B (the interpreter, level 0 only) is reported as SKIP(path-b)
# --selftest proves the gate can fail: an unknown symbol in the contract, a changed expectation, and every mutation of mutation.table
# (lines "file under std/math|sed script|unit that must fail") must make the named unit fail.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
TOOLS=$VETRA/tests/tools
SRC=$VETRA/std/math
DOC=$VETRA/../docs/std/math/std-math-library.md
VTEST_PATH_A="sh $HERE/build_unit.sh"; export VTEST_PATH_A
VTEST_NESTED=1; export VTEST_NESTED
unset VTEST_PATH_B

contract() {   # contract TABLE
    CT=$(mktemp -d "${TMPDIR:-/tmp}/mathcontract.XXXXXX") || exit 99
    { cat "$SRC/math.vtra" 2>/dev/null; find "$SRC/math" -name "*.vtra" 2>/dev/null | LC_ALL=C sort | xargs cat 2>/dev/null; } > "$CT/all.vtra"
    awk '{ s = $0; sub(/#.*/, "", s)
      while (match(s, /\$(fn|struct|enum|const):[ \t]*("[A-Za-z_][A-Za-z0-9_]*"|[A-Za-z_][A-Za-z0-9_]*)/)) {
        w = substr(s, RSTART, RLENGTH); sub(/^[^:]*:[ \t]*/, "", w); gsub(/"/, "", w); print w; s = substr(s, RSTART + RLENGTH) } }' "$CT/all.vtra" | sort -u > "$CT/declared"
    awk '/^\$const:/ { print $3 }' "$CT/all.vtra" | sort -u >> "$CT/declared"
    awk '/^    [A-Z][A-Za-z0-9_]* = [0-9]+,?$/ { print $1 }' "$CT/all.vtra" | sort -u >> "$CT/declared"
    sort -u "$CT/declared" -o "$CT/declared"
    viol=0
    while IFS='|' read -r sym sec; do
        case $sym in ''|'#'*) continue ;; esac
        grep -qx "$sym" "$CT/declared" || { echo "MISSING $sym ($sec)"; viol=$((viol + 1)); }
    done < "$1"
    ( cd "$TOOLS" && awk -f doc_common.awk -f doc_exports.awk "$DOC" ) | awk -F'|' '$1 == "X" { print $5 "|" $3 }' | sort -u > "$CT/exports"
    while IFS='|' read -r sym sec; do
        grep -qx "$sym" "$CT/declared" && continue
        grep -qw -- "$sym" "$VETRA/../docs/.vetra/std/math/math/GAPS.md" "$VETRA/../docs/.vetra/tests/stdlib/math/RENAMES.md" && continue
        echo "UNACCOUNTED $sym ($sec)"; viol=$((viol + 1))
    done < "$CT/exports"
    rm -rf "$CT"
    echo "contract: $viol violations"
    [ "$viol" -eq 0 ]
}

if [ "${1:-}" = "--selftest" ]; then
    T=$(mktemp -d "${TMPDIR:-/tmp}/mathself.XXXXXX") || exit 99
    trap 'rm -rf "$T"' EXIT
    rc=0
    { cat "$HERE/contract.table"; echo "no_such_symbol_anywhere|selftest"; } > "$T/table"
    contract "$T/table" > /dev/null 2>&1 && { echo "selftest: the contract accepted an unknown symbol"; rc=1; }
    mkdir "$T/suite"; cp -r "$HERE/advanced_math" "$HERE/control" "$HERE/linalg" "$HERE/math" "$HERE/numerics" "$HERE/signals" "$HERE/transforms" "$T/suite/"
    first=$(cd "$T/suite" && find . -name "*.expect" | sed "s|^\./||; s|\.expect$||" | LC_ALL=C sort | head -1)
    printf 'ok deliberately_changed 1\n' >> "$T/suite/$first.expect"
    sh "$TOOLS/vtest.sh" "$T/suite" "$first" > /dev/null 2>&1 && { echo "selftest: a wrong expectation passed"; rc=1; }
    while IFS='|' read -r file script unit; do
        case $file in ''|'#'*) continue ;; esac
        rm -rf "$T/lib"; mkdir -p "$T/lib"; cp -r "$SRC/." "$T/lib/"
        sed -i "$script" "$T/lib/$file"
        cmp -s "$T/lib/$file" "$SRC/$file" && { echo "selftest: mutation of $file changed nothing: $script"; rc=1; continue; }
        VT_MATH_ROOT=$T/lib sh "$TOOLS/vtest.sh" "$HERE" "$unit" > /dev/null 2>&1 && { echo "selftest: mutation of $file survived $unit: $script"; rc=1; }
    done < "$HERE/mutation.table"
    [ "$rc" -eq 0 ] && echo "math gate selftest: ok"
    exit $rc
fi
fail=0
contract "$HERE/contract.table" || fail=1
sh "$TOOLS/stamp_check.sh" | tail -1
sh "$TOOLS/stamp_check.sh" > /dev/null || fail=1
sh "$HERE/gen_tables.sh" --check || fail=1
sh "$TOOLS/vtest.sh" "$HERE" "$@" || fail=1
[ "$fail" -eq 0 ] && echo "stdlib math: all passed" || echo "stdlib math: FAILURES"
exit $fail
