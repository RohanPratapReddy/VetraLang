#!/bin/sh
# module_gate.sh SUITE MODULE DOCSTEM [--selftest] : the whole gate of one std/core module (POSIX sh).
#   1. contract layer     contract.sh with SUITE/contract.table
#   2. generated cases    SUITE/gen_*.sh --check for every generator of the suite (drift of generated cases)
#   3. unit, differential, property layers   run_suite.sh SUITE (every case with an expect file; path A, and path B when SUITE/pathb.list exists)
# --selftest proves that the gate itself can fail: a contract table with an unknown symbol fails, a copy of the suite with one changed
# expectation fails, and a copy of the library with an injected fault fails the suite named in SUITE/mutation.table (lines
# "file under std/core|sed script|case that must fail").
# Exit status: 0 every layer passed, 1 otherwise.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
SUITE=$1; MODULE=$2; STEM=$3; SELF=${4:-}
rc=0
if [ "$SELF" = "--selftest" ]; then
    T=$(mktemp -d "${TMPDIR:-/tmp}/modgate.XXXXXX") || exit 99
    trap 'rm -rf "$T"' EXIT
    { cat "$SUITE/contract.table"; echo "no_such_symbol_anywhere|selftest"; } > "$T/table"
    sh "$HERE/contract.sh" "$MODULE" "$STEM" "$T/table" > /dev/null 2>&1 && { echo "selftest: contract.sh accepted an unknown symbol"; rc=1; }
    cp -r "$SUITE" "$T/suite"
    first=$(cd "$T/suite" && ls | sed -n 's/\.expect$//p' | head -1)
    printf 'ok deliberately_changed 1\n' >> "$T/suite/$first.expect"
    sh "$HERE/run_suite.sh" "$T/suite" "$first" > /dev/null 2>&1 && { echo "selftest: a wrong expectation passed"; rc=1; }
    if [ -f "$SUITE/mutation.table" ]; then
        while IFS='|' read -r file script case; do
            case $file in ''|'#'*) continue ;; esac
            rm -rf "$T/lib"; mkdir -p "$T/lib"; cp -r "$VETRA/std/core/." "$T/lib/"
            sed -i "$script" "$T/lib/$file"
            cmp -s "$T/lib/$file" "$VETRA/std/core/$file" && { echo "selftest: mutation of $file changed nothing"; rc=1; continue; }
            VT_STDLIB_ROOT=$T/lib sh "$HERE/run_suite.sh" "$SUITE" "$case" > /dev/null 2>&1 && { echo "selftest: mutation of $file survived $case"; rc=1; }
        done < "$SUITE/mutation.table"
    fi
    [ "$rc" -eq 0 ] && echo "module_gate selftest: ok"
    exit $rc
fi
sh "$HERE/contract.sh" "$MODULE" "$STEM" "$SUITE/contract.table" || rc=1
# generated parts: every <name>.stamp of the parts folder is regenerated and compared with the committed <name>.vtra (tests/tools/stamp.awk)
for t in $(find "$VETRA/std/core/$MODULE" -name "*.stamp" 2>/dev/null | LC_ALL=C sort); do
    [ -f "$t" ] || continue
    b=$(basename "$t" .stamp)
    awk -f "$VETRA/tests/tools/stamp.awk" -v list="$(dirname "$t")/stamp.list" -v template="$b.stamp" "$t" | cmp -s - "$(dirname "$t")/$b.vtra" || { echo "DRIFT std/core/$MODULE/$b.vtra"; rc=1; }
done
for g in "$SUITE"/gen_*.sh; do
    [ -f "$g" ] || continue
    sh "$g" --check || rc=1
done
if [ -d "$SUITE/twin_level_zero" ]; then
    sh "$HERE/run_suite.sh" "$SUITE/twin_level_zero" --both || rc=1
fi
if [ -f "$SUITE/pathb.list" ]; then
    sh "$HERE/run_suite.sh" "$SUITE" --both || rc=1
else
    sh "$HERE/run_suite.sh" "$SUITE" || rc=1
fi
exit $rc
