#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/errors.vtra (contract, generated parts and cases, resilience oracles, unit cases).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_runtime/module_gate.sh" "$HERE" errors std-errors-and-exceptions-library "$@"
