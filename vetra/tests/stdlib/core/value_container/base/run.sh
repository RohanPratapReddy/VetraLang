#!/bin/sh
# run.sh [--selftest] : the gate of std/core/value_container (bit exact vectors, canonical rejections, hostile lengths, bit flip mutation); record.vtra also exercises the seal module, so this gate builds with the crypto root (the core facade itself needs none).
# Environment: BOOT_COMPILER (a ready bootstrap compiler, otherwise one is built), ARENA_MB.
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../../support/crypto/run_suites.sh" "$@" core/value_container/base
