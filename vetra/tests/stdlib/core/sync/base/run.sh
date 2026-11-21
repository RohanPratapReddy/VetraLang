#!/bin/sh
# run.sh [--selftest] : the gate of std/core/sync.vtra (contract, stamped part, generated cases, oracle table, primitives).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../../support/runtime/module_gate.sh" "$HERE" sync std-sync-library "$@"
