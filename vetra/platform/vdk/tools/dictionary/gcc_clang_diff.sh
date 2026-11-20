#!/bin/sh
# gcc_clang_diff.sh [--emit FILE] : x86_64 Linux only. Builds and RUNS every program in diff/ with gcc and clang at -O0 and -O2
# and requires identical output (the differential oracle for dictionary execution tests).
# Prints "program|gcc_zero|gcc_two|clang_zero|clang_two|status|digest" rows; exit status 1 on any difference.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"
[ "$(uname -s)-$(uname -m)" = Linux-x86_64 ] || { echo "skipped: x86_64 Linux only"; exit 0; }
EMIT=""; [ "$1" = --emit ] && EMIT=$2
new_work
rc=0; : > "$WORK/rows"
for src in "$HERE"/diff/*.c; do
  n=$(basename "$src" .c); line="$n"; first=""; status=same
  for cmp in gcc clang; do for lvl in 0 2; do
    exe=$WORK/$n.$cmp.$lvl
    if $cmp -O$lvl -fwrapv -fno-strict-aliasing -w -o "$exe" "$src" -lm 2>"$WORK/err"; then
      timeout 20 "$exe" > "$exe.out" 2>&1; echo "exit=$?" >> "$exe.out"
      d=$(cksum < "$exe.out" | cut -d' ' -f1)
    else d=compile_failed; status=differ; fi
    [ -z "$first" ] && first=$d
    [ "$d" != "$first" ] && status=differ
    line="$line|$d"
  done; done
  echo "$line|$status|$first" >> "$WORK/rows"
  [ $status = same ] || rc=1
done
{ echo "# program|gcc_zero|gcc_two|clang_zero|clang_two|status|digest"; cat "$WORK/rows"; } > "$WORK/out"
cat "$WORK/out"
[ -n "$EMIT" ] && cp "$WORK/out" "$EMIT"
clean_work
exit $rc
