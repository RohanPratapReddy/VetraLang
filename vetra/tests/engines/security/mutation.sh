#!/bin/sh
# mutation.sh : prove that the rigorous cases notice a wrong expectation. Each rigorous/**/*.expect is corrupted in a private copy of the suite; the harness must fail on it.
HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/mutation.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
rc=0; n=0
for e in $(find "$HERE/rigorous" -name "*.expect" | LC_ALL=C sort); do
    c=${e#$HERE/}; c=${c%.expect}
    rm -rf "$T/s"; mkdir "$T/s"; cp -R "$HERE"/. "$T/s/" 2>/dev/null
    { printf 'mutant '; cat "$e"; } > "$T/s/$c.expect"
    if VTEST_PATH_A="sh $HERE/build_unit.sh" VTEST_PATH_B= sh "$HERE/../../tools/vtest.sh" "$T/s" "$c" > "$T/out" 2>&1; then echo "mutation: $c survived"; rc=1; fi
    n=$((n + 1))
done
[ "$rc" -eq 0 ] && echo "mutation: $n killed"
exit $rc
