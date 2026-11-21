#!/bin/sh
# doc_census.sh [--write] : class census of the vetra blocks of std-crypto-secure-transport-library.md (see support/crypto/doc_census.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../../../support/crypto/doc_census.sh" "$HERE" std-crypto-secure-transport-library "$@"
