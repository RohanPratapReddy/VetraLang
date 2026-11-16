#!/bin/sh
# run.sh [--selftest] : the gate of std/crypto/src/x509_pki.vtra (contract, constants, generated expectations, selftest with mutations, units).
HERE=$(cd "$(dirname "$0")" && pwd)
GATE=$HERE/../support_crypto
rc=0
if [ "${1:-}" != "--selftest" ]; then
    sh "$GATE/contract.sh" x509_pki std-crypto-x509-pki-library "$HERE/contract.table" || rc=1
fi
sh "$HERE/doc_census.sh" || rc=1
sh "$GATE/run_suites.sh" "$@" x509_pki || rc=1
exit $rc
