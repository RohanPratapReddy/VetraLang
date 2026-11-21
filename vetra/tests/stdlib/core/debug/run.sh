#!/bin/sh
# run.sh : the small gate of std/core/debug.vtra (known answer cases on path A).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../support/runtime/run_suite.sh" "$HERE"
