#!/bin/sh
# run.sh [--selftest] : the gate of std/core/regex.vtra (known answer cases on path A).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../../support/text/run_suites.sh" "$@" core/regex/base
