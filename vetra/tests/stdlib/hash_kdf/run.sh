#!/bin/sh
# run.sh [--selftest] : the gate of std/crypto/src/hash_kdf.vtra (contract, constants, generated expectations, selftest with mutations, units).
HERE=$(cd "$(dirname "$0")" && pwd)
GATE=$HERE/../support_crypto
rc=0
if [ "${1:-}" != "--selftest" ]; then
    sh "$GATE/contract.sh" hash_kdf std-crypto-hash-kdf-library "$HERE/contract.table" || rc=1
fi
sh "$HERE/doc_census.sh" || rc=1
sh "$GATE/run_suites.sh" "$@" hash_kdf || rc=1
exit $rc
