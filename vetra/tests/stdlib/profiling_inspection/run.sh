#!/bin/sh
# run.sh : the small gate of std/core/src/profiling_inspection.vtra (known answer cases on path A at language level 3).
HERE=$(cd "$(dirname "$0")" && pwd)
VT_LANG=3 exec sh "$HERE/../support_runtime/run_suite.sh" "$HERE"
