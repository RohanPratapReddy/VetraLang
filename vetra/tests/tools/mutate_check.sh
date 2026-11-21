#!/bin/sh
# mutate_check.sh SUITE_DIR : mutation check of one suite. Each line of SUITE_DIR/mutation.table is "path|sed script|unit": path is relative to the repository
# folder vetra, the sed script rewrites that source file, and the named unit must FAIL when built with the rewritten file. The original file is restored
# on every exit path. The suite is run with its own build_unit.sh (path A of vtest.sh). Prints "mutation check: ok" when every mutation was caught.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
SUITE=$(cd "$1" && pwd)
TABLE=$SUITE/mutation.table
[ -f "$TABLE" ] || { echo "mutate_check: no mutation.table in $SUITE" >&2; exit 2; }
: "${BOOT_COMPILER:=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh")}"; export BOOT_COMPILER
VTEST_PATH_A="sh $SUITE/build_unit.sh"; export VTEST_PATH_A
unset VTEST_PATH_B
SAVE=$(mktemp -d "${TMPDIR:-/tmp}/mutcheck.XXXXXX") || exit 99
CUR=
restore() { [ -n "$CUR" ] && [ -f "$SAVE/orig" ] && cp "$SAVE/orig" "$CUR"; CUR=; }
trap 'restore; rm -rf "$SAVE"' EXIT
trap 'exit 130' INT TERM
rc=0; n=0
while IFS='|' read -r file script unit; do
    case $file in ''|'#'*) continue ;; esac
    f=$VETRA/$file
    [ -f "$f" ] || { echo "mutate_check: missing $file"; rc=1; continue; }
    cp "$f" "$SAVE/orig"; CUR=$f
    sed "$script" "$SAVE/orig" > "$SAVE/new" || { echo "mutation script is not valid sed: $file: $script"; rc=1; restore; continue; }
    if cmp -s "$SAVE/orig" "$SAVE/new"; then echo "mutation changed nothing: $file: $script"; rc=1; restore; continue; fi
    cp "$SAVE/new" "$f"
    if sh "$HERE/vtest.sh" "$SUITE" "$unit" > "$SAVE/out" 2>&1; then echo "mutation survived $unit: $file: $script"; rc=1; fi
    restore; n=$((n + 1))
done < "$TABLE"
cmp -s "$SAVE/orig" "$f" 2>/dev/null
[ "$rc" -eq 0 ] && echo "mutation check: ok ($n mutations)"
exit $rc
