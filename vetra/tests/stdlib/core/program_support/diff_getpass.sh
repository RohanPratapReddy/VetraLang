#!/bin/sh
# diff_getpass.sh : getuser and getpass of std/core/user_credentials against the host: id(1) and the environment for getuser; a pseudo terminal (script) for the echo-free read, the
# fallback with a warning when no terminal can be controlled (setsid, no controlling terminal, input from a pipe), end of input, and a window of inputs of different shapes.
# Prints "ok <name>" or "FAIL <name>" per check and "diff_getpass: n checks, m failures".
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
for t in id script setsid; do command -v $t > /dev/null || { echo "SKIP($t)"; exit 0; }; done
T=$(mktemp -d "${TMPDIR:-/tmp}/getpass.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
fail=0; total=0
check() { total=$((total + 1)); if [ "$2" = ok ]; then echo "ok $1"; else echo "FAIL $1"; fail=$((fail + 1)); fi; }
sh "$HERE/../../support/runtime/build_unit.sh" "$HERE/getpass_probe.vtra" "$T/probe" > "$T/build.out" 2>&1 || { echo "FAIL build getpass_probe"; cat "$T/build.out"; exit 1; }
cd "$T" || exit 99
# getuser: the first non empty of LOGNAME, USER, LNAME, USERNAME, else the passwd entry of the real user
[ "$(env -i LOGNAME=a USER=b "$T/probe" | sed -n 's/^user //p')" = a ] && check getuser_logname_first ok || check getuser_logname_first fail
[ "$(env -i USER=b LNAME=c "$T/probe" | sed -n 's/^user //p')" = b ] && check getuser_user_second ok || check getuser_user_second fail
[ "$(env -i LNAME=c USERNAME=d "$T/probe" | sed -n 's/^user //p')" = c ] && check getuser_lname_third ok || check getuser_lname_third fail
[ "$(env -i USERNAME=d "$T/probe" | sed -n 's/^user //p')" = d ] && check getuser_username_fourth ok || check getuser_username_fourth fail
[ "$(env -i LOGNAME= USER=b "$T/probe" | sed -n 's/^user //p')" = b ] && check getuser_empty_variable_skipped ok || check getuser_empty_variable_skipped fail
[ "$(env -i "$T/probe" | sed -n 's/^user //p')" = "$(id -un)" ] && check getuser_passwd_vs_id ok || check getuser_passwd_vs_id fail
# getpass on a pseudo terminal: the prompt is shown, the typed text is not echoed, the line is read, the terminal flags are restored
printf 'pass\n' > mode
( sleep 1; printf 'secret42\r'; sleep 1 ) | script -qec "$T/probe; stty -a" /dev/null 2> /dev/null | tr -d '\r' > tty.txt
grep -q '^Password: *$' tty.txt && check getpass_prompt_shown ok || check getpass_prompt_shown fail
[ "$(grep '^pass ' tty.txt)" = 'pass 8 8 115' ] && check getpass_tty_read ok || { check getpass_tty_read fail; cat tty.txt; }
! grep -q secret42 tty.txt && check getpass_tty_not_echoed ok || check getpass_tty_not_echoed fail
grep -Eq '(^| )echo( |$)' tty.txt && grep -Eq '(^| )icanon( |$)' tty.txt && check getpass_tty_flags_restored ok || check getpass_tty_flags_restored fail
# the same with erase characters typed (the terminal line discipline applies them, DEL is the erase character)
( sleep 1; printf 'abcx\177\177d\r'; sleep 1 ) | script -qec "$T/probe" /dev/null 2> /dev/null | tr -d '\r' > tty2.txt
[ "$(grep '^pass ' tty2.txt)" = 'pass 3 3 97' ] && check getpass_tty_line_editing ok || { check getpass_tty_line_editing fail; cat tty2.txt; }
# no controlling terminal and standard input a pipe: the fallback with its warnings on standard error
printf 'echoed pw\nrest\n' | setsid -w "$T/probe" > out.txt 2> err.txt
[ "$(grep '^pass ' out.txt)" = 'pass 9 9 101' ] && check getpass_fallback_read ok || { check getpass_fallback_read fail; cat out.txt err.txt; }
grep -q 'Can not control echo on the terminal' err.txt && grep -q 'Password input may be echoed' err.txt && grep -q 'Password: ' err.txt && check getpass_fallback_warns ok || check getpass_fallback_warns fail
printf 'crlf pw\r\nmore\n' | setsid -w "$T/probe" > out2.txt 2> /dev/null
[ "$(grep '^pass ' out2.txt)" = 'pass 7 7 99' ] && check getpass_fallback_strips_cr ok || check getpass_fallback_strips_cr fail
: | setsid -w "$T/probe" > out3.txt 2> /dev/null
[ "$(grep '^pass ' out3.txt)" = 'pass -14684' ] && check getpass_end_of_input_is_interrupted ok || { check getpass_end_of_input_is_interrupted fail; cat out3.txt; }
printf '\nx\n' | setsid -w "$T/probe" > out4.txt 2> /dev/null
[ "$(grep '^pass ' out4.txt)" = 'pass 0' ] && check getpass_empty_line ok || check getpass_empty_line fail
echo "diff_getpass: $total checks, $fail failures"
[ "$fail" -eq 0 ]
