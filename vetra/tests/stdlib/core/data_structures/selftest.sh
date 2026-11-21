#!/bin/sh
# selftest.sh : every source mutation of mutation.table is caught by its unit.
HERE=$(cd "$(dirname "$0")" && pwd)
VTEST_PATH_A="${VTEST_PATH_A:-sh $HERE/build_unit.sh}"; export VTEST_PATH_A
exec sh "$HERE/../../../tools/mutate_check.sh" "$HERE"
