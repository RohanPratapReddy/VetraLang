#!/bin/sh
# derivative_segments_test.sh : regression test of platform/vdk/tools/derivative_segments (generator of the four generated columns of derivatives-unified.csv).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init derivative_segments
DS=$VETRA/platform/vdk/tools/derivative_segments
HDR=pid_hex,pid,word32_hex,bank,block,in_overflow,domain,ordinal,part_no,part,chapter_no,chapter,group_no,group,kind,expression,derivative,key32,source_line,domain_name,domain_first_block,domain_blocks,domain_capacity,domain_assigned,domain_free,pattern_kind,confidence,head,arity,flat_regex,flat_chain,text_regex,name_regex,sample,selftests,set_flat,set_chain,set_text,set_name,set_name_weak
# mkrow DOMAIN KIND EXPRESSION DERIVATIVE: a 40 column row (expression and derivative are given already quoted when needed)
mkrow() { awk -v d="$1" -v k="$2" -v e="$3" -v v="$4" 'BEGIN { s = "0x0001,1,0x00000001,0,0,0," d ",1,1,P,1.1,C,1.1.1,G," k "," e "," v ",deadbeef,1,n,0x00,1,1,1,1,name,medium"; for (i = 0; i < 13; i++) s = s ","; print s }'; }
{ echo "$HDR"
  mkrow ML Row 'sigmoid(x)' 'sigmoid(x) * (1 - sigmoid(x))'
  mkrow PROB Row 'Duane-Hunt law' 'lambda_min = h c/(e V)'
  mkrow CALC Rule "Product Rule: (f(x) * g(x))'" "f'(x) * g(x) + f(x) * g'(x)"
  mkrow CALC Row 'x**2' 'x'
  mkrow CALC Row '"atan2(y, x)"' '"y/(x**2 + y**2), ""q"""'
  mkrow CALC Row 'x*x' '2*x'
} > "$T_DIR/in.csv"
t_exec sh "$DS/derivative_segments.sh" -s "$T_DIR/stats" "$T_DIR/in.csv"
t_assert_rc run 0
awk 'NR == 1 { n = split($0, a, ","); print n }' "$T_DIR/in.csv" > "$T_DIR/hdrcount"
t_assert_eq header_tail "$(head -1 "$T_DIR/in.csv" | awk -F, '{ print $41 "," $42 "," $43 "," $44 }')" "vetra_segments,vetra_derivative_segment,vbf_hex_segments,vbf_hex_derivative"
row() { sed -n "$(($1 + 1))p" "$T_DIR/in.csv"; }
has() { row "$1" | grep -qF -- "$2"; }   # has ROW TEXT
has 1 'y <- lay_sigmoid(x)' && t_pass sigmoid_library || t_fail sigmoid_library
has 1 'y <- 1.0 / (1.0 + e**(-x))' && t_pass sigmoid_inline || t_fail sigmoid_inline
has 1 '$fn:""seg_p0001""(float64 x) -> float64 { $ret lay_sigmoid(x); }; y <- seg_p0001(x)' && t_pass sigmoid_fn || t_fail sigmoid_fn
has 1 '#exact dy <- lay_sigmoid(x) * (1.0 - lay_sigmoid(x))' && t_pass sigmoid_exact || t_fail sigmoid_exact
has 2 'y <- pat_p0001(x)' && t_pass prose_pattern || t_fail prose_pattern
has 2 '#numeric h <- 6.0554544523933395e-6' && t_pass prose_numeric || t_fail prose_numeric
has 3 '#exact $fn:' && t_pass rule_exact || t_fail rule_exact
has 3 'fn(float64) -> float64 df' && t_pass rule_function_parameter || t_fail rule_function_parameter
has 4 '#lookup ' && t_pass wrong_derivative_lookup || t_fail wrong_derivative_lookup
has 5 '"atan2(y, x)","y/(x**2 + y**2), ""q"""' && t_pass quoting_kept || t_fail quoting_kept
has 4 'y <- x * x' && t_pass operator_form || t_fail operator_form
has 6 '#exact dy <- 2.0 * x' && t_pass square_exact || t_fail square_exact
for i in 1 2 3 4 5 6; do
    n=$(row "$i" | awk 'BEGIN { FS = "\"" } { c = 0; for (k = 1; k <= NF; k += 2) c += gsub(/,/, ",", $k); print c }')
    [ "$n" -ge 43 ] && t_pass "columns_$i" || t_fail "columns_$i" "$n separators outside quotes"
done
has 1 'vbf' ; row 1 | grep -q ',"\[none' && t_pass hex_none || t_fail hex_none
cp "$T_DIR/in.csv" "$T_DIR/first.csv"
t_exec sh "$DS/derivative_segments.sh" "$T_DIR/in.csv"
t_assert_cmp idempotent "$T_DIR/first.csv" "$T_DIR/in.csv"
printf '0abc\ty <- lay_sigmoid(x)\n' > "$T_DIR/cache"
t_exec sh "$DS/derivative_segments.sh" -x "$T_DIR/cache" "$T_DIR/in.csv"
row 1 | grep -q '"\[0abc, none' && t_pass hex_cache || t_fail hex_cache
grep -q '^tag exact ' "$T_DIR/stats" && t_pass stats || t_fail stats
t_summary
