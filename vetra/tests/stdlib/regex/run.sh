#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/regex.vtra (known answer cases on path A).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_text/run_suites.sh" "$@" regex
