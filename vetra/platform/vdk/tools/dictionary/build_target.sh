#!/bin/sh
# build_target.sh <target_id> [--snippets DIR] [--keep DIR] : the whole pass for one target.
#   harvest (clang -O0 -O2 -fpic, gcc on x86_64 Linux) -> llvm-mc round trip -> mismatch classification -> system table rows -> combos
#   -> <dictionary>/<target_id>/dictionary.table (+ report.table). Snippets come from gen_snippets.awk (default: generated into a private folder).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"; . "$HERE/batch_common.sh"
tgt=$1; shift
SN=""; KEEP=""
while [ $# -gt 0 ]; do case $1 in --snippets) SN=$2; shift 2;; --keep) KEEP=$2; shift 2;; *) shift;; esac; done
target_setup "$tgt" || exit 2
[ -n "$SN" ] || { echo "build_target.sh: --snippets DIR required (see build_all.sh)" >&2; exit 2; }
if [ -n "$KEEP" ]; then mkdir -p "$KEEP"; W=$KEEP; else new_work; W=$WORK; fi
gcc=""; [ "$tgt" = x86_64_linux_gnu ] && gcc=--gcc
case $T_FMT:$T_ARCH in ptx:*|spirv:*|*:s390x) : > "$W/rows"; : > "$W/fails";; *) sh "$HERE/harvest_batch.sh" "$tgt" "$SN" "$W/rows" "$W/fails" $gcc;; esac
if [ "$T_FMT" = ptx ]; then
  : > "$W/status"; awk -v status="$W/status" -f "$HERE/ptx_split.awk" "$W/rows" > "$W/rows.fn" && mv "$W/rows.fn" "$W/rows"; : > "$W/norm"
else
  sh "$HERE/roundtrip_batch.sh" "$tgt" "$W/rows" "$W/status"
  sh "$HERE/normalize_batch.sh" "$tgt" "$W/rows" "$W/status" "$W/norm"
fi
sh "$HERE/sysrows.sh" "$tgt" "$W/sys" "$DICT"
cpu=$T_CPU
mkdir -p "$DICT/$(target_path "$tgt")"
awk -v dir="$W" -v cat="$DICT/catalog.table" -v app="$DICT/applicability.table" -v arch="$T_ARCH" -v os="$T_OS" -v cpu="$cpu" -v abi="$T_ABI" -v tgt="$tgt" -v out="$DICT/$(target_path "$tgt")/dictionary.table" -v rep="$DICT/$(target_path "$tgt")/report.table" -f "$HERE/applic.awk" -f "$HERE/dict_build.awk" "$W/rows"
cat "$DICT/$(target_path "$tgt")/report.table" | head -1
[ -n "$KEEP" ] || clean_work
