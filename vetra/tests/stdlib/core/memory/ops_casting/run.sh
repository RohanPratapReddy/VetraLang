#!/bin/sh
# run.sh [--selftest] : the gate of std/core/memory/ops_casting.vtra (contract, stamped parts, generated cases, tables, fuzz, twins).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../../support/runtime/module_gate.sh" "$HERE" memory/ops_casting std-memory-ops-and-casting-library "$@"
