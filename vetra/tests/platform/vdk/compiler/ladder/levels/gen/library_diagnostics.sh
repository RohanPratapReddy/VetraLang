#!/bin/sh
# gen/library_diagnostics.sh : writes the cases of the category library_diagnostics (flat files in cases/library_diagnostics/, committed):
# programs that import $bt::diag and print report lines to descriptor 2. The expected stderr is composed by the host printf and awk
# (never by a compiler): [ERR_BOOT_ + the code with at least three digits + ] + message + ( + file + : + line + ) + line feed.
# Usage: sh library_diagnostics.sh [CASEDIR]  (default ../cases)   REGEN_CHECK=1: regenerate into a scratch directory, fail when the
# committed files differ.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
OUT=${1:-$HERE/../cases}
if [ -n "${REGEN_CHECK:-}" ]; then
    SCR=$(mktemp -d "${TMPDIR:-/tmp}/gendiag.XXXXXX") || exit 99
    trap 'rm -rf "$SCR"' EXIT
    mkdir -p "$SCR/library_diagnostics"
    REGEN_CHECK= sh "$0" "$SCR" || exit 1
    for f in "$SCR/library_diagnostics"/*; do cmp -s "$f" "$OUT/library_diagnostics/$(basename "$f")" || { echo "gen/library_diagnostics.sh: $(basename "$f") differs" >&2; exit 1; }; done
    n1=$(ls "$SCR/library_diagnostics" | wc -l); n2=$(ls "$OUT/library_diagnostics" | grep -v '^CATEGORY$' | wc -l)
    [ "$n1" -eq "$n2" ] || { echo "gen/library_diagnostics.sh: the committed case count differs ($n2, generated $n1)" >&2; exit 1; }
    exit 0
fi
D=$OUT/library_diagnostics
mkdir -p "$D"
T=$(mktemp -d "${TMPDIR:-/tmp}/gendiagw.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT

PRE='$import: $bt::diag;

$buf[uint8:16384] t_text;

$fn:"t_fill"(uint64 n) {
    $var: uint64 i <- 0;
    $while (i < n) {
        t_text[i] <- (97 + (i % 26)) as uint8;
        i += 1;
    }
    $ret;
}
'

# mkcase NAME [RC] : main part on stdin; expected stdout in $T/e when present; expected stderr in $T/err when present
mkcase() {
    name=$1; rc=${2:-}
    { printf '%s\n' "$PRE"; cat; } > "$D/$name.vtra"
    printf '%s\n' '--root bt=../../../../../../../../platform/vdk/lib' > "$D/$name.flags"
    [ -f "$T/e" ] && cp "$T/e" "$D/$name.out"
    [ -f "$T/err" ] && cp "$T/err" "$D/$name.err"
    [ -n "$rc" ] && printf '%s\n' "$rc" > "$D/$name.rc"
    rm -f "$T/e" "$T/err"
    return 0
}
# line CODE LINE MSG FILE : one expected report line (printf is the oracle)
line() { printf '[ERR_BOOT_%03d] %s (%s:%s)\n' "$1" "$3" "$4" "$2"; }
alpha() { awk -v n="$1" 'BEGIN { for (i = 0; i < n; i++) printf "%c", 97 + i % 26 }'; }

# ---- codes: label, code
while read -r label code; do
    [ -n "$label" ] || continue
    line "$code" 12 "bad token" "src/a.vtra" > "$T/err"
    mkcase "report_of_code_$label" <<EOF
\$fn:"main"() -> int64 {
    \$var: Diag d <- diag_make($code, 12, 3, "bad token");
    diag_report(d, "src/a.vtra");
    \$ret 0;
}
EOF
done <<'EOF'
zero 0
one 1
nine 9
ten 10
twelve 12
ninety_nine 99
hundred 100
one_hundred_twenty_three 123
nine_hundred_ninety_nine 999
one_thousand 1000
sixteen_bit_maximum 65535
thirty_two_bit_maximum 4294967295
EOF

# ---- lines
while read -r label ln; do
    [ -n "$label" ] || continue
    line 5 "$ln" "unexpected end" "b.vtra" > "$T/err"
    mkcase "report_of_line_$label" <<EOF
\$fn:"main"() -> int64 {
    \$var: Diag d <- diag_make(5, $ln, 0, "unexpected end");
    diag_report(d, "b.vtra");
    \$ret 0;
}
EOF
done <<'EOF'
zero 0
one 1
five_digits 65536
thirty_two_bit_maximum 4294967295
EOF

# ---- message sizes: the report buffer holds 512 bytes, so the larger ones are written in pieces
for pair in "empty 0" "one_byte 1" "three_hundred_bytes 300" "line_one_byte_below_the_buffer 484" "line_exactly_the_buffer 485" "line_one_byte_over_the_buffer 486" "twice_the_buffer 1100" "five_thousand_bytes 5000" "ten_thousand_bytes 10000"; do
    set -- $pair
    { printf '[ERR_BOOT_007] '; alpha "$2"; printf ' (m.vtra:9)\n'; } > "$T/err"
    mkcase "report_with_a_message_of_$1" <<EOF
\$fn:"main"() -> int64 {
    \$var: Diag d;
    t_fill($2);
    d <- diag_make(7, 9, 0, t_text[0:$2]);
    diag_report(d, "m.vtra");
    \$ret 0;
}
EOF
done

# ---- file names
for pair in "empty empty" "dash dash" "with_spaces spaces" "long_name_of_six_hundred_bytes long"; do
    set -- $pair
    fill=
    case $2 in
        empty) fname=; arg='""' ;;
        dash) fname=-; arg='"-"' ;;
        spaces) fname='my dir/a file.vtra'; arg='"my dir/a file.vtra"' ;;
        long) fname=$(alpha 600); arg='t_text[0:600]'; fill='    t_fill(600);' ;;
    esac
    line 21 4 "no such name" "$fname" > "$T/err"
    mkcase "report_with_a_file_name_$1" <<EOF
\$fn:"main"() -> int64 {
    \$var: Diag d <- diag_make(21, 4, 0, "no such name");
$fill
    diag_report(d, $arg);
    \$ret 0;
}
EOF
done

# ---- bytes are written as given
printf '[ERR_BOOT_008] a\000b\nc\377 (z:1)\n' > "$T/err"
mkcase message_bytes_are_not_interpreted <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(8, 1, 0, b"a\0b\nc\xff");
    diag_report(d, "z");
    $ret 0;
}
EOF
printf '[ERR_BOOT_009] caf\303\251 \342\202\254 (\342\202\254.vtra:2)\n' > "$T/err"
mkcase utf8_in_message_and_file_name_pass_through <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(9, 2, 0, "caf\u{e9} \u{20ac}");
    diag_report(d, "\u{20ac}.vtra");
    $ret 0;
}
EOF

# ---- the record: layout, fields, value semantics
printf '32\n8\n16\n0\n' > "$T/e"
mkcase the_record_is_thirty_two_bytes_with_the_message_at_sixteen <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(1, 2, 3, "m");
    $var: Fmt f;
    fmt_init(&f, t_text, 64, 1);
    fmt_u64(&f, $sizeof(Diag));
    fmt_nl(&f);
    fmt_u64(&f, $alignof(Diag));
    fmt_nl(&f);
    fmt_u64(&f, (&d.msg as uint64) - (&d as uint64));
    fmt_nl(&f);
    fmt_u64(&f, (&d.code as uint64) - (&d as uint64));
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
printf '4\n8\n' > "$T/e"
mkcase the_line_and_file_fields_sit_after_the_code <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(1, 2, 3, "m");
    $var: Fmt f;
    fmt_init(&f, t_text, 64, 1);
    fmt_u64(&f, (&d.line as uint64) - (&d as uint64));
    fmt_nl(&f);
    fmt_u64(&f, (&d.file as uint64) - (&d as uint64));
    fmt_nl(&f);
    $ret fmt_flush(&f);
}
EOF
mkcase make_keeps_the_code 41 <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(41, 2, 3, "m");
    $ret d.code as int64;
}
EOF
mkcase make_keeps_the_line 42 <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(41, 42, 3, "m");
    $ret d.line as int64;
}
EOF
mkcase make_keeps_the_file_index 43 <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(41, 42, 43, "m");
    $ret d.file as int64;
}
EOF
mkcase make_keeps_the_message_length 44 <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(41, 42, 43, "forty-four characters in this message....");
    $ret d.msg.len as int64;
}
EOF
printf '[ERR_BOOT_003] same (f:1)\n[ERR_BOOT_003] same (f:1)\n' > "$T/err"
mkcase reporting_does_not_consume_or_change_the_record <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(3, 1, 0, "same");
    diag_report(d, "f");
    diag_report(d, "f");
    $ret 0;
}
EOF
printf '[ERR_BOOT_004] two (g:6)\n[ERR_BOOT_004] one (g:5)\n' > "$T/err"
mkcase a_copy_is_independent_of_the_original <<'EOF'
$fn:"main"() -> int64 {
    $var: Diag d <- diag_make(4, 5, 0, "one");
    $var: Diag e <- d;
    e.line <- 6;
    e.msg <- "two";
    diag_report(e, "g");
    diag_report(d, "g");
    $ret 0;
}
EOF
printf '[ERR_BOOT_001] first (h:10)\n[ERR_BOOT_002] second (h:20)\n[ERR_BOOT_003] third (h:30)\n' > "$T/err"
mkcase an_array_of_records_is_reported_in_order <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[Diag:3] list;
    $var: uint64 i <- 0;
    list[0] <- diag_make(1, 10, 0, "first");
    list[1] <- diag_make(2, 20, 0, "second");
    list[2] <- diag_make(3, 30, 0, "third");
    $while (i < 3) {
        diag_report(list[i], "h");
        i += 1;
    }
    $ret 0;
}
EOF
printf '[ERR_BOOT_050] through two calls (k:7)\n' > "$T/err"
mkcase a_record_returned_by_a_helper_is_reported <<'EOF'
$fn:"build"(uint32 code) -> Diag {
    $var: Diag d <- diag_make(code, 7, 0, "through two calls");
    $ret d;
}
$fn:"forward"(uint32 code) -> Diag {
    $ret build(code);
}
$fn:"main"() -> int64 {
    diag_report(forward(50), "k");
    $ret 0;
}
EOF
printf '[ERR_BOOT_006] direct (q:8)\n' > "$T/err"
mkcase emit_with_loose_values_equals_a_report <<'EOF'
$fn:"main"() -> int64 {
    diag_emit(6, 8, "direct", "q");
    $ret 0;
}
EOF
printf '[ERR_BOOT_011] x (a:1)\n[ERR_BOOT_012] y (a:2)\n' > "$T/err"
printf 'done\n' > "$T/e"
mkcase reports_leave_standard_output_to_the_program <<'EOF'
$fn:"main"() -> int64 {
    $var: Fmt f;
    diag_emit(11, 1, "x", "a");
    fmt_init(&f, t_text, 16, 1);
    fmt_str(&f, "done");
    fmt_nl(&f);
    diag_emit(12, 2, "y", "a");
    $ret fmt_flush(&f);
}
EOF
awk 'BEGIN { for (i = 0; i < 200; i++) printf "[ERR_BOOT_%03d] m%d (loop:%d)\n", i, i, i * 3 }' > "$T/err"
mkcase two_hundred_reports_in_a_loop <<'EOF'
$fn:"t_num"(uint64 at, uint64 v) -> uint64 {
    $var: uint64 n <- 1;
    $var: uint64 r <- v;
    $var: uint64 p <- 0;
    $while (r >= 10) {
        r //= 10;
        n += 1;
    }
    p <- at + n;
    r <- v;
    $while (p > at) {
        p -= 1;
        t_text[p] <- ('0' + (r % 10)) as uint8;
        r //= 10;
    }
    $ret n;
}
$fn:"main"() -> int64 {
    $var: uint64 i <- 0;
    $var: uint64 n <- 0;
    $while (i < 200) {
        t_text[0] <- 'm';
        n <- t_num(1, i);
        diag_emit(i as uint32, (i * 3) as uint32, t_text[0:1 + n], "loop");
        i += 1;
    }
    $ret 0;
}
EOF
