#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/exceptions.vtra (contract, generated parts and cases, hierarchy closure, runtime and terminate cases).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_runtime/module_gate.sh" "$HERE" exceptions std-exceptions-library "$@"
