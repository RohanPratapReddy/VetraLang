#!/bin/sh
# diff_accept.sh PARSER BOOT_COMPILER FILE_LIST : differential accept/reject test against the L1 compiler (--no-emit, at the level of the file: its `$lang:` pragma and its sibling .flags).
# The compiler is run at the level of the file, then at level 14 when that rejects (a file whose level comes from a harness table). classes: both_accept; both_reject; compiler_accepts_front_end_rejects (a front end bug: FAIL); compiler_grammar_rejects_front_end_accepts (the compiler message names a syntax fault that the
# front end does not see: listed and counted as findings, they do not fail the run because the compiler is stricter than a syntax-only front end on level, name and type rules; the file diff_accept.allow lists known ones with a reason); compiler_other_rejects (semantic and level errors, not compared).
# The compiler message is a grammar message when it matches the grammar patterns below.
PF=$1; BC=$2; LIST=$3
HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/fedacc.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export LC_ALL=C
ba=0; br=0; bad=0; gap=0; other=0; allowed=0; n=0
while read -r f; do
    n=$((n + 1)); fl=; [ -f "${f%.vtra}.flags" ] && fl=$(cat "${f%.vtra}.flags")
    timeout 20 "$BC" "$f" -o "$T/o" --no-emit $fl > "$T/c" 2>&1; crc=$?
    [ $crc -ne 0 ] && { timeout 20 "$BC" "$f" -o "$T/o" --no-emit --lang 14 > "$T/c14" 2>&1; c14=$?; [ $c14 -eq 0 ] && { crc=0; cp "$T/c14" "$T/c"; }; }
    r=$(timeout 20 "$PF" < "$f" 2>&1 | head -n 1)
    case $r in ok*) fe=1;; *) fe=0;; esac
    if [ $crc -eq 0 ]; then
        if [ $fe -eq 1 ]; then ba=$((ba + 1)); else bad=$((bad + 1)); echo "compiler_accepts_front_end_rejects: $f: $r"; fi
    else
        if grep -qiE 'expected|unexpected|unterminated|invalid character|unclosed|missing|malformed|not a valid token' "$T/c"; then
            if [ $fe -eq 0 ]; then br=$((br + 1));
            else
                rel=${f#*/vetra/}
                if grep -q "^$rel|" "$HERE/diff_accept.allow" 2>/dev/null; then allowed=$((allowed + 1)); else gap=$((gap + 1)); echo "compiler_grammar_rejects_front_end_accepts: $f: $(head -n 1 "$T/c" | cut -c1-110)"; fi
            fi
        else other=$((other + 1)); fi
    fi
done < "$LIST"
echo "differential accept/reject: files $n, both accept $ba, both reject $br, compiler accepts but front end rejects $bad, compiler syntax reject but front end accepts $gap (allowed $allowed), compiler other rejects $other"
[ $bad -eq 0 ]
