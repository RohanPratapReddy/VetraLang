#!/bin/sh
# gen_rules_negative.sh : write rules_negative/NAME.vtra and NAME.exp from rules_negative.table (hand written rows) and from the rule families below. The expectations come from the
# documented rule of each row (the doc section is recorded in the .exp), never from a run of the parser. Families (each case names the rule that makes it invalid):
#   unbalanced   a valid construct (documented in the section named in the row) with one closing delimiter removed or one stray closing delimiter appended: every delimiter must balance
#   unterminated a valid construct with a string literal or a block comment opened and never closed (constants,notations-and-operators.md 9.1; strings-and-encoding.md)
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=$HERE/rules_negative
export LC_ALL=C
mkdir -p "$OUT"; rm -f "$OUT"/*.vtra "$OUT"/*.exp
emit() { # name rule message line source(with \n)
    printf '%b\n' "$5" > "$OUT/$1.vtra"
    printf 'rule: %s\nexpect: reject\nmessage: %s\nline: %s\n' "$2" "$3" "$4" > "$OUT/$1.exp"
}
n=0
grep -v '^#' "$HERE/rules_negative.table" | grep -v '^[ 	]*$' | while IFS='|' read -r name rule msg line src; do
    emit "rule_$name" "docs/conventions/$rule" "$msg" "$line" "$src"
done
# families: one snippet per row: id|doc section|snippet (one line)
cat > "${TMPDIR:-/tmp}/rn_snip.$$" <<'EOT'
call|struct,classes-and-functions.md call syntax|$fn:"f"() -> int64 { $ret g(1, 2); }
group|constants,notations-and-operators.md 1 grouping|$fn:"f"() -> int64 { $ret (1 + 2) * 3; }
index|constants,notations-and-operators.md 13.5 indexing|$fn:"f"(&[uint8] a) -> int64 { $ret a[1]; }
array|constants,notations-and-operators.md 13.5 array literal|$fn:"f"() -> int64 { $var: int64 a <- [1, 2, 3]; $ret 0; }
if|conditional,control-and-loops.md 1 if block|$fn:"f"() -> int64 { $if (1) { $ret 1; } $ret 0; }
ifelse|conditional,control-and-loops.md 1 else block|$fn:"f"() -> int64 { $if (1) { $ret 1; } $else { $ret 2; } }
while|conditional,control-and-loops.md 3 while block|$fn:"f"() -> int64 { $while (1) { $break; } $ret 0; }
loop|conditional,control-and-loops.md 3 loop block|$fn:"f"() -> int64 { $loop { $break; } $ret 0; }
switch|conditional,control-and-loops.md 2 switch|$fn:"f"() -> int64 { $switch (1) { $case 1: { } } $ret 0; }
match|conditional,control-and-loops.md 4 match|$fn:"f"() -> int64 { $match 1 { 1 => 2, _ => 3 } $ret 0; }
nested|conditional,control-and-loops.md 1 nested blocks|$fn:"f"() -> int64 { $if (1) { $while (1) { $break; } } $ret 0; }
struct|struct,classes-and-functions.md 1 struct declaration|$struct: S { int64 a; int64 b; }
params|struct,classes-and-functions.md 2 parameter list|$fn:"f"(int64 a, int64 b) -> int64 { $ret a; }
generic|struct,classes-and-functions.md 30.5 generic argument|$fn:"f"(Vec[int64] v) -> int64 { $ret 0; }
export|imports-and-exports.md 2 export list|$export: { a, b, c };
EOT
while IFS='|' read -r id rule snip; do
    # drop the last closing brace, the last closing parenthesis, the last closing bracket (when present), append a stray one
    for c in '}' ')' ']'; do
        case $c in '}') nm=brace;; ')') nm=paren;; ']') nm=bracket;; esac
        case $snip in *"$c"*) ;; *) continue;; esac
        mut=$(printf '%s' "$snip" | awk -v c="$c" '{ i = 0; for (k = length($0); k >= 1; k--) if (substr($0, k, 1) == c) { i = k; break } print substr($0, 1, i - 1) substr($0, i + 1) }')
        emit "fam_unbalanced_${id}_drop_$nm" "docs/conventions/$rule: delimiters balance (one $nm removed)" "expected )/expected ]/expected }/unclosed delimiter/expected a declaration/expected ;/expected an expression/expected a type" 1 "$mut"
    done
    emit "fam_unbalanced_${id}_stray_paren" "docs/conventions/$rule: delimiters balance (stray closing parenthesis appended)" "expected a declaration/expected ;/expected )" 2 "$snip\n)"
    emit "fam_unterminated_${id}_string" "docs/conventions/$rule: a string literal needs its closing quote (strings-and-encoding.md)" "invalid character or unterminated literal" 2 "$snip\n\"never closed"
    emit "fam_unterminated_${id}_comment" "docs/conventions/$rule: a block comment needs ?/ (constants,notations-and-operators.md 9.1)" "invalid character or unterminated literal" 2 "$snip\n/? never closed"
done < "${TMPDIR:-/tmp}/rn_snip.$$"
rm -f "${TMPDIR:-/tmp}/rn_snip.$$"
echo "rules_negative cases: $(ls "$OUT"/*.vtra | wc -l)"
