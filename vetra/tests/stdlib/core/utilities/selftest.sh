#!/bin/sh
# selftest.sh : a wrong expectation fails (an oracle table case, a typed case, a property case).
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" civil_table || exit $?
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" values || exit $?
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" props
