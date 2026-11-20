#!/bin/sh
# tests/platform/vvm/interpreter/random_programs/run.sh : layer "random_programs" = seeded random programs of the primitive fuzz generators, native versus machine.
# Part 1: RANDOM_VALID generated valid programs (tests/platform/vdk/seed/fuzz/gen_prog.awk) run natively and on the machine; stdout, stderr and exit status
#         must be identical (about 1% of them trap on a division; both must trap identically). Zero divergences are allowed.
# Part 2: RANDOM_MUTANTS byte-mutated, soup and random-byte inputs are compiled by both compilers; exit status and diagnostics must be identical and
#         accepted mutants must verify. Mutants are never run.
# Environment: RANDOM_SHARD (k/n), RANDOM_VALID (default 3200; 320 with QUICK=1), RANDOM_MUTANTS (default 1200; 120 with QUICK=1), RANDOM_SEED (default 7).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
. "$HERE/../compare.sh"
t_init random_programs
D=$T_DIR
P=$(cd "$HERE/../../../vdk/seed" && pwd)
F=$P/fuzz
export LC_ALL=C
NV=${RANDOM_VALID:-3200}; NM=${RANDOM_MUTANTS:-1200}
if [ -n "${QUICK:-}" ]; then NV=${RANDOM_VALID:-320}; NM=${RANDOM_MUTANTS:-120}; fi
SEED=${RANDOM_SEED:-7}
# RANDOM_SHARD=k/n runs every n-th program starting at k (0 <= k < n) so that shards can run in parallel; the default is one shard
SH_K=${RANDOM_SHARD%/*}; SH_N=${RANDOM_SHARD#*/}
[ -n "${RANDOM_SHARD:-}" ] || { SH_K=0; SH_N=1; }
: > "$D/corpus.lst"
for f in "$P"/end_to_end/*.vtra "$P"/diag/*.vtra; do [ "$(wc -c < "$f")" -le 20000 ] && echo "$f" >> "$D/corpus.lst"; done
nC=$(wc -l < "$D/corpus.lst" | tr -d ' ')

i=$SH_K
while [ "$i" -lt "$NV" ]; do
    s=$((SEED * 1000003 + i))
    awk -v SEED=$s -f "$F/prng.awk" -f "$F/gen_prog.awk" /dev/null > "$D/gen.vtra"
    cmp_prog "gen-$SEED-$i" "$D/gen.vtra"
    i=$((i + SH_N))
done

mutate() {
    od -An -v -tu1 "$2" | awk -v SEED="$1" -f "$F/prng.awk" -f "$F/mutate.awk" > "$D/esc"
    printf "$(cat "$D/esc")" > "$3"
}
i=$SH_K
while [ "$i" -lt "$NM" ]; do
    s=$((SEED * 1000003 + 500000 + i))
    src=$D/in.vtra
    case $((i % 4)) in
      0) idx=$(awk -v S=$s -v N=$nC -f "$F/prng.awk" -f "$F/pick.awk" /dev/null); mutate "$s" "$(sed -n "$((idx + 1))p" "$D/corpus.lst")" "$src"; k=mut ;;
      1) awk -v SEED=$s -f "$F/prng.awk" -f "$F/gen_prog.awk" /dev/null > "$D/g5.vtra"; mutate "$s" "$D/g5.vtra" "$src"; k=genmut ;;
      2) awk -v SEED=$s -f "$F/prng.awk" -f "$F/gen_soup.awk" /dev/null > "$src"; k=soup ;;
      3) awk -v SEED=$s -f "$F/prng.awk" -f "$F/gen_bytes.awk" /dev/null > "$D/esc"; printf "$(cat "$D/esc")" > "$src"; k=bytes ;;
    esac
    cmp_compile "$k-$SEED-$i" "$src"
    i=$((i + SH_N))
done
t_summary
