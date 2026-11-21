#!/bin/sh
# selftest.sh : a wrong expectation and a table mutation fail.
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../../../support/text/selftest_wrong.sh" "$HERE" rigor_index || exit $?
sh "$HERE/../../../support/text/selftest_mutations.sh" "$HERE"
