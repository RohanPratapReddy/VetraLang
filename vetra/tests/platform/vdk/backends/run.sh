#!/bin/sh
# run.sh : the tests of platform/vdk/backends (known answers from GNU as/objdump and clang, goldens for text and container bytes).
HERE=$(cd "$(dirname "$0")" && pwd)
VTEST_PATH_A="sh $HERE/build_unit.sh"; export VTEST_PATH_A
unset VTEST_PATH_B
exec sh "$HERE/../../../tools/vtest.sh" "$HERE" "$@"
