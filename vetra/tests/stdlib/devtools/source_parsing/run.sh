#!/bin/sh
# run.sh : small gate of std/devtools/source_parsing (known answer cases of every part on path A; build_unit.sh roots sd and tk).
HERE=$(cd "$(dirname "$0")" && pwd)
BOOT_COMPILER=${BOOT_COMPILER:-$(sh "$HERE/../../support/runtime/toolchain.sh")}
export BOOT_COMPILER
VTEST_PATH_A="sh $HERE/build_unit.sh"
export VTEST_PATH_A
exec sh "$HERE/../../../tools/vtest.sh" "$HERE" "$@"
