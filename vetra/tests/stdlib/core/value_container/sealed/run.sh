#!/bin/sh
# run.sh [--selftest] : the gate of std/core/value_container/sealed (seal and encryption against independently computed HMAC-SHA-256 and ChaCha20-Poly1305).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../../support/crypto/run_suites.sh" "$@" core/value_container/sealed
