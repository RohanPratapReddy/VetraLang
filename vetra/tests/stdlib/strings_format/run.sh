#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/strings_format.vtra (generated expectations, selftest, unit and table cases on path A).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_text/run_suites.sh" "$@" strings_format
