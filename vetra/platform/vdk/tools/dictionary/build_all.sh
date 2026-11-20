#!/bin/sh
# build_all.sh [--sysins DIR] [--jobs N] [--targets "id id"] [--render] : the full linking dictionary pass.
#   1 sysins tables (only with --sysins DIR: gen_sysins_samples.sh), 2 applicability, 3 C snippets from the catalog, 4 build_target.sh per target (parallel),
#   5 (--render) Vetra modules per target, 6 coverage report. Scratch lives in a private folder that is emptied at the end (files only removed).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"
SYS=""; JOBS=$(nproc 2>/dev/null || echo 4); LIST=""; RENDER=0
while [ $# -gt 0 ]; do case $1 in --sysins) SYS=$2; shift 2;; --jobs) JOBS=$2; shift 2;; --targets) LIST=$2; shift 2;; --render) RENDER=1; shift;; *) shift;; esac; done
[ -n "$SYS" ] && sh "$HERE/gen_sysins_samples.sh" "$SYS" "$DICT"
sh "$HERE/gen_applic.sh"
new_work
mkdir -p "$WORK/snip"
awk -F'|' -v out="$WORK/snip" -v tpl="$HERE/templates" -v rows="$DICT/sysins_rows.table" -f "$HERE/gen_snippets.awk" "$DICT/catalog.table"
[ -z "$LIST" ] && LIST=$(awk -F'|' '!/^#/ && $9=="yes"{print $1}' "$TARGETS")
for t in $LIST; do echo "$t"; done | tr '\n' '\0' | xargs -0 -I{} -P"$JOBS" sh "$HERE/build_target.sh" {} --snippets "$WORK/snip"
[ $RENDER = 1 ] && for t in $LIST; do sh "$HERE/render_vtra.sh" "$t"; done
sh "$DICT/check_coverage.sh"
clean_work
