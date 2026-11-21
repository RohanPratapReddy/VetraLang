#!/bin/sh
# run.sh [--selftest] : the gate of std/core/strings_format.vtra (generated expectations, selftest, unit and table cases on path A).
HERE=$(cd "$(dirname "$0")" && pwd)
export VTEST_NESTED=1
exec sh "$HERE/../../support/text/run_suites.sh" "$@" core/strings_format
