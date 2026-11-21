#!/bin/sh
# fsm_doc_check.sh [--selftest] : differential check of every loom FSM table against the document transitions. For each document the set of
# (from, to, event) triples of its $transition lines is compared with the set of triples of the fsm_next functions of the matching src folder
# (module prefixes dropped from the names; the document words plan and staged are spelled layout and stepd in code by the naming rules, digits are dropped). Prints "fsm doc check: ok DOCS docs TRIPLES triples" or the differences. --selftest proves that a
# removed document transition and a changed table entry are both reported.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
DOCS=${LOOM_DOCS:-$VETRA/../docs/std/loom}
SRC=${LOOM_SRC:-$VETRA/std/loom}
T=$(mktemp -d "${TMPDIR:-/tmp}/loomfsm.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
check() {
    rc=0; nd=0; nt=0
    for doc in "$DOCS"/std-loom-*-library.md; do
        n=$(basename "$doc" .md); n=${n#std-loom-}; n=${n%-library}
        case $n in build-deploy) d=build_deploy ;; *) d=$n ;; esac
        [ -d "$SRC/$d" ] || continue
        sed -n 's/.*\$transition: *(from: *\$state_\([a-z0-9_]*\), *to: *\$state_\([a-z0-9_]*\), *on: *\([A-Za-z0-9_]*\).*/\1|\2|\3/p' "$doc" |
            awk -F'|' 'function nm(x) { gsub(/p2p/,"p",x); gsub(/[0-9]/,"",x); gsub(/staged/,"stepd",x); gsub(/plan/,"layout",x); return x } { f=$1; t=$2; sub(/^[a-z0-9]+_/,"",f); sub(/^[a-z0-9]+_/,"",t); e=$3; f=nm(f); t=nm(t); e=nm(e); print toupper(f) "|" toupper(t) "|" toupper(e) }' | sort -u > "$T/doc"
        find "$SRC/$d" -name "*.vtra" | sort | while read -r f; do awk -f "$HERE/fsm_step.awk" "$f"; done | sort -u >> "$T/code0"
        find "$SRC/$d" -name "*.vtra" | sort | xargs cat | sed -n 's/.*\$if (st == \([A-Z0-9_]*\) && ev == \([A-Z0-9_]*\)) { \$ret \([A-Z0-9_]*\); }.*/\1|\2|\3/p' |
            awk -F'|' 'function norm(s,  a) { sub(/^LOOM_[A-Z0-9]+_(ST|EV)_/,"",s); return s } { print norm($1) "|" norm($3) "|" norm($2) }' > "$T/code1"
        cat "$T/code0" "$T/code1" | sed "s/STAGED/STEPD/g" | sort -u > "$T/code"; rm -f "$T/code0"
        [ -s "$T/doc" ] || [ -s "$T/code" ] || continue
        nd=$((nd + 1)); nt=$((nt + $(wc -l < "$T/doc")))
        if ! cmp -s "$T/doc" "$T/code"; then
            echo "MISMATCH $d: < document  > code"; diff "$T/doc" "$T/code" | grep '^[<>]'; rc=1
        fi
    done
    [ "$rc" -eq 0 ] && echo "fsm doc check: ok $nd docs $nt triples"
    return $rc
}
if [ "${1:-}" = "--selftest" ]; then
    mkdir "$T/d" "$T/s"; cp "$DOCS"/std-loom-*-library.md "$T/d/"; cp -r "$SRC"/. "$T/s/"
    LOOM_DOCS=$T/d LOOM_SRC=$T/s sh "$0" > "$T/o1" 2>&1 || { echo "selftest: clean copy should pass"; head "$T/o1"; exit 1; }
    f=$T/d/std-loom-consensus-library.md; grep -v 'on: election_timeout' "$f" > "$f.n" && mv "$f.n" "$f"
    LOOM_DOCS=$T/d LOOM_SRC=$T/s sh "$0" > "$T/o2" 2>&1 && { echo "selftest: missing document transition not reported"; exit 1; }
    cp "$DOCS"/std-loom-consensus-library.md "$f"
    sed 's/ev == LOOM_CON_EV_MAJORITY_GRANTED) { \$ret LOOM_CON_ST_LEADER/ev == LOOM_CON_EV_MAJORITY_GRANTED) { $ret LOOM_CON_ST_FOLLOWER/' "$T/s/consensus/consensus.vtra" > "$T/x" && cp "$T/x" "$T/s/consensus/consensus.vtra"
    LOOM_DOCS=$T/d LOOM_SRC=$T/s sh "$0" > "$T/o3" 2>&1 && { echo "selftest: changed table entry not reported"; exit 1; }
    echo "selftest: ok"; exit 0
fi
check
