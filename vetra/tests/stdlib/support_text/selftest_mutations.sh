#!/bin/sh
# selftest_mutations.sh SUITE_DIR : every line of SUITE_DIR/mutation.table ("file under std/core/src|sed script|case that must fail") is applied to a private
# copy of std/core/src (VT_STDLIB_ROOT) and the named case of the suite must then fail. Environment as set by run_suites.sh: VTEST_PATH_A, BOOT_COMPILER.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
SUITE=$1
[ -n "${VTEST_PATH_A:-}" ] || { echo "selftest mutations $(basename "$SUITE"): SKIP(path-a)"; exit 3; }
[ -f "$SUITE/mutation.table" ] || exit 0
T=$(mktemp -d "${TMPDIR:-/tmp}/stdmut.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
rc=0; n=0
while IFS='|' read -r file script case; do
    case $file in ''|'#'*) continue ;; esac
    rm -rf "$T/lib"; mkdir -p "$T/lib"; cp -r "$VETRA/std/core/src/." "$T/lib/"
    sed -i "$script" "$T/lib/$file"
    cmp -s "$T/lib/$file" "$VETRA/std/core/src/$file" && { echo "selftest: mutation of $file changed nothing: $script"; rc=1; continue; }
    rm -rf "$T/suite"; mkdir -p "$T/suite"; cp "$SUITE/$case".* "$T/suite/" 2> /dev/null
    if VT_STDLIB_ROOT=$T/lib sh "$VETRA/tests/tools/vtest.sh" "$T/suite" "$case" > "$T/out" 2>&1; then echo "selftest: mutation of $file survived $case: $script"; rc=1; fi
    n=$((n + 1))
done < "$SUITE/mutation.table"
[ "$rc" -eq 0 ] && echo "selftest mutations $(basename "$SUITE"): ok ($n killed)"
exit $rc
