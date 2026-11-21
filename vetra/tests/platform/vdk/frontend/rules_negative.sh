#!/bin/sh
# rules_negative.sh PARSER : every rules_negative/NAME.vtra must be rejected with a diagnostic whose message is one of the alternatives of the .exp (alternatives separated by /) and, when the
# .exp names a line, with that line (line: N is the line of the first fault by the documented rule; for the delimiter families the diagnostic may come on any line of the file). Prints counts.
PF=$1
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
pass=0; fail=0
for f in "$HERE"/rules_negative/*.vtra; do
    e=${f%.vtra}.exp
    r=$("$PF" < "$f" 2>&1 | head -n 1)
    msg=$(echo "$r" | sed 's/^err [0-9]* [0-9]* //; s/ at .*$//'); line=$(echo "$r" | awk '{print $3}')
    want=$(sed -n 's/^message: //p' "$e"); wl=$(sed -n 's/^line: //p' "$e")
    ok=0
    case $r in "err "*) ;; *) echo "FAIL $(basename "$f"): accepted ($r)"; fail=$((fail + 1)); continue;; esac
    old=$IFS; IFS='/'; for a in $want; do [ "$a" = "$msg" ] && ok=1; done; IFS=$old
    [ $ok -eq 1 ] || { echo "FAIL $(basename "$f"): message '$msg' not in '$want'"; fail=$((fail + 1)); continue; }
    case $(basename "$f") in fam_*) ;; *) [ "$wl" = "*" ] || [ "$line" = "$wl" ] || { echo "FAIL $(basename "$f"): line $line, documented line $wl"; fail=$((fail + 1)); continue; };; esac
    lines=$(awk 'END {print NR + 1}' "$f"); [ "$line" -ge 1 ] && [ "$line" -le "$lines" ] || { echo "FAIL $(basename "$f"): position $line outside the file"; fail=$((fail + 1)); continue; }
    pass=$((pass + 1))
done
echo "rule negative cases: pass $pass fail $fail"
[ $fail -eq 0 ]
