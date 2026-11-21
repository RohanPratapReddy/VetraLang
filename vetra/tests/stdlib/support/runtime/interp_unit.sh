#!/bin/sh
# interp_unit.sh UNIT [args] : execution path B of the stdlib suites (the interpreter tool; it reads language level 0 only, so only the
# level-0 twin programs of a suite run on it).
HERE=$(cd "$(dirname "$0")" && pwd)
VM=$(sh "$HERE/toolchain.sh" interp) || { echo "interp_unit: no interpreter tool" >&2; exit 1; }
exec "$VM" exec "$@"
