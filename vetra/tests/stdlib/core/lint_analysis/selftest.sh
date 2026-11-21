#!/bin/sh
# selftest.sh : a wrong expectation and library mutations fail.
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" rigor_names || exit $?
sh "$HERE/../../support/text/selftest_mutations.sh" "$HERE"
