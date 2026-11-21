#!/bin/sh
# diff_host.sh : differential layer of the io suite against host tools (POSIX sh, gawk, od, cmp, stat, seq, wc). Builds diff_stdin.vtra and diff_files.vtra with the bootstrap
# compiler, runs them in a scratch directory and compares: line splitting and byte counts of stdin with awk and wc, the files written with cmp against awk made references, sizes
# with stat. Prints one "ok <name>" or "FAIL <name>" line per check and "diff_host: n checks, m failures". SKIP(tool) when gawk, od, cmp or stat is missing.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
for t in gawk od cmp stat seq wc; do command -v $t > /dev/null || { echo "SKIP($t)"; exit 0; }; done
T=$(mktemp -d "${TMPDIR:-/tmp}/iodiff.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
fail=0; total=0
check() { total=$((total + 1)); if [ "$2" = ok ]; then echo "ok $1"; else echo "FAIL $1"; fail=$((fail + 1)); fi; }
for u in diff_stdin diff_stdin_all diff_files; do
    sh "$HERE/../../support/runtime/build_unit.sh" "$HERE/$u.vtra" "$T/$u" > "$T/build.out" 2>&1 || { echo "FAIL build $u"; cat "$T/build.out"; exit 1; }
done
mkdir "$T/run" && cd "$T/run" || exit 99
# stdin: lines with CRLF, empty lines and an unterminated last line
printf 'alpha\r\nbeta\n\ngamma delta\nlast' > in.txt
./../diff_stdin < in.txt > out1.txt
gawk 'BEGIN { RS = "\n" } { line = $0; sub(/\r$/, "", line); if (NR == 1) printf "> "; printf "%d:%s\n", length(line), line } END { print "rest 0 0" }' in.txt > ref1.txt
cmp -s out1.txt ref1.txt && check stdin_lines ok || check stdin_lines fail
# stdin: everything after the first line counted (24 KB)
{ echo first; seq 1 5000; } > in2.txt
./../diff_stdin < in2.txt > out2.txt
# the first line and the line loop consume the whole input as lines: the loop reads every remaining line, so the rest is empty
gawk 'NR == 1 { printf "> 5:first\n"; next } { printf "%d:%s\n", length($0), $0 } END { print "rest 0 0" }' in2.txt > ref2.txt
cmp -s out2.txt ref2.txt && check stdin_many_lines ok || check stdin_many_lines fail
# stdin: a closed empty input
: > empty.txt
./../diff_stdin < empty.txt > out3.txt; printf '> 0:\nrest 0 0\n' > ref3.txt
cmp -s out3.txt ref3.txt && check stdin_empty ok || check stdin_empty fail
# stdin: 24 KB read in one go, a 70000 byte input that does not fit the buffer
seq 1 5000 | ./../diff_stdin_all > out5.txt
printf "%s 0\n" "$(seq 1 5000 | wc -c | tr -d " ")" > ref5.txt
cmp -s out5.txt ref5.txt && check stdin_all ok || check stdin_all fail
seq 1 14000 | ./../diff_stdin_all > out6.txt
printf "65536 -27\n" > ref6.txt
cmp -s out6.txt ref6.txt && check stdin_all_overflow ok || check stdin_all_overflow fail
# files
./../diff_files > out4.txt
[ "$(cat out4.txt)" = 4096 ] && check copy_count ok || check copy_count fail
gawk 'BEGIN { ORS = ""; for (i = 0; i < 4096; i++) printf "%c", (i * 7 + 3) % 256 }' > ref_pattern.bin
cmp -s pattern.bin ref_pattern.bin && check pattern_bin ok || check pattern_bin fail
cmp -s copy.bin ref_pattern.bin && check copy_bin ok || check copy_bin fail
printf 'first line\nAB0123456789\nlast' > ref_cfile.txt
cmp -s cfile.txt ref_cfile.txt && check cfile_txt ok || check cfile_txt fail
gawk 'BEGIN { ORS = ""; for (i = 0; i < 3000; i++) printf "%d", i % 10 }' > ref_buffered.txt
cmp -s buffered.txt ref_buffered.txt && check buffered_txt ok || check buffered_txt fail
printf 'one\ntwo\nthree\n' > ref_appended.txt
cmp -s appended.txt ref_appended.txt && check appended_txt ok || check appended_txt fail
printf 'abcdefgh....WXYZ' > ref_seek.bin
cmp -s seek.bin ref_seek.bin && check seek_bin ok || check seek_bin fail
[ "$(stat -c %s pattern.bin)" = 4096 ] && [ "$(stat -c %s buffered.txt)" = 3000 ] && [ "$(stat -c %a pattern.bin)" = 644 ] && check sizes_and_modes ok || check sizes_and_modes fail

# ---- terminal calls on a pseudo terminal (script runs the program with a pty as descriptors 0 to 2) ------------------------------------------------
if command -v script > /dev/null && command -v stty > /dev/null; then
    sh "$HERE/../../support/runtime/build_unit.sh" "$HERE/diff_tty.vtra" "$T/diff_tty" > "$T/build.out" 2>&1 || { echo "FAIL build diff_tty"; cat "$T/build.out"; exit 1; }
    ( sleep 1; printf 'secret\r'; sleep 1 ) | script -qec "stty rows 30 cols 100; $T/diff_tty; stty -a" /dev/null 2> /dev/null | tr -d '\r' > tty.txt
    [ "$(grep '^tty ' tty.txt)" = 'tty 1 1 mode 1' ] && check tty_detected_and_line_buffered ok || { check tty_detected_and_line_buffered fail; grep '^tty ' tty.txt; }
    [ "$(grep '^size ' tty.txt)" = 'size 0 100 30' ] && check tty_window_size_vs_stty ok || { check tty_window_size_vs_stty fail; grep '^size' tty.txt; }
    [ "$(grep '^after_raw ' tty.txt)" = 'after_raw 1 0 0 0 1 0' ] && check tty_raw_mode ok || { check tty_raw_mode fail; grep '^after_raw' tty.txt; }
    [ "$(grep '^after_cooked ' tty.txt)" = 'after_cooked 0 1 1 1 1 0' ] && check tty_cooked_mode ok || { check tty_cooked_mode fail; grep '^after_cooked' tty.txt; }
    [ "$(grep '^in_raw ' tty.txt)" = 'in_raw 1 0 0 0 1 0' ] && check tty_raw_enter ok || check tty_raw_enter fail
    [ "$(grep '^roundtrip ' tty.txt)" = 'roundtrip 1' ] && check tty_raw_leave_restores_termios ok || check tty_raw_leave_restores_termios fail
    [ "$(grep '^password ' tty.txt)" = 'password 0 6 115' ] && check tty_password_read ok || { check tty_password_read fail; grep '^password' tty.txt; }
    ! grep -q secret tty.txt && check tty_password_not_echoed ok || check tty_password_not_echoed fail
    [ "$(grep '^after_password ' tty.txt)" = 'after_password 0 1 1 1 1 0' ] && check tty_password_restores_echo ok || check tty_password_restores_echo fail
    grep -q '^final 0' tty.txt && check tty_final_set ok || check tty_final_set fail
    stty_out=$(sed -n '/^final/,$p' tty.txt)
    echo "$stty_out" | grep -Eq '(^| )-echo( |$)' && echo "$stty_out" | grep -Eq '(^| )icanon( |$)' && echo "$stty_out" | grep -Eq '(^| )isig( |$)' && echo "$stty_out" | grep -q 'min = 4; time = 5' && echo "$stty_out" | grep -q 'rows 30; columns 100' && check tty_flags_vs_stty ok || { check tty_flags_vs_stty fail; echo "$stty_out"; }
fi
echo "diff_host: $total checks, $fail failures"
[ "$fail" -eq 0 ]
