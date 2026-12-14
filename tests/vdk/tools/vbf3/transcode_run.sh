#!/bin/sh
# The transcoder (pbc/shared/container/transcode.vtra) built with a Vetra compiler, run here, and compared byte for byte with the reference
# (tests/vetrac/vbf3/flow.py): for every container file given, to_unified must write the bytes of the reference and to_sections must give the sections back.
# usage: transcode_run.sh <compiler: mvc or compl> <pbc> <scratch> <file.vbf>...        Exit 0 when every file matched.
CC=${1:?usage: transcode_run.sh <mvc or compl> <pbc> <scratch> <file.vbf>...}; PBC=${2:?}; S=${3:?}; shift 3
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
LIBS=$ROOT/vetra/vdk/tools/vetrac/pbc/shared/container
REF=$ROOT/tests/vetrac/vbf3
rm -rf "$S"; mkdir -p "$S"; ulimit -c 0
{ cat "$LIBS/unified.vtra"; grep -v '^\$lang\|^# \[\$sync\]' "$LIBS/transcode.vtra"; grep -v '^\$lang\|^# \[\$sync\]' "$HERE/transcode_tool.vtra"; } > "$S/unit.vtra"
case "$(basename "$CC")" in
  compl*) "$CC" --seed-dialect -o "$S/unit.vbf" "$S/unit.vtra" > "$S/cc.log" 2>&1 ;;
  *)      "$CC" build -o "$S/unit.vbf" "$S/unit.vtra" > "$S/cc.log" 2>&1 ;;
esac || { echo "FAILED: the compiler could not build the unit"; head -20 "$S/cc.log"; exit 1; }
"$PBC" build "$S/unit.vbf" --target x86_64 -o "$S/unit" > "$S/pbc.log" 2>&1 || { echo "FAILED: pbc could not build the unit"; tail -5 "$S/pbc.log"; exit 1; }
bad=0; n=0
for f in "$@"; do
  b=$(basename "$f" .vbf); n=$((n+1))
  python3 -I "$REF/flow.py" to_unified "$f" "$S/$b.want" > "$S/$b.py.log" 2>&1; want=$?
  "$S/unit" to_unified "$f" "$S/$b.got" > "$S/$b.out" 2>&1; got=$?
  if [ $want -ne 0 ]; then
    # the reference refused: the port must refuse too
    [ $got -ne 0 ] && continue
    echo "FAILED: $b: the reference refuses ($(cat "$S/$b.py.log")) but the port wrote a container"; bad=$((bad+1)); continue
  fi
  if [ $got -ne 0 ]; then echo "FAILED: $b: $(cat "$S/$b.out")"; bad=$((bad+1)); continue; fi
  cmp -s "$S/$b.want" "$S/$b.got" || { echo "FAILED: $b: bytes differ from the reference"; bad=$((bad+1)); continue; }
  # and back: the sections read from the container are the sections that went in
  "$S/unit" to_sections "$S/$b.got" "$S/$b.back" > "$S/$b.out" 2>&1 || { echo "FAILED: $b: to_sections: $(cat "$S/$b.out")"; bad=$((bad+1)); continue; }
  res=$(python3 -I "$REF/flow.py" same_sections "$f" "$S/$b.back")
  [ "$res" = same ] || { echo "FAILED: $b: the sections differ after the round trip: $res"; bad=$((bad+1)); continue; }
  # the same with chunks of 4096 bytes at most: tables of many chunks, written and read back
  CHUNK_LIMIT=4096 python3 -I "$REF/flow.py" to_unified "$f" "$S/$b.want" > "$S/$b.py.log" 2>&1
  "$S/unit" to_unified "$f" "$S/$b.got" 4096 > "$S/$b.out" 2>&1 || { echo "FAILED: $b: small chunks: $(cat "$S/$b.out")"; bad=$((bad+1)); continue; }
  cmp -s "$S/$b.want" "$S/$b.got" || { echo "FAILED: $b: small chunks: bytes differ from the reference"; bad=$((bad+1)); continue; }
  "$S/unit" to_sections "$S/$b.got" "$S/$b.back" > "$S/$b.out" 2>&1 || { echo "FAILED: $b: small chunks: to_sections: $(cat "$S/$b.out")"; bad=$((bad+1)); continue; }
  res=$(python3 -I "$REF/flow.py" same_sections "$f" "$S/$b.back")
  [ "$res" = same ] || { echo "FAILED: $b: small chunks: the sections differ: $res"; bad=$((bad+1)); continue; }
  rm -f "$S/$b.want" "$S/$b.got" "$S/$b.back"
done
echo "transcode port: $n files, $bad failed"
[ $bad = 0 ]
