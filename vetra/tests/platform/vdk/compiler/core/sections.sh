# sections.sh : the check sections of tests/platform/vdk/compiler/core/run.sh (sourced; uses the helpers and variables of run.sh).

section_build_and_budget() {
    runp /dev/null "$W/allcore.out" "$W/allcore.err" "$B/allcore" mem
    t_assert_eq all_core_parts_assemble_and_run "$(cat "$W/allcore.out")" "copy 0 move 0 set 0 eq 0"
    # style rules of the part files (lint_names.sh): names, parameter counts, function length
    rm -rf "$W/coreparts"; mkdir -p "$W/coreparts"
    for p in $(echo "$CORE_PARTS" | tr ',' ' '); do cp "$(part_file "$PARTS" "$p")" "$W/coreparts/"; done
    t_exec sh "$TOOLS/lint_names.sh" --root "$ROOT" --parts "$W/coreparts" --style-only
    t_assert_rc style_lint_core_parts 0
    t_exec sh "$TOOLS/gen_messages.sh" --check --dir "$PARTS"
    t_assert_rc messages_part_matches_primitive_table 0
    # symbol budget as printed by amalgam.sh, against an independent count of the part files
    PARTS_DIR=$PARTS sh "$HERE/mkunit.sh" -o "$W/budget.vtra" -p "$CORE_PARTS" > "$W/budget.out" 2> "$W/budget.err"
    t_assert_eq budget_assembly_rc "$?" 0
    if grep -Eq '^amalgam: symbol budget: [0-9]+ of [0-9]+ live symbols \([0-9.]+%\) at --arena-mb 48$' "$W/budget.err"; then t_pass budget_line_format; else t_fail budget_line_format "no budget line: $(head -c 300 "$W/budget.err" | tr '\n' '|')"; fi
    if grep -q '^amalgam: parts=7 ' "$W/budget.err"; then t_pass budget_part_count; else t_fail budget_part_count "$(grep '^amalgam: parts' "$W/budget.err")"; fi
    used=$(sed -n 's/^amalgam: symbol budget: \([0-9]*\) of.*/\1/p' "$W/budget.err")
    mine=$(for p in $(echo "$CORE_PARTS" | tr ',' ' '); do cat "$(part_file "$PARTS" "$p")"; done | awk '
        /^#/ { next }
        /^\$fn:"/ { nfn++; s = $0; sub(/^[^(]*\(/, "", s); sub(/\).*$/, "", s); gsub(/[ \t]/, "", s); if (s != "") npar += split(s, a, ",") }
        /^\$buf\[/ { nbuf++ }
        { t = $0; while ((i = index(t, "$var:")) > 0) { nvar++; t = substr(t, i + 5) } }
        END { print nfn + nbuf + npar + nvar }')
    t_assert_eq budget_matches_independent_count "$used" "$mine"
    echo "core: symbol budget used by the core parts: $used live symbols"
    if [ "$used" -le 700 ]; then t_pass budget_core_within_design; else t_fail budget_core_within_design "$used symbols, design budget 700"; fi
}

section_strings() {
    for op in len cmp find starts ends u64 i64 hex fmt_u64 fmt_i64 fmt_hex; do batch strings "$op" "strings.$op"; done
    runp /dev/null "$W/mem.got" "$W/mem.err" "$B/strings" mem
    t_assert_eq strings_mem_ops "$(cat "$W/mem.got")" "copy 0 move 0 set 0 eq 0"
    # round trips: parse then format must return the normalized decimal text (u64 and i64 inputs with status 0)
    paste "$D/u64.in" "$D/u64.want" | awk -F"\t" -v w="$W" '{ split($2, r, " "); if (r[1] == "0") { s = $1; sub(/^0+/, "", s); if (s == "") s = "0"; print r[2] > (w "/rtu.in"); print s > (w "/rtu.want") } }'
    paste "$D/i64.in" "$D/i64.want" | awk -F"\t" -v w="$W" '{ split($2, r, " "); if (r[1] == "0") { s = $1; neg = 0; if (substr(s, 1, 1) == "-") { neg = 1; s = substr(s, 2) } sub(/^0+/, "", s); if (s == "") { s = "0"; neg = 0 } print r[2] > (w "/rti.in"); print (neg ? "-" : "") s > (w "/rti.want") } }'
    runp /dev/null "$W/rtu.got" "$W/rtu.err" "$B/strings" fmt_u64 "$W/rtu.in"; lines strings.roundtrip_u64 "$W/rtu.got" "$W/rtu.want"
    runp /dev/null "$W/rti.got" "$W/rti.err" "$B/strings" fmt_i64 "$W/rti.in"; lines strings.roundtrip_i64 "$W/rti.got" "$W/rti.want"
    # named extremes (documented in the interface): UINT64_MAX and INT64_MIN
    printf '18446744073709551615\n18446744073709551616\n' > "$W/ex.in"
    runp /dev/null "$W/ex.got" "$W/ex.err" "$B/strings" u64 "$W/ex.in"
    t_assert_eq strings_uint64_max_and_overflow "$(tr '\n' '|' < "$W/ex.got")" "0 ffffffffffffffff|2 0000000000000000|"
    printf -- '-9223372036854775808\n-9223372036854775809\n9223372036854775807\n9223372036854775808\n' > "$W/ex.in"
    runp /dev/null "$W/ex.got" "$W/ex.err" "$B/strings" i64 "$W/ex.in"
    t_assert_eq strings_int64_min_max_and_overflow "$(tr '\n' '|' < "$W/ex.got")" "0 8000000000000000|2 0000000000000000|0 7fffffffffffffff|2 0000000000000000|"
    printf '8000000000000000\n' > "$W/ex.in"
    runp /dev/null "$W/ex.got" "$W/ex.err" "$B/strings" fmt_i64 "$W/ex.in"
    t_assert_eq strings_format_int64_min "$(cat "$W/ex.got")" "-9223372036854775808"
    # the same programs behave identically inside the full core assembly (no name or order dependence)
    for op in u64 fmt_i64; do
        runp /dev/null "$W/all.$op" "$W/all.err" "$B/allcore" "$op" "$D/$op.in"
        if cmp -s "$W/all.$op" "$W/strings.$op.got"; then t_pass "strings.full_assembly_$op"; else t_fail "strings.full_assembly_$op" "output differs"; fi
    done
}

section_hashing() {
    printf '\na\nfoobar\n' > "$W/vec.in"
    runp /dev/null "$W/vec.got" "$W/vec.err" "$B/hashing" fnv "$W/vec.in"
    printf 'cbf29ce484222325\naf63dc4c8601ec8c\n85944171f73967e8\n' > "$W/vec.want"
    lines hashing.fnv_known_vectors "$W/vec.got" "$W/vec.want"
    for op in fnv stream cstr mix index; do batch hashing "$op" "hashing.$op"; done
}

# ra NAME SOURCE SIZE CAP   sy_read_all over a file, pipe, FIFO, one-byte pipe or /dev/null holding SIZE bytes; checks the result line,
# the bytes returned and that nothing was stored beyond CAP
ra() {
    _n=$1; _src=$2; _size=$3; _cap=$4
    yes abcdefgh | head -c "$_size" > "$W/ra.data"
    if [ "$_size" -le "$_cap" ]; then _want=$_size; head -c "$_size" "$W/ra.data" > "$W/ra.want"; else _want=-4096; : > "$W/ra.want"; fi
    case $_src in
        file) runp "$W/ra.data" "$W/ra.out" "$W/ra.err" "$B/syscalls" readall "$_cap" ;;
        pipe) cat "$W/ra.data" | timeout 60 "$B/syscalls" readall "$_cap" > "$W/ra.out" 2> "$W/ra.err"; RC=$? ;;
        tiny) cat "$W/ra.data" | dd bs=1 2>/dev/null | timeout 60 "$B/syscalls" readall "$_cap" > "$W/ra.out" 2> "$W/ra.err"; RC=$? ;;
        fifo) rm -f "$W/ra.fifo"; mkfifo "$W/ra.fifo"
              ( cat "$W/ra.data" > "$W/ra.fifo" ) &
              timeout 60 "$B/syscalls" readall "$_cap" < "$W/ra.fifo" > "$W/ra.out" 2> "$W/ra.err"; RC=$?; wait ;;
        null) runp /dev/null "$W/ra.out" "$W/ra.err" "$B/syscalls" readall "$_cap" ;;
    esac
    t_assert_eq "sys.readall.$_n.status" "$RC" 0
    t_assert_eq "sys.readall.$_n.result" "$(cat "$W/ra.err")" "R $_want canary ok"
    t_assert_cmp "sys.readall.$_n.bytes" "$W/ra.out" "$W/ra.want"
}

section_syscalls() {
    for c in "0 10" "0 0" "1 1" "1 0" "10 10" "10 9" "10 11" "100 100" "4096 4096" "4096 4095" "65536 65536" "65537 65536" "65536 65537" "300000 100000" "1000000 2000000" "1000000 999999" "1000000 1000000"; do
        set -- $c
        ra "file_$1_$2" file "$1" "$2"
        ra "pipe_$1_$2" pipe "$1" "$2"
    done
    for c in "10 10" "10 9" "10 100" "700 700" "700 699" "0 5"; do
        set -- $c
        ra "tiny_$1_$2" tiny "$1" "$2"
        ra "fifo_$1_$2" fifo "$1" "$2"
    done
    ra devnull_0_8 null 0 8
    # a FIFO whose writer pauses between chunks: reads return short counts and wait
    rm -f "$W/slow.fifo"; mkfifo "$W/slow.fifo"
    ( printf 'abc'; sleep 0.2; printf 'def'; sleep 0.2; printf 'ghi' ) > "$W/slow.fifo" &
    timeout 60 "$B/syscalls" readall 100 < "$W/slow.fifo" > "$W/slow.out" 2> "$W/slow.err"; RC=$?; wait
    t_assert_eq sys.readall.slow_fifo_result "$(cat "$W/slow.err")" "R 9 canary ok"
    t_assert_eq sys.readall.slow_fifo_bytes "$(cat "$W/slow.out")" abcdefghi
    # an input that is closed (no descriptor): the error is the errno of the failed read
    timeout 60 "$B/syscalls" readall 10 <&- > "$W/cl.out" 2> "$W/cl.err"
    t_assert_eq sys.readall.closed_stdin "$(cat "$W/cl.err")" "R -9 canary ok"
    # sy_read_file
    printf 'hello' > "$W/five"; : > "$W/empty"; mkdir -p "$W/adir"
    rf() { runp /dev/null "$W/rf.out" "$W/rf.err" "$B/syscalls" readfile "$2" "$3"; t_assert_eq "sys.readfile.$1" "$(cat "$W/rf.err")" "R $4"; }
    rf ok "$W/five" 100 5
    rf exact_cap "$W/five" 5 5
    rf over_cap "$W/five" 4 -4096
    rf empty "$W/empty" 0 0
    rf empty_cap_8 "$W/empty" 8 0
    rf missing "$W/no_such_file" 10 -2
    rf directory "$W/adir" 10 -21
    rf not_a_directory "$W/five/x" 10 -20
    rf name_too_long "$W/$(awk 'BEGIN { for (i = 0; i < 300; i++) printf "n" }')" 10 -36
    t_assert_eq sys.readfile.content "$(cat "$W/rf.out")" ""
    runp /dev/null "$W/rf.out" "$W/rf.err" "$B/syscalls" readfile "$W/five" 100
    t_assert_eq sys.readfile.bytes "$(cat "$W/rf.out")" hello
    # sy_write_file: content, mode (umask applies), truncation, errors
    wf() { ( umask "$1"; runp /dev/null "$W/wf.out" "$W/wf.err" "$B/syscalls" writefile "$3" "$4" "$5"; echo "$RC" > "$W/wf.rc" ); t_assert_eq "sys.writefile.$2.result" "$(cat "$W/wf.err")" "R $6"; }
    rm -f "$W/o1" "$W/o2" "$W/o3"
    wf 022 new_exec "$W/o1" 493 DATA 0
    t_assert_eq sys.writefile.new_exec.content "$(cat "$W/o1")" DATA
    t_assert_eq sys.writefile.new_exec.mode "$(stat -c %a "$W/o1")" 755
    wf 077 umask_077 "$W/o2" 493 xyz 0
    t_assert_eq sys.writefile.umask_077.mode "$(stat -c %a "$W/o2")" 700
    wf 022 private "$W/o3" 384 secret 0
    t_assert_eq sys.writefile.private.mode "$(stat -c %a "$W/o3")" 600
    yes | head -c 5000 > "$W/o4"
    wf 022 truncate "$W/o4" 493 AB 0
    t_assert_eq sys.writefile.truncate.size "$(wc -c < "$W/o4" | tr -d ' ')" 2
    wf 022 empty_data "$W/o5" 493 "" 0
    t_assert_eq sys.writefile.empty_data.size "$(wc -c < "$W/o5" | tr -d ' ')" 0
    wf 022 directory "$W/adir" 493 X -21
    wf 022 missing_dir "$W/no_dir/f" 493 X -2
    wf 022 dev_null /dev/null 493 abc 0
    wf 022 dev_full /dev/full 493 abc -28
    # sy_write_all: pipes, large data, bad descriptors, full device
    wa() { ( timeout 60 "$B/syscalls" writeall "$2" "$3" > "$W/wa.out" 2> "$W/wa.err" ); t_assert_eq "sys.writeall.$1" "$(cat "$W/wa.err")" "R $4"; }
    awk 'BEGIN { for (i = 0; i < 100000; i++) printf "%c", 97 + (i % 4096) % 26 }' > "$W/pat100k"
    timeout 60 "$B/syscalls" writeall 1 100000 2> "$W/wa.err" | (sleep 0.2; cat > "$W/wa.out")
    t_assert_cmp sys.writeall.pipe_slow_reader_bytes "$W/wa.out" "$W/pat100k"
    t_assert_eq sys.writeall.pipe_slow_reader_result "$(cat "$W/wa.err")" "R 0"
    wa zero_length_bad_fd 999 0 0
    wa bad_fd 999 3 -9
    ( timeout 60 "$B/syscalls" writeall 1 5 > /dev/full 2> "$W/wa.err" ); t_assert_eq sys.writeall.dev_full_stdout "$(cat "$W/wa.err")" "R -28"
    runp /dev/null "$W/cb.out" "$W/cb.err" "$B/syscalls" closebad; t_assert_eq sys.close.bad_descriptor "$(cat "$W/cb.err")" "R -9"
    runp /dev/null "$W/pu.out" "$W/pu.err" "$B/syscalls" puts; t_assert_eq sys.print_helpers "$(cat "$W/pu.out")" "text18446744073709551615-100ff"
    # interrupted system calls: strace injects EINTR; the retrying functions must hide it, the raw wrappers must show it
    if [ "${CORE_STRACE:-1}" = 0 ] || ! command -v strace >/dev/null 2>&1 || ! strace -qq -o "$W/probe.log" -e inject=read:error=EINTR:when=1 "$B/syscalls" rawread 1 < "$W/five" 2>&1 | grep -q 'R -4'; then
        t_skip sys.eintr "strace with fault injection is not available"
    else
        inj() { _w=$1; shift; strace -qq -o "$W/strace.log" -e "inject=$_w" "$@"; }
        inj read:error=EINTR:when=1 "$B/syscalls" rawread 100 < "$W/five" 2> "$W/i.err" > /dev/null; t_assert_eq sys.eintr.raw_read_shows_it "$(cat "$W/i.err")" "R -4"
        inj read:error=EINTR:when=1 "$B/syscalls" retryread 100 < "$W/five" 2> "$W/i.err" > /dev/null; t_assert_eq sys.eintr.retry_read_hides_it "$(cat "$W/i.err")" "R 5"
        inj read:error=EINTR:when=1..3 "$B/syscalls" readall 100 < "$W/five" 2> "$W/i.err" > "$W/i.out"; t_assert_eq sys.eintr.read_all_three_interrupts "$(cat "$W/i.err")" "R 5 canary ok"
        t_assert_eq sys.eintr.read_all_bytes "$(cat "$W/i.out")" hello
        inj read:error=EINTR:when=2..4 "$B/syscalls" readall 5 < "$W/five" 2> "$W/i.err" > "$W/i.out"; t_assert_eq sys.eintr.read_all_probe_interrupted "$(cat "$W/i.err")" "R 5 canary ok"
        inj read:error=EINTR:when=1..2 "$B/syscalls" readall 4 < "$W/five" 2> "$W/i.err" > /dev/null; t_assert_eq sys.eintr.read_all_overflow "$(cat "$W/i.err")" "R -4096 canary ok"
        inj read:error=EINTR:when=1..2 "$B/syscalls" readfile "$W/five" 100 2> "$W/i.err" > "$W/i.out"; t_assert_eq sys.eintr.read_file "$(cat "$W/i.err")" "R 5"
        inj openat:error=EINTR:when=1..2 "$B/syscalls" rawopen "$W/five" 2> "$W/i.err"; t_assert_eq sys.eintr.raw_open_shows_it "$(cat "$W/i.err")" "R -4"
        inj openat:error=EINTR:when=1..2 "$B/syscalls" retryopen "$W/five" 2> "$W/i.err"; t_assert_eq sys.eintr.retry_open_hides_it "$(cat "$W/i.err")" "R 3"
        inj openat:error=EINTR:when=1..2 "$B/syscalls" readfile "$W/five" 100 2> "$W/i.err" > "$W/i.out"; t_assert_eq sys.eintr.read_file_open_interrupted "$(cat "$W/i.err")" "R 5"
        inj write:error=EINTR:when=1 "$B/syscalls" rawwrite 1 10 2> "$W/i.err" > /dev/null; t_assert_eq sys.eintr.raw_write_shows_it "$(cat "$W/i.err")" "R -4"
        inj write:error=EINTR:when=1..3 "$B/syscalls" writeall 1 100000 2> "$W/i.err" > "$W/i.out"; t_assert_eq sys.eintr.write_all_result "$(cat "$W/i.err")" "R 0"
        t_assert_cmp sys.eintr.write_all_bytes "$W/i.out" "$W/pat100k"
        inj write:retval=0:when=1 "$B/syscalls" writeall 1 5 2> "$W/i.err" > /dev/null; t_assert_eq sys.eintr.write_all_zero_write_is_eio "$(cat "$W/i.err")" "R -5"
        rm -f "$W/s2.fifo"; mkfifo "$W/s2.fifo"
        ( printf 'abc'; sleep 0.2; printf 'def' ) > "$W/s2.fifo" &
        inj read:error=EINTR:when=1..3 "$B/syscalls" readall 100 < "$W/s2.fifo" 2> "$W/i.err" > "$W/i.out"; wait
        t_assert_eq sys.eintr.read_all_slow_fifo "$(cat "$W/i.err") $(cat "$W/i.out")" "R 6 canary ok abcdef"
    fi
}

# ---- regions ---------------------------------------------------------------------------------------------------------------
# region model of INTERFACES.md section 2.2: name and capacity in MiB at --arena-mb 64
REGION_MODEL='BEGIN {
    ng = split("source buffer|token buffer|permanent node region|function node region|symbol table|type table|string pool|intern table|code buffer|data buffer|patch table|scratch region|spare region a|spare region b|spare region c|spare region d", nm, "|")
    split("48 128 96 32 32 16 32 16 64 32 64 16 16 16 16 16", mx, " ")
}
function cap(r, mb,   v) { v = int(mx[r + 1] * 1048576 * mb / 64); return int((v + 4095) / 4096) * 4096 }
# the full-region message of INTERFACES.md section 7.3 (need 0 = unknown)
function hint(r, n, need,   exact, target, m, found) {
    exact = (r == 0 && need > 0)
    target = exact ? need : 2 * cap(r, n)
    found = 0
    for (m = n + 1; m <= 64 && !found; m++) if (cap(r, m) >= target) { found = 1; break }
    if (found) return nm[r + 1] " full; --arena-mb " m (exact ? " would suffice" : " enlarges it")
    if (exact) return "source is " need " bytes; --arena-mb 64 is the maximum and is not enough"
    if (n < 64) return nm[r + 1] " full; --arena-mb 64 enlarges it"
    return nm[r + 1] " full; --arena-mb 64 is the maximum"
}'

section_regions() {
    # capacities for every region at several --arena-mb values
    for mb in 17 18 25 32 33 34 48 63 64; do
        runp /dev/null "$W/caps.got" "$W/caps.err" "$B/regions" caps "$mb"
        awk -v mb="$mb" "$REGION_MODEL"' BEGIN { for (r = 0; r < 16; r++) printf "cap %d\n", cap(r, mb) }' > "$W/caps.want"
        lines "regions.caps_$mb" "$W/caps.got" "$W/caps.want"
    done
    runp /dev/null "$W/o.got" "$W/o.err" "$B/regions" seq
    cat > "$W/seq.want" <<'WANT'
a 0
b 8
c 16
d 32
used 32
left 4456416
align64 64
used 80
align4096 4096
align16 4112
used 4136
rewound 0
same 0
stale 119
zeroed 0
zero_below_high 0
zero128 0
used_after 128
reset 0
cap 4456448
at 5
other_region_untouched 0
WANT
    lines regions.sequence "$W/o.got" "$W/seq.want"
    runp /dev/null "$W/o.got" "$W/o.err" "$B/regions" poison
    printf 'poison_first 165\npoison_last 165\naligned_first 165\naligned_last_rounded 165\nzero_first 0\nzero_last 0\nplain_first 0\nflag 0\n' > "$W/p.want"
    lines regions.poison "$W/o.got" "$W/p.want"
    runp /dev/null "$W/o.got" "$W/o.err" "$B/regions" many
    printf 'used 2400000\ncontiguous 1\nspan 2399976\n' > "$W/m.want"
    lines regions.many_small_allocations "$W/o.got" "$W/m.want"
    runp /dev/null "$W/o.got" "$W/o.err" "$B/regions" contains
    printf 'inside 1\ninside_rounded 1\none_past 0\nbelow_base 0\nempty_at_end 1\npast_end 0\nnegative_len 0\nunmapped_region 0\n' > "$W/c.want"
    lines regions.contains "$W/o.got" "$W/c.want"
    runp /dev/null "$W/o.got" "$W/o.err" "$B/regions" edge
    printf 'zero_size_offset 0\nalmost_full_left 8\nexactly_full_left 0\nzero_when_full 0\nwhole_region_left 0\n' > "$W/e.want"
    lines regions.exact_fit "$W/o.got" "$W/e.want"
    runp /dev/null "$W/o.got" "$W/o.err" "$B/regions" report
    printf 'symbol table: 4096 of 20971520 bytes\nstring pool: 8 of 20971520 bytes\ncode buffer: 104 of 41943040 bytes\n' > "$W/r.want"
    lines regions.report "$W/o.got" "$W/r.want"
    # exhaustion: every region at five arena sizes, a request of 1 TiB; the message follows the hint rule of the interface
    for mb in 17 33 34 48 64; do
        for r in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
            runp /dev/null "$W/x.out" "$W/x.err" "$B/regions" exhaust "$r" "$mb" 1099511627776 $((r + 3))
            msg=$(awk -v r="$r" -v mb="$mb" "$REGION_MODEL"' BEGIN { print hint(r, mb, 0) }')
            expect_err "regions.exhaust_r${r}_mb$mb" "$W/x.err" 1 "[ERR_BOOT_002] $msg (regions.vtra:$((r + 3)))"
        done
    done
    # one byte more than the capacity fails, exactly the capacity succeeds
    for mb in 17 40; do
        cap=$(awk -v mb="$mb" "$REGION_MODEL"' BEGIN { print cap(11, mb) }')
        runp /dev/null "$W/x.out" "$W/x.err" "$B/regions" exhaust 11 "$mb" $((cap + 1)) 9
        msg=$(awk -v mb="$mb" "$REGION_MODEL"' BEGIN { print hint(11, mb, 0) }')
        expect_err "regions.exhaust_cap_plus_one_mb$mb" "$W/x.err" 1 "[ERR_BOOT_002] $msg (regions.vtra:9)"
        runp /dev/null "$W/x.out" "$W/x.err" "$B/regions" exhaust 11 "$mb" "$cap" 9
        t_assert_eq "regions.exhaust_exact_capacity_mb$mb" "$RC:$(cat "$W/x.err")" "0:"
    done
    runp /dev/null "$W/x.out" "$W/x.err" "$B/regions" exhaust 11 17 -8 5
    msg=$(awk "$REGION_MODEL"' BEGIN { print hint(11, 17, 0) }')
    expect_err regions.exhaust_negative_size "$W/x.err" 1 "[ERR_BOOT_002] $msg (regions.vtra:5)"
    runp /dev/null "$W/x.out" "$W/x.err" "$B/regions" exhaust 99 17 8 6
    msg=$(awk "$REGION_MODEL"' BEGIN { print "region full; --arena-mb " 34 " enlarges it" }')
    expect_err regions.unknown_region "$W/x.err" 1 "[ERR_BOOT_002] $msg (regions.vtra:6)"
    # the source region with a measured need: "would suffice" only when true, else the "not enough" message
    for c in "17 13369344" "17 13369345" "17 50331648" "17 50331649" "20 1" "40 31457280" "63 50331648" "64 1" "64 50331648" "33 50331649"; do
        set -- $c
        runp /dev/null "$W/x.out" "$W/x.err" "$B/regions" srcneed "$1" "$2" 12
        msg=$(awk -v n="$1" -v need="$2" "$REGION_MODEL"' BEGIN { print hint(0, n, need) }')
        expect_err "regions.srcneed_mb$1_need$2" "$W/x.err" 1 "[ERR_BOOT_002] $msg (regions.vtra:12)"
    done
    # usage errors: the usage text of the primitive compiler, derived by running it
    runp /dev/null "$W/prim.out" "$W/prim.err" "$PRIMITIVE"
    t_assert_eq regions.primitive_usage_status "$RC" 2
    for v in 16 65 0 -1 100 1000000; do
        runp /dev/null "$W/x.out" "$W/x.err" "$B/regions" badinit "$v"
        t_assert_eq "regions.bad_arena_mb_${v}_status" "$RC" 2
        t_assert_cmp "regions.bad_arena_mb_${v}_usage_text" "$W/x.err" "$W/prim.err"
    done
    runp /dev/null "$W/x.out" "$W/x.err" "$B/regions" badrewind
    expect_err regions.rewind_beyond_cursor "$W/x.err" 1 "[ERR_BOOT_001] internal error: arena rewind beyond the allocation cursor (regions.vtra:0)"
    runp /dev/null "$W/x.out" "$W/x.err" "$B/regions" badalign
    expect_err regions.bad_alignment "$W/x.err" 1 "[ERR_BOOT_001] internal error: arena alignment is not a power of two up to 4096 (regions.vtra:0)"
    # a mapping failure (address space limit) ends with the capacity diagnostic and errno 12
    ( ulimit -v 20000; timeout 60 "$B/regions" mapfail > /dev/null 2> "$W/x.err"; echo $? > "$W/x.rc" )
    t_assert_eq regions.map_failure_status "$(cat "$W/x.rc")" 1
    t_assert_eq regions.map_failure_message "$(cat "$W/x.err")" "[ERR_BOOT_002] cannot map arena: errno 12 (regions.vtra:0)"
}

# ---- diagnostics and messages ----------------------------------------------------------------------------------------------
# dgrun ARGS...   run the diagnostics program from the diagnostic fixture directory: stdout $W/d.out, stderr $W/d.err, status RC
dgrun() { ( cd "$HERE/cases/diag" && "$B/diagnostics" "$@" > "$W/d.out" 2> "$W/d.err" < /dev/null ); RC=$?; }
# primrun FILE [OPTION...]   run the primitive compiler on a fixture from its directory (the source name is the bare file name)
primrun() { _f=$1; shift; ( cd "$HERE/cases/diag" && env -i timeout 60 "$PRIMITIVE" "$_f" -o "$W/prim.bin" "$@" > "$W/p.out" 2> "$W/p.err" < /dev/null ); PRC=$?; }

# derived NAME FILE   the diagnostic of the primitive compiler for FILE must be reproduced exactly by the matching dg_ function
derived() {
    _name=$1; _file=$2
    primrun "$_file"
    if [ "$PRC" != 1 ] || [ "$(wc -l < "$W/p.err" | tr -d ' ')" != 1 ]; then t_fail "diag.$_name.primitive" "primitive status $PRC, stderr '$(head -c 200 "$W/p.err")'"; return; fi
    _tag=$(sed -n 's/^\[ERR_BOOT_0\([0-9][0-9]\)\] .*/\1/p' "$W/p.err" | sed 's/^0*//')
    _msg=$(sed -n 's/^\[ERR_BOOT_0[0-9][0-9]\] \(.*\) ([^()]*:[0-9]*)$/\1/p' "$W/p.err")
    _line=$(sed -n 's/.*:\([0-9]*\))$/\1/p' "$W/p.err")
    _id=$(awk -F'\t' -v m="$_msg" '$3 == m { print $1; exit }' "$W/dump.out")
    if [ -n "$_id" ]; then
        _dtag=$(awk -F'\t' -v i="$_id" '$1 == i { print $2 }' "$W/dump.out")
        t_assert_eq "diag.$_name.tag" "$_dtag" "$_tag"
        dgrun fail "$_id" "$_line" "$_file"
    else
        case $_msg in
            "expected "*) dgrun expected "${_msg#expected }" "$_line" "$_file" ;;
            "function "*" is not defined") _n=${_msg#function }; dgrun undefined "${_n% is not defined}" "$_line" "$_file" ;;
            "unsupported Language-1 type: "*) dgrun unsupported "${_msg#unsupported Language-1 type: }" "$_line" "$_file" ;;
            *) t_fail "diag.$_name.known" "message not in the table and not a template: $_msg"; return ;;
        esac
    fi
    t_assert_eq "diag.$_name.status" "$RC" 1
    t_assert_cmp "diag.$_name.line" "$W/d.err" "$W/p.err"
    t_assert_eq "diag.$_name.stdout_empty" "$(wc -c < "$W/d.out" | tr -d ' ')" 0
}

# fmt_model TAG MSG ERR LINE NAME   the expected output of dg_format, built with awk and printf only (no code of the parts)
fmt_model() {
    awk -v tag="$1" -v msg="$2" -v err="$3" -v line="$4" -v name="$5" 'BEGIN {
        for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i
        m = san(msg); if (length(msg) > 300) m = san(substr(msg, 1, 300)) "..."
        s = "[ERR_BOOT_0" sprintf("%02d", tag) "] " m
        if (err != 0) { if (err < 0) err = -err; s = s ": errno " err }
        if (name == "") name = "<args>"
        nm = san(name); if (length(name) > 400) nm = san(substr(name, 1, 400)) "..."
        printf "%s (%s:%s)\n", s, nm, line
    }
    function san(x,   i, c, o) { o = ""; for (i = 1; i <= length(x); i++) { c = substr(x, i, 1); if (ord[c] < 32 || ord[c] == 127) c = "?"; o = o c } return o }'
}

section_diagnostics() {
    # the message table: ids, tags and texts against the primitive messages table and the extra rows (awk, no part code)
    dgrun dump; cp "$W/d.out" "$W/dump.out"
    awk -F'\t' '
        /^#/ || NF < 4 { next }
        { kind = $1; tag = $2; msg = $4
          if (kind == "template") { if (msg !~ /: errno <n>$/) next; sub(/: errno <n>$/, "", msg) }
          else if (kind != "fixed" && kind != "instance") next
          sub(/^ERR_BOOT_0*/, "", tag); n++; printf "%d\t%d\t%s\n", n, tag, msg; last = n }
        END { printf "count %d\n", last }' "$ROOT/platform/vdk/compiler/spec/primitive_messages.table" "$MSG_EXTRA" > "$W/dump.want"
    lines diag.message_table "$W/dump.out" "$W/dump.want"
    dgrun unknown
    t_assert_eq diag.unknown_ids "$(cat "$W/d.out")" "unknown message|unknown message|unknown message|11"
    # fixtures whose diagnostic is produced by the primitive compiler (expected text derived by running it)
    for f in "$HERE"/cases/diag/*.vtra; do
        b=$(basename "$f" .vtra)
        derived "$b" "$b.vtra"
    done
    # host errors, usage and an option error, derived from the primitive compiler
    primrun no_such_source.vtra
    dgrun errno 6 "cannot open source file" 2 0 no_such_source.vtra
    t_assert_cmp diag.host_cannot_open_source "$W/d.err" "$W/p.err"
    ( cd "$HERE/cases/diag" && env -i "$PRIMITIVE" . -o "$W/prim.bin" > /dev/null 2> "$W/p.err" )
    dgrun errno 6 "cannot read source file" 21 0 .
    t_assert_cmp diag.host_cannot_read_source "$W/d.err" "$W/p.err"
    printf '$fn:"main"() -> int64 {\n    $ret 0;\n}\n' > "$W/good.vtra"
    mkdir -p "$W/adir_out"
    ( cd "$W" && env -i "$PRIMITIVE" good.vtra -o "$W/adir_out" > /dev/null 2> "$W/p.err"; echo $? > "$W/p.rc" )
    t_assert_eq diag.primitive_output_is_directory_status "$(cat "$W/p.rc")" 1
    _e=$(sed -n 's/.*errno \([0-9]*\) .*/\1/p' "$W/p.err")
    dgrun errno 6 "cannot create output file" "$_e" 0 good.vtra
    t_assert_cmp diag.host_cannot_create_output "$W/d.err" "$W/p.err"
    dgrun usage
    t_assert_eq diag.usage_status "$RC" 2
    runp /dev/null "$W/prim.out" "$W/prim.err" "$PRIMITIVE"
    t_assert_cmp diag.usage_text_equals_primitive "$W/d.err" "$W/prim.err"
    runp /dev/null "$W/prim.out" "$W/prim2.err" "$PRIMITIVE" good.vtra -o x --bogus
    t_assert_cmp diag.usage_text_for_bad_option "$W/d.err" "$W/prim2.err"
    # a name of 60 bytes in "function <name> is not defined", and the 61-byte identifier rejected by the lexer
    n60=$(awk 'BEGIN { for (i = 0; i < 60; i++) printf "a" }')
    printf '$fn:"main"() -> int64 {\n    $ret %s(1);\n}\n' "$n60" > "$W/name60.vtra"
    ( cd "$W" && env -i "$PRIMITIVE" name60.vtra -o "$W/prim.bin" 2> "$W/p.err" > /dev/null )
    ( cd "$W" && timeout 60 "$B/diagnostics" undefined "$n60" 2 name60.vtra 2> "$W/d.err" > /dev/null )
    t_assert_cmp diag.undefined_function_name_60_bytes "$W/d.err" "$W/p.err"
    # source names: control bytes shown as '?', 400-byte limit and the "..." marker (derived from the primitive compiler)
    tabname=$(printf 'a\tb.vtra')
    cp "$HERE/cases/diag/unknown_name.vtra" "$W/$tabname"
    ( cd "$W" && env -i "$PRIMITIVE" "$tabname" -o "$W/prim.bin" 2> "$W/p.err" > /dev/null )
    ( cd "$W" && "$B/diagnostics" fail "$(awk -F'\t' '$3 == "unknown name" { print $1 }' "$W/dump.out")" 1 "$tabname" 2> "$W/d.err" > /dev/null )
    t_assert_cmp diag.control_byte_in_source_name "$W/d.err" "$W/p.err"
    for total in 399 400 401 402 450; do
        pre=$((total - 17))
        if [ $((pre % 2)) = 0 ]; then dots=$(awk -v k=$((pre / 2)) 'BEGIN { for (i = 0; i < k; i++) printf "./" }'); else dots=$(awk -v k=$(((pre - 1) / 2)) 'BEGIN { for (i = 0; i < k; i++) printf "./"; printf "/" }'); fi
        path="${dots}unknown_name.vtra"
        ( cd "$HERE/cases/diag" && env -i "$PRIMITIVE" "$path" -o "$W/prim.bin" 2> "$W/p.err" > /dev/null )
        ( cd "$HERE/cases/diag" && "$B/diagnostics" fail "$(awk -F'\t' '$3 == "unknown name" { print $1 }' "$W/dump.out")" 1 "$path" 2> "$W/d.err" > /dev/null )
        t_assert_cmp "diag.source_name_length_$total" "$W/d.err" "$W/p.err"
    done
    # formatting rules against an awk model: message truncation at 300 bytes, control bytes, errno, tags, lines
    for len in 0 1 299 300 301 302 303 350 1000; do
        m=$(awk -v n="$len" 'BEGIN { for (i = 0; i < n; i++) printf "%c", 97 + i % 26 }')
        dgrun format 1 "$m" 0 7 f.vtra
        { fmt_model 1 "$m" 0 7 f.vtra; printf 'length %s\n' "$(fmt_model 1 "$m" 0 7 f.vtra | wc -c | tr -d ' ')"; } > "$W/fm.want"
        lines "diag.format_message_length_$len" "$W/d.out" "$W/fm.want"
    done
    ctl=$(printf 'a\001b\037c\177d\200e\377f\tg')
    dgrun format 1 "$ctl" 0 3 f.vtra
    { fmt_model 1 "$ctl" 0 3 f.vtra; printf 'length %s\n' "$(fmt_model 1 "$ctl" 0 3 f.vtra | wc -c | tr -d ' ')"; } > "$W/fm.want"
    lines diag.format_control_bytes "$W/d.out" "$W/fm.want"
    for c in "1 0 0" "1 2 1" "2 -13 5" "4 0 4294967296" "6 4096 99999" "7 0 0" "99 1 18446744073709551615"; do
        set -- $c
        dgrun format "$1" "text here" "$2" "$(case $3 in 18446744073709551615) echo -1 ;; *) echo $3 ;; esac)" "src.vtra"
        { fmt_model "$1" "text here" "$2" "$3" "src.vtra"; printf 'length %s\n' "$(fmt_model "$1" "text here" "$2" "$3" "src.vtra" | wc -c | tr -d ' ')"; } > "$W/fm.want"
        lines "diag.format_tag${1}_errno${2}_line$3" "$W/d.out" "$W/fm.want"
    done
    dgrun format 1 "no name" 0 5 -
    { fmt_model 1 "no name" 0 5 ""; printf 'length %s\n' "$(fmt_model 1 "no name" 0 5 "" | wc -c | tr -d ' ')"; } > "$W/fm.want"
    lines diag.format_without_source_name "$W/d.out" "$W/fm.want"
    # the fatal functions end with status 1 and write only the line to standard error
    dgrun rawfail 2 "custom message" 12 file.vtra
    expect_err diag.raw_fail "$W/d.err" 1 "[ERR_BOOT_002] custom message (file.vtra:12)"
    dgrun errno 6 "cannot write output file" 28 0 out.vtra
    expect_err diag.errno_fail "$W/d.err" 1 "[ERR_BOOT_006] cannot write output file: errno 28 (out.vtra:0)"
    dgrun join 1 "ab" "" "cd" 5 f.vtra
    expect_err diag.join_with_empty_middle "$W/d.err" 1 "[ERR_BOOT_001] abcd (f.vtra:5)"
    dgrun join 4 "x " "y" " z" 6 f.vtra
    expect_err diag.join_three_pieces "$W/d.err" 1 "[ERR_BOOT_004] x y z (f.vtra:6)"
    dgrun expected "';'" 9 f.vtra
    expect_err diag.expected_semicolon "$W/d.err" 1 "[ERR_BOOT_001] expected ';' (f.vtra:9)"
    dgrun expected "end of file" 10 f.vtra
    expect_err diag.expected_end_of_file "$W/d.err" 1 "[ERR_BOOT_001] expected end of file (f.vtra:10)"
    dgrun undefined nosuch 3 f.vtra
    expect_err diag.undefined_function "$W/d.err" 1 "[ERR_BOOT_004] function nosuch is not defined (f.vtra:3)"
    dgrun unsupported float64 4 f.vtra
    expect_err diag.unsupported_type "$W/d.err" 1 "[ERR_BOOT_001] unsupported Language-1 type: float64 (f.vtra:4)"
    dgrun fail 1 0 -
    t_assert_eq diag.fail_without_source_name "$(cat "$W/d.err")" "[ERR_BOOT_001] $(awk -F'\t' '$1 == 1 { print $3 }' "$W/dump.out") (<args>:0)"
}

section_determinism() {
    # the unit and the compiled program are a pure function of the sources
    PARTS_DIR=$PARTS sh "$HERE/mkunit.sh" -q -o "$W/again.vtra" -p state,syscalls "$HERE/cases/helpers.vtra" "$HERE/cases/strings_main.vtra"
    t_assert_cmp determinism.unit_text "$W/again.vtra" "$B/strings.vtra"
    "$PRIMITIVE" "$B/strings.vtra" -o "$W/again.bin" --arena-mb 48
    t_assert_cmp determinism.compiled_program "$W/again.bin" "$B/strings"
    "$PRIMITIVE" "$B/regions.vtra" -o "$W/again2.bin" --arena-mb 48
    t_assert_cmp determinism.compiled_regions_program "$W/again2.bin" "$B/regions"
    # run results do not depend on the environment, the working directory or address space randomization
    for op in seq poison many report; do
        runp /dev/null "$W/det1.out" "$W/det1.err" "$B/regions" "$op"
        ( cd / && env -i FOO=bar LANG=xx timeout 60 "$B/regions" "$op" > "$W/det2.out" 2> "$W/det2.err" < /dev/null )
        t_assert_cmp "determinism.regions_$op.env_and_cwd" "$W/det1.out" "$W/det2.out"
        if command -v setarch >/dev/null 2>&1 && setarch "$(uname -m)" -R true 2>/dev/null; then
            setarch "$(uname -m)" -R "$B/regions" "$op" > "$W/det3.out" 2> "$W/det3.err" < /dev/null
            t_assert_cmp "determinism.regions_$op.no_aslr" "$W/det1.out" "$W/det3.out"
        fi
    done
    for op in fnv stream mix index; do
        runp /dev/null "$W/det1.out" "$W/det1.err" "$B/hashing" "$op" "$D/$op.in"
        ( cd / && env -i timeout 60 "$B/hashing" "$op" "$D/$op.in" > "$W/det2.out" 2> "$W/det2.err" < /dev/null )
        t_assert_cmp "determinism.hashing_$op" "$W/det1.out" "$W/det2.out"
    done
    for id in 1 20 47; do
        ( cd "$HERE/cases/diag" && env -i "$B/diagnostics" fail "$id" 5 x.vtra 2> "$W/det1.err" > /dev/null )
        ( cd / && env FOO=1 "$B/diagnostics" fail "$id" 5 x.vtra 2> "$W/det2.err" > /dev/null )
        t_assert_cmp "determinism.diagnostic_$id" "$W/det1.err" "$W/det2.err"
    done
}
