#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/memory_resources.vtra (contract, generated cases, resource, pool, pointer and fuzz cases).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_runtime/module_gate.sh" "$HERE" memory_resources std-memory-resources-library "$@"
