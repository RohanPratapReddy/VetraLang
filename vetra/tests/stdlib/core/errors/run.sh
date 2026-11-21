#!/bin/sh
# run.sh [--selftest] : the gate of std/core/errors.vtra (contract, generated parts and cases, resilience oracles, unit cases).
HERE=$(cd "$(dirname "$0")" && pwd)
export VTEST_NESTED=1
exec sh "$HERE/../../support/runtime/module_gate.sh" "$HERE" errors std-errors-library "$@"
