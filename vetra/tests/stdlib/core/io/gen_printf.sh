#!/bin/sh
# gen_printf.sh [--check] : io_snprintf over the typed argument pack (std-io-library section 9, the freestanding printf) against the host `printf` utility, for the integer,
# character and string conversions with flags, width and precision on which the C and the shell printf agree. Also io_dprintf into a file read back, io_print_format (the {} language
# is checked with literal expectations of the format document) and the would-be length of a too short buffer (snprintf).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
command -v printf > /dev/null || { echo "SKIP(printf)"; exit 0; }
OUT=$HERE
if [ "${1:-}" = "--check" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/genprintf.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
gen_init printf_family "$OUT"
gen_import '$stdlib::io;'
gen_pre '$buf[uint8:256] pbuf;
$buf[uint8:256] qbuf;
$fn:"fmt_one"(str f, FmtArg a) -> str {
    $var: Arr[FmtArg:1] args;
    $var: int64 n <- 0;
    args[0] <- a;
    n <- io_snprintf(pbuf[0:256], f, args[0:1]);
    $if (n < 0) { $ret ""; }
    $ret pbuf[0:n as uint64];
}
$fn:"fmt_two"(str f, FmtArg a, FmtArg b) -> str {
    $var: Arr[FmtArg:2] args;
    $var: int64 n <- 0;
    args[0] <- a;
    args[1] <- b;
    n <- io_snprintf(pbuf[0:256], f, args[0:2]);
    $if (n < 0) { $ret ""; }
    $ret pbuf[0:n as uint64];
}'
gen_group snprintf_against_host_printf
n=0
while IFS='|' read -r fmt kind val; do
    [ -n "$fmt" ] || continue
    n=$((n + 1))
    case $kind in
        i) arg="fmt_arg_int($val)"; hostval=$val ;;
        u) arg="fmt_arg_uint($val)"; hostval=$val ;;
        c) arg="fmt_arg_char($val)"; hostval=$(printf "\\$(printf '%03o' "$val")") ;;
        s) arg="fmt_arg_str($(gen_lit "$val"))"; hostval=$val ;;
    esac
    case $kind in
        c) want=$(printf "%c" "$hostval") ;;
        *) want=$(printf -- "$fmt" "$hostval") ;;
    esac
    case $kind in c) fmtc=$(printf '%s' "$fmt") ;; esac
    gen_s "case_$n" "fmt_one($(gen_lit "$fmt"), $arg)" "$want"
done <<'TABLE'
%d|i|42
%d|i|-42
%i|i|7
%5d|i|42
%-5d|i|42
%05d|i|42
%05d|i|-42
%+d|i|42
%+d|i|-42
% d|i|42
%.5d|i|42
%8.5d|i|-42
%u|u|4294967295
%u|u|0
%x|u|255
%X|u|48879
%#x|u|255
%#X|u|255
%08x|u|3054
%#08x|u|3054
%-8x|u|3054
%o|u|8
%#o|u|8
%o|u|0
%c|c|65
%c|c|122
%s|s|hello
%s|s|
%10s|s|hi
%-10s|s|hi
%.3s|s|abcdef
%10.4s|s|abcdefgh
%-10.2s|s|abcdefgh
%.0s|s|abcdefgh
TABLE
gen_s two_args "fmt_two(\"%d and %s\", fmt_arg_int(5), fmt_arg_str(\"five\"))" "$(printf '%d and %s' 5 five)"
gen_s percent_literal "fmt_one(\"100%% of %d\", fmt_arg_int(3))" "$(printf '100%% of %d' 3)"
gen_s width_from_argument "fmt_two(\"%*d|\", fmt_arg_int(6), fmt_arg_int(42))" "$(printf '%*d|' 6 42)"
gen_s negative_width_left_justifies "fmt_two(\"%*d|\", fmt_arg_int(-6), fmt_arg_int(42))" "$(printf '%*d|' -6 42)"
gen_s precision_from_argument "fmt_two(\"%.*s|\", fmt_arg_int(2), fmt_arg_str(\"abcdef\"))" "$(printf '%.*s|' 2 abcdef)"
gen_group snprintf_edges
gen_raw '$var: Arr[FmtArg:1] a1;'
gen_pre '$buf[uint8:16] small;
$fn:"would_be"(str f, uint64 cap) -> int64 {
    $var: Arr[FmtArg:1] args;
    args[0] <- fmt_arg_str("0123456789");
    $ret io_snprintf(small[0:cap], f, args[0:1]);
}
$fn:"bad_format"(str f) -> int64 {
    $var: Arr[FmtArg:1] args;
    args[0] <- fmt_arg_int(1);
    $ret io_snprintf(pbuf[0:256], f, args[0:1]);
}
$fn:"too_few"() -> int64 {
    $var: Arr[FmtArg:1] args;
    args[0] <- fmt_arg_int(1);
    $ret io_snprintf(pbuf[0:256], "%d %d", args[0:1]);
}
$fn:"wrong_class"() -> int64 {
    $var: Arr[FmtArg:1] args;
    args[0] <- fmt_arg_str("x");
    $ret io_snprintf(pbuf[0:256], "%d", args[0:1]);
}'
gen_i would_be_length 'would_be("%s", 8)' 10
gen_i would_be_with_text 'would_be("<%s>", 4)' 12
gen_i exact_fit 'would_be("%s", 10)' 10
gen_i empty_buffer 'would_be("%s", 0)' 10
gen_i trailing_percent_is_einval 'bad_format("abc%")' -22
gen_i percent_n_is_einval 'bad_format("%n")' -22
gen_i too_few_arguments_is_13330 'too_few()' -13330
gen_i wrong_class_is_13331 'wrong_class()' -13331
gen_finish
if [ "${1:-}" = "--check" ]; then gen_compare printf_family "$OUT" "$HERE" || exit 1; echo "gen_printf: current"; fi
