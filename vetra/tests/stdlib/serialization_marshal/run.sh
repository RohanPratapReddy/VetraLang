#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/serialization_marshal.vtra (a few known answer cases and cross checks).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_text/run_suites.sh" "$@" serialization_marshal
