#!/bin/sh
# selftest.sh : a wrong expectation fails (one table-driven case and one doc-value case of the hash suite).
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" fnv_table || exit $?
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" doc_values
sh "$HERE/constants_check.sh"
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" rigor_digest_diff
sh "$HERE/../../support/text/selftest_mutations.sh" "$HERE"
sh "$HERE/../../support/text/selftest_wrong.sh" "$HERE" rigor_hash_errors
