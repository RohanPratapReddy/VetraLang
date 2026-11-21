#!/bin/sh
# run.sh [--selftest] : the gate of std/core/memory/resources.vtra (contract, generated cases, resource, pool, pointer and fuzz cases).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../../support/runtime/module_gate.sh" "$HERE" memory/resources std-memory-resources-library "$@"
