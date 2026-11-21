#!/bin/sh
# run.sh [--selftest] [case ...] : the gate of std/core/clib.vtra.
#   1. contract      every symbol of contract.table is declared in the module or its parts, and every $export symbol of the document that is not declared is
#                    named in clib/GAPS.md or docs/.vetra/tests/stdlib/core/clib/RENAMES.md (UNACCOUNTED otherwise); support/runtime/contract.sh
#   2. generated     stamp_check (the generated parts equal their templates) and gen_cases.sh --check (the generated units equal the oracle output)
#   3. doc census    the class census of the vetra blocks of the document equals doc_census.table
#   4. cases         every unit with an expect file, built with build_unit.sh (path A); path B (the interpreter, level 0 only) is reported as SKIP(path-b)
# --selftest proves the gate can fail: an unknown symbol in the contract, a changed expectation, and every mutation of mutation.table (lines
# "file under std/core|sed script|unit that must fail") must make the named unit fail.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
export LC_ALL=C
TOOLS=$VETRA/tests/tools
SRC=$VETRA/std/core
SR=$VETRA/tests/stdlib/support/runtime
VTEST_PATH_A="sh $HERE/build_unit.sh"; export VTEST_PATH_A
unset VTEST_PATH_B

if [ "${1:-}" = "--selftest" ]; then
    T=$(mktemp -d "${TMPDIR:-/tmp}/clibself.XXXXXX") || exit 99
    trap 'rm -rf "$T"' EXIT
    rc=0
    { cat "$HERE/contract.table"; echo "no_such_symbol_anywhere|selftest"; } > "$T/table"
    sh "$SR/contract.sh" clib std-clib-library "$T/table" > /dev/null 2>&1 && { echo "selftest: the contract accepted an unknown symbol"; rc=1; }
    mkdir "$T/suite"; cp "$HERE"/*.vtra "$HERE"/*.expect "$HERE"/*.rc "$T/suite/" 2> /dev/null
    first=$(cd "$T/suite" && ls | sed -n 's/\.expect$//p' | head -1)
    printf 'ok deliberately_changed 1\n' >> "$T/suite/$first.expect"
    sh "$TOOLS/vtest.sh" "$T/suite" "$first" > /dev/null 2>&1 && { echo "selftest: a wrong expectation passed"; rc=1; }
    printf '%s\n' 99 > "$T/suite/exit_hooks.rc"
    sh "$TOOLS/vtest.sh" "$T/suite" exit_hooks > /dev/null 2>&1 && { echo "selftest: a wrong exit status passed"; rc=1; }
    while IFS='|' read -r file script unit; do
        case $file in ''|'#'*) continue ;; esac
        rm -rf "$T/lib"; mkdir -p "$T/lib"; cp -r "$SRC/." "$T/lib/"
        sed -i "$script" "$T/lib/$file"
        cmp -s "$T/lib/$file" "$SRC/$file" && { echo "selftest: mutation of $file changed nothing: $script"; rc=1; continue; }
        VT_CORE_ROOT=$T/lib sh "$TOOLS/vtest.sh" "$HERE" "$unit" > /dev/null 2>&1 && { echo "selftest: mutation of $file survived $unit: $script"; rc=1; }
    done < "$HERE/mutation.table"
    [ "$rc" -eq 0 ] && echo "clib gate selftest: ok"
    exit $rc
fi
fail=0
sh "$SR/contract.sh" clib std-clib-library "$HERE/contract.table" || fail=1
sh "$TOOLS/stamp_check.sh" | tail -1
sh "$TOOLS/stamp_check.sh" > /dev/null || fail=1
sh "$HERE/gen_cases.sh" --check || fail=1
sh "$VETRA/tests/stdlib/support/platform/doc_census.sh" std-clib-library "$HERE/doc_census.table" || fail=1
sh "$TOOLS/vtest.sh" "$HERE" "$@" || fail=1
[ "$fail" -eq 0 ] && echo "stdlib clib: all passed" || echo "stdlib clib: FAILURES"
exit $fail
