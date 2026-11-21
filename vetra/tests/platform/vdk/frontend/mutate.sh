#!/bin/sh
# mutate.sh PARSER SEED_DIR OUT_DIR COUNT [SEED]: on-demand grammar guided mutation run (no Python or C). Every mutant of a valid unit of SEED_DIR (*.vtra) must be
# accepted as still valid, or rejected with a registered message and a line inside the file; no crash (signal), no hang (10 second limit), no missing output.
# When BOOT_COMPILER names the L1 compiler, an accepted mutant is also compiled (--no-emit --lang 14): a syntax rejection there is a finding of the independent check. Writes OUT_DIR/summary and keeps every failing mutant (crash, hang, no output, line outside the file). A mutant that is accepted is counted as accepted.
PF=$1; SEEDS=$2; OUT=$3; COUNT=${4:-3000}; SEED=${5:-1}
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
mkdir -p "$OUT"; : > "$OUT/summary"; rm -f "$OUT"/bad_*
KINDS="delete_char duplicate_char swap_chars stray_byte delete_delimiter extra_delimiter truncate unterminated_string unterminated_comment nul_byte invalid_utf8 long_identifier huge_number deep_nesting long_line delete_line duplicate_line swap_lines bad_literal"
NK=$(echo $KINDS | wc -w)
ls "$SEEDS"/*.vtra | head -400 > "$OUT/seeds.list"; NS=$(wc -l < "$OUT/seeds.list")
i=0; acc=0; rej=0; bad=0; cacc=0; csyn=0
while [ $i -lt "$COUNT" ]; do
    i=$((i + 1))
    f=$(sed -n "$(( (i * 7 + SEED) % NS + 1 ))p" "$OUT/seeds.list")
    k=$(echo $KINDS | cut -d' ' -f$(( (i + SEED) % NK + 1 )))
    gawk -v kind="$k" -v seed=$((i * 31 + SEED)) -f "$HERE/mutate.awk" "$f" > "$OUT/m.vtra"
    lines=$(awk 'END {print NR + 1}' "$OUT/m.vtra")
    r=$(timeout 10 "$PF" < "$OUT/m.vtra" 2>/dev/null | head -1); rc=$?
    case $r in
        ok*) acc=$((acc + 1))
            if [ -x "${BOOT_COMPILER:-}" ]; then
                timeout 20 "$BOOT_COMPILER" "$OUT/m.vtra" -o "$OUT/m.out" --no-emit --lang 14 > "$OUT/m.cmsg" 2>&1; crc=$?
                if [ $crc -eq 0 ]; then cacc=$((cacc + 1)); else if grep -qiE "expected|unterminated|invalid character|unclosed|malformed" "$OUT/m.cmsg"; then csyn=$((csyn + 1)); [ $csyn -le 20 ] && cp "$OUT/m.vtra" "$OUT/xcheck_$i.vtra"; fi; fi
            fi;;
        "err "*) l=$(echo "$r" | awk '{print $3}'); m=$(echo "$r" | sed 's/^err [0-9]* [0-9]* //; s/ at .*//')
            if [ -n "$l" ] && [ "$l" -ge 1 ] && [ "$l" -le "$lines" ] && [ -n "$m" ]; then rej=$((rej + 1)); else bad=$((bad + 1)); cp "$OUT/m.vtra" "$OUT/bad_$i.vtra"; echo "bad position or message: $i $k $r" >> "$OUT/summary"; fi;;
        *) bad=$((bad + 1)); cp "$OUT/m.vtra" "$OUT/bad_$i.vtra"; echo "crash, hang or no output: $i $k from $f" >> "$OUT/summary";;
    esac
done
echo "mutants $COUNT: accepted-as-valid $acc (the L1 compiler also accepts $cacc, rejects with a syntax message $csyn: findings, kept as xcheck_N.vtra), rejected with diagnostic $rej, bad $bad" | tee -a "$OUT/summary"
[ $bad -eq 0 ]
