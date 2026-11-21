#!/bin/sh
# gen_ansi.sh [--check] : the ANSI escape sequences of the terminal part (std-io-library section 6.2) against the host printf utility (ECMA-48 control sequences typed in the
# generator as printf formats) and the freestanding terminal stubs. The mode queries answer IO_E_NOSYS (no ioctl intrinsic).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
OUT=$HERE
if [ "${1:-}" = "--check" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/genansi.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
gen_init terminal_ansi "$OUT"
gen_import '$stdlib::io;'
gen_pre '$buf[uint8:32] abuf;
$buf[uint8:4] tiny;
$fn:"a_up"(uint64 n) -> str { $var: uint64 w <- ansi_cursor_up(abuf[0:32], n); $ret abuf[0:w]; }
$fn:"a_down"(uint64 n) -> str { $var: uint64 w <- ansi_cursor_down(abuf[0:32], n); $ret abuf[0:w]; }
$fn:"a_fwd"(uint64 n) -> str { $var: uint64 w <- ansi_cursor_forward(abuf[0:32], n); $ret abuf[0:w]; }
$fn:"a_back"(uint64 n) -> str { $var: uint64 w <- ansi_cursor_back(abuf[0:32], n); $ret abuf[0:w]; }
$fn:"a_to"(uint64 r, uint64 c) -> str { $var: uint64 w <- ansi_cursor_to(abuf[0:32], r, c); $ret abuf[0:w]; }
$fn:"a_sgr"(uint64 n) -> str { $var: uint64 w <- ansi_sgr(abuf[0:32], n); $ret abuf[0:w]; }
$fn:"a_reset"() -> str { $var: uint64 w <- ansi_reset(abuf[0:32]); $ret abuf[0:w]; }
$fn:"a_cls"() -> str { $var: uint64 w <- ansi_clear_screen(abuf[0:32]); $ret abuf[0:w]; }
$fn:"a_cll"() -> str { $var: uint64 w <- ansi_clear_line(abuf[0:32]); $ret abuf[0:w]; }
$fn:"a_hide"() -> str { $var: uint64 w <- ansi_hide_cursor(abuf[0:32]); $ret abuf[0:w]; }
$fn:"a_show"() -> str { $var: uint64 w <- ansi_show_cursor(abuf[0:32]); $ret abuf[0:w]; }'
gen_group sequences_against_printf
for n in 0 1 5 9 10 99 100 255 1000 65535; do
    gen_s "up_$n" "a_up($n)" "$(printf '\033[%dA' $n)"
    gen_s "down_$n" "a_down($n)" "$(printf '\033[%dB' $n)"
    gen_s "forward_$n" "a_fwd($n)" "$(printf '\033[%dC' $n)"
    gen_s "back_$n" "a_back($n)" "$(printf '\033[%dD' $n)"
    gen_s "sgr_$n" "a_sgr($n)" "$(printf '\033[%dm' $n)"
done
for rc in "1 1" "24 80" "5 132" "100 7" "1000 1000"; do
    set -- $rc
    gen_s "to_$1_$2" "a_to($1, $2)" "$(printf '\033[%d;%dH' "$1" "$2")"
done
gen_s reset 'a_reset()' "$(printf '\033[0m')"
gen_s clear_screen 'a_cls()' "$(printf '\033[2J')"
gen_s clear_line 'a_cll()' "$(printf '\033[2K')"
gen_s hide_cursor 'a_hide()' "$(printf '\033[?25l')"
gen_s show_cursor 'a_show()' "$(printf '\033[?25h')"
gen_group buffers_and_stubs
gen_u too_small_for_up 'ansi_cursor_up(tiny[0:3], 5)' 0
gen_u exact_fit_for_up 'ansi_cursor_up(tiny[0:4], 5)' 4
gen_u too_small_for_two_digits 'ansi_cursor_up(tiny[0:4], 10)' 0
gen_u too_small_for_hide 'ansi_hide_cursor(tiny[0:4])' 0
gen_u too_small_for_to 'ansi_cursor_to(tiny[0:4], 1, 1)' 0
gen_u empty_buffer 'ansi_reset(tiny[0:0])' 0
gen_i tty_get_mode_unavailable 'tty_get_mode(0, &tm)' -38
gen_i tty_set_mode_unavailable 'tty_set_mode(0, &tm)' -38
gen_pre '$static: TermMode tm;
$static: uint64 changed;'
gen_i enable_ansi_is_noop 'enable_ansi(&changed)' 0
gen_u enable_ansi_changed_nothing 'changed' 0
gen_finish
if [ "${1:-}" = "--check" ]; then gen_compare terminal_ansi "$OUT" "$HERE" || exit 1; echo "gen_ansi: current"; fi
