#!/bin/sh
# Builds the container tool vcfpack from common/base.vtra and vcfpack.vtra with the main compiler, then wraps a .vcf table in the protected
# container of header.pdf. usage: build_vcf.sh <compl> <tool-output>      (the tool is then used as: vcfpack pack words.vcf words.vcfb [ecc_n])
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
COMPL=${1:?compiler}
OUT=${2:?tool output}
TMP=${TMPDIR:-/root/.tmp}/vcfpack.$$
mkdir -p "$TMP"
cat "$HERE/../../common/base.vtra" "$HERE/vcfpack.vtra" > "$TMP/vcfpack_all.vtra"
"$COMPL" --seed-dialect --profile=release "$TMP/vcfpack_all.vtra" -o "$OUT"
rm -rf "$TMP"
