#!/bin/sh
# selftest.sh : wrong expectations and library mutations fail (support_crypto/selftest_mut.sh, mutation.table), and the constants check.
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/../support_crypto/selftest_mut.sh" "$HERE" || exit $?
sh "$HERE/constants_check.sh"
