#!/bin/sh
# selftest.sh : proves the suite can fail. A changed expectation fails, and every line of mutation.table ("file under std/core/src|sed script|case that must fail")
# is applied to a private copy of the library; the named case must then fail (the suite build reads VT_STDLIB_ROOT).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/suitemut.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
rc=0
first=$(cd "$HERE" && ls | sed -n 's/\.expect$//p' | tail -1)
cp -r "$HERE" "$T/suite"
printf 'deliberately changed line\n' >> "$T/suite/$first.expect"
VTEST_PATH_A="sh $HERE/build_unit.sh" sh "$VETRA/tests/tools/vtest.sh" "$T/suite" "$first" > /dev/null 2>&1 && { echo "selftest: a wrong expectation passed"; rc=1; }
n=0
while IFS='|' read -r file script case; do
    case $file in ''|'#'*) continue ;; esac
    rm -rf "$T/lib"; mkdir -p "$T/lib"; cp -r "$VETRA/std/core/src/." "$T/lib/"
    sed -i "$script" "$T/lib/$file"
    cmp -s "$T/lib/$file" "$VETRA/std/core/src/$file" && { echo "selftest: mutation of $file changed nothing: $script"; rc=1; continue; }
    VT_STDLIB_ROOT=$T/lib sh "$HERE/run.sh" "$case" > /dev/null 2>&1 && { echo "selftest: mutation of $file survived $case"; rc=1; }
    n=$((n + 1))
done < "$HERE/mutation.table"
echo "selftest mutations: $n applied"
[ "$rc" -eq 0 ] && echo "selftest: ok"
exit $rc
