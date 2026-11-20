#!/bin/sh
# tests/platform/vdk/compiler/differential/fuzz.sh : the fuzz differential. Inputs come from the primitive layer's seeded generators
# (tests/platform/vdk/seed/fuzz: mutated corpus programs, generated programs, random bytes, token soup); every input is compiled by the REFERENCE
# (the primitive compiler) and by the CANDIDATE and the outcomes are compared as in run.sh (same exit status; exit 0: identical output
# bytes; exit 1: identical diagnostic line, for a capacity diagnostic ERR_BOOT_002 only tag and location; other statuses: identical stderr).
# Usage: sh fuzz.sh        Environment: CANDIDATE, REFERENCE (as run.sh), FUZZ_ITER (default 300), FUZZ_SEED (default 1),
#                          FUZZ_KEEP_DIR (a divergent input is copied there as <label>.vtra), TMPDIR.
# Output: one line FAIL differential_fuzz/<label>: <detail> per divergence and a last line with the counts. POSIX sh + coreutils + awk only.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../seed" && pwd)
FZ=$PRIM/fuzz
: "${PRIMITIVE_DEBUG:=unused}" "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE_DEBUG PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
t_init differential_fuzz
REFERENCE=${REFERENCE:-$PRIMITIVE}
CANDIDATE=${CANDIDATE:-$REFERENCE}
[ -x "$REFERENCE" ] || { echo "FAIL differential_fuzz: no executable reference compiler: $REFERENCE"; exit 99; }
[ -x "$CANDIDATE" ] || { echo "FAIL differential_fuzz: no executable candidate compiler: $CANDIDATE"; exit 99; }
ITER=${FUZZ_ITER:-300}
SEED=${FUZZ_SEED:-1}
D=$T_DIR
AWKP=$FZ/prng.awk
W=$D/work
mkdir -p "$W"

: > "$D/corpus.lst"
for f in "$PRIM"/end_to_end/*.vtra; do [ "$(wc -c < "$f")" -le 20000 ] && echo "$f" >> "$D/corpus.lst"; done
nE=$(wc -l < "$D/corpus.lst" | tr -d ' ')
for f in "$PRIM"/diag/*.vtra; do [ "$(wc -c < "$f")" -le 20000 ] && echo "$f" >> "$D/corpus.lst"; done
nC=$(wc -l < "$D/corpus.lst" | tr -d ' ')
[ "$nC" -gt 0 ] || { t_fail corpus "no corpus programs found"; t_summary; exit 1; }

diag_tag() { sed -n '1s/^\[\(ERR_BOOT_[0-9]*\)\] .*$/\1/p' "$1"; }
diag_at()  { sed -n '1s/^.* (\([^ ()]*:[0-9]*\))$/\1/p' "$1"; }

mutate() { # seed src dst
    od -An -v -tu1 "$2" | awk -v SEED="$1" -f "$AWKP" -f "$FZ/mutate.awk" > "$D/esc"
    printf "$(cat "$D/esc")" > "$3"
}

# compare_one <label> : compiles $W/in.vtra with both compilers from $W; prints a FAIL line on a divergence
compare_one() {
    label=$1
    rm -f "$D/ref.bin" "$D/cand.bin"
    ( cd "$W" && env -i timeout 30 "$REFERENCE" in.vtra -o "$D/ref.bin" ) > "$D/ref.out" 2> "$D/ref.err" </dev/null
    rrc=$?
    ( cd "$W" && env -i timeout 30 "$CANDIDATE" in.vtra -o "$D/cand.bin" ) > "$D/cand.out" 2> "$D/cand.err" </dev/null
    crc=$?
    why=
    if [ "$crc" != "$rrc" ]; then
        why="exit status candidate $crc, reference $rrc (candidate: $(head -c 120 "$D/cand.err" | tr '\n' '|'); reference: $(head -c 120 "$D/ref.err" | tr '\n' '|'))"
    else
        case $rrc in
            0)
                if [ ! -f "$D/cand.bin" ]; then why="candidate created no output file"
                elif ! cmp -s "$D/ref.bin" "$D/cand.bin"; then why="output executables differ (sizes $(wc -c < "$D/ref.bin") and $(wc -c < "$D/cand.bin"))"
                elif ! cmp -s "$D/ref.out" "$D/cand.out"; then why="stdout differs"; fi ;;
            1)
                if [ -f "$D/cand.bin" ]; then why="candidate left an output file after a diagnostic"
                elif [ "$(diag_tag "$D/ref.err")" = ERR_BOOT_002 ]; then
                    if [ "$(diag_tag "$D/cand.err")" != ERR_BOOT_002 ] || [ "$(diag_at "$D/cand.err")" != "$(diag_at "$D/ref.err")" ]; then
                        why="capacity diagnostic differs: candidate '$(head -c 120 "$D/cand.err")', reference '$(head -c 120 "$D/ref.err")'"; fi
                elif ! cmp -s "$D/ref.err" "$D/cand.err"; then
                    why="diagnostic differs: candidate '$(head -c 120 "$D/cand.err")', reference '$(head -c 120 "$D/ref.err")'"; fi ;;
            *)
                if ! cmp -s "$D/ref.err" "$D/cand.err"; then why="stderr differs for exit status $rrc"; fi ;;
        esac
    fi
    if [ -n "$why" ]; then
        t_fail "$label" "$why"
        if [ -n "${FUZZ_KEEP_DIR:-}" ]; then mkdir -p "$FUZZ_KEEP_DIR" && cp "$W/in.vtra" "$FUZZ_KEEP_DIR/$label.vtra"; fi
    else
        t_pass "$label"
    fi
}

i=0
while [ "$i" -lt "$ITER" ]; do
    s=$((SEED * 1000003 + i))
    kind=$((i % 6))
    src=$W/in.vtra
    case $kind in
      0|1)  if [ $kind = 0 ]; then idx=$(awk -v S=$s -v N=$nC -f "$AWKP" -f "$FZ/pick.awk" /dev/null); else idx=$(awk -v S=$s -v N=$((nC - nE)) -f "$AWKP" -f "$FZ/pick.awk" /dev/null); idx=$((idx + nE)); fi
            base=$(sed -n "$((idx + 1))p" "$D/corpus.lst")
            mutate "$s" "$base" "$src"; label="mut-$SEED-$i" ;;
      2)    awk -v SEED=$s -f "$AWKP" -f "$FZ/gen_prog.awk" /dev/null > "$src"; label="gen-$SEED-$i" ;;
      3)    awk -v SEED=$s -f "$AWKP" -f "$FZ/gen_bytes.awk" /dev/null > "$D/esc"; printf "$(cat "$D/esc")" > "$src"; label="bytes-$SEED-$i" ;;
      4)    awk -v SEED=$s -f "$AWKP" -f "$FZ/gen_soup.awk" /dev/null > "$src"; label="soup-$SEED-$i" ;;
      5)    awk -v SEED=$s -f "$AWKP" -f "$FZ/gen_prog.awk" /dev/null > "$D/g5.vtra"; mutate "$s" "$D/g5.vtra" "$src"; label="genmut-$SEED-$i" ;;
    esac
    compare_one "$label"
    i=$((i + 1))
done
echo "differential_fuzz: seed=$SEED iterations=$ITER"
t_summary
