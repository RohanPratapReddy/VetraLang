#!/bin/sh
# run.sh [--selftest] : the gate of std/crypto/symmetric.vtra (contract, constants, generated expectations, selftest with mutations, units).
HERE=$(cd "$(dirname "$0")" && pwd)
GATE=$HERE/../../../support/crypto
rc=0
if [ "${1:-}" != "--selftest" ]; then
    sh "$GATE/contract.sh" primitives std-crypto-primitives-library "$HERE/contract.table" || rc=1
fi
sh "$HERE/doc_census.sh" || rc=1
sh "$GATE/run_suites.sh" "$@" crypto/primitives/symmetric || rc=1
exit $rc
