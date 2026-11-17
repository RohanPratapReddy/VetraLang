#!/bin/sh
# selftest.sh : wrong expectations and library mutations fail (support_text/selftest_wrong.sh, selftest_mutations.sh, mutation.table).
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../support_text/selftest_wrong.sh" "$HERE" rigor_search || exit $?
sh "$HERE/../support_text/selftest_wrong.sh" "$HERE" rigor_errors || exit $?
sh "$HERE/../support_text/selftest_mutations.sh" "$HERE"
