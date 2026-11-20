#!/bin/sh
# vdk_pipeline_blockers.sh SOURCE.vtra : list every function of the import closure of SOURCE that the front end refuses, not only the first. The closure is flattened (as vdk_pipeline_build.sh does);
# each refusal (message and line) names the function that holds the line; that function body is replaced by a stub of the same signature and the chain runs again, until it builds or a
# refusal sits outside a function or repeats. Output: "function|message" lines, then the ranked messages. A refusal hides what lies behind it inside the same function, so the counts are a lower bound.
# Environment as vdk_pipeline_build.sh (VDK_PIPELINE_BIN or BOOT_COMPILER); MAX_ROUNDS (default 3000).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
[ "$#" -eq 1 ] || { echo "usage: vdk_pipeline_blockers.sh SOURCE" >&2; exit 64; }
T=$(mktemp -d "${TMPDIR:-/tmp}/vdkblock.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
VETRA_FLAT=1 sh "$VETRA/platform/vdk/frontend/units/resolve.sh" "$1" > "$T/u.vtra" || exit 1
rounds=0; max=${MAX_ROUNDS:-3000}; last=
while [ "$rounds" -lt "$max" ]; do
    rounds=$((rounds + 1))
    sh "$HERE/vdk_pipeline_build.sh" "$T/u.vtra" "$T/out.elf" 2> "$T/err"; rc=$?
    if [ "$rc" -eq 0 ]; then echo "builds|after $((rounds - 1)) stubbed functions"; break; fi
    if [ "$rc" -ne 1 ]; then echo "lowering|$(head -n 1 "$T/err" | cut -d' ' -f2-)"; break; fi
    line=$(head -n 1 "$T/err" | cut -d' ' -f3); msg=$(head -n 1 "$T/err" | cut -d' ' -f4-)
    awk -v L="$line" -v M="$msg" -v R="$T/rec" '
        { a[NR] = $0 }
        END {
            s = 0; for (i = L; i >= 1; i--) if (a[i] ~ /^\$fn:"/) { s = i; break }
            if (s == 0) { print "outside|line " L " " M > R; for (i = 1; i <= NR; i++) print (i == L ? "" : a[i]); exit }
            e = s; if (a[s] !~ /\}[ \t]*$/ || a[s] !~ /\{/) { for (i = s + 1; i <= NR; i++) if (a[i] ~ /^\}/) { e = i; break } }
            nm = a[s]; sub(/^\$fn:"/, "", nm); sub(/".*$/, "", nm)
            sig = a[s]; sub(/[ \t]*\{.*$/, "", sig)
            print nm "|" M > R
            for (i = 1; i < s; i++) print a[i]
            print sig " { " (sig ~ /->/ ? "$ret 0;" : "$ret;") " }"
            for (i = e + 1; i <= NR; i++) print a[i]
        }' "$T/u.vtra" > "$T/v.vtra"
    [ "$(cut -d'|' -f1 "$T/rec")" = "$last" ] && { echo "repeat|$(cat "$T/rec")"; break; }
    last=$(cut -d'|' -f1 "$T/rec")
    cat "$T/rec" >> "$T/all"; case $(cut -d'|' -f1 "$T/rec") in outside) cat "$T/rec"; break;; esac
    mv "$T/v.vtra" "$T/u.vtra"
done
[ -f "$T/all" ] && cat "$T/all"
echo "---"
[ -f "$T/all" ] && cut -d'|' -f2 "$T/all" | sort | uniq -c | sort -rn
