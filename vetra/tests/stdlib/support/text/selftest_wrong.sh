#!/bin/sh
# selftest_wrong.sh : proves that a deliberately wrong expectation fails the harness for one case of a suite.
# Usage: sh selftest_wrong.sh SUITE_DIR CASE        Environment: VTEST_PATH_A (as set by run.sh), BOOT_COMPILER.
# The case unit is copied into a scratch suite together with (1) its correct expectation: must pass, and (2) the expectation with its
# first line changed: must fail. Prints "selftest SUITE/CASE: ok" on success; exit 0 ok, 1 failure, 3 no execution path configured.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
[ "$#" -eq 2 ] || { echo "usage: selftest_wrong.sh SUITE_DIR CASE" >&2; exit 2; }
SUITE=$1; CASE=$2
[ -n "${VTEST_PATH_A:-}" ] || { echo "selftest $CASE: SKIP(path-a)"; exit 3; }
T=$(mktemp -d "${TMPDIR:-/tmp}/selfwrong.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/good/$(dirname "$CASE")" "$T/bad/$(dirname "$CASE")"
cp "$SUITE/$CASE.vtra" "$T/good/$CASE.vtra"; cp "$SUITE/$CASE.expect" "$T/good/$CASE.expect"
cp "$SUITE/$CASE.vtra" "$T/bad/$CASE.vtra"
{ echo "this line is deliberately wrong"; sed '1d' "$SUITE/$CASE.expect"; } > "$T/bad/$CASE.expect"
VTEST_NESTED=1 sh "$HERE/../../../tools/vtest.sh" "$T/good" > "$T/good.out" 2>&1 || { echo "selftest $CASE: the correct expectation failed"; cat "$T/good.out"; exit 1; }
if VTEST_NESTED=1 sh "$HERE/../../../tools/vtest.sh" "$T/bad" > "$T/bad.out" 2>&1; then echo "selftest $CASE: a wrong expectation passed"; exit 1; fi
grep -q '^FAIL' "$T/bad.out" || { echo "selftest $CASE: no FAIL line for the wrong expectation"; exit 1; }
echo "selftest $CASE: ok"
