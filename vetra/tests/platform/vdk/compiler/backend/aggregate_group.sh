# aggregate_group.sh : the aggregate groups of the backend layer (sourced by run.sh after memory_group.sh; uses T_DIR, PLEN, HERE, TOOLS, PARTS,
# PRIMITIVE, t_pass, t_fail). Every expectation comes from GNU as (asm_oracle.sh), never from the compiler parts.
#   aggregate_build       the driver is built from every compiler part except the driver, plus driver.vtra, driver_aggregate.vtra and driver_sum.vtra
#   generator_aggregate_* the generator accepts the aggregate table and rejects tampered copies
#   aggregate_row/<id>    the row of ladder_templates_c.table == its text assembled by as == the template function xa_<id>
#   aggregate/<name>      a hook script of aggregate/cases.txt through the driver == its assembly listing assembled by as, prelude included
#   aggregate_off/<name>  without the feature bits or at level 0 every aggregate hook emits nothing
# aggregate/cases.txt blocks follow memory/cases.txt; the macro @head is init, lang 1, feat 1ffe000 (bits 13 to 24), fn_begin 1 1.
AGGD=$T_DIR/agg
AGG_TABLE=${BACKEND_AGGREGATE_TABLE:-$ROOT/platform/vdk/compiler/spec/ladder_templates_c.table}
mkdir -p "$AGGD"
AGG_OK=1
build_aggregate_driver() {
    U=$AGGD/unit; mkdir -p "$U"; : > "$U/order.txt"
    while read -r p; do
        case $p in ''|'#'*|*driver) continue ;; esac
        pp=$PARTS/$p.vtra; p=${p##*/}
        [ -f "$pp" ] || { t_fail aggregate_build "missing part $p.vtra"; return 1; }
        cp "$pp" "$U/$p.vtra"; echo "$p" >> "$U/order.txt"
    done < "$PARTS/order.txt"
    cp "$PARTS/constants.tbl" "$U/constants.tbl"
    sh "$TOOLS/amalgam.sh" --dir "$U" --out "$U/unit.vtra" --arena-mb 48 > "$U/amalgam.log" 2>&1 \
        || { t_fail aggregate_build "amalgam: $(tail -n 3 "$U/amalgam.log" | tr '\n' '|')"; return 1; }
    sed 's/t_exec_f(n) == 0) {/t_exec_f(n) == 0 \&\& t_exec_g(n) == 0) {/' "$HERE/driver.vtra" > "$U/driver.sed"
    grep -q 't_exec_g' "$U/driver.sed" || { t_fail aggregate_build "dispatch line of driver.vtra not found"; return 1; }
    cat "$U/driver.sed" "$HERE/driver_aggregate.vtra" "$HERE/driver_sum.vtra" | awk -f "$TOOLS/subst_consts.awk" -v table="$U/constants.tbl" > "$U/main.vtra" 2> "$U/subst.err" \
        || { t_fail aggregate_build "constants: $(head -c 200 "$U/subst.err")"; return 1; }
    for spec in "t_xt:xt_:$LADDER_TABLE" "t_xv:xv_:$MEMORY_TABLE" "t_xa:xa_:$AGG_TABLE"; do
        fn=${spec%%:*}; rest=${spec#*:}; pre=${rest%%:*}; tab=${rest#*:}
        awk -F'\t' -v fn="$fn" -v pre="$pre" 'BEGIN {
            printf "$fn:\"%s\"(int64 n) -> int64 {\n    $var: int64 at <- 0;\n    $var: int64 size <- 0;\n    $var: int64 found <- 0;\n", fn }
            /^#/ || NF < 4 { next }
            { sz = ($2 == "I32" || $2 == "R32" || $2 == "D32") ? 4 : ($2 == "I64" ? 8 : ($2 == "D8" ? 1 : 0))
              printf "    $if (t_op(1, \"%s\")) { at <- %s%s(); size <- %d; found <- 1; }\n", $1, pre, $1, sz }
            END { print "    $if (found == 0) { t_fail(\"unknown template name\"); }"
                  print "    $if (n > 2 && size > 0) { em_put(at, t_hex(2), size); }"; print "    $ret 0;"; print "}" }' "$tab" >> "$U/dispatch.vtra"
    done
    cat "$U/unit.vtra" "$U/main.vtra" "$U/dispatch.vtra" > "$U/full.vtra"
    [ -z "${KEEP_AGG:-}" ] || cp "$U/full.vtra" "$KEEP_AGG"
    "$PRIMITIVE" "$U/full.vtra" -o "$AGGD/driver" --arena-mb 48 > "$AGGD/pc.out" 2> "$AGGD/pc.err" \
        || { t_fail aggregate_build "the primitive compiler rejects the unit: $(head -c 300 "$AGGD/pc.err")"; return 1; }
    AGGDRIVER=$AGGD/driver
}
if build_aggregate_driver; then t_pass aggregate_build; AGG_OK=1; else AGG_OK=0; fi
if [ "$AGG_OK" = 1 ]; then
AO=$HERE/asm_oracle.sh
if [ -z "${SUM_ONLY:-}" ]; then
# ---- generator
for tamper in odd_hex unknown_hole duplicate empty_text; do
    case $tamper in
        odd_hex) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "mov_rsi_rax" { $3 = $3 "0" } { print }' "$AGG_TABLE" ;;
        unknown_hole) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "call_r11" { $2 = "R16" } { print }' "$AGG_TABLE" ;;
        duplicate) awk -F'\t' '{ print } $1 == "mov_rsi_rax" { print }' "$AGG_TABLE" ;;
        empty_text) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "call_r11" { $4 = "" } { print }' "$AGG_TABLE" ;;
    esac > "$AGGD/table.bad"
    if cmp -s "$AGG_TABLE" "$AGGD/table.bad"; then t_fail "generator_aggregate_tamper/$tamper" "tamper step changed nothing"
    elif sh "$TOOLS/generate_templates.sh" --aggregate-table "$AGGD/table.bad" --aggregate-stdout > /dev/null 2> "$AGGD/g.err"; then
        t_fail "generator_aggregate_tamper/$tamper" "generator accepted a tampered aggregate table"
    else t_pass "generator_aggregate_tamper/$tamper"; fi
done
{ cat "$AGG_TABLE"; printf 'extra_row\t-\t90\tnop\n'; } > "$AGGD/table.more"
if sh "$TOOLS/generate_templates.sh" --check --aggregate-table "$AGGD/table.more" > /dev/null 2>&1; then t_fail generator_aggregate_stale "--check accepted a part that lacks a row"; else t_pass generator_aggregate_stale; fi
# ---- rows
grep -v '^#' "$AGG_TABLE" | while IFS='	' read -r id holes hex text; do
    [ -n "$id" ] && printf '%s\t%s\t%s\n' "$id" "$holes" "$hex"
done > "$AGGD/rows.txt"
while IFS='	' read -r id holes hex; do
    n=aggregate_row/$id
    set -- $(holefill "$holes"); fillv=$1; fillb=$2
    want=$hex; [ "$fillb" != "-" ] && want=$hex$fillb
    text=$(grep -v '^#' "$AGG_TABLE" | awk -F'\t' -v id="$id" '$1 == id { print $4 }')
    printf '%s\n' "$text" | awk -v holes="$holes" '{
        t = $0; sub(/ \(.*$/, "", t)
        gsub(/imm32/, (holes == "D32" ? "0x1000" : "0x12345678"), t); gsub(/imm64/, "0x1122334455667788", t); gsub(/imm8/, "0x10", t)
        gsub(/disp8/, "0x10", t); gsub(/disp32/, "0x1000", t); gsub(/rel32/, "done", t)
        m = split(t, parts, " ; "); for (i = 1; i <= m; i++) print parts[i]
        print "done:" }' > "$AGGD/row.lst"
    got=$(sh "$AO" "$AGGD/row.lst") || { t_fail "$n" "as failed on the text of the row"; continue; }
    if [ "$got" != "$want" ]; then t_fail "$n" "row bytes differ from GNU as: row $want as $got"; continue; fi
    { echo init; if [ "$fillv" = "-" ]; then echo "xa $id"; else echo "xa $id $fillv"; fi; } > "$AGGD/row.hooks"
    "$AGGDRIVER" "$AGGD/row.hooks" - --dump-code > "$AGGD/row.out" 2> "$AGGD/row.err" < /dev/null \
        || { t_fail "$n" "driver: $(head -c 200 "$AGGD/row.err")"; continue; }
    emitted=$(tr -d '\n ' < "$AGGD/row.out" | cut -c$((PLEN + 1))-)
    if [ "$emitted" = "$want" ]; then t_pass "$n"; else t_fail "$n" "template function bytes differ: want $want got $emitted"; fi
done < "$AGGD/rows.txt"
fi
# ---- hook scripts against listings
agg_split() { # cases-file out-dir
    mkdir -p "$2"
    awk -v dir="$2" -v lang="${AGG_LANG:-1}" -v feat="${AGG_FEAT:-1ffe000}" '
    /^@case / { name = $2; hf = dir "/" name ".hooks"; af = dir "/" name ".asm"; mode = "h"; printf "" > hf; printf "" > af; next }
    /^@asm$/ { mode = "a"; next }
    /^@databytes / { printf "%s\n", $2 > (dir "/" name ".databytes"); next }
    /^@fail / { t = $0; sub(/^@fail /, "", t); printf "%s\n", t > (dir "/" name ".fail"); next }
    /^@run / { printf "%s\n", $2 > (dir "/" name ".run"); next }
    /^@stderr / { t = $0; sub(/^@stderr /, "", t); printf "%s\n", t > (dir "/" name ".err"); next }
    /^@end$/ { close(hf); close(af); next }
    /^#/ || /^$/ { next }
    mode == "h" {
        if ($0 == "@head") { print "init" > hf; print "lang " lang > hf; print "feat " feat > hf; print "fn_begin 1 1" > hf; next }
        if ($0 == "@tail") { print "fn_end 0" > hf; print "finish" > hf; next }
        print > hf; next }
    mode == "a" {
        if ($1 == "@pro") { print "main:" > af; printf ".bytes 55 48 89 e5 48 81 ec %02x %02x %02x %02x\n", $2 % 256, int($2 / 256) % 256, int($2 / 65536) % 256, int($2 / 16777216) % 256 > af; next }
        if ($0 == "@epi") { print "leave" > af; print "ret" > af; next }
        if ($0 == "@bounds") { print "bounds_stub:" > af; print ".stub rt_trap_bounds" > af; next }
        print > af; next }
    ' "$1"
}
agg_run() { # dir prefix
    for h in "$1"/*.hooks; do
        [ -f "$h" ] || continue
        b=${h%.hooks}; n=$2/$(basename "$b")
        rm -f "$AGGD/case.bin"
        ( cd "$T_DIR" && "$AGGDRIVER" "$h" "$AGGD/case.bin" --dump-code > "$AGGD/c.out" 2> "$AGGD/c.err" < /dev/null ); rc=$?
        if [ -f "$b.err.driver" ]; then :; fi
        if [ -f "$b.fail" ]; then
            [ "$rc" = 1 ] || { t_fail "$n" "driver exit $rc, want 1"; continue; }
            [ "$(cat "$AGGD/c.err")" = "$(cat "$b.fail")" ] || { t_fail "$n" "diagnostic '$(head -c 200 "$AGGD/c.err")', want '$(cat "$b.fail")'"; continue; }
            [ -e "$AGGD/case.bin" ] && { t_fail "$n" "output file created for a failed compilation"; continue; }
            t_pass "$n"; continue
        fi
        [ "$rc" = 0 ] || { t_fail "$n" "driver exit $rc ($(head -c 200 "$AGGD/c.err" | tr '\n' '|'))"; continue; }
        [ -s "$AGGD/c.err" ] && { t_fail "$n" "unexpected stderr: $(head -c 200 "$AGGD/c.err" | tr '\n' '|')"; continue; }
        want=; [ -s "$b.asm" ] && { db=0; [ -f "$b.databytes" ] && db=$(cat "$b.databytes"); want=$(DATA_BYTES=$db sh "$AO" --prelude "$b.asm") || { t_fail "$n" "as failed on the listing"; continue; }; }
        got=$(tr -d '\n ' < "$AGGD/c.out")
        if [ -s "$b.asm" ] && [ "$got" != "$want" ]; then t_fail "$n" "code differs from the assembled listing: want $(printf '%s' "$want" | cut -c$((PLEN + 1))- | head -c 240) got $(printf '%s' "$got" | cut -c$((PLEN + 1))- | head -c 240)"; continue; fi
        if [ -f "$b.run" ]; then
            ( ulimit -v 1048576; cd "$AGGD" && env -i timeout 5 ./case.bin > run.out 2> run.err < /dev/null ); prc=$?
            [ "$prc" = "$(cat "$b.run")" ] || { t_fail "$n" "program exit $prc, want $(cat "$b.run")"; continue; }
        fi
        t_pass "$n"
    done
}
if [ -z "${SUM_ONLY:-}" ]; then
rm -rf "$AGGD/c"; agg_split "$HERE/aggregate/cases.txt" "$AGGD/c"
agg_run "$AGGD/c" aggregate
# ---- off: no hook emits at level 0 or without an aggregate feature bit
printf 'init\nfn_begin 1 1\na_code_address 1\na_call_open 7\na_call_pointer 3\na_return_copy 0 16\na_repeat 1 2 3 4\na_field_address 8\nint 0\nret 0\nfn_end 0\nfinish\n' > "$AGGD/off.hooks"
printf 'init\nfn_begin 1 1\nint 0\nret 0\nfn_end 0\nfinish\n' > "$AGGD/base.hooks"
"$AGGDRIVER" "$AGGD/base.hooks" - --dump-code > "$AGGD/base.out" 2> /dev/null < /dev/null
"$AGGDRIVER" "$AGGD/off.hooks" - --dump-code > "$AGGD/off.out" 2> "$AGGD/off.err" < /dev/null
if cmp -s "$AGGD/off.out" "$AGGD/base.out"; then t_pass aggregate_off/level_zero_emits_nothing; else t_fail aggregate_off/level_zero_emits_nothing "$(head -c 200 "$AGGD/off.err")"; fi
sed 's/^fn_begin 1 1$/lang 1\nfeat 1fff\nfn_begin 1 1/' "$AGGD/off.hooks" > "$AGGD/off1.hooks"
sed 's/^fn_begin 1 1$/lang 1\nfeat 1fff\nfn_begin 1 1/' "$AGGD/base.hooks" > "$AGGD/base1.hooks"
"$AGGDRIVER" "$AGGD/base1.hooks" - --dump-code > "$AGGD/base1.out" 2> /dev/null < /dev/null
"$AGGDRIVER" "$AGGD/off1.hooks" - --dump-code > "$AGGD/off1.out" 2> "$AGGD/off1.err" < /dev/null
if cmp -s "$AGGD/off1.out" "$AGGD/base1.out"; then t_pass aggregate_off/no_feature_bits_emits_nothing; else t_fail aggregate_off/no_feature_bits_emits_nothing "$(head -c 200 "$AGGD/off1.err")"; fi
for bit in 20 21 22 23 24; do
    mask=$(awk -v b=$bit 'BEGIN { printf "%x", 2 ^ b + 2 ^ 13 }')
    printf 'init\nlang 1\nfeat %s\nfn_begin 1 1\na_field_address 8\nfn_end 0\nfinish\n' "$mask" > "$AGGD/bit.hooks"
    "$AGGDRIVER" "$AGGD/bit.hooks" - --dump-code > "$AGGD/bit.out" 2> /dev/null < /dev/null
    if tr -d '\n ' < "$AGGD/bit.out" | grep -q 488d4008; then t_pass aggregate_off/feature_bit_$bit; else t_fail aggregate_off/feature_bit_$bit "lea rax,[rax+8] missing with bit $bit"; fi
done
fi
. "$HERE/sum_group.sh"
fi
