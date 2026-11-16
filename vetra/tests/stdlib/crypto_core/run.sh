#!/bin/sh
# run.sh [--selftest] : the gate of std/crypto/src/crypto_core.vtra (contract, generated expectations, selftest with mutations, units).
HERE=$(cd "$(dirname "$0")" && pwd)
GATE=$HERE/../support_crypto
rc=0
if [ "${1:-}" != "--selftest" ]; then
    sh "$GATE/contract.sh" crypto_core std-crypto-library "$HERE/contract.table" || rc=1
fi
sh "$HERE/doc_census.sh" || rc=1
sh "$GATE/run_suites.sh" "$@" crypto_core || rc=1
exit $rc
