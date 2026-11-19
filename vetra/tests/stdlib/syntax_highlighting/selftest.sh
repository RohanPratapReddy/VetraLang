#!/bin/sh
# selftest.sh : a wrong expectation and library mutations fail.
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../support_text/selftest_wrong.sh" "$HERE" rigor_contrast || exit $?
sh "$HERE/../support_text/selftest_mutations.sh" "$HERE"
