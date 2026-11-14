# ladder_group.sh : the language level 1a groups of the backend layer (sourced by run.sh after the driver is built; uses DRIVER, T_DIR, PLEN,
# HERE, TOOLS, LADDER_TABLE, t_pass, t_fail). Every expectation comes from GNU as (asm_oracle.sh), never from the compiler parts.
#   generator_ladder_*   the generator accepts the ladder table and rejects tampered copies
#   ladder_row/<id>      the row of the table == the text of the row assembled by as == the bytes of the template function (xt_<id>)
#   ladder/<name>        a hook script of ladder/NAME.hooks: the code the hooks emit == ladder/NAME.asm (or the file named in NAME.oracle)
#                        assembled by as, prelude included; NAME.want / NAME.rc describe a rejected script; with NAME.run (the expected
#                        exit status) the written image is also executed: NAME.out and NAME.err are the expected stdout and stderr
#   ladder_call/<name>   generated programs through the hooks: functions of 7 .. 255 parameters called with distinct arguments, executed
AO=$HERE/asm_oracle.sh
LAD=$HERE/ladder
mkdir -p "$T_DIR/lad"

# ---- generator: current part, tampered tables rejected
for tamper in odd_hex unknown_hole short_panic duplicate empty_text; do
    case $tamper in
        odd_hex) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "narrow_int8" { $3 = $3 "0" } { print }' "$LADDER_TABLE" ;;
        unknown_hole) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "je_rel32" { $2 = "R16" } { print }' "$LADDER_TABLE" ;;
        short_panic) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "rt_panic" { $3 = substr($3, 1, 220) } { print }' "$LADDER_TABLE" ;;
        duplicate) awk -F'\t' '{ print } $1 == "narrow_int8" { print }' "$LADDER_TABLE" ;;
        empty_text) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "cmp_rax_rcx" { $4 = "" } { print }' "$LADDER_TABLE" ;;
    esac > "$T_DIR/lad/table.bad"
    if cmp -s "$LADDER_TABLE" "$T_DIR/lad/table.bad"; then t_fail "generator_ladder_tamper/$tamper" "tamper step changed nothing"
    elif sh "$TOOLS/generate_templates.sh" --ladder-table "$T_DIR/lad/table.bad" --ladder-stdout > /dev/null 2> "$T_DIR/lad/g.err"; then
        t_fail "generator_ladder_tamper/$tamper" "generator accepted a tampered ladder table"
    else t_pass "generator_ladder_tamper/$tamper"; fi
done
# a stale committed part is detected: check against a table with one more row
{ cat "$LADDER_TABLE"; printf 'extra_row\t-\t90\tnop\n'; } > "$T_DIR/lad/table.more"
if sh "$TOOLS/generate_templates.sh" --check --ladder-table "$T_DIR/lad/table.more" > /dev/null 2>&1; then t_fail generator_ladder_stale "--check accepted a part that lacks a row"; else t_pass generator_ladder_stale; fi

# ---- rows
holefill() { # kind -> "value-for-the-driver bytes-expected"
    case $1 in
        I32) echo "12345678 78563412" ;; I64) echo "1122334455667788 8877665544332211" ;;
        D8) echo "10 10" ;; D32) echo "1000 00100000" ;; R32) echo "- 00000000" ;; *) echo "- -" ;;
    esac
}
grep -v '^#' "$LADDER_TABLE" | while IFS='	' read -r id holes hex text; do
    [ -n "$id" ] || continue
    printf '%s\t%s\t%s\n' "$id" "$holes" "$hex"
done > "$T_DIR/lad/rows.txt"
while IFS='	' read -r id holes hex; do
    n=ladder_row/$id
    set -- $(holefill "$holes"); fillv=$1; fillb=$2
    want=$hex; [ "$fillb" != "-" ] && want=$hex$fillb
    case $id in
        rt_panic|rt_unreachable) got=$(sh "$AO" --whole "$HERE/stubs/$id.s") || { t_fail "$n" "as failed"; continue; } ;;
        *)
            text=$(grep -v '^#' "$LADDER_TABLE" | awk -F'\t' -v id="$id" '$1 == id { print $4 }')
            printf '%s\n' "$text" | awk -v holes="$holes" '{
                t = $0; sub(/ \(.*$/, "", t)
                gsub(/imm32/, (holes == "D32" ? "0x1000" : "0x12345678"), t); gsub(/imm64/, "0x1122334455667788", t); gsub(/imm8/, "0x10", t)
                gsub(/disp8/, "0x10", t); gsub(/disp32/, "0x1000", t); gsub(/rel32/, "done", t)
                m = split(t, parts, " ; "); for (i = 1; i <= m; i++) print parts[i]
                print "done:" }' > "$T_DIR/lad/row.lst"
            got=$(sh "$AO" "$T_DIR/lad/row.lst") || { t_fail "$n" "as failed on the text of the row"; continue; } ;;
    esac
    if [ "$got" != "$want" ]; then t_fail "$n" "row bytes differ from GNU as: row $want as $got"; continue; fi
    { echo init; if [ "$fillv" = "-" ]; then echo "xt $id"; else echo "xt $id $fillv"; fi; } > "$T_DIR/lad/row.hooks"
    "$DRIVER" "$T_DIR/lad/row.hooks" - --dump-code > "$T_DIR/lad/row.out" 2> "$T_DIR/lad/row.err" < /dev/null \
        || { t_fail "$n" "driver: $(head -c 200 "$T_DIR/lad/row.err")"; continue; }
    emitted=$(tr -d '\n ' < "$T_DIR/lad/row.out" | cut -c$((PLEN + 1))-)
    if [ "$emitted" = "$want" ]; then t_pass "$n"; else t_fail "$n" "template function bytes differ: want $want got $emitted"; fi
done < "$T_DIR/lad/rows.txt"
nladder=$(wc -l < "$T_DIR/lad/rows.txt" | tr -d ' ')
if [ "$nladder" -ge 27 ]; then t_pass ladder_rows_present; else t_fail ladder_rows_present "only $nladder rows (want at least 27)"; fi

# ---- hook scripts against assembly listings
for h in "$LAD"/*.hooks; do
    [ -f "$h" ] || continue
    b=${h%.hooks}; n=ladder/$(basename "$b")
    rm -f "$T_DIR/lad/case.bin"
    ( cd "$T_DIR" && "$DRIVER" "$h" "$T_DIR/lad/case.bin" --dump-code > "$T_DIR/lad/c.out" 2> "$T_DIR/lad/c.err" < /dev/null ); rc=$?
    wantrc=0; [ -f "$b.rc" ] && wantrc=$(cat "$b.rc")
    [ "$rc" = "$wantrc" ] || { t_fail "$n" "exit status $rc, want $wantrc ($(head -c 200 "$T_DIR/lad/c.err" | tr '\n' '|'))"; continue; }
    if [ -f "$b.want" ]; then
        cmp -s "$T_DIR/lad/c.err" "$b.want" && t_pass "$n" || t_fail "$n" "stderr: got '$(head -c 200 "$T_DIR/lad/c.err" | tr '\n' '|')' want '$(head -c 200 "$b.want" | tr '\n' '|')'"
        continue
    fi
    [ -s "$T_DIR/lad/c.err" ] && { t_fail "$n" "unexpected stderr: $(head -c 200 "$T_DIR/lad/c.err" | tr '\n' '|')"; continue; }
    asm=$b.asm; [ -f "$b.oracle" ] && asm=$HERE/$(cat "$b.oracle")
    want=$(sh "$AO" --prelude "$asm") || { t_fail "$n" "as failed on $(basename "$asm")"; continue; }
    got=$(tr -d '\n ' < "$T_DIR/lad/c.out")
    if [ "$got" != "$want" ]; then t_fail "$n" "code differs from the assembled listing: want $(printf '%s' "$want" | cut -c$((PLEN + 1))- | head -c 240) got $(printf '%s' "$got" | cut -c$((PLEN + 1))- | head -c 240)"; continue; fi
    if [ -f "$b.run" ]; then
        ( ulimit -v 1048576; cd "$T_DIR/lad" && env -i timeout 5 ./case.bin > run.out 2> run.err < /dev/null ); prc=$?
        [ "$prc" = "$(cat "$b.run")" ] || { t_fail "$n" "program exit $prc, want $(cat "$b.run")"; continue; }
        if [ -f "$b.out" ]; then cmp -s "$T_DIR/lad/run.out" "$b.out" || { t_fail "$n" "program stdout differs"; continue; }; fi
        if [ -f "$b.err" ]; then cmp -s "$T_DIR/lad/run.err" "$b.err" || { t_fail "$n" "program stderr differs: $(head -c 120 "$T_DIR/lad/run.err")"; continue; }; fi
    fi
    t_pass "$n"
done

# ---- generated calls: f(p0 .. pN-1) returns one parameter or a weighted sum, main exits with it (mod 256); executed
# gen_call MODE N K PEND FWD -> hook script. MODE pos: f returns parameter K; MODE sum: f returns the sum of p_i * (i + 1). Argument i has the
# value (i mod 200) + 1. PEND temporaries wait while the call is made (1 + (call) nested PEND times); FWD 1 defines main before f.
gen_call() {
    awk -v mode="$1" -v n="$2" -v k="$3" -v pend="$4" -v fwd="$5" '
    function fdef(   i) {
        print "fn_begin " (fwd ? 2 : 1) " 0"
        for (i = 0; i < n; i++) print "fn_param " i " 0"
        print "bytes 0f280424"   # movaps xmm0, [rsp]: faults unless the stack is 16 byte aligned inside the callee
        if (mode == "pos") print "local_load " k
        else {
            print "int 0"
            for (i = 0; i < n; i++) { print "binary_begin"; print "local_load " i; print "binary_begin"; print "int " sprintf("%x", i + 1); print "binary_end MUL 0"; print "binary_end ADD 0" }
        }
        print "ret 0"; print "fn_end 0"
    }
    function mdef(   i, label) {
        label = fwd ? 1 : 2
        print "fn_begin " (fwd ? 1 : 2) " 1"
        for (i = 0; i < pend; i++) { print "int 1"; print "binary_begin" }
        if (n > 6) print "call_open " n
        for (i = 1; i <= n; i++) { print "int " sprintf("%x", ((i - 1) % 200) + 1); if (i <= 6) print "call_arg"; else print "call_stack_arg " i }
        if (n > 6) print "xcall " (fwd ? 2 : 1) " " n; else print "call " (fwd ? 2 : 1) " " n
        for (i = 0; i < pend; i++) print "binary_end ADD 0"
        print "call_arg"; print "sys EXIT 1"; print "int 0"; print "ret 0"; print "fn_end 0"
    }
    BEGIN { print "init"; print "lang 1"
        if (fwd) { mdef(); fdef() } else { fdef(); mdef() }
        print "finish" }'
}
gc=0
for spec in "pos 7 6 0 0" "pos 7 5 0 0" "pos 7 0 0 0" "pos 8 7 0 0" "pos 8 6 0 1" "pos 9 8 0 0" "pos 9 6 1 0" "pos 10 9 1 0" "pos 12 11 0 0" "pos 13 12 2 0" \
            "pos 14 13 3 0" "pos 20 19 0 0" "pos 20 6 1 0" "pos 21 20 0 0" "pos 21 19 0 1" "pos 22 21 1 0" "pos 33 32 0 0" "pos 40 39 2 0" "pos 100 99 1 0" "pos 100 50 0 0" \
            "pos 255 254 0 0" "pos 255 6 1 0" "pos 255 127 0 0" "pos 254 253 1 1" "sum 7 0 0 0" "sum 8 0 1 0" "sum 9 0 0 1" "sum 13 0 2 0" "sum 21 0 0 0" "sum 22 0 1 0" "sum 64 0 0 0" "sum 255 0 3 0"; do
    set -- $spec; mode=$1; cn=$2; ck=$3; pend=$4; fwd=$5
    nm=ladder_call/${mode}_${cn}_${ck}_p${pend}_f${fwd}
    gen_call "$mode" "$cn" "$ck" "$pend" "$fwd" > "$T_DIR/lad/call.hooks"
    if [ "$mode" = pos ]; then want=$(( (ck % 200) + 1 + pend )); else want=$(awk -v n="$cn" -v p="$pend" 'BEGIN { s = p; for (i = 0; i < n; i++) s += ((i % 200) + 1) * (i + 1); print s }'); fi
    want=$((want % 256))
    rm -f "$T_DIR/lad/call.bin"
    "$DRIVER" "$T_DIR/lad/call.hooks" "$T_DIR/lad/call.bin" > /dev/null 2> "$T_DIR/lad/call.err" < /dev/null || { t_fail "$nm" "driver: $(head -c 200 "$T_DIR/lad/call.err")"; continue; }
    ( ulimit -v 1048576; cd "$T_DIR/lad" && env -i timeout 5 ./call.bin > /dev/null 2>&1 < /dev/null ); prc=$?
    if [ "$prc" = "$want" ]; then t_pass "$nm"; else t_fail "$nm" "exit $prc, want $want"; fi
    gc=$((gc + 1))
done

# ---- limits of the new constructs, generated: loops share the depth counter of $while, switches and stack-argument calls nest to 2048
#   gen_nest OPEN CLOSE DEPTH [PREFIX] -> hook script with DEPTH nested constructs; line 4 is where a failure is reported
gen_nest() {
    awk -v open="$1" -v close_="$2" -v d="$3" -v pre="$4" 'BEGIN {
        print "init"; print "lang 1"; print "fn_begin 1 1"; print "line 4"
        for (i = 0; i < d; i++) { if (pre != "") print pre; print open }
        for (i = 0; i < d; i++) print close_
        print "int 0"; print "ret 0"; print "fn_end 0"; print "finish" }'
}
nest_ok() { # name hooks
    if "$DRIVER" "$2" "$T_DIR/lad/n.bin" > /dev/null 2> "$T_DIR/lad/n.err" < /dev/null && [ -s "$T_DIR/lad/n.bin" ]; then t_pass "ladder_limit/$1"
    else t_fail "ladder_limit/$1" "$(head -c 200 "$T_DIR/lad/n.err")"; fi
}
nest_fail() { # name hooks wanted-line
    rm -f "$T_DIR/lad/n.bin"
    "$DRIVER" "$2" "$T_DIR/lad/n.bin" > /dev/null 2> "$T_DIR/lad/n.err" < /dev/null; rc=$?
    if [ "$rc" = 1 ] && [ "$(cat "$T_DIR/lad/n.err")" = "$3" ] && [ ! -e "$T_DIR/lad/n.bin" ]; then t_pass "ladder_limit/$1"
    else t_fail "ladder_limit/$1" "exit $rc: $(head -c 200 "$T_DIR/lad/n.err")"; fi
}
gen_nest loop_open loop_close 64 > "$T_DIR/lad/n.hooks"; nest_ok loop_depth_at_the_limit "$T_DIR/lad/n.hooks"
gen_nest loop_open loop_close 65 > "$T_DIR/lad/n.hooks"; nest_fail loop_depth_beyond_the_limit "$T_DIR/lad/n.hooks" '[ERR_BOOT_002] loops nested deeper than 64 levels (hooks:4)'
gen_nest for_open for_close 64 > "$T_DIR/lad/n.hooks"; nest_ok for_depth_at_the_limit "$T_DIR/lad/n.hooks"
gen_nest for_open for_close 65 > "$T_DIR/lad/n.hooks"; nest_fail for_depth_beyond_the_limit "$T_DIR/lad/n.hooks" '[ERR_BOOT_002] loops nested deeper than 64 levels (hooks:4)'
# loop kinds share one counter: 32 $while and 33 $loop
awk 'BEGIN { print "init"; print "lang 1"; print "fn_begin 1 1"; print "line 4"
    for (i = 0; i < 32; i++) { print "while_open"; print "int 1"; print "while_test" }
    for (i = 0; i < 33; i++) print "loop_open"
    for (i = 0; i < 33; i++) print "loop_close"
    for (i = 0; i < 32; i++) print "while_close"
    print "int 0"; print "ret 0"; print "fn_end 0"; print "finish" }' > "$T_DIR/lad/n.hooks"
nest_fail loop_kinds_share_one_counter "$T_DIR/lad/n.hooks" '[ERR_BOOT_002] loops nested deeper than 64 levels (hooks:4)'
awk -v d=2048 'BEGIN { print "init"; print "lang 1"; print "fn_begin 1 1"; print "line 4"
    for (i = 0; i < d; i++) { print "int 1"; print "switch_open 1 1"; print "switch_label 0 1 1"; print "switch_dispatch_end"; print "switch_arm 0" }
    for (i = 0; i < d; i++) { print "switch_arm_end"; print "switch_close" }
    print "int 0"; print "ret 0"; print "fn_end 0"; print "finish" }' > "$T_DIR/lad/n.hooks"
nest_ok switch_depth_at_the_limit "$T_DIR/lad/n.hooks"
awk -v d=2049 'BEGIN { print "init"; print "lang 1"; print "fn_begin 1 1"; print "line 4"
    for (i = 0; i < d; i++) { print "int 1"; print "switch_open 1 1"; print "switch_label 0 1 1"; print "switch_dispatch_end"; print "switch_arm 0" }
    print "int 0"; print "ret 0"; print "fn_end 0"; print "finish" }' > "$T_DIR/lad/n.hooks"
nest_fail switch_depth_beyond_the_limit "$T_DIR/lad/n.hooks" '[ERR_BOOT_002] nesting too deep (hooks:4)'
awk -v d=2048 'BEGIN { print "init"; print "lang 1"; print "fn_begin 1 1"; print "line 4"
    for (i = 0; i < d; i++) { print "call_open 7"; for (j = 0; j < 6; j++) { print "int 1"; print "call_arg" } }
    print "int 1"
    for (i = 0; i < d; i++) { print "call_stack_arg 7"; print "xcall 1 7" }
    print "ret 0"; print "fn_end 0"; print "finish" }' > "$T_DIR/lad/n.hooks"
nest_ok call_depth_at_the_limit "$T_DIR/lad/n.hooks"
awk -v d=2049 'BEGIN { print "init"; print "lang 1"; print "fn_begin 1 1"; print "line 4"
    for (i = 0; i < d; i++) print "call_open 7"
    print "int 0"; print "ret 0"; print "fn_end 0"; print "finish" }' > "$T_DIR/lad/n2.hooks"
nest_fail call_depth_beyond_the_limit "$T_DIR/lad/n2.hooks" '[ERR_BOOT_002] nesting too deep (hooks:4)'
# level 0 stays closed: the hooks of the new constructs emit nothing without the level
printf 'init\nfn_begin 1 1\nloop_open\nloop_close\nfor_open\nfor_test\nfor_next\nfor_last\nfor_close\npanic\nunreachable\nassert_open\nassert_close\ncall_open 8\ncall_stack_arg 8\nxcall 1 8\nswitch_open 0 1\nswitch_dispatch_end\nswitch_close\nint 0\nret 0\nfn_end 0\nfinish\n' > "$T_DIR/lad/off.hooks" 2> /dev/null
printf 'init\nfn_begin 1 1\nint 0\nret 0\nfn_end 0\nfinish\n' > "$T_DIR/lad/base.hooks"
"$DRIVER" "$T_DIR/lad/off.hooks" - --dump-code > "$T_DIR/lad/off.out" 2> "$T_DIR/lad/off.err" < /dev/null
"$DRIVER" "$T_DIR/lad/base.hooks" - --dump-code > "$T_DIR/lad/base.out" 2> /dev/null < /dev/null
if cmp -s "$T_DIR/lad/off.out" "$T_DIR/lad/base.out"; then t_pass ladder_limit/level_zero_emits_nothing; else t_fail ladder_limit/level_zero_emits_nothing "a hook of language level 1a emitted code at level 0: $(head -c 200 "$T_DIR/lad/off.err")"; fi
