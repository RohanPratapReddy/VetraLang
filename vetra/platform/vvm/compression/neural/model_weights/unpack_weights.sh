#!/bin/sh
# unpack_weights.sh : parts -> predictor.bin, verified against predictor.bin.sha256
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE"
ls predictor.bin.zst.part_* > /dev/null 2>&1 || { echo "unpack_weights.sh: no parts found" >&2; exit 2; }
cat predictor.bin.zst.part_* | zstd -d -c > predictor.bin.tmp
[ "$(sha256sum predictor.bin.tmp | cut -d' ' -f1)" = "$(cat predictor.bin.sha256)" ] || { rm -f predictor.bin.tmp; echo "unpack_weights.sh: digest mismatch" >&2; exit 1; }
mv predictor.bin.tmp predictor.bin
echo "predictor.bin restored"
