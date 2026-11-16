#!/bin/sh
# selftest.sh : a wrong expectation fails (a table-driven oracle case, a typed case, a property case).
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../support_text/selftest_wrong.sh" "$HERE" printf_int_table || exit $?
sh "$HERE/../support_text/selftest_wrong.sh" "$HERE" views || exit $?
sh "$HERE/../support_text/selftest_wrong.sh" "$HERE" props
