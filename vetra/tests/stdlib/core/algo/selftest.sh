#!/bin/sh
# selftest.sh : a wrong expectation fails for the differential units, and every source mutation of mutation.table is caught by its unit.
HERE=$(cd "$(dirname "$0")" && pwd)
VTEST_PATH_A="${VTEST_PATH_A:-sh $HERE/build_unit.sh}"; export VTEST_PATH_A
for u in rigor_hooks rigor_decorators rigor_builtins_ref rigor_cli_getopt rigor_debug; do
    sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" "$u" || exit $?
done
sh "$HERE/../../../tools/mutate_check.sh" "$HERE"
