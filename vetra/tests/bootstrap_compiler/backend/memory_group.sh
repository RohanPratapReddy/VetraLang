# memory_group.sh : the typed memory groups of the backend layer (sourced by run.sh after ladder_group.sh; uses DRIVER, T_DIR, PLEN, HERE,
# TOOLS, MEMORY_TABLE, t_pass, t_fail). Every expectation comes from GNU as (asm_oracle.sh), never from the compiler parts.
#   generator_memory_*  the generator accepts the memory table and rejects tampered copies
#   memory_row/<id>     the row of ladder_templates_b.table == its text assembled by as (the two stubs: stubs/*.s) == the template function xv_<id>
#   memory/<name>       a hook script of memory/cases.txt (see below) through the driver == its assembly listing assembled by as, prelude included
#   memory_gen/<name>   generated hook scripts and listings (gen_memory.awk): every access kind, index form, size and displacement width
#   memory_run/<name>   the cases that carry a program (the image is executed): stdout, stderr and the exit status
#   memory_off/<name>   without the feature bits or at level 0 every hook of the typed memory features emits nothing
# memory/cases.txt blocks:  @case NAME  hook lines  @asm  listing lines  [@run STATUS  [@stderr TEXT]]  @end.  Macros: in the hooks `@head` is
# init, lang 1, feat of the memory features, fn_begin 1 1 and `@tail` is fn_end 0, finish; in the listing `@pro N` is the main label and the
# prologue with the frame size N and `@epi` the epilogue (leave, ret); `@stubs` places the two stubs in the order of the compiler.
AO=$HERE/asm_oracle.sh
MEMD=$T_DIR/mem
[ -n "${KEEP_DRIVER:-}" ] && cp "$DRIVER" "$KEEP_DRIVER"
mkdir -p "$MEMD"

# ---- generator: tampered memory tables are rejected
for tamper in odd_hex unknown_hole duplicate empty_text short_trap_bounds long_trap_bounds short_string_compare; do
    case $tamper in
        odd_hex) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "load_uint8" { $3 = $3 "0" } { print }' "$MEMORY_TABLE" ;;
        short_trap_bounds) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "rt_trap_bounds" { $3 = substr($3, 1, length($3) - 2) } { print }' "$MEMORY_TABLE" ;;
        long_trap_bounds) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "rt_trap_bounds" { $3 = $3 "00" } { print }' "$MEMORY_TABLE" ;;
        short_string_compare) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "rt_str_eq" { $3 = substr($3, 1, length($3) - 2) } { print }' "$MEMORY_TABLE" ;;
        unknown_hole) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "jae_rel32" { $2 = "R16" } { print }' "$MEMORY_TABLE" ;;
        duplicate) awk -F'\t' '{ print } $1 == "load_uint8" { print }' "$MEMORY_TABLE" ;;
        empty_text) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "push_rax" { $4 = "" } { print }' "$MEMORY_TABLE" ;;
    esac > "$MEMD/table.bad"
    if cmp -s "$MEMORY_TABLE" "$MEMD/table.bad"; then t_fail "generator_memory_tamper/$tamper" "tamper step changed nothing"
    elif sh "$TOOLS/generate_templates.sh" --memory-table "$MEMD/table.bad" --memory-stdout > /dev/null 2> "$MEMD/g.err"; then
        t_fail "generator_memory_tamper/$tamper" "generator accepted a tampered memory table"
    else t_pass "generator_memory_tamper/$tamper"; fi
done
{ cat "$MEMORY_TABLE"; printf 'extra_row\t-\t90\tnop\n'; } > "$MEMD/table.more"
if sh "$TOOLS/generate_templates.sh" --check --memory-table "$MEMD/table.more" > /dev/null 2>&1; then t_fail generator_memory_stale "--check accepted a part that lacks a row"; else t_pass generator_memory_stale; fi

# ---- rows
grep -v '^#' "$MEMORY_TABLE" | while IFS='	' read -r id holes hex text; do
    [ -n "$id" ] || continue
    printf '%s\t%s\t%s\n' "$id" "$holes" "$hex"
done > "$MEMD/rows.txt"
while IFS='	' read -r id holes hex; do
    n=memory_row/$id
    set -- $(holefill "$holes"); fillv=$1; fillb=$2
    want=$hex; [ "$fillb" != "-" ] && want=$hex$fillb
    case $id in
        rt_trap_bounds|rt_str_eq) got=$(sh "$AO" --whole "$HERE/stubs/$id.s") || { t_fail "$n" "as failed"; continue; } ;;
        *)
            text=$(grep -v '^#' "$MEMORY_TABLE" | awk -F'\t' -v id="$id" '$1 == id { print $4 }')
            printf '%s\n' "$text" | awk -v holes="$holes" '{
                t = $0; sub(/ \(.*$/, "", t)
                gsub(/imm32/, (holes == "D32" ? "0x1000" : "0x12345678"), t); gsub(/imm64/, "0x1122334455667788", t); gsub(/imm8/, "0x10", t)
                gsub(/disp8/, "0x10", t); gsub(/disp32/, "0x1000", t); gsub(/rel32/, "done", t)
                m = split(t, parts, " ; "); for (i = 1; i <= m; i++) print parts[i]
                print "done:" }' > "$MEMD/row.lst"
            got=$(sh "$AO" "$MEMD/row.lst") || { t_fail "$n" "as failed on the text of the row"; continue; } ;;
    esac
    if [ "$got" != "$want" ]; then t_fail "$n" "row bytes differ from GNU as: row $want as $got"; continue; fi
    { echo init; if [ "$fillv" = "-" ]; then echo "xv $id"; else echo "xv $id $fillv"; fi; } > "$MEMD/row.hooks"
    "$DRIVER" "$MEMD/row.hooks" - --dump-code > "$MEMD/row.out" 2> "$MEMD/row.err" < /dev/null \
        || { t_fail "$n" "driver: $(head -c 200 "$MEMD/row.err")"; continue; }
    emitted=$(tr -d '\n ' < "$MEMD/row.out" | cut -c$((PLEN + 1))-)
    if [ "$emitted" = "$want" ]; then t_pass "$n"; else t_fail "$n" "template function bytes differ: want $want got $emitted"; fi
done < "$MEMD/rows.txt"
nmem=$(wc -l < "$MEMD/rows.txt" | tr -d ' ')
if [ "$nmem" -ge 55 ]; then t_pass memory_rows_present; else t_fail memory_rows_present "only $nmem rows (want at least 55)"; fi

# ---- hook scripts against listings: split a cases file into NAME.hooks, NAME.asm, NAME.run, NAME.err in a directory
split_cases() { # cases-file out-dir
    mkdir -p "$2"
    awk -v dir="$2" '
    function flush() { close(hf); close(af) }
    /^@case / { name = $2; hf = dir "/" name ".hooks"; af = dir "/" name ".asm"; mode = "h"; printf "" > hf; printf "" > af; next }
    /^@asm$/ { mode = "a"; next }
    /^@run / { printf "%s\n", $2 > (dir "/" name ".run"); next }
    /^@stderr / { t = $0; sub(/^@stderr /, "", t); printf "%s\n", t > (dir "/" name ".err"); next }
    /^@end$/ { flush(); next }
    /^#/ || /^$/ { next }
    mode == "h" {
        if ($0 == "@head") { print "init" > hf; print "lang 1" > hf; print "feat fe000" > hf; print "fn_begin 1 1" > hf; next }
        if ($0 == "@tail") { print "fn_end 0" > hf; print "finish" > hf; next }
        print > hf; next }
    mode == "a" {
        if ($1 == "@pro" || $1 == "@pro_raw") { print "main:" > af; printf ".bytes 55 48 89 e5 48 81 ec %02x %02x %02x %02x\n", $2 % 256, int($2 / 256) % 256, int($2 / 65536) % 256, int($2 / 16777216) % 256 > af; next }
        if ($0 == "@epi") { print "leave" > af; print "ret" > af; next }
        if ($0 == "@stubs") { print "bounds_stub:" > af; print ".stub rt_trap_bounds" > af; print "string_stub:" > af; print ".stub rt_str_eq" > af; next }
        if ($0 == "@bounds") { print "bounds_stub:" > af; print ".stub rt_trap_bounds" > af; next }
        if ($0 == "@string") { print "string_stub:" > af; print ".stub rt_str_eq" > af; next }
        print > af; next }
    ' "$1"
}
run_hook_dir() { # dir prefix
    for h in "$1"/*.hooks; do
        [ -f "$h" ] || continue
        b=${h%.hooks}; n=$2/$(basename "$b")
        if [ "$2" = memory_gen ] && [ "$QUICK" = 1 ]; then MG_N=$((${MG_N:-0} + 1)); [ $((MG_N % 8)) -ne 0 ] && continue; fi
        rm -f "$MEMD/case.bin"
        ( cd "$T_DIR" && "$DRIVER" "$h" "$MEMD/case.bin" --dump-code > "$MEMD/c.out" 2> "$MEMD/c.err" < /dev/null ); rc=$?
        [ "$rc" = 0 ] || { t_fail "$n" "driver exit $rc ($(head -c 200 "$MEMD/c.err" | tr '\n' '|'))"; continue; }
        [ -s "$MEMD/c.err" ] && { t_fail "$n" "unexpected stderr: $(head -c 200 "$MEMD/c.err" | tr '\n' '|')"; continue; }
        want=; [ -s "$b.asm" ] && { want=$(sh "$AO" --prelude "$b.asm") || { t_fail "$n" "as failed on the listing"; continue; }; }
        got=$(tr -d '\n ' < "$MEMD/c.out")
        if [ -s "$b.asm" ] && [ "$got" != "$want" ]; then t_fail "$n" "code differs from the assembled listing: want $(printf '%s' "$want" | cut -c$((PLEN + 1))- | head -c 240) got $(printf '%s' "$got" | cut -c$((PLEN + 1))- | head -c 240)"; continue; fi
        if [ -f "$b.run" ]; then
            ( ulimit -v 1048576; cd "$MEMD" && env -i timeout 5 ./case.bin > run.out 2> run.err < /dev/null ); prc=$?
            [ "$prc" = "$(cat "$b.run")" ] || { t_fail "$n" "program exit $prc, want $(cat "$b.run")"; continue; }
            if [ -f "$b.err" ]; then cmp -s "$MEMD/run.err" "$b.err" || { t_fail "$n" "program stderr differs: $(head -c 120 "$MEMD/run.err")"; continue; }; fi
        fi
        t_pass "$n"
    done
}
rm -rf "$MEMD/c"; split_cases "$HERE/memory/cases.txt" "$MEMD/c"
run_hook_dir "$MEMD/c" memory
rm -rf "$MEMD/g"; mkdir -p "$MEMD/g"
awk -f "$HERE/gen_memory.awk" -v dir="$MEMD/g" > /dev/null
for f in "$MEMD"/g/*.cases; do [ -f "$f" ] && split_cases "$f" "$MEMD/g"; done
run_hook_dir "$MEMD/g" memory_gen

# ---- the hooks emit nothing at level 0 and without the feature bits
printf 'init\nfn_begin 1 1\nm_load 1\nm_store_open 1\nm_index_open 1\nm_slice_open\nm_make_open\nm_copy_open\nm_compare_open\nm_member_length\nm_array_length 5\nm_scale 8\nm_field_address 8\nm_fat_load 0\nm_zero_fill 0 4\nm_param_fat 0\nm_call_arg_fat 1\nint 0\nret 0\nfn_end 0\nfinish\n' > "$MEMD/off.hooks"
printf 'init\nfn_begin 1 1\nint 0\nret 0\nfn_end 0\nfinish\n' > "$MEMD/base.hooks"
"$DRIVER" "$MEMD/base.hooks" - --dump-code > "$MEMD/base.out" 2> /dev/null < /dev/null
"$DRIVER" "$MEMD/off.hooks" - --dump-code > "$MEMD/off.out" 2> "$MEMD/off.err" < /dev/null
if cmp -s "$MEMD/off.out" "$MEMD/base.out"; then t_pass memory_off/level_zero_emits_nothing; else t_fail memory_off/level_zero_emits_nothing "a memory hook emitted code at level 0: $(head -c 200 "$MEMD/off.err")"; fi
sed 's/^fn_begin 1 1$/lang 1\nfn_begin 1 1/' "$MEMD/off.hooks" > "$MEMD/off1.hooks"
sed 's/^fn_begin 1 1$/lang 1\nfn_begin 1 1/' "$MEMD/base.hooks" > "$MEMD/base1.hooks"
"$DRIVER" "$MEMD/base1.hooks" - --dump-code > "$MEMD/base1.out" 2> /dev/null < /dev/null
"$DRIVER" "$MEMD/off1.hooks" - --dump-code > "$MEMD/off1.out" 2> "$MEMD/off1.err" < /dev/null
if cmp -s "$MEMD/off1.out" "$MEMD/base1.out"; then t_pass memory_off/no_feature_bits_emits_nothing; else t_fail memory_off/no_feature_bits_emits_nothing "a memory hook emitted code with no feature on: $(head -c 200 "$MEMD/off1.err")"; fi
# a single feature bit is enough to switch the hooks on (each of the seven bits)
for bit in 13 14 15 16 17 18 19; do
    mask=$(awk -v b=$bit 'BEGIN { printf "%x", 2 ^ b }')
    printf 'init\nlang 1\nfeat %s\nfn_begin 1 1\nm_member_length\nfn_end 0\nfinish\n' "$mask" > "$MEMD/bit.hooks"
    "$DRIVER" "$MEMD/bit.hooks" - --dump-code > "$MEMD/bit.out" 2> /dev/null < /dev/null
    if tr -d '\n ' < "$MEMD/bit.out" | grep -q 4889d0; then t_pass memory_off/feature_bit_$bit; else t_fail memory_off/feature_bit_$bit "mov rax, rdx missing with bit $bit"; fi
done
# a bit below the memory features does not
printf 'init\nlang 1\nfeat 1ffe\nfn_begin 1 1\nm_member_length\nfn_end 0\nfinish\n' > "$MEMD/bit.hooks"
"$DRIVER" "$MEMD/bit.hooks" - --dump-code > "$MEMD/bit.out" 2> /dev/null < /dev/null
if tr -d '\n ' < "$MEMD/bit.out" | grep -q 4889d0; then t_fail memory_off/level_one_a_bits "a level-1a feature bit switched a memory hook on"; else t_pass memory_off/level_one_a_bits; fi

# ---- the foreach hook: the first slot the loop took must be the slot the front end recorded for the loop variable
for pair in "5 5" "0 0" "7 6" "3 4"; do
    set -- $pair
    printf 'init\nlang 1\nfeat fe000\nfn_begin 1 1\nm_foreach_check %s %s\nfn_end 0\nfinish\n' "$1" "$2" > "$MEMD/fe.hooks"
    "$DRIVER" "$MEMD/fe.hooks" - --dump-code > "$MEMD/fe.out" 2> "$MEMD/fe.err" < /dev/null; rc=$?
    n=memory_foreach_slot/slot_${1}_declared_$2
    if [ "$1" = "$2" ]; then
        if [ "$rc" = 0 ] && [ ! -s "$MEMD/fe.err" ]; then t_pass "$n"; else t_fail "$n" "equal slots were refused: $(head -c 160 "$MEMD/fe.err")"; fi
    else
        if [ "$rc" = 1 ] && grep -q '^\[ERR_BOOT_001\] internal error: loop slot differs from the front end' "$MEMD/fe.err"; then t_pass "$n"
        else t_fail "$n" "different slots were accepted or the message differs (exit $rc): $(head -c 160 "$MEMD/fe.err")"; fi
    fi
done
# without the memory features the check is silent
printf 'init\nlang 1\nfeat 1ffe\nfn_begin 1 1\nm_foreach_check 1 2\nfn_end 0\nfinish\n' > "$MEMD/fe.hooks"
if "$DRIVER" "$MEMD/fe.hooks" - --dump-code > /dev/null 2>&1 < /dev/null; then t_pass memory_foreach_slot/silent_without_the_features; else t_fail memory_foreach_slot/silent_without_the_features "the check fired with the features off"; fi
