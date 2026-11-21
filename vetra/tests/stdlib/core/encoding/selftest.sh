#!/bin/sh
# selftest.sh : a wrong expectation fails (a table-driven case, a typed vector case and a property case of the encoding suite), and the charset
# tables are what the generator produces from the host tables.
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" base_table || exit $?
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" vectors || exit $?
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" props || exit $?
sh "$HERE/gen_charsets.sh" --check
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" rigor_base_diff
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" rigor_charset_diff
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" rigor_json_diff
sh "$HERE/../../support/text/selftest_mutations.sh" "$HERE"
