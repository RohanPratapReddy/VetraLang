#!/bin/sh
# selftest.sh : the gate can fail. (1) a wrong expectation fails the harness for one table case and one vector case; (2) every mutation of mutation.table
# (a changed constant or expression in one part of a copy of the library) fails the case named in the table; (3) the contract check rejects an unknown symbol.
# Environment: BOOT_COMPILER and VTEST_PATH_A (set by run.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
rc=0
sh "$VETRA/tests/stdlib/support_text/selftest_wrong.sh" "$HERE" checksum_table || rc=1
sh "$VETRA/tests/stdlib/support_text/selftest_wrong.sh" "$HERE" vectors_deflate || rc=1
sh "$VETRA/tests/stdlib/support_text/selftest_wrong.sh" "$HERE" rigor_host_streams || rc=1
T=$(mktemp -d "${TMPDIR:-/tmp}/compressself.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
{ cat "$HERE/contract.table"; echo "no_such_symbol_anywhere|selftest"; } > "$T/table"
sh "$VETRA/tests/stdlib/support_runtime/contract.sh" compress std-compress-library "$T/table" > /dev/null 2>&1 && { echo "selftest: contract.sh accepted an unknown symbol"; rc=1; }
count=0
while IFS='|' read -r file script case; do
    case $file in ''|'#'*) continue ;; esac
    [ -f "$HERE/$case.vtra" ] || { echo "selftest: no case $case (skipped mutation of $file)"; continue; }
    rm -rf "$T/lib"; mkdir -p "$T/lib"; cp -r "$VETRA/std/core/src/." "$T/lib/"
    sed -i "$script" "$T/lib/$file"
    cmp -s "$T/lib/$file" "$VETRA/std/core/src/$file" && { echo "selftest: mutation of $file changed nothing: $script"; rc=1; continue; }
    VT_STDLIB_ROOT=$T/lib sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$case" > /dev/null 2>&1 && { echo "selftest: mutation of $file survived $case: $script"; rc=1; }
    count=$((count + 1))
done < "$HERE/mutation.table"
[ "$rc" -eq 0 ] && echo "compress selftest: ok ($count mutations killed)"
exit $rc
