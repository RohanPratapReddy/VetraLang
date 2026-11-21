#!/bin/sh
# tests/platform/vdk/seed/fuzz/run.sh : layer "fuzz" = seeded, reproducible fuzzing of the compiler . See docs/.vetra/tests/platform/vdk/seed/fuzz/FORMAT.md.
# Env: FUZZ_ITER (iterations, default 300; the full campaign is 20000), FUZZ_SEED (default 1), FUZZ_CRASH_DIR (default ./crashers).
# Invariants for every input: the compiler never dies from a signal, never hangs (timeout 10), exits with 0, 1 or 2;
# exit 1 prints exactly one "[ERR_BOOT_nnn] ... (file:line)" line; exit 0 writes a valid ELF (readelf -h) with mode 0755 that a
# second compile reproduces byte for byte; any non-zero exit leaves no output file. Generated programs must additionally
# compile (exit 0) and run to completion (exit status < 64, or the runtime-trap message with status 1).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init fuzz
. "$HERE/../end_to_end/common.sh"
D=$T_DIR
ITER=${FUZZ_ITER:-300}
SEED=${FUZZ_SEED:-1}
CRASH=${FUZZ_CRASH_DIR:-$HERE/crashers}
mkdir -p "$CRASH"
export LC_ALL=C
AWKP="$HERE/prng.awk"
nfail=0

# corpus: every small end_to_end / diag program
: > "$D/corpus.lst"
for f in "$HERE"/../end_to_end/*.vtra; do [ "$(wc -c < "$f")" -le 20000 ] && echo "$f" >> "$D/corpus.lst"; done
nE=$(wc -l < "$D/corpus.lst" | tr -d ' ')
for f in "$HERE"/../diag/*.vtra; do [ "$(wc -c < "$f")" -le 20000 ] && echo "$f" >> "$D/corpus.lst"; done
nC=$(wc -l < "$D/corpus.lst" | tr -d ' ')
[ "$nC" -gt 0 ] || { t_fail corpus "no corpus programs found"; t_summary; exit 1; }

# save <label> <file> <why> : keep a failing input
save() {
    _dst=$CRASH/$1.vtra
    cp "$2" "$_dst" 2>/dev/null
    printf 'seed=%s why=%s\n' "$SEED" "$3" > "$CRASH/$1.info"
    t_fail "$1" "$3 (saved to $_dst)"
    nfail=$((nfail + 1))
}

# check_compile <label> <file> : apply the compiler invariants to one input; sets CHK_OUT (output path, when exit 0), returns 0 if ok
check_compile() {
    _l=$1; _f=$2
    rm -f "$D/fz.out" "$D/fz.out2"
    vt_compile "$_f" "$D/fz.out"
    case $C_RC in
        0|1|2) ;;
        124) save "$_l" "$_f" "compiler hung (timeout)"; return 1 ;;
        *) if [ "$C_RC" -ge 128 ]; then save "$_l" "$_f" "compiler died from signal $((C_RC - 128)) (exit $C_RC)"; else save "$_l" "$_f" "unexpected exit status $C_RC"; fi; return 1 ;;
    esac
    if [ "$C_RC" = 0 ]; then
        if ! vt_elf_ok "$D/fz.out"; then save "$_l" "$_f" "exit 0 but the output is not a valid ELF (readelf -h)"; return 1; fi
        _m=$(stat -c %a "$D/fz.out"); [ "$_m" = 755 ] || { save "$_l" "$_f" "output mode $_m, want 755"; return 1; }
        vt_compile "$_f" "$D/fz.out2"
        if [ "$C_RC" != 0 ] || ! cmp -s "$D/fz.out" "$D/fz.out2"; then save "$_l" "$_f" "second compile differs (exit $C_RC)"; return 1; fi
        return 0
    fi
    if [ -e "$D/fz.out" ]; then save "$_l" "$_f" "exit $C_RC but an output file exists"; return 1; fi
    if [ "$C_RC" = 1 ]; then
        _nl=$(wc -l < "$D/cerr" | tr -d ' ')
        if [ "$_nl" != 1 ] || ! grep -Eq '^\[ERR_BOOT_[0-9][0-9][0-9]\] .* \(.*:[0-9]+\)$' "$D/cerr"; then save "$_l" "$_f" "exit 1 without a single well-formed diagnostic line: $(head -c 120 "$D/cerr" | tr '\n' '|')"; return 1; fi
    fi
    return 0
}

# mutate <seed> <src> <dst>
mutate() {
    od -An -v -tu1 "$2" | awk -v SEED="$1" -f "$AWKP" -f "$HERE/mutate.awk" > "$D/esc"
    printf "$(cat "$D/esc")" > "$3"
}

# ---- 0. replay the saved crashers (permanent regressions)
for f in "$CRASH"/*.vtra; do
    [ -f "$f" ] || continue
    n=$(basename "$f" .vtra)
    if check_compile "replay.$n" "$f"; then t_pass "replay.$n"; fi
done

# ---- 1. seeded campaign
i=0
while [ "$i" -lt "$ITER" ]; do
    s=$((SEED * 1000003 + i))
    kind=$((i % 6))
    src=$D/in.vtra
    case $kind in
      0|1)  # mutate a corpus program (kind 0: any; kind 1: a diag program, whose errors are close to the grammar edges)
            if [ $kind = 0 ]; then idx=$(awk -v S=$s -v N=$nC -f "$AWKP" -f "$HERE/pick.awk" /dev/null); else idx=$(awk -v S=$s -v N=$((nC - nE)) -f "$AWKP" -f "$HERE/pick.awk" /dev/null); idx=$((idx + nE)); fi
            base=$(sed -n "$((idx + 1))p" "$D/corpus.lst")
            mutate "$s" "$base" "$src"; label="mut-$SEED-$i" ;;
      2)    awk -v SEED=$s -f "$AWKP" -f "$HERE/gen_prog.awk" /dev/null > "$src"; label="gen-$SEED-$i" ;;
      3)    awk -v SEED=$s -f "$AWKP" -f "$HERE/gen_bytes.awk" /dev/null > "$D/esc"; printf "$(cat "$D/esc")" > "$src"; label="bytes-$SEED-$i" ;;
      4)    awk -v SEED=$s -f "$AWKP" -f "$HERE/gen_soup.awk" /dev/null > "$src"; label="soup-$SEED-$i" ;;
      5)    awk -v SEED=$s -f "$AWKP" -f "$HERE/gen_prog.awk" /dev/null > "$D/g5.vtra"; mutate "$s" "$D/g5.vtra" "$src"; label="genmut-$SEED-$i" ;;
    esac
    if check_compile "$label" "$src"; then
        if [ "$kind" = 2 ]; then
            if [ "$C_RC" != 0 ]; then
                save "$label" "$src" "a generated VALID program was rejected: $(head -c 150 "$D/cerr" | tr '\n' '|')"
            else
                vt_run "$D/fz.out"
                if [ "$R_RC" -ge 64 ]; then save "$label" "$src" "generated program ended with status $R_RC (crash/hang; stderr: $(head -c 80 "$D/rerr" | tr '\n' '|'))"
                elif [ -s "$D/rerr" ] && [ "$(cat "$D/rerr")" != "vetra: runtime trap (arithmetic)" ]; then save "$label" "$src" "unexpected stderr from generated program: $(head -c 80 "$D/rerr")"
                elif [ -s "$D/rerr" ] && [ "$R_RC" != 1 ]; then save "$label" "$src" "trap message with status $R_RC"
                else t_pass "$label"; fi
            fi
        else
            t_pass "$label"
        fi
    fi
    i=$((i + 1))
done
echo "fuzz: seed=$SEED iterations=$ITER failures=$nfail (crashers dir: $CRASH)"
t_summary
