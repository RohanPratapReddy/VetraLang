#!/bin/sh
# doc_census.sh [--write] : class census of the vetra blocks of std-crypto-primitives-library.md (see support_crypto/doc_census.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
exec sh "$HERE/../support_crypto/doc_census.sh" "$HERE" std-crypto-primitives-library "$@"
