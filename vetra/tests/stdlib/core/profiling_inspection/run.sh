#!/bin/sh
# run.sh : the small gate of std/core/profiling_inspection.vtra (known answer cases on path A at language level 3).
HERE=$(cd "$(dirname "$0")" && pwd)
VT_LANG=3 exec sh "$HERE/../../support/runtime/run_suite.sh" "$HERE"
