#!/bin/sh
# tests/platform/vvm/interpreter/bytecode_compiler/run.sh : layer "bytecode_compiler" = the Vetra-0 to bytecode compiler on its own (see docs/.vetra/tests/platform/vvm/interpreter/bytecode_compiler/FORMAT.md).
#  1. constructs/NAME.vtra: the listing printed by `vmtool dis` equals NAME.dis (reviewed by hand against the register layout), the container verifies,
#     compiling twice in different directories, umasks and environments gives identical bytes, `compile` + `run` equals `exec`.
#  2. probes.tbl: one program per row, run with `vmtool exec`; expectations come from the language document's probe table.
#  3. hashes.txt: sha256 of three compiled containers (checked with sha256sum): the bytes are stable.
#  4. behaviours: arguments and exit status, standard input, the trap detail line with the source line, --no-debug, counters and safepoint polls,
#     the diagnostics for expressions too deep for the register file, and the rejection of a missing source file.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init bytecode_compiler
D=$T_DIR
mkdir -p "$D/a" "$D/b"

for src in "$HERE"/constructs/*.vtra; do
    n=$(basename "$src" .vtra)
    ( cd "$D/a" && umask 022 && "$VMTOOL" compile "$src" -o "$D/a/$n.vmar" ) 2>"$D/err"
    if [ -s "$D/err" ]; then t_fail "$n.compile" "$(head -c 150 "$D/err")"; continue; fi
    t_assert_eq "$n.verify" "$("$VMTOOL" verify "$D/a/$n.vmar" 2>&1)" ok
    "$VMTOOL" dis "$D/a/$n.vmar" > "$D/$n.dis" 2>&1
    t_assert_cmp "$n.listing" "$D/$n.dis" "$HERE/constructs/$n.dis"
    ( cd "$D/b" && umask 077 && env -i PATH="$PATH" setarch -R "$VMTOOL" compile "$src" -o "$D/b/$n.vmar" ) 2>/dev/null
    t_assert_cmp "$n.deterministic" "$D/a/$n.vmar" "$D/b/$n.vmar"
done
# compile + run equals exec for a few programs
for n in recursion six_arguments while_loop string_literal; do
    src=$HERE/constructs/$n.vtra
    "$VMTOOL" exec "$src" > "$D/o1" 2>&1; r1=$?
    "$VMTOOL" run "$D/a/$n.vmar" > "$D/o2" 2>&1; r2=$?
    t_assert_eq "$n.exec_equals_run" "$r1:$(cat "$D/o1")" "$r2:$(cat "$D/o2")"
done
# the container hashes (sha256sum is the oracle for the digest, the stored value for the stability)
while read -r want name; do
    [ -n "$want" ] || continue
    case $want in '#'*) continue ;; esac
    t_assert_eq "hash.$name" "$(sha256sum < "$D/a/$name.vmar" | cut -c1-64)" "$want"
done < "$HERE/hashes.txt"

# probes
while IFS= read -r line; do
    case $line in ''|'#'*) continue ;; esac
    id=$(printf '%s' "$line" | awk -F' @@@ ' '{ split($1, a, " "); print a[1] }')
    prog=$(printf '%s' "$line" | awk -F' @@@ ' '{ print $2 }')
    want=$(printf '%s' "$line" | awk -F' @@@ ' '{ print $3 }')
    printf '%s\n' "$prog" > "$D/p.vtra"
    "$VMTOOL" exec "$D/p.vtra" > "$D/po" 2> "$D/pe" < /dev/null; rc=$?
    case $want in
        trap) if [ "$rc" = 1 ] && [ "$(cat "$D/pe")" = "vetra: runtime trap (arithmetic)" ]; then t_pass "probe.$id"; else t_fail "probe.$id" "status $rc stderr '$(head -c 80 "$D/pe")', want an arithmetic trap"; fi ;;
        rc=*) t_assert_eq "probe.$id" "$rc" "${want#rc=}" ;;
    esac
done < "$HERE/probes.tbl"

# behaviours
printf '%s\n' '$fn:"main"(int64 argc, ptr argv) -> int64 { $ret argc; }' > "$D/argc.vtra"
"$VMTOOL" exec "$D/argc.vtra" a bb ccc > /dev/null 2>&1; t_assert_eq args.count "$?" 4
"$VMTOOL" exec "$D/argc.vtra" > /dev/null 2>&1; t_assert_eq args.none "$?" 1
printf '%s\n' '$fn:"main"(int64 argc, ptr argv) -> int64 { $var: ptr a <- load_i64(argv + 16); $ret load_u8(a + 1); }' > "$D/argv.vtra"
"$VMTOOL" exec "$D/argv.vtra" xy zQ > /dev/null 2>&1; t_assert_eq args.second_string_byte "$?" 81
printf '%s\n' '$buf[uint8:8] b;' '$fn:"main"() -> int64 { $var: int64 n <- $sys_read(0, b, 8); $sys_write(1, b, n); $ret n; }' > "$D/stdin.vtra"
printf 'abcde' | "$VMTOOL" exec "$D/stdin.vtra" > "$D/so" 2>/dev/null; t_assert_eq stdin.status "$?" 5; t_assert_eq stdin.echo "$(cat "$D/so")" abcde
# trap detail line: the division is on source line 5 of div_trap.vtra, the fourth instruction executed (step 4), pc 3 of main
"$VMTOOL" exec --diag "$HERE/../debugger/programs/div_trap.vtra" > /dev/null 2> "$D/dg"; t_assert_eq trap.status "$?" 1
t_assert_eq trap.detail "$(tail -1 "$D/dg")" "  trap=div0 fn=main pc=3 op=FLOORDIV_I64 step=4 line=5"
"$VMTOOL" exec --diag --no-debug "$HERE/../debugger/programs/div_trap.vtra" > /dev/null 2> "$D/dg"
t_assert_eq trap.no_debug_no_line "$(tail -1 "$D/dg")" "  trap=div0 fn=main pc=3 op=FLOORDIV_I64 step=4"
# counters and polls: ten calls of add and ten iterations: 10 calls + 1 entry + 10 loop heads = 21 polls, ten taken back edges
printf '%s\n' '$fn:"add"(int64 a, int64 b) -> int64 { $ret a + b; }' '$fn:"main"() -> int64 {' '    $var: int64 i <- 0;' '    $while (i < 10) { i <- add(i, 1); }' '    $ret i;' '}' > "$D/cnt.vtra"
"$VMTOOL" exec --counters "$D/cnt.vtra" > /dev/null 2> "$D/cn"
t_assert_eq counters.add "$(sed -n 1p "$D/cn")" "  add calls=10 backedges=0"
t_assert_eq counters.main "$(sed -n 2p "$D/cn")" "  main calls=1 backedges=10"
t_assert_eq counters.polls "$(sed -n 3p "$D/cn")" "  polls=21"
# register file limits: a right-nested expression of depth 300 needs more than 255 registers
awk 'BEGIN { printf "$fn:\"main\"() -> int64 { $ret "; for (i = 0; i < 300; i++) printf "(1 + "; printf "1"; for (i = 0; i < 300; i++) printf ")"; print "; }" }' > "$D/deep.vtra"
"$PRIMITIVE" "$D/deep.vtra" -o "$D/deep.exe" 2>/dev/null; t_assert_eq deep.native_accepts "$?" 0
"$VMTOOL" compile "$D/deep.vtra" -o "$D/deep.vmar" 2> "$D/de"; t_assert_eq deep.status "$?" 1
case $(cat "$D/de") in "[ERR_BOOT_002] expression too deep for the register file of the bytecode ("*) t_pass deep.message ;; *) t_fail deep.message "$(cat "$D/de")" ;; esac
"$VMTOOL" compile "$D/missing.vtra" -o "$D/m.vmar" 2> "$D/me"; t_assert_eq missing.status "$?" 1
case $(cat "$D/me") in "[ERR_BOOT_006] cannot open source file: errno 2 ("*) t_pass missing.message ;; *) t_fail missing.message "$(cat "$D/me")" ;; esac
"$VMTOOL" compile > /dev/null 2>&1; t_assert_eq usage.status "$?" 64
t_summary
