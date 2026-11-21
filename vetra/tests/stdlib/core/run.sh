#!/bin/sh
# run.sh : the aggregate gate of the four text modules (encoding, hash, strings_format, utilities): the document census
# and the stamp check of the group, then the suite gate of every module (each one also runs alone through tests/stdlib/<module>/run.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
rc=0
export VTEST_NESTED=1
sh "$HERE/../support/text/doc_census.sh" || rc=1
sh "$VETRA/tests/tools/stamp_check.sh" | tail -1
sh "$HERE/../support/text/run_suites.sh" core/encoding core/hash core/strings_format core/utilities || rc=1
exit $rc
