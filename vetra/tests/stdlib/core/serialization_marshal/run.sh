#!/bin/sh
# run.sh [--selftest] : the gate of std/core/serialization_marshal.vtra (a few known answer cases and cross checks).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../support/text/run_suites.sh" "$@" core/serialization_marshal
