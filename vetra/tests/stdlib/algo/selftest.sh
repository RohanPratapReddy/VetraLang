#!/bin/sh
# selftest.sh : a wrong expectation fails, and every source mutation of mutation.table is caught by its unit.
HERE=$(cd "$(dirname "$0")" && pwd)
VTEST_PATH_A="${VTEST_PATH_A:-sh $HERE/build_unit.sh}"; export VTEST_PATH_A
sh "$HERE/../support_text/selftest_wrong.sh" "$HERE" rigor_hooks || exit $?
sh "$HERE/../../tools/mutate_check.sh" "$HERE"
