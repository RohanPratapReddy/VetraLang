#!/bin/sh
# run.sh [--selftest] : the gate of std/core/mem.vtra (contract, generated cases, model based and unit cases).
HERE=$(cd "$(dirname "$0")" && pwd)
export VTEST_NESTED=1
exec sh "$HERE/../../support/runtime/module_gate.sh" "$HERE" mem std-mem-library "$@"
