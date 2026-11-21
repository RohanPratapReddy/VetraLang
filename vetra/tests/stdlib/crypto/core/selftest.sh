#!/bin/sh
# selftest.sh : wrong expectations and library mutations fail (support/crypto/selftest_mut.sh, mutation.table).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../support/crypto/selftest_mut.sh" "$HERE"
