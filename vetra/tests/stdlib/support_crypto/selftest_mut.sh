#!/bin/sh
# selftest_mut.sh SUITE_DIR : proves the suite can fail. (1) a wrong expectation fails (first case with an expect file), (2) every line of
# SUITE_DIR/mutation.table "file under std/crypto/src|sed script|case that must fail" is applied to a private copy of the library and the
# named case must then fail. Environment as set by run_suites.sh: VTEST_PATH_A, BOOT_COMPILER (SKIP and exit 3 without them).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
SUITE=$1
[ -n "${VTEST_PATH_A:-}" ] || { echo "selftest $(basename "$SUITE"): SKIP(path-a)"; exit 3; }
T=$(mktemp -d "${TMPDIR:-/tmp}/cryptomut.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
rc=0
first=$(cd "$SUITE" && ls | sed -n 's/\.expect$//p' | head -1)
sh "$HERE/../support_text/selftest_wrong.sh" "$SUITE" "$first" || rc=1
if [ -f "$SUITE/mutation.table" ]; then
    n=0
    while IFS='	' read -r file script case; do
        case $file in ''|'#'*) continue ;; esac
        rm -rf "$T/lib"; mkdir -p "$T/lib"; cp -r "$VETRA/std/crypto/src/." "$T/lib/"
        sed -i "$script" "$T/lib/$file"
        cmp -s "$T/lib/$file" "$VETRA/std/crypto/src/$file" && { echo "selftest: mutation of $file changed nothing: $script"; rc=1; continue; }
        mkdir -p "$T/suite"; rm -rf "$T/suite"/*; cp "$SUITE/$case".* "$T/suite/" 2>/dev/null
        if VT_CRYPTO_ROOT=$T/lib sh "$VETRA/tests/tools/vtest.sh" "$T/suite" "$case" > "$T/out" 2>&1; then echo "selftest: mutation of $file survived $case: $script"; rc=1; fi
        n=$((n + 1))
    done < "$SUITE/mutation.table"
    echo "selftest mutations: $n applied"
fi
[ "$rc" -eq 0 ] && echo "selftest $(basename "$SUITE"): ok"
exit $rc
