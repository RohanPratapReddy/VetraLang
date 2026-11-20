#!/bin/sh
# programs.sh CENSUS VETRA_DIR [PATTERN] : program level count. A program is a test unit (a .vtra file with a main function) plus its import closure; it counts as converted when every
# unit of the closure is converted and verified in CENSUS (lines "path|ok ..." of the corpus census of convert.sh). Prints the counts per group and the histogram of the first unit that fails.
CEN=$1; V=$2; PAT=${3:-tests/platform}
RES=$V/platform/vdk/frontend/units/resolve.sh
awk -F'|' '$2 ~ /^ok/ {print $1}' "$CEN" | LC_ALL=C sort > "${TMPDIR:-/tmp}/prog.ok.$$"
OK=${TMPDIR:-/tmp}/prog.ok.$$
grep -l '^\$fn:"main"' $(awk -F'|' -v p="$V/$PAT" 'index($1, p) == 1 {print $1}' "$CEN") 2>/dev/null | while read -r f; do
    bad=; for u in $(VETRA_LIST=1 VETRA_CLOSURE=1 sh "$RES" "$f" 2>/dev/null); do grep -qxF "$u" "$OK" || { bad=$u; break; }; done
    if [ -z "$bad" ]; then echo "ok $f"; else echo "no $f"; fi
done > "${TMPDIR:-/tmp}/prog.out.$$"
echo "programs $(wc -l < "${TMPDIR:-/tmp}/prog.out.$$") converted $(grep -c '^ok' "${TMPDIR:-/tmp}/prog.out.$$")"
grep '^ok' "${TMPDIR:-/tmp}/prog.out.$$" | sed "s|^ok ||" > "${PROG_LIST:-/dev/null}"
rm -f "$OK" "${TMPDIR:-/tmp}/prog.out.$$"
