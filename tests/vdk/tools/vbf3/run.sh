#!/bin/sh
# The unified container library (pbc/shared/container/unified.vtra), built with a Vetra compiler and run on this machine:
#   * its writer produces the same bytes as the independent reference (tests/vetrac/vbf3/vectors/minimal.vbf);
#   * its SHA-256 equals the system's;
#   * its checker accepts the vector and refuses every damaged copy for the rule the reference names.
# usage: run.sh <compiler: mvc or compl program> <pbc program> <scratch folder>      (scratch under /root/.tmp, never /tmp). Exit 0 when all passed.
CC=${1:?usage: run.sh <mvc or compl> <pbc> <scratch>}
PBC=${2:?usage: run.sh <mvc or compl> <pbc> <scratch>}
S=${3:?usage: run.sh <mvc or compl> <pbc> <scratch>}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
LIB=$ROOT/vetra/vdk/tools/vetrac/pbc/shared/container/unified.vtra
REF=$ROOT/tests/vetrac/vbf3
rm -rf "$S"; mkdir -p "$S"; ulimit -c 0
{ cat "$LIB"; grep -v '^\$lang\|^# \[\$sync\]' "$HERE/unified_tool.vtra"; } > "$S/unit.vtra"
case "$(basename "$CC")" in
  compl*) "$CC" --seed-dialect -o "$S/unit.vbf" "$S/unit.vtra" > "$S/cc.log" 2>&1 ;;
  *)      "$CC" build -o "$S/unit.vbf" "$S/unit.vtra" > "$S/cc.log" 2>&1 ;;
esac || { echo "FAILED: the compiler could not build the unit"; tail -5 "$S/cc.log"; exit 1; }
"$PBC" build "$S/unit.vbf" --target x86_64 -o "$S/unit" > "$S/pbc.log" 2>&1 || { echo "FAILED: pbc could not build the unit"; tail -5 "$S/pbc.log"; exit 1; }
rc=0
"$S/unit" write "$S/minimal.vbf" || { echo "FAILED: the writer"; exit 1; }
if cmp -s "$S/minimal.vbf" "$REF/vectors/minimal.vbf"; then echo "ok  the writer produces the reference bytes"; else echo "FAILED: the writer differs from the reference vector"; rc=1; fi
"$S/unit" large "$S/large.vbf" || { echo "FAILED: the writer (large)"; exit 1; }
if cmp -s "$S/large.vbf" "$REF/vectors/large.vbf"; then echo "ok  the writer produces the reference bytes (several chunks, wide segment header, optional tables)"; else echo "FAILED: the large vector differs"; rc=1; fi
out=$("$S/unit" check "$REF/vectors/large.vbf")
[ "$out" = "ok" ] && echo "ok  the large vector is accepted" || { echo "FAILED: the large vector: $out"; rc=1; }
want=$(sha256sum "$REF/vectors/minimal.vbf" | cut -d' ' -f1)
got=$("$S/unit" sha "$REF/vectors/minimal.vbf")
[ "$want" = "$got" ] && echo "ok  SHA-256 equals the system's" || { echo "FAILED: SHA-256 ($got)"; rc=1; }
out=$("$S/unit" check "$REF/vectors/minimal.vbf")
[ "$out" = "ok" ] && echo "ok  the vector is accepted" || { echo "FAILED: the vector: $out"; rc=1; }
python3 -I "$REF/run_tests.py" --emit "$S/mutants" > /dev/null || { echo "FAILED: could not make the damaged copies"; exit 1; }
n=0; bad=0
while IFS='|' read -r file why; do
  out=$("$S/unit" check "$S/mutants/$file"); n=$((n+1))
  case "$out" in "refused: "*"$why"*) ;; *) echo "FAILED: $file: wanted '$why', got '$out'"; bad=$((bad+1));; esac
done < "$S/mutants/manifest.txt"
[ $bad = 0 ] && echo "ok  $n damaged copies refused for the named rule" || rc=1
exit $rc
