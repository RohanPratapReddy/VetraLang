#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/mem.vtra (contract, generated cases, model based and unit cases).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_runtime/module_gate.sh" "$HERE" mem std-mem-library "$@"
