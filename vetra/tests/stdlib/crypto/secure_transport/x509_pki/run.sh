#!/bin/sh
# run.sh [--selftest] : the gate of std/crypto/x509_pki.vtra (contract, constants, generated expectations, selftest with mutations, units).
HERE=$(cd "$(dirname "$0")" && pwd)
GATE=$HERE/../../../support/crypto
rc=0
if [ "${1:-}" != "--selftest" ]; then
    sh "$GATE/contract.sh" secure_transport std-crypto-secure-transport-library "$HERE/contract.table" || rc=1
fi
sh "$HERE/doc_census.sh" || rc=1
sh "$GATE/run_suites.sh" "$@" crypto/secure_transport/x509_pki || rc=1
exit $rc
