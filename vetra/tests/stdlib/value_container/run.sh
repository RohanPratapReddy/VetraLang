#!/bin/sh
# run.sh [--selftest] : the gate of std/core/value_container (bit exact vectors, canonical rejections, hostile lengths, bit flip mutation, seal and encryption).
# Environment: BOOT_COMPILER (a ready bootstrap compiler, otherwise one is built), ARENA_MB.
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_crypto/run_suites.sh" "$@" value_container
