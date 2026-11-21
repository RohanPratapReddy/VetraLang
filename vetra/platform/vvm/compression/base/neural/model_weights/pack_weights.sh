#!/bin/sh
# pack_weights.sh : predictor.bin -> zstd -9 -> parts below 90 MB (GitHub limit is 100 MB per file); writes predictor.bin.sha256
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE"
[ -f predictor.bin ] || { echo "pack_weights.sh: predictor.bin not found in $HERE" >&2; exit 2; }
sha256sum predictor.bin | cut -d' ' -f1 > predictor.bin.sha256
rm -f predictor.bin.zst.part_*
zstd -9 -T0 -c predictor.bin | split -b 90M -d -a 3 - predictor.bin.zst.part_
ls -l predictor.bin.zst.part_* | awk '{s+=$5; n++} END {print n " parts, " s " bytes"}'
