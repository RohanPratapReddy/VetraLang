#!/bin/sh
# check_library.sh [folder ...]: compiles each .vtra file as a library and records pass or fail. Env: COMPL, TMPDIR, JOBS (1), LIMIT (120 seconds)
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
export TMPDIR="${TMPDIR:-$HOME/.tmp}"
export COMPL="${COMPL:-$TMPDIR/compl}"
export LIMIT="${LIMIT:-120}"
export OUTDIR="$TMPDIR/library_check"
[ -x "$COMPL" ] || { echo "no compiler at $COMPL: run build_compiler.sh first" >&2; exit 1; }
cd "$ROOT" || exit 1
[ $# -gt 0 ] || set -- vetra/vdk/vre/vlib vetra/vdk/tools/vetrac/kernels
rm -rf "$OUTDIR"; mkdir -p "$OUTDIR/logs"
# vlib/mvc is the library of the mvc compiler: only mvc reads it (tests/vdk/vre/vlib/mvc)
find "$@" -type f -name '*.vtra' -not -path '*vdk/vre/vlib/mvc/*' | sort | xargs -r -P "${JOBS:-1}" -I{} sh -c '
  f=$1
  key=$(printf %s "$f" | tr / _)
  log="$OUTDIR/logs/$key.log"
  timeout "$LIMIT" "$COMPL" --lib "$f" -o "$OUTDIR/logs/$key.bin" >"$log" 2>&1 </dev/null
  rc=$?
  rm -f "$OUTDIR/logs/$key.bin"
  if [ $rc -eq 0 ]; then rm -f "$log"; printf "pass\t%s\t\n" "$f"
  else printf "fail:%s\t%s\t%s\n" "$rc" "$f" "$(head -n 1 "$log" | cut -c1-200)"; fi
' sh {} > "$OUTDIR/result.tsv"
awk -F'\t' '{ n++; if ($1 == "pass") p++ } END { printf "files %d, pass %d, fail %d\n", n, p, n - p }' "$OUTDIR/result.tsv"
echo "details: $OUTDIR/result.tsv"
