#!/bin/sh
# selftest.sh : a wrong expectation fails (a table-driven oracle case, a typed case, a property case).
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" printf_int_table || exit $?
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" views || exit $?
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" props || exit $?
for c in rigor/float_random rigor/int_random rigor/text_random rigor/printf_random rigor/brace_random; do sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" $c || exit $?; done
